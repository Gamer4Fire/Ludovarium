@tool
extends RefCounted
const Sheets=preload("res://life/sheets.gd")
var actions={}
var role=[]
var foe=""
var health=""
var actors=[]
var player_at=null
var facing=Vector3.FORWARD
var core
var labels={}
var last_event=""
var event_tick=-100
var title=""
var chase=false
var roles={}
var contacts
var policy=[]
var extended=false
var feedback=""
var names={}
const IDLE=[-1,0,0,0]

# Action: id, label, effect, reach cm, wind/active/recovery ticks, pool, cost, worn instance.
# Role: id, resident, relationship, sight cm, memory ticks, player action, resident action.
func setup(sim,rows,graph):
	var inv=sim.inventory
	var fx=inv.effects
	if not fx or not sim.nav or sim.region or not rows is Array or not rows or rows.size()>97:return "Use local navigation, up to 16 strikes, 8 residents and one player policy"
	core=fx.core
	var used={}
	var links=[]
	var general=false
	for r in rows:
		if not r is Array or r.size()<2 or not r[0] is int or r[0] not in [0,1,2,3,4] or not Sheets.key(r[1]):return "Invalid encounter row"
		var id=r[1]
		if id in used or id in fx.names or id in graph.ids or id in inv.definitions or id in inv.bags:return "Duplicate encounter ID / "+id
		used[id]=true
		if r[0]>=3:
			links.append(r)
			continue
		if r[0]==2:
			if policy or r.size()!=4 or not Sheets.number(r[2],1,2) or not r[3] is String:return "Choose one player policy / "+id
			policy=r
			continue
		if r[0]==1:
			if roles.size()>=8 or r.size() not in [8,9] or r[2] in roles or not r[2] in sim.ids or not Sheets.number(r[3],0,2 if r.size()==9 else 1) or not Sheets.number(r[4],10,3000) or not Sheets.number(r[5],1,3600) or (r.size()==9 and not Sheets.number(r[8],1,2)):return "Choose distinct residents, relationship, sight, memory and recovery / "+id
			roles[r[2]]=r
			if r[3]==2:general=true
			continue
		if r.size()!=11 or not r[2] is String or not r[2].strip_edges() or r[2].length()>48 or r[3] not in fx.ids or not Sheets.number(r[4],10,500): return "Check name, effect and reach / "+id
		for n in r.slice(5,8):
			if not Sheets.number(n,1,3600):return "Each action phase needs 1–3600 ticks / "+id
		var i=fx.ids.find(r[3])
		var spec=fx.rules[i]
		if fx.sources[i]!=4 or spec[0] or spec[2]>=0 or spec[3]:return "Select an immediate negative automatic resource effect / "+id
		var field=fx.pools[spec[1]]
		if health and field!=health:return "All strikes must target the same defeat pool / "+id
		health=field
		if r[8] not in fx.pool_names or fx.pools[fx.pool_names.find(r[8])]==health or not Sheets.number(r[9],0,1000000):return "Choose a separate cost pool / "+id
		if r[10]!="" and (not r[10] in inv.seed.stacks or not inv.seed.stacks[r[10]].has("worn") or inv.item_reference(r[10])!=r[10]):return "Select a unique equipment instance / "+id
		actions[id]=r
	if actions.size()>16:return "At most 16 strikes"
	if policy and policy[3]!="" and not policy[3] in actions:return "Missing secondary strike / "+policy[1]
	for n in graph.rows():
		if n.test==7 and (not n.ref in roles or not roles[n.ref][3]):return "Incapacitated requires a hostile resident / "+n.id
	if not roles:return "Add resident roles before relationships" if links else ""
	var order=roles.keys()
	order.sort()
	actors=["player"]+order
	extended=order.size()>1 or not policy.is_empty()
	if general or links:
		extended=true
		contacts=preload("res://life/contacts.gd").new()
		var issue=contacts.setup(self,links)
		if issue:return issue
	fx.health_index=fx.pools.find(health)
	fx.protection["player"]=policy[2] if policy else 1
	for id in sim.ids:
		var protected=sim.state.people[id].essential or id in sim.nav.posts or graph.rows().any(func(n):return n.who==id)
		if protected:fx.protection[id]=3
		if id not in roles:continue
		var r=roles[id]
		if protected and r[3]:return "Protected essential, staff or story actor / "+id
		if not r[6] in actions or not r[7] in actions:return "Select both melee actions / "+r[1]
		fx.protection[id]=(r[8] if r.size()==9 else 1) if r[3] else 3
		if r.size()==9:extended=true
	if not order.any(func(id):return roles[id][3]):fx.protection["player"]=3
	var d={"version":1,"aim":0,"last":[],"turns":[]}
	for id in actors:
		if sim.state.rpg.actors[id].current[health]<=0:return "Initial encounter pool must be positive / "+id
		d.turns.append(IDLE.duplicate())
	if extended:
		d.version=2
		d.pending={}
		d.ids=actors.duplicate()
		d.focus=order[0]
		d.slot=0
		d.last={}
		for id in order:d.last[id]=[]
	if contacts:contacts.init(d)
	sim.state.duel=d
	bind(d)
	return ""

