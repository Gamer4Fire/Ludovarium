@tool
extends RefCounted
# Compile a road and resident assignments into bounded, axis-aligned movement
# events. Every metre is checked against the same swept grid as local NPCs.
var core=JourneyWorld.new()
var spec={}
var initial={}

func leg(event,x,z,place="",gate="",delay=0):
	var row={"event":event,"to":[x*100,z*100],"delay":delay}
	if place: row.place=place
	if gate: row.gate=gate
	return row

func configure(sim,d,rows):
	var s=sim.state
	if not d is Dictionary or d.get("schema")!=1 or not d.get("towns") is Array or d.towns.size()!=2 or not sim.nav: return "Expected two towns with a navigation grid"
	if not d.get("road") is String or not d.get("barrier") in s.gates or not d.get("traveler") in s.people or not d.get("cargo") in s.rpg.stacks: return "Missing road, gate, courier or cargo"
	if not sim.valid_int(d.get("origin"),0,1) or not sim.valid_int(d.get("start"),1,86400) or not sim.valid_int(d.get("price"),1,100) or not sim.valid_int(d.get("service"),1,3600): return "Check origin, departure, price and service time"
	var cargo=s.rpg.stacks[d.cargo]
	if cargo.bag!=d.traveler or sim.inventory.definitions[cargo.item].limit!=1: return "Assign a unique cargo to the traveler"
	var plans={}
	var gates={}
	for row in rows:
		if row.id in s.gates: gates[row.id]=[int(row.x)*100,int(row.z)*100]
	if gates.size()!=3: return "Expected two entrances and a road barrier"
	for t in d.towns:
		if not t is Dictionary or not t.get("id") is String or not sim.valid_int(t.get("x"),4,660) or not t.get("gate") in gates or not t.get("resident") in s.people or not sim.valid_int(t.get("shift"),1,86400): return "Invalid town, resident, gate or shift"
		if t.resident in plans or t.resident==d.traveler: return "Each post requires a different resident"
		if s.people[t.resident].pos!=[t.x*100,1600]: return "Resident must start at home"
		plans[t.resident]={"home":t.id,"legs":[leg("shift",t.x,16,"","",t.shift),leg("working",t.x,13)]}
	if plans.size()+1!=s.people.size(): return "Unassigned residents"
	var a=d.towns[d.origin]
	var b=d.towns[1-d.origin]
	var sign_x=signi(b.x-a.x)
	var first=gates[a.gate][0]/100
	var last=gates[b.gate][0]/100
	var mid=gates[d.barrier][0]/100
	var start=s.people[d.traveler].pos
	if a.id==b.id or a.id==d.road or b.id==d.road or start!=[a.x*100,1200] or (first-a.x)*sign_x<3 or (mid-first)*sign_x<4 or (last-mid)*sign_x<4 or (b.x-last)*sign_x<3: return "Place distinct gates between the two plazas in travel order"
	for p in gates.values():
		if p[1]!=1200: return "Place gate on the road"
	var eta=d.start+absi(last-a.x)*25
	if b.shift+75>=eta or not s.people[d.traveler].trust.has(b.resident): return "Assign a known buyer on duty before arrival"
	var legs=[leg("start",a.x,12,"","",d.start),
		leg("approach",first-sign_x,12),leg("departure",first,12,d.road,a.gate),
		leg("checkpoint",mid-sign_x,12),leg("pass",mid,12,"",d.barrier),
		leg("approach",last-sign_x,12),leg("arrival",last,12,b.id,b.gate),
		leg("market",b.x,12),leg("sale",b.x,12,"","",d.service),
		leg("leave_market",b.x+2*sign_x,12),leg("resting",b.x+2*sign_x,9)]
	plans[d.traveler]={"home":a.id,"legs":legs}
	for id in plans:
		var from=s.people[id].pos
		for step in plans[id].legs:
			var path=sim.nav.route(from,step.to)
			if path.size()!=1+(absi(from[0]-step.to[0])+absi(from[1]-step.to[1]))/100: return "Obstructed path for "+id+" at "+step.event
			from=step.to
	spec={"plans":plans,"eta":eta,"gates":gates,"buyer":b.resident,"traveler":d.traveler,"road":d.road,"cargo":d.cargo,"price":d.price}
	sim.inventory.regional=true
	for id in s.people.keys()+s.sites.keys(): sim.inventory.managed_slots[id]=true
	sim.inventory.reserved[d.cargo]=true
	initial=s.duplicate(true)
	core.initialize(s,spec)
	return ""

func valid(data):
	if not data is Dictionary or not data.get("region") is Dictionary or not data.region.get("commands") is Array or data.region.commands.size()>512: return false
	if not preload("res://life/sheets.gd").number(data.get("tick"),0,9007199254740000): return false
	var copy=initial.duplicate(true)
	var verifier=JourneyWorld.new()
	verifier.initialize(copy,spec)
	for event in data.region.commands:
		if not event is Dictionary or not event.get("key") is String or not preload("res://life/sheets.gd").number(event.get("tick"),copy.tick,data.tick): return false
		verifier.advance(copy,event.tick)
		if not verifier.command(copy,event.key): return false
	verifier.advance(copy,data.tick)
	for k in ["region","people","sites","gates","revision","steps","leases","alarm","player_food","serial","eaten","produced"]:
		if copy[k]!=data.get(k): return false
	# The player's locker and stats are separate free actions. Scheduled
	# balances, cargo and NPC ownership must still agree with the journal.
	if not data.get("rpg") is Dictionary or not data.rpg.get("stacks") is Dictionary: return false
	if data.rpg.stacks.get(spec.cargo)!=copy.rpg.stacks[spec.cargo]: return false
	for uid in data.rpg.stacks:
		var row=data.rpg.stacks[uid]
		if not row is Dictionary: return false
		if row.get("bag") in copy.people and copy.rpg.stacks.get(uid)!=row: return false
	return data.rpg.get("wallet")==copy.rpg.wallet
