extends SceneTree
const L=preload("res://town/location.gd")
const Store=preload("res://store.gd")
const F="harbor:fen"
const G="harbor:gia"
const S="harbor:sol"
const B="harbor:bea"
var failures=0
var checks=0
func verify(ok,label):
	checks+=1
	if not ok:
		printerr("FAIL ",label)
		failures+=1

func build(name):
	var loc=L.new()
	var doc=L.Story.read(L.path(name))
	var issue=loc.compile_document(doc.design,doc.story)
	verify(not issue,issue)
	return loc

func persistence(name,folder,reading):
	var loc=build(name)
	var sim=loc.sim
	var m=sim.melee
	var graph=L.Story.new()
	verify(not graph.prepare(sim,L.Story.read(L.path(name)).story),"graph")
	var bank=Store.new(folder+"/"+name,1,loc.resolved.signature)
	bank.simulation=sim
	bank.story=graph
	var ledger=WorldLedger.new()
	var observer=sim.placement.spawn
	if reading:
		verify(bank.read_state(ledger),"bank "+bank.reason)
		m.player_at=observer
	else:
		sim.advance(5,false)
		verify(sim.state.duel.pending.size()>=2,"no player")
		verify(bank.save_state(ledger,5,observer),"publication "+bank.reason)
	print("STATE ",name," ",sim.state.tick," ",sim.digest())
	var start=sim.digest()
	var duel=sim.state.duel
	for mode in ["self","pending","expired","orphan","foreign","fraction","malformed","huge"]:
		var bad=sim.state.duplicate(true)
		var d=bad.duel
		match mode:
			"self":d.tracking[S]=S
			"pending":d.pending[S][0]=B
			"expired":d.threats[S][d.tracking[S]]=1
			"orphan":d.tracking.erase(S)
			"foreign":d.tracking[S]="wrong:actor"
			"fraction":d.threats[S][d.tracking[S]]=4.5
			"malformed":d.turns[0]=null
			"huge":d.threats[S][d.tracking[S]]=9007199254740992
		verify(not sim.restore(bad) and sim.digest()==start,mode)
	for until in [19,25,112,300,555,800,1200]:
		if reading:
			while sim.state.tick<until:sim.advance(mini(until-sim.state.tick,11),true)
		else:sim.advance(until-sim.state.tick,false)
		verify(sim.restore(sim.state,true),"valid "+str(until))
		if name=="copse" and until==25:
			verify(duel.pending[F][0]==S and duel.pending[G][0]==F,"targets")
			verify(sim.state.rpg.actors[F].current.Life==31 and sim.state.rpg.actors[S].current.Life==34,"simultaneous")
		verify(sim.state.rpg.actors[B].current[m.health]==(40 if name=="copse" else 62),"neutral")
		print("STATE ",name," ",until," ",sim.digest()," ",duel.turns," ",sim.state.rpg.fx.sequence)
	if name=="copse":
		verify(m.down(sim,F) and not m.down(sim,G) and not m.down(sim,S),"defeat")
		verify(sim.inventory.change(F,"Life",10) and not m.down(sim,F),"heal")
		verify(not sim.inventory.change(B,"Life",-40),"protected")
		sim.advance(1,reading)
		verify(sim.restore(sim.state,true),"revived")
		print("STATE recovery ",sim.digest())

