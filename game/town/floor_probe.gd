extends "res://town/location_probe.gd"
func run(host):
	h=host
	var tree=h.get_tree()
	var folder=OS.get_environment("LUDO_RECEIPTS")
	while h.loading: await tree.process_frame
	var doc=h.location
	var sim=h.living.sim
	var nav=sim.nav
	var gate=doc.gates.keys()[0]
	var id=h.scenario
	var draft=h.preview!=null
	var suffix="-draft" if draft else ("-headless" if DisplayServer.get_name()=="headless" else "-export")
	var start=h.player.position
	var clerk=sim.nav.posts.keys()[0]
	var market=nav.units[clerk]
	var log={"id":id,"pid":OS.get_process_id(),"gate":gate,"draft":draft,"path":[],"frames_us":[],"pair":[]}
	h.set_physics_process(false)
	var slot=h.save_slot()
	if slot and slot.latest()!=null:
		printerr("FAIL nonempty disposable slot")
		tree.quit(1)
		return
	h.present_world(0)
	var pair=doc.cast.keys()[0]
	var bottom=sim.ids.filter(func(k):return sim.position(k).is_equal_approx(sim.position(pair)-Vector3.UP*3))
	check(bottom.size()==1,"stacked actors")
	if bottom:
		for who in [bottom[0],pair]:
			h.player.position=sim.position(who)+Vector3(0,.06,1)
			h.follow()
			check(h.nearest()==who,"individual targeting "+who+" nearest="+h.nearest())
			key(KEY_E)
			check(h.living.selected==who,"inspect "+who)
			h.living.panel.visible=false
			log.pair.append([who,str(sim.position(who)),h.nearest()])
	var from=sim.state.people[clerk].pos
	var dest=nav.posts[clerk]
	check(nav.route(from,dest).is_empty(),"closed route")
	var door=h.objects[gate].global_position
	h.player.position=door+Vector3(0,.06,1.1)
	check(h.player.test_move(h.player.global_transform,Vector3.FORWARD*2),"closed collider")
	key(KEY_E)
	check(not h.is_open(gate),"quest lock")
	h.player.position=sim.position(clerk)+Vector3(0,.06,1)
	key(KEY_Q)
	key(KEY_1)
	check(h.story.done(doc.gates[gate]),"quest permission")
	h.conversation.close_panel()
	h.player.position=start
	if not draft:
		key(KEY_F5)
		check(h.save_slot().latest()!=null,"ground bank")
		h.player.position=door
		key(KEY_F9)
		check(h.player.position.y<.2 and h.player.position.z>17,"ground restore")
	else: key(KEY_P)
	h.controls.yaw=0
	h.controls.pitch=-.1
	h.set_physics_process(true)
	h.input_test.key(KEY_SHIFT)
	h.input_test.key(KEY_W)
	var last=Time.get_ticks_usec()
	h.startup.trace_begin=last
	var opened=false
	var reached=false
	var climbing=false
	var passed=false
	for i in 1450:
		await tree.process_frame
		var now=Time.get_ticks_usec()
		log.frames_us.append(now-last)
		last=now
		var p=h.player.position
		var npc=sim.position(clerk)
		if i%5==0 or sim.state.people[clerk].pos==dest: log.path.append([sim.state.tick,p.x,p.y,p.z,npc.x,npc.y,npc.z])
		if npc.y>.1 and npc.y<2.95: climbing=true
		if not opened and p.y>2.9 and p.z<10.65:
			key(KEY_E)
			opened=true
			check(h.is_open(gate) and nav.route(from,dest).size()>6,"open route "+h.nearest())
		if not passed and p.z<5.65:
			h.input_test.key(KEY_W,false)
			passed=true
			var save_start=Time.get_ticks_usec()
			check(p.y>2.9,"upper walk")
			if not draft:
				key(KEY_F5)
				h.player.position=start
				key(KEY_F9)
				check(h.player.position.y>2.9 and h.is_open(gate),"upper restore")
				log.restored=[start.y,h.player.position.y,h.save_slot().latest().generation]
			var capture_start=Time.get_ticks_usec()
			log.restore_cost=[i,save_start,capture_start-save_start]
			if DisplayServer.get_name()!="headless":
				await RenderingServer.frame_post_draw
				h.get_viewport().get_texture().get_image().save_png(folder+"/"+id+suffix+".png")
				log.capture_cost=[i,capture_start,Time.get_ticks_usec()-capture_start]
		if sim.state.people[clerk].pos==dest:
			reached=true
			if passed and i>=480 and sim.staffed(market): break
	check(passed and opened and h.player.is_on_floor(),"physical ascent "+str(h.player.position))
	check(reached and climbing,"staff ascent "+str(sim.position(clerk))+" "+str(sim.state.people[clerk].task))
	check(h.story.point(market).distance_to(h.player.position)<1.6,"service access")
	var stock=sim.state.sites[market].stock
	log.target=h.nearest()
	key(KEY_G)
	log.market=[stock,sim.state.sites[market].stock]
	check(log.target==market and log.market[1]==stock-1,"service transaction "+log.target+" "+str(log.market))
	if slot:
		for ext in [".a",".b"]:
			if FileAccess.file_exists(slot.path+ext): DirAccess.remove_absolute(slot.path+ext)
	log.startup=h.startup
	log.errors=errors
	log.service=market
	log.staff=clerk
	log.traces=sim.traces
	log.people=sim.state.people
	log.arrived=reached
	if folder:
		var out=FileAccess.open(folder+"/"+id+suffix+".json",FileAccess.WRITE)
		out.store_string(JSON.stringify(log,"  "))
		out.close()
	print("LOCATION ",id," failures=",errors.size())
	tree.quit(int(not errors.is_empty()))
