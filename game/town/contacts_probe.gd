extends "res://town/location_probe.gd"
func run(host):
	h=host
	h.set_physics_process(false)
	var tree=h.get_tree()
	while h.loading:await tree.process_frame
	var folder=OS.get_environment("LUDO_RECEIPTS")
	var draft=h.preview!=null
	var hz=60
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("hz="):hz=int(arg.substr(3))
	Engine.max_fps=hz
	var id=h.scenario
	var retreat="withdraw" in OS.get_cmdline_user_args()
	var file=folder+"/"+id+("-draft" if draft else "-"+str(hz))+("-withdraw" if retreat else "")
	var slot=h.save_slot()
	if slot and slot.latest()!=null:tree.quit(1);return
	var sim=h.living.sim
	var duel=sim.melee
	var log=[]
	h.controls.yaw=0
	h.controls.pitch=-.12
	if draft:key(KEY_P)
	var began=Time.get_ticks_usec()
	var frames=Engine.get_frames_drawn()
	h.set_physics_process(true)
	for j in 301:
		await tree.physics_frame
		var s=sim.state
		if j==5 and slot:
			var before=sim.digest()
			key(KEY_F5)
			check(slot.latest()!=null,"mid strike")
			key(KEY_F9)
			check(before==sim.digest(),"restore")
			s=sim.state
		if j==10:
			key(KEY_N)
			if id=="yard":
				if retreat:key(KEY_N)
				key(KEY_B)
				key(KEY_F)
				check("player" in s.duel.pending,"join "+duel.feedback)
		if retreat and j==11:
			key(KEY_C)
			check(not "player" in s.duel.pending,"cancel")
		if id=="yard" and j in ([11,135] if retreat else [40,135]):
			h.input_test.key(KEY_S,j!=135)
		if j==3:check(s.duel.pending.size()>=2,"fight")
		if j==32 and id=="yard" and not retreat:check(duel.down(sim,duel.foe),"intervention")
		if j==280 and slot:
			key(KEY_F5)
			check(slot.latest()!=null and slot.latest().generation==2,"second bank")
		log.append([s.tick,sim.digest(),s.duel.duplicate(true),duel.actors.map(func(uid):return s.rpg.actors[uid].current.duplicate()),s.rpg.fx.sequence,str(h.player.position)])
	h.set_physics_process(false)
	var elapsed=Time.get_ticks_usec()-began
	var draws=Engine.get_frames_drawn()-frames
	if slot:
		for ext in [".a",".b"]:
			if FileAccess.file_exists(slot.path+ext):DirAccess.remove_absolute(slot.path+ext)
	if folder and DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		h.get_viewport().get_texture().get_image().save_png(file+".png")
		var out=FileAccess.open(file+"-local.json",FileAccess.WRITE)
		out.store_string(JSON.stringify({"pid":OS.get_process_id(),"errors":errors,"path":log,"elapsed":elapsed,"draws":draws,"hz":hz}))
		out.close()
	print("LOCAL ",id," failures=",errors.size())
	tree.quit(int(not errors.is_empty()))
