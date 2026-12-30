extends RefCounted
var host
var mode=""
var rows=[]
var last=0

func key(code,on=true):
	var e=InputEventKey.new()
	e.physical_keycode=code
	e.keycode=code
	e.pressed=on
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func look(x,y):
	var e=InputEventMouseMotion.new()
	e.relative=Vector2(x,y)
	e.screen_relative=e.relative
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func sample():
	var now=Time.get_ticks_usec()
	if mode!="" and last:
		rows.append([mode,now-last,host.grid.spent_us,host.player.position.x,host.player.position.z,Engine.get_physics_frames(),host.animation.current_animation])
	last=now

func step(n):
	for i in n: await host.get_tree().physics_frame

func reset(pos):
	host.player.position=pos
	host.player.velocity=Vector3.ZERO
	await step(45)
	host.check(host.grid.settled(),"settled")

func run(node):
	host=node
	var tree=host.get_tree()
	while host.loading: await tree.process_frame
	tree.process_frame.connect(sample)
	await step(15)
	key(KEY_ESCAPE)
	key(KEY_ESCAPE,false)
	host.check(not host.controls.active,"release")
	var click=InputEventMouseButton.new()
	click.button_index=MOUSE_BUTTON_LEFT
	click.pressed=true
	Input.parse_input_event(click)
	Input.flush_buffered_events()
	host.check(host.controls.active,"recapture")
	var c=host.controls
	look(PI/2/c.sensitivity,-.2/c.sensitivity)
	host.check(abs(c.yaw+PI/2)<.001 and abs(c.pitch+.21)<.001,"mouse")
	for leg in 4:
		var running=leg%2==1
		await reset(Vector3(18,.04,33.5))
		var crossings=0
		var missing=0
		var stalls=0
		var floor_errors=0
		var prev=host.player.position
		key(KEY_SHIFT,running)
		key(KEY_W)
		mode=("first-" if c.first else "third-")+("run" if running else "walk")
		for i in 1200:
			await tree.physics_frame
			var pos=host.player.position
			var cell=Vector2i(floori(pos.x/24),floori(pos.z/24))
			if cell.x!=floori(prev.x/24): crossings+=1
			if not host.grid.live.has(cell): missing+=1
			if pos.x-prev.x<.025 and i>0: stalls+=1
			if not host.player.test_move(host.player.global_transform,Vector3.DOWN*.2): floor_errors+=1
			prev=pos
			if pos.x>=54: break
		print("INPUT ",mode," seams=",crossings," missing=",missing," stalls=",stalls," floor=",floor_errors," pos=",prev," clip=",host.animation.current_animation)
		host.check(host.animation.current_animation==("Run" if running else "Walk"),"clip")
		host.check(crossings==2 and missing+stalls+floor_errors==0 and prev.x>=54 and abs(prev.z-33.5)<.05,"movement")
		mode=""
		key(KEY_W,false)
		key(KEY_SHIFT,false)
		if running:
			key(KEY_V)
			key(KEY_V,false)
			await step(6)
			host.check(c.first==(leg==1) and (leg==3 or not host.avatar.visible),"view")
	look(-PI/2/c.sensitivity,.21/c.sensitivity)
	await reset(Vector3(60,.05,65.4))
	host.check(c.reach<1.6,"wall sweep")
	key(KEY_S)
	await step(45)
	host.check(host.player.position.z<67,"closed door")
	key(KEY_S,false)
	key(KEY_E)
	key(KEY_E,false)
	await step(3)
	host.check(host.ledger.opened("alder:guild.entry"),"interaction")
	key(KEY_S)
	var clips=0
	for i in 90:
		await tree.physics_frame
		var start=host.player.position+Vector3.UP*1.34
		var ray=PhysicsRayQueryParameters3D.create(start,host.camera.position,1,[host.player.get_rid()])
		if host.get_world_3d().direct_space_state.intersect_ray(ray): clips+=1
	key(KEY_S,false)
	host.check(host.player.position.z>68 and clips==0,"doorway")
	var far=host.player.position
	key(KEY_V)
	key(KEY_V,false)
	key(KEY_W)
	await step(97)
	key(KEY_W,false)
	host.check(host.player.position.z<66.6 and host.camera.position.distance_to(host.player.position+Vector3.UP*host.hero.height*.91)<.12 and not host.avatar.visible,"first person return")
	key(KEY_E)
	key(KEY_E,false)
	await step(3)
	host.check(not host.ledger.opened("alder:guild.entry"),"close on return")
	key(KEY_S)
	await step(26)
	key(KEY_S,false)
	host.check(host.camera.position.z<66.7,"first person behind wall")
	print("CAMERA entrance=",far," return=",host.camera.position," obstructions=",clips," failures=",host.failures)
	var file=FileAccess.open(("res://../results/m04/" if OS.has_feature("editor") else host.folder)+"input.csv",FileAccess.WRITE)
	file.store_line("mode,frame_us,stream_us,x,z,physics_frame,animation")
	for row in rows: file.store_csv_line(PackedStringArray(row))
	file.close()
	tree.quit(host.failures)

