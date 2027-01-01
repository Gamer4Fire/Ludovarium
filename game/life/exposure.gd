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
	for id in ordered:
		sorted[id]=zones[id]
		sim.state.contacts[id]={}
		for actor in people: sim.state.contacts[id][actor]=[0,0]
	zones=sorted
	return ""

func valid(data):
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
	return sim.placement.supported(p,sim.state.gates) and sim.placement.sees(p,z[3],sim.state.gates)

func sample(sim):
	var inv=sim.inventory
	var fx=inv.effects
	for id in zones:
		var z=zones[id]
		for index in people.size():
			var actor=people[index]
			var at=player_at if actor=="player" else sim.position(actor)
			if at==null: continue
			var prev=sim.state.contacts[id][actor]
			var hit=contains(sim,z,at)
			var next=fx.core.contact([z[1],z[2],sim.state.tick,prev[0],prev[1],int(hit)])
			sim.state.contacts[id][actor]=next.slice(0,2)
			if next[2]: fx.transact(inv,sim.state.tick,[1,z[0],index,index,inv.state.rpg.fx.sequence+1])
