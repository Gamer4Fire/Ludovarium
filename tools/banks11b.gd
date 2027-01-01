extends SceneTree
const Location=preload("res://town/location.gd")
const Store=preload("res://store.gd")
var failures=0
var checks=0
func check(test,label):
	checks+=1
	if not test:
		failures+=1
		printerr("FAIL ",label)

func exercise(name,folder,read):
	var loc=Location.new()
	var doc=loc.Story.read(loc.path("briar"))
	var rows=doc.design.effects.rows
	var recover=name.ends_with("recover")
	if recover:doc.design.melee[2].append(2)
	if name=="neutral":doc.design.melee[2][3]=0
	if name=="loss":rows[-1][4]=-1000000
	var field=name.begins_with("field")
	var timed=name.begins_with("pulse")
	var direct=name.begins_with("direct")
	if field or timed or direct:
		rows[-2][4]=-1000000
		rows.append([2,"test:heal","Restore","thorns:Life",5,20 if timed else 0,20 if timed else 0,0,1,"",0,"",4 if field else 0,""])
		if field:doc.design.volumes=[["test:field","test:heal",1,5,[1700,0,1300],[200,200,200]]]
	var graph=loc.Story.new()
	var err=loc.compile_document(doc.design,doc.story)
	check(not err and not graph.prepare(loc.sim,doc.story),name+" "+err)
	if err:return
	var sim=loc.sim
	var m=sim.melee
	var inv=sim.inventory
	var fx=inv.effects
	var at=sim.position(m.foe)+Vector3.BACK
	m.player_at=at
	var ledger=WorldLedger.new()
	var bank=Store.new(folder+"/"+name,1,loc.resolved.signature)
	bank.story=graph
	bank.simulation=sim
	var id=m.foe
	if not read:
		check(bank.save_state(ledger,0,at),name+" initial "+bank.reason)
		if timed:check(fx.request(inv,"test:heal","player",id,1),"start pulse")
		if name not in ["neutral","idle","loss"]:
			check(m.action(sim,0,1),"start")
		var cut={"idle":3,"neutral":2,"loss":30,"wind":5,"hit":16,"recovery":27,"victory":60}.get(name,16)
		sim.advance(cut,false)
		if name=="victory":
			check(m.action(sim,0,1),"second strike")
			sim.advance(16,false)
		var initial=sim.digest()
		for f in ["partial","before_publish"]:
			bank.fault=f
			check(not bank.save_state(ledger,sim.state.tick,at) and initial==sim.digest(),name+" interrupt")
		bank.fault=""
		check(bank.save_state(ledger,sim.state.tick,at),name+" publish "+bank.reason)
		for v in [-1.1,0.001,1.2,true,9007199254740992]:
			var bad=sim.state.duplicate(true)
			bad.duel.turns[0][0]=v
			check(not sim.restore(bad) and initial==sim.digest(),"bad integer "+str(v))
		bank.fault="partial"
		check(not bank.save_state(ledger,sim.state.tick,at),name+" damaged alternate")
	else:check(bank.read_state(ledger),name+" restore "+bank.reason)
	print("FINAL ",name," restored ",sim.state.tick," ",sim.digest())
	if direct:
		var initial=sim.digest()
		check(fx.request(inv,"test:heal","player",id,sim.state.rpg.fx.sequence+1)==recover,"direct policy")
		if not recover:check(sim.digest()==initial,"no direct charge")
	if field or direct or timed:
		sim.advance(4,read)
		check(sim.state.rpg.actors[id].current.Life==(5 if recover else 0) and m.down(sim,id)!=recover,name+" life")
		check(not sim.state.rpg.fx.entries,name+" expired")
		check(not inv.change("harbor:bea","Life",-40),"protected")
	else:
		if name=="loss":check(m.down(sim,"player"),"loss")
		if name=="victory":check(m.down(sim,id),"victory")
		sim.advance(45,read)
		if name in ["wind","hit","recovery"]:check(sim.state.rpg.actors[id].current.Life==19 and sim.state.rpg.actors.player.current.Grace==16,"exactly one cost and hit")
	print("FINAL ",name," after ",sim.state.tick," ",sim.digest())
	var post=Store.new(folder+"/"+name+"post",1,loc.resolved.signature)
	post.story=graph
	post.simulation=sim
	var before=sim.digest()
	if read:check(post.read_state(ledger) and before==sim.digest(),name+" second restore")
	else:check(post.save_state(ledger,sim.state.tick,at),name+" second publish")

func _initialize():
	var args=OS.get_cmdline_user_args()
	for name in ["neutral","idle","wind","hit","recovery","victory","loss","field","fieldrecover","direct","directrecover","pulse","pulserecover"]:exercise(name,args[0],args[1]=="read")
	print("BANKS failures=",failures," checks=",checks)
	quit(int(failures>0))