func settlement(node):
	host=node
	var tree=host.get_tree()
	while host.loading: await tree.process_frame
	var sim=host.living.sim
	var bakery="vale:bakery"
	await reset(Vector3(19,.05,8.55))
	host.check(host.nearest()==bakery,"shop target")
	key(KEY_G)
	key(KEY_G,false)
	key(KEY_E)
	key(KEY_E,false)
	await step(8)
	host.check(not sim.state.sites[bakery].open and sim.state.player_food==1,"close and collect")
	host.check(sim.state.people["vale:iris"].task.get("op")=="retrieve" and sim.state.people["vale:otto"].task.get("op")=="request","replan after closure")
	print("INTERVENTION ",sim.state.people["vale:iris"].task," / ",sim.state.people["vale:otto"].task)
	key(KEY_F5)
	key(KEY_F5,false)
	await step(5)
	var file=host.save_slot()
	host.check(file.latest()!=null,"isolated slot")
	await reset(Vector3(84,.05,12))
	host.check(not host.actors.has("vale:iris"),"evict resident")
	await step(600)
	host.check(sim.state.eaten>=2,"offscreen meals")
	var serial=sim.state.serial
	await reset(Vector3(19,.05,12))
	host.check(host.actors.has("vale:iris") and host.actors["vale:iris"].global_position.distance_to(sim.position("vale:iris"))<.1,"resident returns")
	key(KEY_F9)
	key(KEY_F9,false)
	await step(6)
	host.check(sim.state.serial<serial and sim.state.player_food==1 and not sim.state.sites[bakery].open,"restore resident")
	for suffix in [".a",".b"]:
		if FileAccess.file_exists(file.path+suffix): DirAccess.remove_absolute(file.path+suffix)
	print("SETTLEMENT offscreen_commits=",serial," restored=",sim.state.serial," failures=",host.failures)
	tree.quit(host.failures)

func navigation(node):
	host=node
	var tree=host.get_tree()
	while host.loading: await tree.process_frame
	var s=host.living.sim
	var gate="harbor:door31"
	await reset(Vector3(31,.04,14))
	host.check(host.nearest()==gate,"door target")
	key(KEY_E)
	key(KEY_E,false)
	await step(3)
	host.check(not s.state.gates[gate] and host.objects[gate].collision_layer==1,"bar door")
	key(KEY_W)
	await step(50)
	key(KEY_W,false)
	host.check(host.player.position.z>12,"closed collision")
	key(KEY_F5)
	key(KEY_F5,false)
	await step(3)
	key(KEY_E)
	key(KEY_E,false)
	key(KEY_W)
	await step(100)
	key(KEY_W,false)
	host.check(host.player.position.z<10,"room entry")
	print("DOOR inside=",host.player.position," open=",s.state.gates[gate])
	key(KEY_F9)
	key(KEY_F9,false)
	await step(4)
	host.check(not s.state.gates[gate] and host.objects[gate].collision_layer==1 and host.player.position.z>12,"restored collision")
	var path=host.save_slot().path
	for bank in [".a",".b"]:
		if FileAccess.file_exists(path+bank): DirAccess.remove_absolute(path+bank)
	var shape=PhysicsShapeQueryParameters3D.new()
	shape.shape=CapsuleShape3D.new()
	shape.shape.radius=.32
	shape.shape.height=1.78
	shape.exclude=[host.player.get_rid()]
	var hits=0
	var tests=0
	var crossings=0
	var last={}
	var seen=[]
	for frame in 3100:
		await tree.physics_frame
		for id in host.actors:
			var pos=host.actors[id].global_position
			var cell=floori(pos.x/24)
			if last.has(id) and cell!=last[id]: crossings+=1
			last[id]=cell
			shape.transform=Transform3D(Basis(),pos+Vector3.UP*.96)
			var space=host.get_world_3d().direct_space_state
			var collision=space.intersect_shape(shape,1)
			if collision:
				if hits<3: print("CONTACT ",id," ",pos," ",collision[0].collider)
				hits+=1
			tests+=1
		for entry in s.commits:
			if entry.action not in seen: seen.append(entry.action)
	host.check(hits==0 and tests>15000 and crossings>=2,"physical clearance")
	print("COMMITTED ",s.state.serial)
	host.check("work" in seen and "buy" in seen and "sleep" in seen,"physical activity")
	print("PHYSICS sampled=",tests," hits=",hits," crossings=",crossings," actions=",seen)
	await reset(Vector3(4,.05,16))
	host.check(not host.grid.live.has(Vector2i(2,0)),"far cell evicted")
	await step(120)
	await reset(Vector3(34,.05,17))
	for id in s.ids:
		host.check(host.actors.has(id) and host.actors[id].global_position.distance_to(s.position(id))<.09,"actor reattached")
	print("NAV RELEASE failures=",host.failures," loaded=",host.grid.inserted," evicted=",host.grid.evicted)
	tree.quit(host.failures)

