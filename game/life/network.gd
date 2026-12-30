@tool
extends RefCounted
# Only a projection and codec. Native state is replaced after complete replay.
const JOBS=["waiting","walking","traveling","lane busy","no route","at market","eating","sleeping","trading","off shift","awaiting buyer"]
const EVENTS=["shift","departure","detour","contention","via","arrival","meal","sleep","sale","staff","blocked","closed","opened","off shift","wage","home","insufficient funds","meal purchased","missed shift","out of meals"]
var core:
	get: return self
var daily=false
var continuous=false
var locker=""
const DAY=86400
var native=RoadNetwork.new()
var spec={"cargo_ids":[]}
var seed
var fields=[]
var nodes=[]
var roads=[]
var actors=[]
var cargo={}
var positions=[]

func clear_path(nav,p,q):
	if p.x!=q.x and p.y!=q.y: return false
	var step=(q-p).sign()
	for i in range(2*(absi(q.x-p.x)+absi(q.y-p.y))+1):
		if not nav.available(p*2+step*i,{}): return false
	return true

func configure(sim,d,rows):
	var s=sim.state
	var r=sim.rules
	if not d is Dictionary or d.get("schema") not in [1,2,3] or not d.get("nodes") is Array or not d.get("links") is Array or not d.get("assign") is Array or not sim.valid_int(d.get("service"),1,3600): return "Invalid network header"
	daily=d.schema>=2
	continuous=d.schema==3
	if continuous:
		locker=d.get("locker","") if d.get("locker") is String else ""
		if locker not in s.rpg.supplies or sim.inventory.bags[locker].owner!="player": return "Choose a personal locker"
	var allowed=["schema","nodes","links","assign","service"]
	if daily:
		allowed.append_array(["workers","locker" if continuous else "days","pocket"])
		if not d.get("workers") is Array or not d.workers or (not continuous and not sim.valid_int(d.get("days"),2,30)) or not sim.valid_int(d.get("pocket"),0,100): return "Invalid calendar or wallet"
	if d.size()!=allowed.size() or not d.has_all(allowed): return "Unknown network field"
	if d.nodes.size()>12 or d.links.size()>24 or d.assign.size()!=s.people.size() or d.assign.size()>24 or d.links.size()!=s.gates.size(): return "Invalid network size"
	fields=[d.nodes.size(),d.links.size(),d.assign.size(),r.needs[0],r.needs[1],r.actions.eat.duration,r.actions.sleep.duration,d.service,r.relief]
	var occupied={}
	for n in d.nodes:
		if not n is Array or n.size()!=3 or not sim.Sheets.key(n[0]) or n[0] in nodes or n[0] in s.people or n[0] in s.gates or n[0] in s.sites or not sim.valid_int(n[1],6,190) or not sim.valid_int(n[2],6,190): return "Invalid or repeated location"
		var p=Vector2i(n[1],n[2])
		if p in positions or not sim.nav.available(2*p,{}): return "Blocked plaza "+n[0]
		positions.append(p)
		nodes.append(n[0])
		fields.append_array([n[1]*100,n[2]*100])
	var gates={}
	for row in rows:
		if row.id in s.gates: gates[row.id]=row
	for e in d.links:
		if not e is Array or e.size()!=4 or not e[0] in gates or e[0] in roads or not e[1] in nodes or not e[2] in nodes or e[1]==e[2] or not e[3] is bool: return "Invalid road or gate"
		var a=nodes.find(e[1])
		var b=nodes.find(e[2])
		var p=positions[a]
		var q=positions[b]
		if not clear_path(sim.nav,p,q): return "Road must be clear and horizontal or vertical"
		var gate=gates[e[0]]
		if gate.x*2!=p.x+q.x or gate.z*2!=p.y+q.y or gate.get("yaw",0)!=(0 if p.x==q.x else 90): return "Gate must span its road"
		for i in range(1,absi(q.x-p.x)+absi(q.y-p.y)):
			var point=p+(q-p).sign()*i
			if point in occupied or point in positions: return "Split roads at every intersection"
			occupied[point]=true
		roads.append(e[0])
		s.gates[e[0]]=e[3]
		fields.append_array([a,b,int(e[3])])
	for row in d.assign:
		if not row is Array or row.size()!=7 or not row[0] in s.people or row[0] in actors: return "Invalid resident assignment"
		actors.append(row[0])
	var flags=[]
	if daily:
		for id in d.workers:
			if id not in actors or d.workers.count(id)!=1: return "Invalid daily worker reference"
	var costs={}
	for row in d.assign:
		var id=row[0]
		var a=s.people[id]
		if not row[1] in nodes or not row[2] in nodes or not sim.valid_int(row[4],0,100) or not sim.valid_int(row[5],2,9): return "Check route, berth and price for "+id
		var home=nodes.find(row[1])
		var dest=nodes.find(row[2])
		var buyer=actors.find(row[3])
		if row[3]!="" and buyer<0: return "Unknown service actor"
		if not row[6] is String: return "Invalid cargo reference"
		var p=positions[home]
		var start=p+Vector2i(1,row[5])
		if a.pos!=[start.x*100,start.y*100] or not clear_path(sim.nav,start,p+Vector2i(1,1)): return "Check resident start and market path at "+row[1]
		for point in [p,positions[dest]]:
			var stop=point+Vector2i(0,row[5])
			if not clear_path(sim.nav,point,stop) or not clear_path(sim.nav,stop,stop+Vector2i.RIGHT) or not clear_path(sim.nav,point,point+Vector2i.RIGHT) or not clear_path(sim.nav,point+Vector2i.RIGHT,stop+Vector2i.RIGHT): return "Blocked local path for "+id
		var worker=daily and id in d.workers
		flags.append(int(worker))
		if daily and (a.home!=row[1]+".bed" or a.home not in s.sites): return "Invalid home for "+id
		if worker:
			if buyer<0 or row[6]!="" or not row[3] in a.known or a.role!="worker": return "Check workplace and supervisor for "+id
		elif buyer>=0:
			var uid=row[6]
			var stack=s.rpg.stacks.get(uid,{})
			if stack.get("bag")!=id or stack.get("count")!=1 or sim.inventory.definitions[stack.item].limit!=1 or not row[3] in a.known: return "Check cargo and buyer for "+id
			costs[row[3]]=costs.get(row[3],0)+row[4]
			if costs[row[3]]>s.people[row[3]].cash: return "Merchant needs more coins for all contracts"
			cargo[id]=uid
			spec.cargo_ids.append(uid)
		elif row[3]!="" or row[6]!="": return "Unknown buyer"
		fields.append_array([home,dest,buyer,a.shift[0],a.shift[1],row[4],a.cash,a.food,a.hunger,a.fatigue,row[5]])
	if daily:
		fields.append_array([-1 if continuous else d.days,d.pocket])
		fields.append_array(flags)
	if (not cargo and not daily) or not native.configure(fields): return "Check posts, destinations, shifts and quantities"
	spec.traveler=d.workers[0] if daily else cargo.keys()[0]
	spec.cargo=cargo.values()[0] if cargo else ""
	s.region={"schema":2,"commands":[],"history":[],"queue":{},"sales":0}
	if daily: s.region.schema=3
	if continuous:
		s.region.merge({"image":[],"seal":""})
		s.region.schema=4
		sim.inventory.storage=store
	seed=s.duplicate(true)
	project(s,native)
	sim.nav.sync(s.gates)
	sim.inventory.regional=true
	for id in sim.inventory.bags: sim.inventory.managed_slots[id]=true
	for uid in cargo.values(): sim.inventory.reserved[uid]=true
	return ""