func bind(d):
	foe=d.focus if extended else actors[1]
	title=foe.get_slice(":",1).capitalize()
	role=roles[foe]
	secondary=extended and d.slot==1

var secondary=false

func rule(i):
	if i:return actions[roles[actors[i]][7]]
	return actions[policy[3] if secondary else role[6]]

func timing(i):
	return rule(i).slice(5,8)+[roles[actors[i]][5] if i else role[5]]

func valid_memory(v):
	return v is Array and (v.is_empty() or (v.size()==2 and v.all(func(n):return Sheets.number(n,0,1000000) and n%100==0)))

func valid(data):
	var raw=data.get("duel")
	if not raw is Dictionary or not preload("res://life/sim.gd").discrete(raw):return false
	var d=preload("res://life/sim.gd").integers(raw.duplicate(true))
	if d.size()-int(d.has("rest"))!=(10 if contacts else (8 if extended else 4)) or not Sheets.number(d.get("aim"),-18000,18000) or d.get("version")!=(3 if contacts else (2 if extended else 1)) or not d.get("turns") is Array or d.turns.size()!=actors.size():return false
	if d.has("rest"):
		if not d.rest is Dictionary or not d.rest or d.rest.size()>actors.size():return false
		for who in d.rest:
			var pair=d.rest[who]
			var index=actors.find(who)
			if index<0 or d.turns[index]!=IDLE or not pair is Array or pair.size()!=2 or not pair[0] in actions or not Sheets.number(pair[1],0,int(data.tick)):return false
			if index:
				if roles[who][7]!=pair[0] or not roles[who][3]:return false
			elif not ((policy and policy[3]==pair[0]) or roles.values().any(func(row):return row[3] and row[6]==pair[0])):return false
			if not resting(pair,int(data.tick)):return false
	if extended:
		if not d.get("pending") is Dictionary or d.pending.size()>actors.size():return false
		for uid in d.pending:
			if not uid in actors:return false
		if d.get("ids")!=actors or not d.get("focus") in roles or not Sheets.number(d.get("slot"),0,1) or (d.slot and (not policy or not policy[3])):return false
		if not d.get("last") is Dictionary or d.last.size()!=roles.size():return false
		for id in roles:
			if not valid_memory(d.last.get(id)) or (not roles[id][3] and d.last[id]):return false
	elif not valid_memory(d.get("last")):return false
	if contacts:
		for t in d.turns:
			if not t is Array or t.size()!=4 or not t.all(func(v):return v is int):return false
		if not contacts.valid(d,int(data.tick)):return false
	var target=d.focus if extended else actors[1]
	for i in actors.size():
		var id=actors[i]
		var t=d.turns[i]
		if not t is Array or t.size()!=4 or t.any(func(v):return not Sheets.number(v,-1,9007199254740000)):return false
		var r=roles[id if i else target]
		var a=actions[r[7] if i else (policy[3] if extended and d.slot else r[6])]
		if extended:
			if t[0]<0:
				if id in d.pending:return false
			else:
				var victim=d.tracking.get(id,"") if contacts and i else ("player" if i else target)
				if d.pending.get(id)!=[victim,a[1]]:return false
				if contacts and (not contacts.active(victim) or d.turns[actors.find(victim)][3]):return false
		if not core.fight(a.slice(5,8)+[r[5]],t,int(data.tick),[3,int(i>0),0,0,0,0]):return false
		if not r[3] and (i or not contacts) and t!=IDLE:return false
		if bool(t[3])!=(data.rpg.actors[id].current[health]==0):return false
		if i and t[3] and (id in data.steps or data.people[id].task):return false
		if i and (t[3] or (not contacts and d.turns[0][3])) and ((d.last[id] if extended else d.last) or t[0]>=0 or t[1]):return false
		if i and t[3] and id==target and d.turns[0][0]>=0:return false
	return true

