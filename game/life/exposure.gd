@tool
extends RefCounted
const Sheets=preload("res://life/sheets.gd")
const PHASES=["Enter","Stay","Exit"]
var zones={}
var people=[]
var player_at=null

func setup(sim,rows,graph):
	var fx=sim.inventory.effects
	if not fx or not rows is Array or not rows or rows.size()>32: return "Choose 1–32 volumes and define automatic effects"
	people=fx.people.duplicate()
	if people.size()*rows.size()>512: return "Exceeds 512 actor / volume pairs"
	for row in rows:
		if not row is Array or row.size()!=6 or not Sheets.key(row[0]) or row[0] in zones or row[0] in fx.names or row[0] in graph.ids or row[0] in sim.inventory.definitions or row[0] in sim.inventory.bags or not row[1] in fx.ids: return "Check volume ID or effect / "+str(row)
		var i=fx.ids.find(row[1])
		if fx.sources[i]!=4 or not Sheets.number(row[2],0,2) or not Sheets.number(row[3],5) or row[3]%5!=0: return "Choose an automatic effect and cadence in multiples of 5 ticks / "+row[0]
		for triple in row.slice(4):
			if not triple is Array or triple.size()!=3 or triple.any(func(n):return not Sheets.number(n,-1000000,1000000)): return "Expected centimetres / "+row[0]
		if row[5].any(func(n):return n<10 or n>2400): return "Volume size must be 10–2400 cm / "+row[0]
		var center=Vector3(row[4][0],row[4][1],row[4][2])*.01
		if not sim.placement.supported(center,sim.state.gates): return "Move the volume anchor onto an unobstructed surface / "+row[0]
		zones[row[0]]=[i,row[2],row[3],center,Vector3(row[5][0],row[5][1],row[5][2])*.005]
	var ordered=zones.keys()
	ordered.sort()
	var sorted={}
	sim.state.contacts={}
	sim.state.trails={}
	for actor in people: sim.state.trails[actor]=[]
	for id in ordered:
		sorted[id]=zones[id]
		sim.state.contacts[id]={}
		for actor in people: sim.state.contacts[id][actor]=[0,0]
	zones=sorted
	return ""

func valid(data):
	if data.has("trails"):
		if not data.trails is Dictionary or data.trails.size()!=people.size(): return false
		for actor in people:
			var trail=data.trails.get(actor)
			if not trail is Array or trail.size()>1+int(data.tick)%5:return false
			for pt in trail:
				if not pt is Array or pt.size()!=3 or pt.any(func(v):return not Sheets.number(v,-10000000,10000000)):return false
	var contacts=data.get("contacts")
	if not contacts is Dictionary or contacts.size()!=zones.size(): return false
	for id in zones:
		var entries=contacts.get(id)
		if not entries is Dictionary or entries.size()!=people.size(): return false
		for actor in people:
			var c=entries.get(actor)
			if not c is Array or c.size()!=2 or not Sheets.number(c[0],0,1) or not Sheets.number(c[1],0,mini(9007199254740000,int(data.tick)+zones[id][2])) or int(c[1])%5: return false
	return true

func contains(sim,z,p):
	if not p is Vector3 or not p.is_finite(): return false
	var d=(p-z[3]).abs()
	if d.x>z[4].x or p.y<z[3].y-.04 or p.y>z[3].y+2*z[4].y or d.z>z[4].z: return false
	return sim.placement.supported(p,sim.state.gates) and sim.placement.volume_clear(p,z[3],sim.state.gates)

func track(sim):
	for actor in people:
		var p=player_at if actor=="player" else sim.position(actor)
		var trail=sim.state.trails[actor]
		if not p is Vector3 or not p.is_finite() or p.abs().length()>10000:
			trail.clear()
			continue
		trail.append([roundi(p.x*1000),roundi(p.y*1000),roundi(p.z*1000)])
	if sim.state.tick%5==0: sample(sim,true)

func swept(sim,z,a,b):
	# Slab clipping. Transfers and teleports are discontinuities.
	if a.distance_squared_to(b)>.25 or a==b: return false
	var half=z[4]
	var low=z[3]-Vector3(half.x,.04,half.z)
	var high=z[3]+Vector3(half.x,2*half.y,half.z)
	var lo=0.0
	var hi=1.0
	for k in 3:
		var delta=b[k]-a[k]
		if is_zero_approx(delta):
			if a[k]<low[k] or a[k]>high[k]: return false
		else:
			var x=(low[k]-a[k])/delta
			var y=(high[k]-a[k])/delta
			lo=maxf(lo,minf(x,y))
			hi=minf(hi,maxf(x,y))
			if lo>=hi:return false
	return contains(sim,z,a.lerp(b,(lo+hi)*.5)) and sim.placement.volume_clear(a,b,sim.state.gates)

func sample(sim,tracked=false):
	var inv=sim.inventory
	var fx=inv.effects
	var events=[]
	for index in people.size():
		var actor=people[index]
		var trail=sim.state.trails[actor]
		var path=[]
		if tracked:
			for q in trail: path.append(Vector3(q[0],q[1],q[2])*.001)
			if not path:continue
			trail.assign([trail.back()])
		else:
			var at=player_at if actor=="player" else sim.position(actor)
			if at==null: continue
			path.append(at)
		for id in zones:
			var z=zones[id]
			var prev=sim.state.contacts[id][actor]
			for j in range(1 if path.size()==6 else 0,path.size()):
				var hit=contains(sim,z,path[j])
				var crossed=j>0 and not hit and not prev[0] and swept(sim,z,path[j-1],path[j])
				for present in ([1,0] if crossed else [int(hit)]):
					var next=fx.core.contact([z[1],z[2],sim.state.tick,prev[0],prev[1],present])
					prev=next.slice(0,2)
					if next[2]: events.append([j,z[1],id,index,z[0]])
			sim.state.contacts[id][actor]=prev
	events.sort()
	for e in events: fx.transact(inv,sim.state.tick,[1,e[4],e[3],e[3],inv.state.rpg.fx.sequence+1])