func project(s,service):
	var r=s.region
	var snapshot=service.snapshot(r.history.size())
	s.tick=snapshot[0]
	s.eaten=snapshot[1]
	if daily:
		s.rpg.wallet=snapshot[4]
		s.player_food=snapshot[5]
		if continuous: s.rpg.supplies[locker]={"cash":snapshot[6],"food":snapshot[7]}
	for i in actors.size():
		var id=actors[i]
		var a=s.people[id]
		var v=snapshot[2][i]
		a.pos=[v[0],v[1]]
		a.cash=v[2]
		a.food=v[3]
		a.hunger=v[4]
		a.fatigue=v[5]
		a.rev=v[6]
		r.queue[id]={"place":nodes[v[7]] if v[8]<0 else roads[v[8]],"moving":v[10] in [1,2],"activity":JOBS[v[10]],"due":v[11],"sold":v[12]}
		if id in cargo: s.rpg.stacks[cargo[id]].bag=actors[v[9]]
	for v in snapshot[3]:
		var target=""
		if v[3]>=0:
			if v[2] in [2,3,11,12]: target=roads[v[3]]
			elif v[2] in [8,14,16]: target=actors[v[3]]
			else: target=nodes[v[3]]
		var event={"tick":v[0],"actor":actors[v[1]] if v[1]>=0 else "gate","event":EVENTS[v[2]],"target":target,"amount":v[4]}
		if v[2]==8:
			event.uid=cargo[event.actor]
			r.sales+=1
		r.history.append(event)

