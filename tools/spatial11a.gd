extends SceneTree
const Location=preload("res://town/location.gd")
const Store=preload("res://store.gd")
var failures=0
func check(ok,what):
	if not ok:
		printerr("FAIL ",what)
		failures+=1

func geometry():
	var loc=Location.new()
	var doc=loc.Story.read(loc.path("ashvault"))
	doc.design.volumes=[["test:slope","ashvault:entry",0,5,[2400,25,1650],[100,300,1000]],["test:strip","ashvault:drain",1,5,[2400,0,1870],[200,180,10]],["test:lower","ashvault:entry",0,5,[2400,0,700],[200,600,200]]]
	var err=loc.compile_document(doc.design,doc.story)
	check(not err,err)
	if err:return
	var s=loc.sim
	var v=s.exposure
	for p in [Vector3(24,1,15),Vector3(24,2.25,12.5)]:
		check(v.contains(s,v.zones["test:slope"],p),str(p))
	check(not v.contains(s,v.zones["test:lower"],Vector3(24,3,7)),"stacked floors")
	check(v.swept(s,v.zones["test:strip"],Vector3(24,0,18.76),Vector3(24,0,18.64)),"outside-to-outside crossing")
	print("run metres per second ",loc.resolved.config.player.run_speed)
	for who in ["player","harbor:fen"]:
		var before=s.state.rpg.actors[who].current.Vitality
		for i in 5:
			var pos=Vector3(24,0,18.95-loc.resolved.config.player.run_speed*i/60.0)
			if who=="player":v.player_at=pos
			else:
				s.state.people[who].pos=[2400,1900]
				s.state.steps[who]=[2400,1800]
			s.state.tick+=1
			v.track(s)
		print("STRIP ",who," ",before," -> ",s.state.rpg.actors[who].current.Vitality)
		check(before>s.state.rpg.actors[who].current.Vitality and s.state.contacts["test:strip"][who][0]==0,"pass through "+who)
	check(not v.swept(s,v.zones["test:strip"],Vector3(24,0,20),Vector3(24,0,18)),"teleport")

func _initialize():
	geometry()
	var args=OS.get_cmdline_user_args()
	for cut in [69,70,71,130,135,140]:
		var loc=Location.new()
		var doc=loc.Story.read(loc.path("ashvault"))
		var graph=loc.Story.new()
		check(not loc.compile_document(doc.design,doc.story) and not graph.prepare(loc.sim,doc.story),"compile")
		var s=loc.sim
		var bank=Store.new(args[0]+"/strip"+str(cut),1,loc.resolved.signature)
		bank.story=graph
		bank.simulation=s
		var ledger=WorldLedger.new()
		var read=args[1]=="read"
		if read:check(bank.read_state(ledger),"restore "+bank.reason)
		for t in range(s.state.tick+1,181):
			var inside=t>=70 and (t<=130 or t>=140)
			var at=Vector3(24,3,7) if inside else s.placement.spawn
			s.exposure.player_at=at
			s.advance(1,read)
			if t==cut and not read:check(bank.save_state(ledger,t,at),"save "+bank.reason)
			if t in [69,70,71,130,135,140]:
				var hp=s.state.rpg.actors.player.current.Vitality
				check(hp=={69:70,70:61,71:61,130:58,135:58,140:52}[t],"tick "+str(t)+" health "+str(hp))
		print("FINAL ",cut," ",s.digest())
	print("SPATIAL failures=",failures)
	quit(int(failures>0))
