extends "res://town/civic_probe.gd"
var proof={}
var folder=""
var prefix=""
var sim
var who
var exam

func attachments(model):
	var ids=[]
	for p in model.find_children("*","BoneAttachment3D",true,false):
		if p.has_meta("gear_uid"):
			check(p.bone_idx>=0 and p.get_child_count()==1,"bone binding")
			ids.append(p.get_meta("gear_uid"))
	ids.sort()
	return ids

func record(step):
	h.present_world(0)
	var inv=sim.inventory
	var v=inv.inspect("player")
	var worn=attachments(h.avatar)
	var resident=attachments(h.actors[who])
	var open=h.story.choices(who).any(func(n):return n.id==exam)
	proof.steps.append([step,v.earned,v.stats,v.current,v.derived,v.grams,worn,resident,open,sim.state.rpg.stacks.duplicate(true)])
	check(open==(v.stats.Reading>=3),"check "+step)
	check(resident.size()==2,"resident rig "+step)
	check(worn.size()==v.instances.values().filter(func(r):return r.get("worn",0)==1).size(),"player rig "+step)

func capture(suffix):
	if DisplayServer.get_name()=="headless" or not folder: return
	await h.get_tree().process_frame
	await RenderingServer.frame_post_draw
	h.get_viewport().get_texture().get_image().save_png(prefix+suffix+".png")

func run(host):
	h=host
	h.set_physics_process(false)
	var tree=h.get_tree()
	while h.loading: await tree.process_frame
	sim=h.living.sim
	var id=h.scenario
	var draft=h.preview!=null
	var slot=h.save_slot()
	if slot and slot.latest()!=null: printerr("FAIL occupied probe slot"); tree.quit(1); return
	folder=OS.get_environment("LUDO_RECEIPTS")
	prefix=folder+"/"+id+("-draft" if draft else "-play")
	who=h.story.rows().filter(func(n):return n.kind==4)[0].who
	exam=id+":exam"
	proof={"pid":OS.get_process_id(),"steps":[],"errors":errors,"rigs":sim.inventory.equipment.rig_types}
	stand(h.story.point(who)+Vector3(.85,0,1.65))
	if draft and h.story.rows().any(func(n):return n.id==exam and n.test==5):
		key(KEY_I)
		key(KEY_DOWN)
		var states=[]
		for code in [0,KEY_R,KEY_R,KEY_G,KEY_G]:
			if code: key(code)
			states.append(h.story.choices(who).any(func(n):return n.id==exam))
		check(states==[true,false,true,false,true],"carrying controls")
		var receipt=FileAccess.open(folder+"/carrying-ui.json",FileAccess.WRITE)
		receipt.store_string(JSON.stringify({"pid":OS.get_process_id(),"states":states,"errors":errors}))
		receipt.close()
		tree.quit(int(not errors.is_empty()))
		return
	record("initial")
	key(KEY_I)
	key(KEY_E)
	record("base")
	key(KEY_DOWN)
	key(KEY_E)
	record("layer")
	await capture("-sheet")
	key(KEY_E)
	record("remove")
	key(KEY_E)
	key(KEY_DOWN)
	var before=sim.digest()
	key(KEY_E)
	check(sim.digest()==before,"reject occupied slot")
	key(KEY_UP)
	key(KEY_R)
	record("locker")
	key(KEY_R)
	record("return")
	key(KEY_E)
	record("again")
	key(KEY_I)
	await capture("-rigs")
	before=sim.digest()
	if draft: check(slot==null,"no real saves")
	else:
		key(KEY_F5)
		check(slot.latest()!=null,"save")
		sim.inventory.wear("player",id+":b",false)
		key(KEY_F9)
		check(before==sim.digest(),"restore")
	record("restored")
	key(KEY_Q)
	key(KEY_1)
	check(h.story.done(exam),"ordinary skill unlock")
	h.conversation.close_panel()
	var origin=h.player.position
	var start=sim.position(who)
	h.player.position=Vector3(68 if origin.x<24 else 3,.04,10)
	await h.settle(h.player.position)
	h.present_world(0)
	check(not h.actors.has(who),"stream out")
	var p=sim.state.people[who].pos
	check(sim.intervene("displace",who,[p[0],p[1]+500]),"move offscreen")
	var displaced=sim.position(who)
	for i in 120:
		sim.advance(10,false)
		if sim.position(who).distance_to(displaced)>3.0: break
	var end=sim.position(who)
	proof.journey=[str(start),str(displaced),str(end)]
	check(end.distance_to(displaced)>3.0,"offscreen travel "+str(proof.journey))
	h.player.position=origin
	await h.settle(origin)
	h.present_world(0)
	check(h.actors.has(who) and attachments(h.actors[who]).size()==2,"rebind")
	proof.end=sim.digest()
	proof.quest=h.story.snapshot()
	if folder and DisplayServer.get_name()!="headless":
		var f=FileAccess.open(prefix+"-gear.json",FileAccess.WRITE)
		f.store_string(JSON.stringify(proof,"  "))
		f.close()
	if slot:
		for ext in [".a",".b"]:
			if FileAccess.file_exists(slot.path+ext): DirAccess.remove_absolute(slot.path+ext)
	print("GEAR ",id," failures=",errors.size()," ",proof.end)
	tree.quit(int(not errors.is_empty()))
