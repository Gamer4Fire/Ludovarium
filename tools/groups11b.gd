extends SceneTree
const Location=preload("res://town/location.gd")
const Store=preload("res://store.gd")
var failed=0
var checks=0
func check(ok,n):
	checks+=1
	if not ok:
		failed+=1
		printerr("FAIL ",n)

func exercise(id,folder,read):
	var loc=Location.new()
	var doc=loc.Story.read(loc.path(id))
	var graph=loc.Story.new()
	var issue=loc.compile_document(doc.design,doc.story)
	check(not issue and not graph.prepare(loc.sim,doc.story),issue)
	if issue:return
	var sim=loc.sim
	var m=sim.melee
	var inv=sim.inventory
	var target=m.foe
	var second=m.actors[2]
	var at=sim.position(target)+Vector3.BACK
	var role=graph.rows().filter(func(n):return n.test==7)[0]
	var chat=graph.rows().filter(func(n):return n.kind==6)[0]
	var bank=Store.new(folder+"/"+id,1,loc.resolved.signature)
	bank.simulation=sim
	bank.story=graph
	var ledger=WorldLedger.new()
	m.player_at=at
	if not read:
		for edit in [[5,2,target],[5,2,"harbor:bea"],[5,8,0],[5,8,1.5],[6,2,3],[6,3,"bad:action"]]:
			var bad=doc.design.duplicate(true)
			bad.melee[edit[0]][edit[1]]=edit[2]
			if edit[1]==2 and edit[0]==5:bad.melee[5][3]=1
			check(not Location.new().compile_document(bad,doc.story).is_empty(),str(edit))
		check(graph.attempt(role.id,graph.point(role.who))!="Ready","premature quest")
		check(graph.attempt(chat.id,graph.point(chat.who))=="Ready","chat")
		var item=m.rule(0)[10]
		check(inv.wear("player",item,false),"unequip")
		check(not m.action(sim,0,1) and m.feedback.begins_with("Equip"),"gear message")
		check(inv.wear("player",item,true),"equip")
		m.player_at=sim.placement.spawn
		check(not m.action(sim,0,1) and m.feedback=="Out of reach","range")
		m.player_at=at
		sim.placement.add(at.x,0,at.z-.5,2,2,.1,0,"")
		check(not m.action(sim,0,1) and m.feedback=="Obstructed","blocked")
		sim.placement.solids.pop_back()
		check(m.select(sim,true) and m.action(sim,0,1),"secondary")
		check(m.action(sim,0,2) and not sim.state.duel.pending,"cancel")
		check(m.action(sim,0,1),"second")
		sim.advance(10,false)
		var before=sim.digest()
		check(not m.select(sim) and not m.select(sim,true) and not m.action(sim,0,1) and before==sim.digest(),"locked")
		for field in ["focus","ids","pending","slot"]:
			var bad=sim.state.duplicate(true)
			match field:
				"focus":bad.duel.focus=second
				"ids":bad.duel.ids.reverse()
				"slot":bad.duel.slot=0
				"pending":bad.duel.pending.player[0]=second
			check(not sim.restore(bad) and before==sim.digest(),field)
		check(bank.save_state(ledger,10,at),"disk "+bank.reason)
	else:check(bank.read_state(ledger),"read "+bank.reason)
	print("FINAL ",id," locked ",sim.digest())
	for j in (14 if read else 1):sim.advance(1 if read else 14,read)
	check(m.down(sim,target) and not m.down(sim,second),"specific hit")
	check(not sim.intervene("tell",target,sim.places[0]) and not inv.dispose(m.rule(0)[10],"sell",target),"inactive interactions")
	check(graph.attempt(role.id,graph.point(role.who),true)=="Ready","outcome")
	check(graph.attempt(chat.id,graph.point(chat.who))=="Ready","unrelated chat")
	check(m.select(sim) and m.foe==second,"select second")
	m.player_at=sim.position(second)+Vector3.BACK
	if id=="depot":
		var before=sim.digest()
		check(not m.action(sim,0,1) and sim.digest()==before,"neutral")
		check(not inv.change(second,m.health,-sim.state.rpg.actors[second].current[m.health]),"protected neutral")
	else:
		check(not m.action(sim,0,1),"recovery")
		sim.advance(36,false)
		m.player_at=sim.position(second)+Vector3.BACK
		check(m.action(sim,0,1),"second actor")
		sim.advance(22,false)
		check(m.down(sim,second),"down two")
		check(inv.change(second,m.health,5) and not m.down(sim,second) and m.down(sim,target),"independent revive")
	print("FINAL ",id," outcome ",sim.digest()," ",graph.done(role.id))
	var post=Store.new(folder+"/"+id+"post",1,loc.resolved.signature)
	post.story=graph
	post.simulation=sim
	var before=sim.digest()
	if read:check(post.read_state(ledger) and before==sim.digest() and graph.done(role.id),"completion")
	else:check(post.save_state(ledger,sim.state.tick,at),"post save "+post.reason)
func _initialize():
	var args=OS.get_cmdline_user_args()
	for id in ["glade","depot"]:exercise(id,args[0],args[1]=="read")
	print("GROUPS failures=",failed," checks=",checks)
	quit(int(failed>0))
