extends SceneTree
const Location=preload("res://town/location.gd")
const Story=preload("res://life/story.gd")
const Store=preload("res://store.gd")
var checks=0
var failed=0
var ledger=WorldLedger.new()
func check(ok,label):
	checks+=1
	if not ok:
		printerr("FAIL ",label)
		failed+=1

func spatial():
	var doc=Story.read(Location.path("kettle"))
	doc.design.effects={"version":1,"rows":[[2,"test:steam","Steam","sheet:Vitality",-5,180,60,1,1,"",0,"",2,"harbor:market"]]}
	var loc=Location.new()
	var issue=loc.compile_document(doc.design,doc.story)
	check(not issue,issue)
	var s=loc.sim
	var inv=s.inventory
	var npc="harbor:lin"
	for pt in [Vector3(25,3,6),Vector3(25,0,134),Vector3(24,0,6),Vector3(NAN,3,6),Vector3(-5,0,6)]:
		check(inv.effects.request(inv,"test:steam","player","player",inv.state.rpg.fx.sequence+1,false,pt)==(pt.x==25 and pt.y==3),str(pt))
	for pair in [[[2500,13400],true],[[2400,600],false],[[2500,1340000],false]]:
		s.state.people[npc].pos=pair[0]
		check(inv.effects.request(inv,"test:steam",npc,npc,inv.state.rpg.fx.sequence+1,false,Vector3(25,3,6))==pair[1],str(pair))
	var slope=Vector3(24,1.5,14)
	s.state.people[npc].pos=[2400,1400]
	print("slope ",s.position(npc)," ",s.placement.supported(slope,{}))
	for pt in [slope,s.position(npc)]:
		check(s.placement.reaches(pt,slope,{}),"slope "+str(pt))
	var gate=loc.gates.keys()[0]
	var flags={}
	flags[gate]=true
	for open in [false,true]:
		check(s.placement.sees(Vector3(24,3,10),Vector3(24,3,7),flags if open else {})==open,"occlusion "+str(open))

