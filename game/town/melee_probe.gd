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
		if arg.begins_with("hz="): hz=int(arg.substr(3))
	Engine.max_fps=hz
	var id=h.scenario
	var file=folder+"/"+id+("-draft" if draft else "-"+str(hz))
	var slot=h.save_slot()
	if slot and slot.latest()!=null:printerr("FAIL occupied slot");tree.quit(1);return
	var sim=h.living.sim
	var duel=sim.melee
	var log=[]
	h.controls.yaw=0
	h.controls.pitch=-.12
	var roster=duel.extended
	var objective
	if roster:
		objective=h.story.rows().filter(func(n):return n.test==7)[0]
		check(h.story.attempt(objective.id,h.story.point(objective.who))!="Ready","quest locked")
	if draft:key(KEY_P)
	var began=Time.get_ticks_usec()
	var frames=Engine.get_frames_drawn()
	h.input_test.key(KEY_W)
	h.set_physics_process(true)
	for j in 361:
		await tree.physics_frame
		var now=sim.state.tick
		if j==25:h.input_test.key(KEY_W,false)
		if roster:
			if j==100:key(KEY_B)
			if j in [155,245]:
				if j==245:key(KEY_N)
				var offset=sim.position(duel.foe)-h.player.position
				h.controls.yaw=atan2(-offset.x,-offset.z)
				key(KEY_F)
			if j==158:
				var locked=duel.foe
				key(KEY_N)
				check(duel.foe==locked and sim.state.duel.turns[0][0]>=0,"target lock")
		elif j in [155,220,285]:key(KEY_F)
		if j==160 and slot:
			var before=sim.digest()
			key(KEY_F5)
			check(slot.latest()!=null,"save "+slot.reason)
			sim.advance(35,false)
			key(KEY_F9)
			check(before==sim.digest(),"mid-action restore")
		if roster and j==315:
			check(duel.ended(sim),"encounter finished "+duel.feedback)
			check(h.story.attempt(objective.id,h.story.point(objective.who),true)=="Ready","quest outcome")
		if roster and j==325 and slot:
			var hash_before=sim.digest()
			key(KEY_F5)
			check(slot.latest()!=null and slot.latest().generation==2,"post-victory bank")
			key(KEY_F9)
			check(hash_before==sim.digest() and h.story.done(objective.id),"post-victory restore")
		var s=sim.state
		log.append([now,sim.digest(),s.duel.duplicate(true),s.rpg.actors.player.current.duplicate(),s.rpg.actors[duel.foe].current.duplicate(),s.rpg.fx.sequence,str(sim.position(duel.foe)),str(h.player.position)])
		if roster:
			log[-1].append(duel.actors.map(func(actor):return s.rpg.actors[actor].current.duplicate()))
			log[-1].append(h.story.done(objective.id))
	h.set_physics_process(false)
	var elapsed=Time.get_ticks_usec()-began
	var draws=Engine.get_frames_drawn()-frames
	check(sim.state.duel.turns[1][3]==1,"objective "+str(log.back()))
	if slot:
		for ext in [".a",".b"]:
			if FileAccess.file_exists(slot.path+ext):DirAccess.remove_absolute(slot.path+ext)
	if folder and DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		h.get_viewport().get_texture().get_image().save_png(file+".png")
		var out=FileAccess.open(file+"-fight.json",FileAccess.WRITE)
		out.store_string(JSON.stringify({"pid":OS.get_process_id(),"errors":errors,"path":log,"elapsed":elapsed,"draws":draws,"hz":hz}))
		out.close()
	print("DUEL ",id," failures=",errors.size()," ",sim.digest())
	tree.quit(int(not errors.is_empty()))
