extends RefCounted
var host
var errors=[]
var frames=0
var seams=0
var missing=0
var stalled=0
var no_ground=0
var max_stream=0
var max_gap=0

func expect(ok,reason):
	if not ok and not errors.has(reason):
		errors.append(reason)
		printerr("FAIL ",reason)

func validate_graph():
	var packs=host.world.packs.duplicate(true)
	var db=WorldIndex.new()
	packs.reverse()
	expect(db.load_packs(packs,24,host.world.size)=="","reverse order")
	expect(db.pack_order()==host.db.pack_order(),"canonical order")
	var base=host.world.find_pack("core").duplicate(true)
	var child=host.world.find_pack(host.world_id).duplicate(true)
	var plain=[base,child]
	var original=db.catalog()
	for fault in ["cycle","schema","missing","reference","duplicate","override","placement","kind","schedule","namespace"]:
		var bad=plain.duplicate(true)
		match fault:
			"cycle": bad[0].requires=[child.id]
			"schema": bad[0].schema=9
			"missing": bad[1].requires=["absent"]
			"reference": bad[1].instances[0].definition="core:unknown"
			"duplicate": bad[1].instances.append(bad[1].instances[0])
			"override": bad[1].definitions.append(bad[0].definitions[0])
			"placement": bad[1].instances[0].x=-1
			"kind": bad[0].definitions[0].kind="unknown"
			"schedule": bad[0].definitions[2].schedule[0].ticks=0
			"namespace": bad[1].instances[0].id="broken"
		expect(db.load_packs(bad,24,host.world.size)!="",fault)
		expect(db.catalog()==original,"rollback "+fault)
	var no_dep=plain.duplicate(true)
	no_dep[1].requires=[]
	expect(db.load_packs(no_dep,24,host.world.size)!="","undeclared dependency")
	expect(db.load_packs(plain,24,host.world.size)=="","base load")
	expect(db.catalog()["core:cache"].label=="Guild coffer","base object")
	if host.world_id=="glass":
		expect(host.db.catalog()["core:cache"].label=="Emergency power cell","override")
		var patch=host.world.find_pack("nightshift").duplicate(true)
		patch.id="zz"
		patch.definitions[0].label="Late override"
		packs.push_front(patch)
		expect(db.load_packs(packs,24,host.world.size)=="" and db.catalog()["core:cache"].label=="Late override","lexical tie break")
	print("GRAPH ",host.db.pack_order()," invalid cases=11")

func relocate(p):
	host.player.position=p
	host.player.velocity=Vector3.ZERO
	await host.settle(p)
	await host.get_tree().physics_frame
	await host.get_tree().physics_frame

func walk(origin,dir,count):
	await relocate(origin)
	var last=host.grid.center
	var previous=Time.get_ticks_usec()
	for i in count:
		await host.get_tree().physics_frame
		var now=Time.get_ticks_usec()
		max_gap=maxi(max_gap,now-previous)
		previous=now
		host.grid.pump(host.player.position)
		max_stream=maxi(max_stream,host.grid.spent_us)
		host.simulate(1.0/60)
		var before=host.player.position
		host.move_player(dir,1.0/60)
		host.follow()
		var p=host.player.position
		var current=Vector2i(floori(p.x/24),floori(p.z/24))
		if current!=last: seams+=1
		last=current
		if not host.grid.live.has(current): missing+=1
		if (p-before).dot(dir)<.03: stalled+=1
		if p.y<-.02 or not host.player.test_move(host.player.global_transform,Vector3.DOWN*.4):
			if no_ground<6: print("floor probe ",p," velocity ",host.player.velocity)
			no_ground+=1
		frames+=1
	print("leg ",dir," to ",host.player.position," stalled=",stalled," ready=",host.grid.live.keys())

func run(node):
	host=node
	if "foundation" in host.args:
		await preload("res://town/foundation_test.gd").new().run(self)
		return
	validate_graph()
	var glass=host.world_id=="glass"
	var coffer="glass:relay" if glass else "alder:goods.guild"
	var npc="glass:tech" if glass else "alder:folk.guild"
	var door="glass:airlock" if glass else "alder:guild.entry"
	var start=host.player.position
	await relocate(start)
	var initial=host.objects[coffer]
	host.toggle(coffer)
	expect(host.relics[coffer].visible and host.objects[coffer]==initial,"targeted reveal")
	host.db.set_ticks(0)
	var line=host.db.activity(npc).line
	host.toggle(npc)
	expect(host.notice.contains(line),"npc dialogue")
	var at_gate=host.db.position_at(door)+Vector3(0,.05,-1)
	await relocate(at_gate)
	expect(host.player.test_move(host.player.global_transform,Vector3.BACK*2),"closed collision")
	host.toggle(door)
	await host.get_tree().physics_frame
	expect(not host.player.test_move(host.player.global_transform,Vector3.BACK*2),"open clearance")
	var save_dir="user://" if not OS.has_feature("editor") else "res://../results/m03/"
	var path=ProjectSettings.globalize_path(save_dir+"probe-"+host.world_id+".save")
	var file=host.Store.new(path)
	expect(file.save_state(host.ledger,host.db.clock_ticks(),host.player.position),"commit")
	host.toggle(door)
	host.toggle(coffer)
	var far=Vector3(12,0,12) if not glass else Vector3(84,0,36)
	await relocate(far)
	expect(not host.actors.has(npc) and not host.relics.has(coffer),"real eviction")
	var p0=host.db.position_at(npc)
	host.db.advance(300)
	expect(host.db.activity(npc).line!=line and host.db.position_at(npc).distance_to(p0)>.1,"offscreen schedule")
	await relocate(start)
	expect(host.actors[npc].global_position.distance_to(host.db.position_at(npc))<.01,"actor recreated")
	expect(host.restore(file),"restore")
	await host.get_tree().physics_frame
	expect(host.db.clock_ticks()==0 and host.player.position.distance_to(at_gate)<.2,"position and clock")
	expect(host.relics[coffer].visible and host.objects[door].collision_layer==0,"restored world state")
	await relocate(far)
	await relocate(start)
	expect(host.relics[coffer].visible and host.objects[door].collision_layer==0,"reloaded flags")
	if not glass:
		var old=WorldLedger.new()
		old.toggle("goods.guild")
		expect(file.save_state(old) and host.restore(file) and host.ledger.opened(coffer),"legacy ID")
	if "seams" in host.args:
		# The same movement controller as keyboard play. One physics step per 1/60 s.
		for dir in [Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD,Vector3.BACK]:
			var origin=Vector3(36,.05,33.5 if dir.x!=0 else 36.0)-dir*18
			await walk(origin,dir,982)
		expect(seams==8 and missing==0 and no_ground==0 and stalled==0,"continuous walking")
		print("WALK frames=",frames," seams=",seams," missing=",missing," stalled=",stalled," no_ground=",no_ground," max_stream_us=",max_stream," max_physics_gap_us=",max_gap)
	expect(host.grid.errors==0 and host.grid.peak<=9,"stream bounds")
	expect(host.failures==0,"stream settle")
	print("M03 ",host.world_id," failures=",errors.size()," attached=",host.grid.inserted," evicted=",host.grid.evicted)
	host.get_tree().quit(errors.size()+host.failures)
