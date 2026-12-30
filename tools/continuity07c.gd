extends SceneTree
# Operates only on Kit-authored records. No scene, clock shortcut or fixture mutation.
const Sim=preload("res://life/sim.gd")
const Records=preload("res://town/records.gd")
var failures=0
func expect(value,label):
	print("PASS " if value else "FAIL ",label)
	if not value: failures+=1

func load_sim(pack):
	var s=Sim.new()
	expect(not s.setup(pack),"load "+pack.id)
	return s

func inspect(pack):
	var s=load_sim(pack)
	var model=load_sim(pack)
	model.advance(604800)
	var receipts=[]
	for event in model.state.region.history:
		if event.event not in ["wage","sale"]: continue
		var start=event.tick-int(pack.rules.network.service)
		var seller=event.actor
		var buyer=event.target
		var probe=load_sim(pack)
		probe.advance(start)
		var a=probe.state.people[seller]
		var b=probe.state.people[buyer]
		var funds=[a.cash,b.cash]
		var valid=true
		for i in int(pack.rules.network.service):
			var queue=probe.state.region.queue
			valid=valid and queue[buyer].activity=="at market" and queue[seller].activity=="trading"
			valid=valid and absi(a.pos[0]-b.pos[0])+absi(a.pos[1]-b.pos[1])<=200 and funds==[a.cash,b.cash]
			probe.advance(1)
		valid=valid and a.cash-funds[0]==event.amount and funds[1]-b.cash==event.amount
		expect(valid,"co-located reserved service "+str(event.tick))
		receipts.append({"id":seller,"other":buyer,"tick":event.tick,"amount":event.amount,"before":funds,"after":[a.cash,b.cash],"positions":[a.pos,b.pos]})
	print("POSTINGS ",pack.id," ",JSON.stringify(receipts))
	if not s.region.cargo: return
	var carrier=s.region.cargo.keys()[0]
	var uid=s.region.cargo[carrier]
	var before=s.digest()
	expect(not s.buy_meal(carrier,Vector3(80,0,80)) and s.digest()==before,"remote purchase rejected")
	var position=s.position(carrier)
	expect(s.buy_meal(carrier,position),"buy carried food while consignment reserved")
	expect(not s.inventory.transfer(carrier,carrier,"player",uid,1),"reject transfer of committed item")
	expect(s.buy_meal(carrier,position),"buy last free meal")
	before=s.digest()
	expect(not s.buy_meal(carrier,position) and s.digest()==before,"empty inventory rejects payment")
	var copy=load_sim(pack)
	expect(copy.restore(s.state.duplicate(true)) and copy.digest()==s.digest(),"paid state restored")
	var bad=s.state.duplicate(true)
	bad.region.commands[0].x+=300
	expect(not copy.restore(bad) and copy.digest()==s.digest(),"forged range rejected")
	s.advance(30000)
	copy.advance(30000)
	expect(s.digest()==copy.digest() and s.state.region.sales==1 and s.state.rpg.stacks[uid].bag!=carrier,"single later sale despite player exchange")

func strand(pack):
	var reference=load_sim(pack)
	reference.advance(86400)
	var base=load_sim(pack)
	var worker=base.region.spec.traveler
	var payday=reference.state.region.history.filter(func(e): return e.actor==worker and e.event=="wage")[0].tick
	base.advance(payday-1)
	var edge=base.region.roads[1]
	expect(base.road_command(edge),"close home road after outbound arrival")
	base.advance(401)
	var id=base.state.region.queue[worker]
	expect(id.activity=="no route" and id.place==base.region.nodes[1],"paid worker waits at workplace")
	var copy=load_sim(pack)
	expect(copy.restore(base.state.duplicate(true)),"restore stranded worker")
	for i in 360: copy.advance(1)
	base.advance(360)
	expect(base.digest()==copy.digest(),"interruption partition invariant")
	for sim in [base,copy]:
		expect(sim.road_command(base.region.roads[0]),"open the direct route instead")
		sim.advance(604800-sim.state.tick)
	var receipts=base.state.region.history.filter(func(e): return e.actor==worker and e.event in ["shift","departure","wage","insufficient funds","home","blocked"])
	print("REROUTE ",JSON.stringify(receipts))
	expect(receipts.filter(func(e):return e.event=="home").size()==7,"all seven homecomings")
	expect(receipts.filter(func(e):return e.event=="wage").size()==6,"no repeat payment on resumption")
	expect(base.digest()==copy.digest(),"identical continuation")

func _initialize():
	for world in ["uplands","bellford"]:
		var pack=Records.read_json("res://packs/"+world+".json")
		inspect(pack)
		if world=="uplands": strand(pack)
	print("CONTINUITY failures=",failures)
	quit(failures)
