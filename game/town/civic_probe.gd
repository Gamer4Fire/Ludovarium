extends "res://town/location_probe.gd"
func stand(at,yaw=0.0):
	h.player.position=at+Vector3.UP*.06
	h.controls.yaw=yaw
	h.controls.pitch=-.2
	h.present_world(0)
	h.follow()

func run(host):
	h=host
	var tree=h.get_tree()
	# Freeze before streaming completes. First render can span many physics steps.
	h.set_physics_process(false)
	while h.loading: await tree.process_frame
	var sim=h.living.sim
	var service=sim.society
	var draft=h.preview!=null
	var slot=h.save_slot()
	if slot and slot.latest()!=null:
		printerr("FAIL existing slot")
		tree.quit(1)
		return
	var folder=OS.get_environment("LUDO_RECEIPTS")
	var id=h.scenario
	var property=service.properties.keys()[0]
	var watch=service.observers[property][2]
	var person=service.recipients[watch]
	var point=h.story.point(property)
	var witness=sim.state.people[watch].pos.duplicate()
	var log={"pid":OS.get_process_id(),"id":id,"original":sim.digest(),"views":[],"names":service.keys,"owner":sim.inventory.bags[property].owner}
	stand(point,PI)
	check(h.nearest()==property,"property target "+h.nearest())
	var start=sim.digest()
	key(KEY_G)
	check(start==sim.digest(),"denied no write")
	key(KEY_T)
	check(service.view.known==[[service.keys.find(watch),1]],"witness only "+str(service.view.known))
	log.views.append(service.view)
	check(sim.intervene("displace",watch,[witness[0]-900,witness[1]+600]),"move witness")
	key(KEY_T)
	check(service.view.known.size()==1 and sim.state.civic.size()==2,"unknown incident")
	check(sim.intervene("displace",watch,witness),"return")
	log.views.append(service.view)
	check(not h.story.choices(person).any(func(n):return n.id.ends_with(":gossip")),"no omniscience")
	stand(sim.position(watch)+Vector3.BACK)
	key(KEY_R)
	check(sim.knows(watch,1) and sim.knows(person,1) and not sim.knows(person,2) and not sim.knows(watch,2) and service.view.known.size()==2 and h.story.choices(person).any(func(n):return n.id.ends_with(":gossip")),"report "+h.nearest())
	log.views.append(service.view)
	var reported=sim.digest()
	key(KEY_R)
	check(sim.digest()==reported,"report once")
	stand(sim.position(person)+Vector3.BACK)
	check(not service.allowed("harbor:market"),"service restricted")
	key(KEY_Q)
	key(KEY_1)
	check(h.story.done(id+":join") and service.view.standings[0][1]==1,"join "+h.story.note)
	log.views.append(service.view)
	key(KEY_1)
	check(h.story.done(id+":advance") and service.view.standings[0][1]==2,"promote")
	log.views.append(service.view)
	h.conversation.close_panel()
	stand(point,PI)
	key(KEY_G)
	check(sim.state.player_food==3 and sim.state.sites[property].stock==1,"two unauthorized and one permitted")
	check(service.allowed("harbor:market") and sim.intervene("take","harbor:market"),"member service")
	if draft: check(slot==null,"isolated")
	else:
		key(KEY_F5)
		check(slot.latest()!=null,"save")
		var before=sim.digest()
		sim.advance(4)
		key(KEY_F9)
		check(before==sim.digest() and h.story.done(id+":advance"),"reload")
	if "churn" in h.args:
		var origin=h.player.position
		h.player.position=Vector3(69 if point.x<24 else 3,.04,10)
		await h.settle(h.player.position)
		h.present_world(0)
		check(not h.actors.has(watch) and not h.objects.has(property),"stream out")
		h.player.position=origin
		await h.settle(origin)
		h.present_world(0)
		check(h.actors.has(watch) and h.objects.has(property),"stream in")
	log.history=sim.state.civic
	log.quest=h.story.snapshot()
	log.player=sim.state.player_food
	log.stock=sim.state.sites[property].stock
	log.snapshot=sim.digest()
	log.after=service.view
	if DisplayServer.get_name()!="headless":
		key(KEY_J)
		await tree.process_frame
		await RenderingServer.frame_post_draw
		h.get_viewport().get_texture().get_image().save_png(folder+"/"+id+("-draft" if draft else "-play")+".png")
	sim.advance(1800,not "churn" in h.args)
	log.end=sim.digest()
	log.errors=errors
	var suffix="-draft" if draft else ("-away" if "churn" in h.args else "-here")
	if folder and DisplayServer.get_name()!="headless":
		var file=FileAccess.open(folder+"/"+id+suffix+"-social.json",FileAccess.WRITE)
		file.store_string(JSON.stringify(log,"  "))
		file.close()
	if slot:
		for ext in [".a",".b"]:
			if FileAccess.file_exists(slot.path+ext): DirAccess.remove_absolute(slot.path+ext)
	print("CIVIC ",id," failures=",errors.size())
	tree.quit(int(not errors.is_empty()))