# Validate the original paid interval with native timing, independent of current focus.
func resting(pair,now):
	return now-pair[1]>=actions[pair[0]][5] and not core.fight(actions[pair[0]].slice(5,8)+[1],[pair[1],0,0,0],now,[3,0,0,0,0,0]).is_empty()

func release(d,id):
	if d.has("rest"):
		d.rest.erase(id)
		if not d.rest:d.erase("rest")

func detach(sim,id):
	var d=sim.state.duel
	var i=actors.find(id)
	var start=d.turns[i][0]
	if sim.state.rpg.actors[id].current[health]==0:
		release(d,id)
	# Losing a target during wind-up interrupts the strike. Impact and later
	# phases keep the entire paid interval, even during lethal reconciliation.
	elif start>=0 and sim.state.tick-start>=rule(i)[5]:
		var pair=[rule(i)[1],start]
		if resting(pair,sim.state.tick):
			if not d.has("rest"):d.rest={}
			d.rest[id]=pair

func reconcile(sim,fell=[]):
	var s=sim.state
	var d=s.duel
	for i in actors.size():
		var id=actors[i]
		var down=int(s.rpg.actors[id].current[health]==0)
		if down==d.turns[i][3] and not (fell and fell[sim.inventory.effects.people.find(id)]):continue
		if contacts:
			contacts.reconcile(sim,self,id)
			continue
		if not i or id==foe:
			detach(sim,"player")
			d.turns[0]=[-1,0,0,int(s.rpg.actors.player.current[health]==0)]
			if extended:d.pending.erase("player")
		for j in range(1,actors.size()):
			var resident=actors[j]
			if (i and i!=j) or not roles[resident][3]:continue
			detach(sim,resident)
			d.turns[j]=[-1,0,0,int(s.rpg.actors[resident].current[health]==0)]
			if extended:
				d.last[resident]=[]
				d.pending.erase(resident)
			else:d.last=[]
			sim.interrupt(resident,"defeat transition")
			s.steps.erase(resident)
			if down(sim,resident):
				for other in sim.ids:
					if s.people[other].task.get("target")==resident:sim.interrupt(other,"resident down")

func down(sim,id):
	return id in actors and bool(sim.state.duel.turns[actors.find(id)][3])

func ended(sim):
	return down(sim,"player") or not roles.keys().any(func(id):return roles[id][3] and not down(sim,id))

func holds(sim,id):
	if not id in roles or not roles[id][3]:return false
	var t=sim.state.duel.turns[actors.find(id)]
	return id in sim.state.duel.get("rest",{}) or t[3] or ((contacts!=null or not down(sim,"player")) and (t[1]>sim.state.tick or t[0]>=0))

func reject(reason):
	feedback=reason
	return false

func select(sim,slot=false):
	var d=sim.state.duel
	if not extended or down(sim,"player"):return reject("Selection unavailable")
	if d.turns[0][0]>=0:return reject("Finish or interrupt the current strike")
	if slot:
		if not policy or not policy[3]:return reject("No alternate strike")
		d.slot=1-d.slot
	else:d.focus=actors[1+actors.find(foe)%(actors.size()-1)]
	bind(d)
	return true