func advance(s,target):
	if continuous:
		if target>9007199254480800 or target-s.tick>366*DAY: return
		var edge=DAY if not s.region.image else s.region.image[1]+DAY
		while target>edge:
			if not native.advance(edge): return
			project(s,native)
			var image=native.checkpoint()
			if image.is_empty():
				push_error("Midnight checkpoint refused")
				return
			s.region.image=image
			s.region.seal=seal(image)
			s.region.commands.clear()
			s.region.history.clear()
			edge+=DAY
	if native.advance(target): project(s,native)

func seal(image):
	return JSON.stringify([fields,actors,roads,locker,image]).sha256_text()

func store(s,actor,src,dst,role,n,service=null):
	if not continuous or actor!="player" or s.region.commands.size()>=512: return false
	if [src,dst] not in [["player",locker],[locker,"player"]] or role not in ["cash","food"]: return false
	if not service: service=native
	var op=(2 if role=="food" else 0)+int(src==locker)
	if not service.store(op,n): return false
	s.region.commands.append({"tick":s.tick,"key":"storage","from":src,"to":dst,"role":role,"count":n})
	project(s,service)
	return true

func toggle(s,key,service):
	if s.region.commands.size()>=512 or not service.toggle(roads.find(key)): return false
	s.region.commands.append({"tick":s.tick,"key":key})
	s.gates[key]=not s.gates[key]
	s.revision+=1
	project(s,service)
	return true

func command(s,key):
	return toggle(s,key,native)

func purchase(s,id,x,z,service=null):
	if not daily or s.region.commands.size()>=512: return false
	if not service: service=native
	if not service.purchase(actors.find(id),x,z): return false
	s.region.commands.append({"tick":s.tick,"key":"purchase","actor":id,"x":x,"z":z})
	project(s,service)
	return true

func replay(data):
	if not data.get("region") is Dictionary or not data.region.get("commands") is Array or data.region.commands.size()>512 or not data.get("rpg") is Dictionary: return null
	var temp=RoadNetwork.new()
	if not temp.configure(fields): return null
	var copy=seed.duplicate(true)
	if continuous:
		var image=data.region.get("image")
		if not image is Array: return null
		if image:
			if data.region.get("seal")!=seal(image) or not temp.resume(image): return null
			copy.region.image=image.duplicate()
			copy.region.seal=data.region.seal
			copy.revision=image[2]
			for i in roads.size(): copy.gates[roads[i]]=bool(image[5+i])
			for i in range(5+roads.size()+18*actors.size(),image.size(),5):
				if image[i+3]==8: copy.region.sales+=1
		if data.tick<temp.snapshot(0)[0] or data.tick>temp.snapshot(0)[0]+DAY: return null
	project(copy,temp)
	for cmd in data.region.commands:
		if not cmd is Dictionary or not (cmd.get("key") in roads or cmd.get("key") in ["purchase","storage"]) or not cmd.get("tick") is int or cmd.tick>data.tick or not temp.advance(cmd.tick): return null
		project(copy,temp)
		if cmd.key=="storage":
			if not store(copy,"player",cmd.get("from"),cmd.get("to"),cmd.get("role"),cmd.get("count"),temp): return null
		elif cmd.key=="purchase":
			if not purchase(copy,cmd.get("actor"),cmd.get("x"),cmd.get("z"),temp): return null
		elif not toggle(copy,cmd.key,temp): return null
	if not temp.advance(data.tick): return null
	project(copy,temp)
	for k in copy:
		if k!="rpg" and copy[k]!=data.get(k): return null
	for k in ["wallet","stacks","supplies","serial"]:
		if copy.rpg[k]!=data.rpg.get(k): return null
	return temp

func valid(data):
	return data.get("tick") is int and replay(data)!=null

func recover(data):
	var temp=replay(data)
	if not temp: return false
	native=temp
	return true
