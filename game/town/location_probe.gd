extends RefCounted
var h
var errors=[]
func key(code):
	h.input_test.key(code)
	h.input_test.key(code,false)

func check(test,label):
	if not test:
		errors.append(label)
		printerr("FAIL ",label)

func run(host):
	h=host
	var tree=h.get_tree()
	var folder=OS.get_environment("LUDO_RECEIPTS")
	while h.loading: await tree.process_frame
	var doc=h.location
	var sim=h.living.sim
	var gate=doc.gates.keys()[0]
	var id=h.scenario
	var draft=h.preview!=null
	var suffix="-draft" if draft else ("-headless" if DisplayServer.get_name()=="headless" else "-export")
	var start=h.player.position
	var speaker=h.story.rows().filter(func(n):return n.kind==4)[0].who
	var log={"id":id,"pid":OS.get_process_id(),"gate":gate,"cell":floori(h.db.position_at(gate).x/24),"speaker":speaker,"draft":draft}
	if tree.has_meta("location_reset"):
		check(not h.story.done(doc.gates[gate]) and not h.is_open(gate) and h.save_slot()==null,"reset isolated")
		log=tree.get_meta("location_reset")
		log.reset=true
	else:
		h.set_physics_process(false)
		check(gate in h.objects and not h.is_open(gate),"closed")
		var pos=h.db.position_at(gate)
		var tile=Vector2i(roundi(pos.x),roundi(pos.z))
		check(not sim.nav.walkable(tile),"gate blocks navigation")
		var sweep=Transform3D(Basis.IDENTITY,pos+Vector3(0,.08,1.35))
		check(h.player.test_move(sweep,Vector3.FORWARD*2.4),"physical barrier")
		h.player.position=pos+Vector3(0,.08,1.35)
		key(KEY_E)
		check(not h.is_open(gate),"requires quest")
		if doc.interactive:
			log.assets={}
			for item in doc.interactive:
				var record=doc.interactive[item]
				var asset=doc.assets.entries[record.asset]
				log.assets[item]=[record.asset,asset.hash,record.tint,record.link]
				check(item in h.objects and not h.ledger.opened(item),"bound container")
				h.toggle(item)
				check(not h.ledger.opened(item),"locked container")
			check(speaker in doc.cast and speaker in h.actors,"new resident")
			log.instances=doc.placed.size()
			log.solids=[]
			for cell in h.grid.live.values():
				for body in cell.get_children():
					if not body.has_meta("placement"): continue
					var key_id=body.get_meta("placement")
					var placed=doc.placed[key_id]
					var def=doc.assets.entries[placed.asset]
					if def.kind=="Scenery":
						check(not body is StaticBody3D,"scenery has no collider")
						continue
					var dims=doc.Assets.vec(def.mm)*Vector3(placed.scale[0],placed.scale[1],placed.scale[2])*.01
					var angle=deg_to_rad(placed.turn*.01)
					check(body is StaticBody3D and body.get_child(1).shape.size.is_equal_approx(dims) and body.basis.is_equal_approx(Basis(Vector3.UP,angle)),"oriented collision "+key_id)
					log.solids.append([key_id,placed.turn,doc.Assets.triple(dims)])
			check(log.solids.size()>2,"streamed collision")
		var speaker_pos=h.story.point(speaker)
		h.player.position=speaker_pos+Vector3(0,.08,1)
		key(KEY_Q)
		key(KEY_1)
		check(h.story.done(doc.gates[gate]),"linked dialogue")
		h.conversation.close_panel()
		for item in doc.interactive:
			h.player.position=h.db.position_at(item)+Vector3(0,.08,1.25)
			key(KEY_E)
			check(h.ledger.opened(item),"unlocked container "+item)
		h.player.position=pos+Vector3(0,.08,1.35)
		key(KEY_E)
		check(h.is_open(gate) and sim.nav.walkable(tile) and h.objects[gate].collision_layer==0,"door open")
		check(not h.player.test_move(sweep,Vector3.FORWARD*2.4),"physical passage")
		if not draft:
			var slot=h.save_slot()
			key(KEY_F5)
			check(slot.latest()!=null,"isolated bank")
			key(KEY_E)
			check(not h.is_open(gate),"close gate")
			key(KEY_F9)
			check(h.is_open(gate) and h.story.done(doc.gates[gate]),"save restores quest and door")
			for item in doc.interactive: check(h.ledger.opened(item),"saved container")
			for ext in [".a",".b"]:
				if FileAccess.file_exists(slot.path+ext): DirAccess.remove_absolute(slot.path+ext)
		h.player.position=start
		if draft: key(KEY_P)
		h.set_physics_process(true)
		h.controls.yaw=0
		h.controls.pitch=-.18
		h.input_test.key(KEY_W)
		var samples=[]
		var last=Time.get_ticks_usec()
		h.startup.trace_begin=last
		for i in (240 if doc.interactive else 100):
			await tree.process_frame
			var now=Time.get_ticks_usec()
			samples.append(now-last)
			last=now
			if i==38: h.input_test.key(KEY_W,false)
		log.frames_us=samples
		log.startup=h.startup
		log.metres=start.distance_to(h.player.position)
		check(log.metres>.25 and h.player.is_on_floor(),"movement")
		if DisplayServer.get_name()!="headless":
			await RenderingServer.frame_post_draw
			h.get_viewport().get_texture().get_image().save_png(folder+"/"+id+suffix+".png")
			key(KEY_F3)
			await RenderingServer.frame_post_draw
			h.get_viewport().get_texture().get_image().save_png(folder+"/"+id+suffix+"-nav.png")
		if draft and not errors:
			tree.set_meta("location_reset",log)
			key(KEY_F4)
			return
	log.errors=errors
	log.sweep=true if not errors else false
	if not folder:
		print("LOCATION ",id," failures=",errors.size())
		tree.quit(int(not errors.is_empty()))
		return
	var out=FileAccess.open(folder+"/"+id+suffix+".json",FileAccess.WRITE)
	out.store_string(JSON.stringify(log,"  "))
	out.close()
	print("LOCATION ",id," failures=",errors.size())
	tree.quit(int(not errors.is_empty()))
