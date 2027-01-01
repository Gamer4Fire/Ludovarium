extends SceneTree
const Location=preload("res://town/location.gd")
const Store=preload("res://store.gd")
var failures=0
var count=0
func check(condition,label):
	count+=1
	if not condition:
		failures+=1
		printerr("FAIL ",label)

func exercise(id,folder,read):
	var loc=Location.new()
	var doc=loc.Story.read(loc.path(id))
	var graph=loc.Story.new()
	var err=loc.compile_document(doc.design,doc.story)
	check(not err and not graph.prepare(loc.sim,doc.story),"compile "+err)
	if err:return
	var s=loc.sim
	var m=s.melee
	var inv=s.inventory
	var a=m.rule(0)
	var cost=inv.effects.pools[inv.effects.pool_names.find(a[8])]
	var bank=Store.new(folder+"/"+id,1,loc.resolved.signature)
	bank.simulation=s
	bank.story=graph
	var ledger=WorldLedger.new()
	var at=s.position(m.foe)+Vector3(0,0,1)
	m.player_at=at
	var initial=s.state.rpg.actors.player.current[cost]
	var hp=s.state.rpg.actors[m.foe].current[m.health]
	if not read:
		for edit in [[0,4,9],[0,4,501],[0,5,0],[0,5,3601],[0,6,1.5],[0,7,-1],[0,9,1000001],[0,10,"missing:item"],[2,2,"harbor:bea"],[2,3,2],[2,4,3001],[2,6,"bad:ref"]]:
			var d=doc.design.duplicate(true)
			d.melee[edit[0]][edit[1]]=edit[2]
			var issue=Location.new().compile_document(d,doc.story)
			check(not issue.is_empty(),str(edit))
			print(id," ",edit," ",issue)
		var quiet=doc.design.duplicate(true)
		quiet.melee[2][3]=0
		var passive=Location.new()
		check(not passive.compile_document(quiet,doc.story),"neutral")
		passive.sim.melee.player_at=at
		var safe=passive.sim.digest()
		check(not passive.sim.melee.action(passive.sim,0,1) and safe==passive.sim.digest(),"neutral refusal")
		passive.sim.advance(50,false)
		check(not passive.sim.state.duel.last and passive.sim.state.rpg.fx.sequence==0,"neutral contact")
		var losing=Location.new()
		var fatal=doc.design.duplicate(true)
		fatal.effects.rows[-1][4]=-1000000
		check(not losing.compile_document(fatal,doc.story),"counter")
		losing.sim.melee.player_at=at
		losing.sim.advance(90,false)
		check(losing.sim.state.duel.turns[0][3] and not losing.sim.melee.action(losing.sim,0,1) and losing.sim.restore(losing.sim.state.duplicate(true)),"incapacitated player")
		var extreme=doc.design.duplicate(true)
		var strong=Location.new()
		extreme.effects.rows[-2][4]=-1000000
		extreme.melee[0][9]=0
		extreme.melee[0][4]=500
		var why=strong.compile_document(extreme,doc.story)
		check(not why,"extreme "+why)
		if not why:
			var other=strong.sim
			other.melee.player_at=at
			check(other.melee.action(other,0,1),"free")
			other.advance(20,false)
			check(other.state.duel.turns[1][3] and other.state.rpg.actors.player.current[cost]==initial,"legitimate one strike")
			other.advance(180)
			check(other.restore(other.state.duplicate(true)) and not other.melee.action(other,0,1),"terminal checkpoint")
		# Insert an isolated solid exactly between both actors.
		var fixture=Location.new()
		check(not fixture.compile_document(doc.design,doc.story),"wall fixture")
		var wall=fixture.sim
		wall.melee.player_at=at
		var origin=wall.position(m.foe)
		wall.placement.add(origin.x,0,origin.z+.5,2,2,.1,0,"")
		check(wall.melee.action(wall,0,1),"swing")
		wall.advance(22)
		check(wall.state.rpg.actors[m.foe].current[m.health]==hp and not wall.state.duel.turns[1][1],"occluded")
		check(inv.wear("player",a[10],false),"remove")
		var before=s.digest()
		check(not m.action(s,0,1) and before==s.digest(),"missing gear")
		check(inv.wear("player",a[10],true) and inv.change("player",cost,-initial),"drain")
		before=s.digest()
		check(not m.action(s,0,1) and before==s.digest(),"insufficient")
		check(inv.change("player",cost,initial),"reset")
		before=s.digest()
		check(not m.action(s,-1,1) and not m.action(s,1,1) and not m.action(s,0,999) and before==s.digest(),"invalid role or command")
		check(m.action(s,0,1) and m.action(s,0,2),"interrupt")
		s.advance(2,false)
		check(s.state.rpg.actors[m.foe].current[m.health]==hp,"no interrupted damage")
		check(m.action(s,0,1),"start")
		s.advance(4,false)
		before=s.digest()
		check(not m.action(s,0,1) and before==s.digest(),"double charge")
		check(bank.save_state(ledger,6,at),"save "+bank.reason)
		bank.fault="partial"
		check(not bank.save_state(ledger,6,at) and s.digest()==before,"partial")
		for n in [[7,0,0,0],[2,0,1,0],[-1,0,0,1],[-1,0,0,2]]:
			var bad=s.state.duplicate(true)
			bad.duel.turns[0]=n
			check(not s.restore(bad) and before==s.digest(),"invalid turn "+str(n))
	else:check(bank.read_state(ledger),"fresh "+bank.reason)
	if read:m.facing=Vector3.BACK
	print("FINAL wind ",id," ",s.digest())
	for i in (35 if read else 1):s.advance(1 if read else 35,read)
	check(s.state.rpg.actors.player.current[cost]==initial-2*a[9],"two costs")
	check(s.state.rpg.actors[m.foe].current[m.health]==hp+inv.effects.rules[inv.effects.ids.find(a[3])][2],"single hit")
	var after=Store.new(folder+"/"+id+"hit",1,loc.resolved.signature)
	after.story=graph
	after.simulation=s
	var h=s.digest()
	if read:
		check(after.read_state(ledger) and h==s.digest(),"post hit restore")
	else:check(after.save_state(ledger,s.state.tick,at),"save hit")
	print("FINAL hit ",id," ",s.digest()," ",JSON.stringify(s.state.duel))
	m.player_at=Vector3(2,0,2)
	s.advance(120,read)
	check(not m.holds(s,m.foe),"lost contact")
	print("FINAL disengaged ",id," ",s.digest())
func _initialize():
	var args=OS.get_cmdline_user_args()
	for id in ["briar","lockdown"]:exercise(id,args[0],args[1]=="read")
	print("CASES failures=",failures," checks=",count)
	quit(int(failures!=0))