func action(sim,i,command=0):
	if not i is int or i<0 or i>=actors.size() or not command is int or command not in [0,1,2] or (i and command):return reject("Invalid actor or command")
	var target=actors[i] if i else foe
	var link=roles[target]
	if not link[3] or down(sim,target) or ((not contacts or not i) and down(sim,"player")):
		if command:return reject("Neutral or incapacitated target")
		return false
	var s=sim.state
	var inv=sim.inventory
	var fx=inv.effects
	var d=s.duel
	var me=actors[i]
	if me in d.get("rest",{}):return reject("Wait for recovery") if command else false
	if contacts and not i and not command and d.turns[0][0]<0:return false
	var other=contacts.choose(sim,self,i) if contacts else ("player" if i else target)
	if not other:return false
	var a=rule(i)
	var pos=sim.position(target)
	var origin=contacts.point(sim,self,other) if contacts and i else player_at
	var t=d.turns[i]
	var visible=false
	var reach=false
	if origin is Vector3 and sim.placement.supported(origin,s.gates) and (sim.placement.sees(pos,origin,s.gates) if contacts and i else sim.placement.sees(origin,pos,s.gates)):
		var delta=pos-origin
		visible=delta.length_squared()<=pow(link[4]*.01,2)
		delta.y=0
		reach=pos.distance_squared_to(origin)<=pow(a[4]*.01,2) and (i>0 or delta.length()<.2 or Vector3.FORWARD.rotated(Vector3.UP,deg_to_rad(d.aim*.01)).dot(delta.normalized())>=.35)
	var bag=s.rpg.stacks.get(a[10],{})
	var ready=a[10]=="" or (bag.get("bag")==me and bag.get("worn")==1)
	var pool=fx.pools[fx.pool_names.find(a[8])]
	var current=s.rpg.actors[me].current
	if command==1:
		feedback=""
		if t[0]>=0:return reject("Wait for recovery")
		if not ready:return reject("Equip "+inv.display(a[10]))
		if current[pool]<a[9]:return reject("Insufficient "+inv.display(pool))
		if extended and player_at is Vector3:
			if pos.distance_squared_to(player_at)>pow(a[4]*.01,2):return reject("Out of reach")
			if not sim.placement.sees(player_at,pos,s.gates):return reject("Obstructed")
			var direction=pos-player_at
			direction.y=0
			if direction.length()>=.2 and facing.dot(direction.normalized())<.35:return reject("Face the selected target")
	if command==1 and (not facing.is_finite() or not player_at is Vector3 or not sim.placement.supported(player_at,s.gates)):return false
	if t[2] or (t[0]>=0 and s.tick-t[0]>=a[5]+a[6]):ready=true
	if command==2 and (t[0]<0 or s.tick-t[0]>=a[5]+a[6] or t[2]):return reject("Too late or no active strike")
	if (t[0]<0 or s.tick-t[0]>=a[5]+a[6]+a[7]) and current[pool]<a[9]: ready=false
	var result=core.fight(timing(i),t,s.tick,[command,int(i>0),int(visible),int(reach),int(ready),int(current[health]==0)])
	if not result:return false
	var event=result[4]
	if command==1 and event!=1:return false
	if event==1 and a[9] and not inv.change(me,pool,-a[9]):return false
	if contacts and event==1:contacts.notice(sim,self,me,other)
	if not i and event==1:d.aim=roundi(rad_to_deg(atan2(-facing.x,-facing.z))*100)
	if not i and t[0]>=0 and not t[2] and event!=2 and s.tick-t[0]==a[5]+a[6]-1:
		last_event="Miss / "+("out of reach" if pos.distance_to(player_at)>a[4]*.01 else ("obstructed" if not sim.placement.sees(player_at,pos,s.gates) else "facing")) if player_at is Vector3 else "Lost contact"
		event_tick=s.tick
	if event==2:
		var ok=fx.transact(inv,s.tick,[1,fx.ids.find(a[3]),fx.people.find(me),fx.people.find(other),s.rpg.fx.sequence+1])
		last_event=a[2]+(" hit" if ok else " resisted")
		event_tick=s.tick
		if down(sim,other):return true
	if i:
		chase=event==3
		if visible:
			var tile=Vector2i(roundi(origin.x),roundi(origin.z))
			if sim.nav.layers:
				var closest=INF
				for level in sim.nav.layers.LIMIT:
					var cell=Vector2i(roundi(origin.x),roundi(origin.z))+sim.nav.layers.offset(level)
					if cell in sim.nav.layers.points:
						var dist=sim.nav.layers.physical(cell).distance_squared_to(origin)
						if dist<closest:
							closest=dist
							tile=cell
			if extended:d.last[target]=sim.nav.cm(tile)
			else:d.last=sim.nav.cm(tile)
	d.turns[i]=result.slice(0,4)
	if extended:
		if result[0]<0:d.pending.erase(me)
		elif event==1:d.pending[me]=[other,a[1]]
	if contacts and i and result[0]<0 and (result[1]<=s.tick or not ready):
		contacts.forget(sim,me)
		chase=false
	return event==1 or command==2

