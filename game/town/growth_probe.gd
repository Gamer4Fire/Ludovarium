extends "res://town/civic_probe.gd"

func run(host):
	h=host
	h.set_physics_process(false)
	var tree=h.get_tree()
	while h.loading: await tree.process_frame
	var sim=h.living.sim
	var inv=sim.inventory
	var model=inv.growth
	var id=h.scenario
	var draft=h.preview!=null
	var slot=h.save_slot()
	if slot and slot.latest()!=null:
		printerr("FAIL occupied probe slot")
		tree.quit(1)
		return
	var folder=OS.get_environment("LUDO_RECEIPTS")
	var who=h.story.rows().filter(func(n):return n.kind==4)[0].who
	var log={"pid":OS.get_process_id(),"errors":errors,"steps":[],"original":sim.digest(),"names":model.keys}
	stand(sim.position(who)+Vector3.BACK)
	key(KEY_Q)
	var sequence=["contract","first","second","exam"] if model.curve else ["contract","first","first","second","exam"]
	for i in sequence.size():
		var choices=h.story.choices(who).map(func(n):return n.id)
		var action=id+":"+sequence[i]
		check((id+":exam" in choices)==(i==sequence.size()-1),"ability check "+str(choices))
		var index=choices.find(action)
		if index<0:
			check(false,"missing "+action+" in "+str(choices))
			break
		key(KEY_1+index)
		var r=sim.state.rpg
		var values=model.evaluate(r)
		check(not values.is_empty(),"valid state")
		log.steps.append({"choices":choices,"action":action,"sheet":r.actors.player.duplicate(true),"readout":values,"wallet":r.wallet,"trainer":sim.state.people[who].cash,"quest":h.story.snapshot()})
		if i==1 or i==sequence.size()-1:
			if draft: check(slot==null,"draft isolation")
			else:
				var before=sim.digest()
				key(KEY_F5)
				check(slot.latest()!=null,"write")
				sim.advance(2)
				key(KEY_F9)
				check(before==sim.digest(),"restore")
				if i==1: key(KEY_Q)
	check(h.story.done(id+":exam"),"quest")
	log.end=sim.digest()
	h.conversation.close_panel()
	if DisplayServer.get_name()!="headless" and folder:
		key(KEY_J)
		await tree.process_frame
		await RenderingServer.frame_post_draw
		var prefix=folder+"/"+id+("-draft" if draft else "-play")
		h.get_viewport().get_texture().get_image().save_png(prefix+".png")
		var f=FileAccess.open(prefix+"-growth.json",FileAccess.WRITE)
		f.store_string(JSON.stringify(log,"  "))
		f.close()
	if slot:
		for ext in [".a",".b"]:
			if FileAccess.file_exists(slot.path+ext): DirAccess.remove_absolute(slot.path+ext)
	print("GROWTH ",id," failures=",errors.size()," ",log.end)
	tree.quit(int(not errors.is_empty()))