func exercise(id,folder,read):
	var doc=Story.read(Location.path(id))
	var loc=Location.new()
	var graph=Story.new()
	var issue=loc.compile_document(doc.design,doc.story)
	check(not issue and not graph.prepare(loc.sim,doc.story),"compile "+issue)
	if issue:return
	var sim=loc.sim
	var inv=sim.inventory
	var fx=inv.effects
	var bank=Store.new(folder+"/"+id,1,loc.resolved.signature)
	bank.story=graph
	bank.simulation=sim
	var p="player"
	var locker="harbor:locker"
	var item=id+":supply"
	var focus=id+":focus"
	var pack=id+":pack"
	var units=fx.costs[0]
	var pt=Vector3(24 if units==2 else 42,3,7)
	sim.exposure.player_at=pt
	if not read:
		# Isolate a condition-partitioned stock fixture. Neither stack alone covers the debit.
		var trial=doc.design.duplicate(true)
		var stock=trial.equipment.rows.filter(func(r):return r[1]==pack)[0]
		stock[4]=1
		trial.equipment.rows.append([5,id+":second",item,p,5,9000,0])
		trial.effects.rows[3][14]=6
		var split=Location.new()
		issue=split.compile_document(trial,doc.story)
		check(not issue,"split fixture "+issue)
		if not issue:
			var bags=split.sim.inventory
			var energy=bags.state.rpg.actors.player.current.Mana
			check(bags.change(p,"Mana",-energy),"cost setup")
			var snapshot=split.sim.digest()
			check(not bags.effects.request(bags,fx.ids[0],p,p,1) and snapshot==split.sim.digest(),"cost rollback")
			check(bags.change(p,"Mana",energy),"refill test")
			check(bags.quantity(p,item)==6 and bags.effects.request(bags,fx.ids[0],p,p,1) and bags.quantity(p,item)==0 and bags.state.rpg.used.size()==2,"multi-stack debit")
			print("Split across conditions ",bags.state.rpg.used)
		for edit in [[0,false],[1,true],[1.5,false],[-1,false],[true,false],[1000000,true],[1000001,false]]:
			var d=doc.design.duplicate(true)
			d.effects.rows[3][14]=edit[0]
			issue=Location.new().compile_document(d,doc.story)
			check(issue.is_empty()==edit[1],str(edit)+issue)
			print(id," quantity ",edit," ",issue)
		for val in [0,4,6,1000001,1.5,false]:
			var d=doc.design.duplicate(true)
			d.volumes[0][3]=val
			check(not Location.new().compile_document(d,doc.story).is_empty(),"cadence "+str(val))
		var pos=graph.point(graph.rows().filter(func(n):return n.kind==4)[0].who)
		var node=("kettle" if units==2 else "relay")+":pass"
		check(graph.attempt(node,pos)=="Ready","enough")
		check(inv.transfer(p,p,locker,pack,5) and inv.quantity(p,item)==1 and graph.attempt(node,pos)!="Ready","storage")
		var before=sim.digest()
		if units==2: check(not fx.request(inv,fx.ids[0],p,p,1) and before==sim.digest(),"quantity rollback")
		check(inv.transfer(p,locker,p,"split:1",5) and graph.attempt(node,pos)=="Ready","recover")
		check(inv.transfer(p,p,locker,focus,1) and not fx.request(inv,fx.ids[1],p,p,1),"unique missing")
		check(inv.transfer(p,locker,p,focus,1),"unique recover")
		var g=inv.equipment.GROUND
		check(inv.transfer(p,p,g,pack,2) and inv.transfer(p,p,g,pack,4) and inv.transfer(p,g,p,"split:2",6) and not pack in inv.state.rpg.stacks and graph.attempt(node,pos)=="Ready","drop recover")
		sim.advance(5,false)
		check(inv.state.rpg.actors.player.current.Vitality==(61 if units==2 else 62),"overlap")
		var seq=inv.state.rpg.fx.sequence+1
		check(fx.request(inv,fx.ids[0],p,p,seq) and inv.quantity(p,item)==6-units,"use")
		before=sim.digest()
		check(not fx.request(inv,fx.ids[0],p,p,seq) and before==sim.digest(),"duplicate")
		check(bank.save_state(ledger,5,pt),"save "+bank.reason)
		for fault in ["partial","before_publish"]:
			bank.fault=fault
			check(not bank.save_state(ledger,5,pt) and sim.digest()==before,fault)
		for key in ["contacts","used"]:
			var copy=sim.state.duplicate(true)
			if key=="contacts": copy.contacts[id+":cloud"][p]=[2,5]
			else: copy.rpg.used[item+"#10000"]+=1
			check(not sim.restore(copy) and before==sim.digest(),key)
	else:check(bank.read_state(ledger),"restore "+bank.reason)
	print("RESTORE ",id," ",sim.digest())
	var health=inv.state.rpg.actors.player.current.Vitality
	for i in (50 if read else 1):sim.advance(1 if read else 50,read)
	check(health==inv.state.rpg.actors.player.current.Vitality,"no duplicate")
	sim.exposure.player_at=sim.placement.spawn
	sim.advance(5,false)
	check(inv.state.rpg.fx.entries.any(func(e):return e[1]==4 and e[2]==fx.people.find(p)),"exit")
	sim.advance(100,false)
	for i in range(units,6,units): check(fx.request(inv,fx.ids[0],p,p,inv.state.rpg.fx.sequence+1),"deplete")
	var zero=sim.digest()
	check(inv.quantity(p,item)==0 and not fx.request(inv,fx.ids[0],p,p,inv.state.rpg.fx.sequence+1) and zero==sim.digest(),"empty")
	print("FINAL ",id," ",sim.digest()," ",inv.state.rpg.used)
	for npc in ["harbor:bea","harbor:lin"]:
		sim.state.steps.erase(npc)
		sim.state.people[npc].pos=[int(pt.x)*100,13400]
		var hp=inv.state.rpg.actors[npc].current.Vitality
		sim.state.contacts[id+":threshold"][npc]=[0,0]
		sim.exposure.sample(sim)
		check((inv.state.rpg.actors[npc].current.Vitality==hp)==(npc=="harbor:bea"),"NPC "+npc)

func _initialize():
	var a=OS.get_cmdline_user_args()
	spatial()
	for id in ["ashvault","coolant"]:exercise(id,a[0],a[1]=="read")
	print("ZONE CASES failures=",failed," checks=",checks)
	quit(int(failed!=0))