func tick(sim,boundary):
	var d=sim.state.duel
	if d.has("rest"):
		for id in d.rest.keys():
			if not resting(d.rest[id],sim.state.tick):release(d,id)
	if contacts:contacts.expire(sim.state)
	elif ended(sim):return
	action(sim,0)
	for i in range(1,actors.size()):
		var id=actors[i]
		if not roles[id][3] or down(sim,id) or (not contacts and down(sim,"player")):continue
		chase=false
		action(sim,i)
		if holds(sim,id):
			sim.interrupt(id,"engaged")
			if boundary and chase:pursue(sim,id)

func pursue(sim,resident):
	var s=sim.state
	var destination=s.duel.last[resident] if extended else s.duel.last
	if not destination:return
	var occupied={}
	for id in sim.ids:
		if id!=resident:occupied[sim.nav.tile(s.people[id].pos)]=id
	for step in s.steps.values():occupied[sim.nav.tile(step)]=true
	var path=sim.nav.route(s.people[resident].pos,destination,occupied)
	if path.size()>1 and not path[1] in occupied:s.steps[resident]=sim.nav.cm(path[1])

func phase(sim,i):
	var t=sim.state.duel.turns[i]
	if t[3]:return "Down"
	if actors[i] in sim.state.duel.get("rest",{}):return "Recovery"
	if t[0]<0:return "Pursuing" if holds(sim,actors[i]) else "Ready"
	var age=sim.state.tick-t[0]
	var a=rule(i)
	return "Wind-up" if age<a[5] else ("Strike" if age<a[5]+a[6] else "Recovery")

func hud(sim):
	var s=sim.state
	if extended:
		var actor=names.get(foe,title)
		var status=phase(sim,actors.find(foe)) if role[3] else "Neutral"
		var objective="Incapacitated / F9 restore" if down(sim,"player") else ("Clear" if ended(sim) else "Subdue hostiles")
		if contacts and not down(sim,"player"):objective="Local encounter"
		return "%s   N Target  %s  %s   %.1f m   %s %d   You %d / %s\nF %s   B Switch action   C Interrupt   %s"%[objective,actor,status,sim.position(foe).distance_to(player_at) if player_at!=null else 0.0,health,s.rpg.actors[foe].current[health],s.rpg.actors.player.current[health],phase(sim,0),rule(0)[2],last_event if s.tick-event_tick in range(0,36) else ""]
	if not role[3]:return "Neutral / "+foe
	if ended(sim):return "Incapacitated   •   F9 restore" if s.duel.turns[0][3] else "Objective complete   •   "+title+" subdued"
	var a=rule(0)
	return "Subdue %s   %.1f m   %s %d / %s     You %d / %s    F  %s    C  interrupt"%[title,sim.position(foe).distance_to(player_at) if player_at!=null else 0.0,health,s.rpg.actors[foe].current[health],phase(sim,1),s.rpg.actors.player.current[health],phase(sim,0),a[2]]+("\n"+last_event if s.tick-event_tick in range(0,36) else "")