func sheets(h):
	host=h
	await step(90)
	var ui=h.living
	var errors=0
	key(KEY_I)
	key(KEY_I,false)
	await step(12)
	if not ui.sheet or not ui.panel.visible or not ui.panel.text.contains(ui.sim.inventory.schema.title): errors+=1
	print(ui.panel.text)
	var start=ui.sim.state.rpg.duplicate(true)
	for code in [KEY_R,KEY_F5,KEY_R]:
		key(code)
		key(code,false)
		await step(4)
	if ui.sim.state.rpg!=start: errors+=1
	key(KEY_F9)
	key(KEY_F9,false)
	await step(12)
	if ui.sim.state.rpg==start or not ui.sim.inventory.valid(ui.sim.state.rpg): errors+=1
	print(ui.panel.text)
	print("SHEET ",h.world_id," failures=",errors)
	h.get_tree().quit(errors)

# Measure the actual input path between physics boundaries. No scripted
# position updates during either leg. The only initial pose is the world spawn.
func rates(h):
	host=h
	var tree=h.get_tree()
	while h.loading: await tree.physics_frame
	while h.db.clock_ticks()<60*h.world_rate: await tree.physics_frame
	var sim=h.living.sim
	h.check(sim.state.tick==60*h.world_rate,"initial tick")
	look(PI/2/h.controls.sensitivity,0)
	for running in [false,true]:
		mode="run" if running else "walk"
		key(KEY_SHIFT,running)
		key(KEY_W)
		var start=h.player.position
		var clock=h.db.clock_ticks()
		var begin=Time.get_ticks_usec()
		var first=Engine.get_frames_drawn()
		var missing=0
		for i in 180:
			await tree.physics_frame
			var cell=Vector2i(floori(h.player.position.x/24),floori(h.player.position.z/24))
			if not h.grid.live.has(cell): missing+=1
		var real=Time.get_ticks_usec()-begin
		var moved=h.player.position-start
		var expected=3*(h.controls.run_speed if running else h.controls.walk_speed)
		var ticks=h.db.clock_ticks()-clock
		var draws=Engine.get_frames_drawn()-first
		h.check(absf(moved.x-expected)<.002 and absf(moved.z)<.002 and not missing,"real displacement")
		h.check(ticks==180*h.world_rate and sim.state.tick==h.db.clock_ticks(),"fixed clock")
		print("RATE ",JSON.stringify({"cap":Engine.max_fps,"rate":h.world_rate,"mode":mode,"start_x":start.x,"end_x":h.player.position.x,"dx":moved.x,"expected":expected,"wall_us":real,"frames":draws,"missing":missing,"world_delta":ticks,"npc_tick":sim.state.tick,"npc_hash":sim.digest()}))
		key(KEY_W,false)
		key(KEY_SHIFT,false)
	mode=""
	print("RATES failures=",h.failures)
	tree.quit(h.failures)

func road(h):
	var probe=preload("res://town/road_probe.gd").new()
	await probe.run(h)

func daily_sample():
	var stamp=Time.get_ticks_usec()
	if last and mode:
		var p=host.player.position
		rows.append([mode,stamp-last,host.grid.spent_us,p.x,p.z,host.db.clock_ticks(),OS.get_static_memory_usage(),host.grid.live.size()])
	last=stamp

func daily_walk(h):
	host=h
	var tree=h.get_tree()
	while h.loading: await tree.physics_frame
	tree.process_frame.connect(daily_sample)
	await step(40)
	var origin=h.living.sim.region.positions[0]
	var direction=signi(h.living.sim.region.positions[2].y-origin.y)
	look((h.controls.yaw+PI/2)/h.controls.sensitivity,0)
	key(KEY_W)
	await step(82)
	key(KEY_W,false)
	look((h.controls.yaw-(PI if direction==1 else 0.0))/h.controls.sensitivity,0)
	await step(4)
	var missing=0
	var seams=0
	var last_cell=h.grid.center
	for running in [false,true]:
		mode="run" if running else "walk"
		var ticks=340 if running else 410
		var start=h.player.position
		key(KEY_SHIFT,running)
		key(KEY_W)
		for i in ticks:
			await tree.physics_frame
			var p=h.player.position
			var cell=Vector2i(floori(p.x/24),floori(p.z/24))
			if cell!=last_cell:
				seams+=1
				last_cell=cell
			if cell not in h.grid.live or not h.player.is_on_floor(): missing+=1
		key(KEY_W,false)
		key(KEY_SHIFT,false)
		var actual=(h.player.position.z-start.z)*direction
		var speed=h.controls.run_speed if running else h.controls.walk_speed
		h.check(absf(actual-ticks*speed/60.0)<.02,"road distance "+str(actual))
		print("LEG ",mode," metres=",actual," seams=",seams," missing=",missing)
	mode=""
	h.check(seams==2 and not missing and rows.size()>100,"continuous traversal")
	h.check(h.living.sim.state.tick==h.db.clock_ticks(),"same clock")
	print("FRAMES ",JSON.stringify(rows))
	print("TRAVEL failures=",h.failures)
	tree.quit(h.failures)