func conditions():
	var loc=build("copse")
	var sim=loc.sim
	var m=sim.melee
	sim.placement.add(16.7,0,13.5,2,2,.05,0,"")
	sim.advance(2,false)
	verify(not G in sim.state.duel.threats and not G in sim.state.duel.pending,"no unseen knowledge")
	sim.placement.solids.pop_back()
	sim.advance(1,false)
	verify(not G in sim.state.duel.threats,"no retrospective knowledge")
	print("HIDDEN ",sim.state.duel)
	sim.placement.add(17.5,0,13,.08,2,2,0,"")
	sim.placement.add(16.7,0,13.5,2,2,.05,0,"")
	sim.advance(30,false)
	verify(sim.state.rpg.fx.sequence==0,"wall during active phase")
	sim.advance(73,false)
	verify(not sim.state.duel.pending and not sim.state.duel.tracking,"lost contact")
	print("DISENGAGED ",sim.state.tick," ",sim.state.duel)
	loc=build("copse")
	sim=loc.sim
	m=sim.melee
	sim.placement.add(17.5,0,13,.08,2,3,0,"")
	sim.placement.add(16.7,0,13.5,2,2,.05,0,"")
	sim.advance(3,false)
	print("BEFORE ",sim.state.people[F].task," ",sim.state.people[G].task)
	verify(not sim.state.duel.pending and sim.state.people[F].task.size()>0,"routine")
	sim.placement.solids.pop_back()
	sim.placement.solids.pop_back()
	sim.advance(1,false)
	verify(F in sim.state.duel.pending and not sim.state.people[F].task,"interrupted")
	print("INTERRUPT ",sim.traces[F])
	verify(sim.inventory.change(F,"Life",-40) and sim.state.duel.pending.is_empty(),"cancellation")
	sim.advance(10,false)
	print("RESUME ",sim.state.people[G].task," ",sim.state.people[S].task," ",sim.traces[G])
	verify(sim.state.people[G].task.size()>0 or sim.state.people[S].task.size()>0,"resume")
	verify(sim.inventory.change(F,"Life",40),"recover")
	sim.advance(2,false)
	verify(F in sim.state.duel.pending,"reengage")
	for bystander in [G,S]:
		var pool=sim.state.rpg.actors[bystander].current.Life
		verify(sim.inventory.change(bystander,"Life",-pool),"remove active opponent")
	sim.advance(5,false)
	verify(sim.state.people[F].task.get("op")=="work","same worker resumed")
	print("BACK TO WORK ",sim.state.people[F].task)
	loc=build("copse")
	sim=loc.sim
	m=sim.melee
	sim.advance(5,false)
	verify(sim.inventory.change("player","Life",-40),"player incapacitated")
	sim.advance(20,false)
	verify(sim.state.rpg.actors[F].current.Life==31 and sim.restore(sim.state,true),"player independent")
	verify(sim.inventory.change("player","Life",20) and sim.restore(sim.state,true),"player recovery")
	loc=build("yard")
	sim=loc.sim
	m=sim.melee
	sim.advance(5,false)
	verify(sim.inventory.change("harbor:rob","Shield",-62),"interrupt target")
	sim.advance(40,false)
	verify(sim.state.rpg.fx.sequence==0 and sim.state.rpg.actors[S].current.Cells==11 and not sim.state.duel.pending,"cancel linked actions only")
	verify(sim.inventory.change("harbor:rob","Shield",62),"restore target")
	sim.advance(1,false)
	verify(sim.restore(sim.state,true),"restored target validity")
	var doc=L.Story.read(L.path("copse"))
	var defs=doc.design.melee
	for bad in [[3,"bad:ref",F,B,1],[3,"bad:self",F,F,1],[4,"bad:duplicate",F,1,1,1],[4,"bad:type",F,1.1,1,1],[3,"bad:type",F,S,0],[3,"bad:high",F,S,3]]:
		var test=doc.design.duplicate(true)
		test.melee.append(bad)
		verify(not L.new().compile_document(test,doc.story).is_empty(),str(bad))
	var bad_role=defs.filter(func(r):return r[0]==1 and r[2]==B)[0]
	bad_role[3]=2
	verify(not L.new().compile_document(doc.design,doc.story).is_empty(),"protected staff")

func _initialize():
	var args=OS.get_cmdline_user_args()
	var reading=args[0]=="read"
	for id in ["copse","yard"]:persistence(id,args[1],reading)
	if not reading:conditions()
	print("LOCAL failures=",failures," checks=",checks)
	quit(int(failures>0))
