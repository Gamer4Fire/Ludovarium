extends "res://town/location_probe.gd"
var sim
var samples=[]
var points=[]

func record(tag):
	var inv=sim.inventory
	var r=sim.state.rpg
	samples.append([tag,sim.state.tick,r.actors.player.current.duplicate(),inv.quantity("player",inv.effects.origins[0]),r.used.duplicate(),sim.state.contacts.duplicate(true),r.fx.duplicate(true),sim.digest()])

func run(host):
	h=host
	h.set_physics_process(false)
	var tree=h.get_tree()
	while h.loading: await tree.process_frame
	var draft=h.preview!=null
	var folder=OS.get_environment("LUDO_RECEIPTS")
	var id=h.scenario
	var hz=60
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("hz="): hz=int(arg.substr(3))
	Engine.max_fps=hz
	var file=folder+"/"+id+("-draft" if draft else "-"+str(hz))
	var slot=h.save_slot()
	if slot and slot.latest()!=null: printerr("FAIL occupied bank");tree.quit(1);return
	sim=h.living.sim
	var gate=h.location.gates.keys()[0]
	var node=h.story.rows().filter(func(n):return n.kind==4)[0]
	var origin=h.player.position
	var who=node.who
	h.player.position=sim.position(who)+Vector3(0,.06,1)
	key(KEY_Q)
	key(KEY_1)
	check(h.story.done(node.id),"quantity permission")
	h.conversation.close_panel()
	h.player.position=Vector3(23,.06,19)
	await h.settle(h.player.position)
	h.controls.yaw=0
	h.controls.pitch=-.16
	if draft:key(KEY_P)
	record("start")
	h.set_physics_process(true)
	h.input_test.key(KEY_D)
	var began=Time.get_ticks_usec()
	var frames=Engine.get_frames_drawn()
	for i in 40:
		await tree.physics_frame
		points.append([sim.state.tick,h.player.position.x,h.player.position.y,h.player.position.z])
	h.input_test.key(KEY_D,false)
	check(h.player.position.x>24,"cross X24 "+str(h.player.position))
	h.set_physics_process(false)
	h.player.position=origin
	h.player.velocity=Vector3.ZERO
	await h.settle(origin)
	h.set_physics_process(true)
	h.input_test.key(KEY_SHIFT)
	h.input_test.key(KEY_W)
	var opened=false
	var arrived=false
	for i in 310:
		await tree.physics_frame
		var p=h.player.position
		points.append([sim.state.tick,p.x,p.y,p.z])
		if not opened and p.y>2.9 and p.z<10.65:
			key(KEY_E)
			opened=true
			check(h.is_open(gate),"unlock")
		if not arrived and p.z<5.65:
			h.input_test.key(KEY_W,false)
			h.input_test.key(KEY_SHIFT,false)
			arrived=true
	check(arrived and h.player.position.y>2.9,"ascent "+str(h.player.position))
	h.set_physics_process(false)
	var elapsed=Time.get_ticks_usec()-began
	var draws=Engine.get_frames_drawn()-frames
	record("exposure")
	check(samples[-1][2].Vitality<70,"automatic harm")
	key(KEY_I)
	key(KEY_ENTER)
	record("use")
	check(samples[-1][3]<6 and samples[-1][2].Vitality>samples[-2][2].Vitality,"consumable")
	key(KEY_BRACKETRIGHT)
	key(KEY_ENTER)
	record("tool")
	if folder and DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		h.get_viewport().get_texture().get_image().save_png(file+".png")
	key(KEY_I)
	if slot:
		var before=sim.digest()
		key(KEY_F5)
		check(slot.latest()!=null,"save")
		sim.advance(15,false)
		key(KEY_F9)
		check(sim.digest()==before,"restore")
	record("restored")
	h.player.position=origin
	h.advance_world(5.0/60)
	record("exit")
	h.advance_world(4.0)
	record("expire")
	if slot:
		for ext in [".a",".b"]:
			if FileAccess.file_exists(slot.path+ext): DirAccess.remove_absolute(slot.path+ext)
	if folder and DisplayServer.get_name()!="headless":
		var out=FileAccess.open(file+"-zone.json",FileAccess.WRITE)
		out.store_string(JSON.stringify({"pid":OS.get_process_id(),"errors":errors,"points":points,"steps":samples,"elapsed":elapsed,"draws":draws,"hz":hz},"  "))
		out.close()
	if h.controls.study!=null:h.controls.study.save(file)
	print("ZONE ",id," failures=",errors.size()," ",sim.digest())
	tree.quit(int(not errors.is_empty()))
