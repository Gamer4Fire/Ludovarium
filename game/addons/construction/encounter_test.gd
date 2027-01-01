@tool
extends "res://addons/construction/gear_test.gd"

func box(uid,effect,at,phase,cadence,size):
	var panel3=studio.volumes
	expect(panel3.open(),"volume controls "+studio.status.text)
	if not ok: return
	panel3.identity.text=uid
	panel3.phase.select(phase)
	panel3.cadence.value=cadence
	for j in 3: panel3.dimensions[j].value=size[j]
	for i in panel3.effect.item_count:
		if panel3.effect.get_item_metadata(i)==effect: panel3.effect.select(i)
	expect(panel3.submit(at),"place "+uid+" "+studio.status.text)

func build_room(id,lab):
	var base="relay" if lab else "kettle"
	var existing=FileAccess.file_exists(studio.Location.path(id))
	studio.slug.text=id if existing else base
	expect(studio.reopen(),"load "+studio.status.text)
	var ui=studio.ui
	var x=42 if lab else 24
	var item=id+":supply"
	var category=id+":harm"
	if not existing:
		expect(studio.copy_layout(id),"clone "+studio.status.text)
		if not ok: return
		ui.controls.title.text_changed.emit("Containment Nine" if lab else "The Ashen Vault")
		studio.tint.color=Color("334c55" if lab else "63422d")
		for side in [-1,1]:
			for z in [12,16]:
				studio.place("Console" if lab else "Stone",Vector3(x+side*4,0,z))
			studio.place("Cargo" if lab else "Stone",Vector3(x+side*3,3,8))
		expect(studio.validate(),"furnish "+studio.status.text)
		if not ok:return
		expect(studio.gear.open(),"gear")
		kit([2,item,"Sterile dose" if lab else "Emberleaf",30 if lab else 6,1,1000000,0,"10d8ee" if lab else "f6a621"])
		kit([2,id+":tool","Resonator" if lab else "Warding stone",100,5,1,0,"aabbee"])
		kit([5,id+":pack",item,"player",6,10000,0])
		kit([5,id+":focus",id+":tool","player",1,9000,0])
		studio.gear.hide()
		if not ok:return
		var panel2=studio.fx
		expect(panel2.open(),"open effects")
		for row in [[0,category,"Coolant" if lab else "Ash"],
			[1,category,"player",5000 if lab else 2500],
			[1,category,"harbor:bea",10000],
			[2,id+":heal","Apply medical patch" if lab else "Brew restorative","sheet:Vitality",12 if lab else 9,0,0,0,1,"sheet:Mana",3 if lab else 2,"",3,item,1 if lab else 2],
			[3,id+":ward","Pulse shield" if lab else "Invoke ward","sheet:Will",2,180,0,1,1,"sheet:Mana",1,"",1,id+":focus"],
			[2,id+":entry","Coolant shock" if lab else "Cinder burn","sheet:Vitality",-12 if lab else -8,0,0,0,1,"",0,category,4,""],
			[2,id+":drain","Radiator leak" if lab else "Ash cloud","sheet:Vitality",-4,0,0,0,1,"",0,category,4,""],
			[3,id+":trail","Static" if lab else "Chill","sheet:Will",-2,90,0,1,1,"",0,category,4,""]]:
			var accepted=panel2.author(row)
			expect(accepted,str(row)+" "+panel2.note.text)
			if not ok:return
		panel2.hide()
		ui.selected=base+":pass"
		var n=ui.find_node(ui.selected)
		ui.set_option(n,"test",5)
		ui.set_option(n,"ref",item)
		ui.details()
		for edit in [["title","Show sterile supplies" if lab else "Offer proof of emberleaf"],["body","The upper deck is leaking coolant. Keep a medical patch ready." if lab else "Ash hangs over the upper vault. Carry two leaves for a restorative."],["Minimum units","2"]]:
			var field=ui.controls[edit[0]]
			field.text=edit[1]
			field.text_changed.emit(edit[1])
		expect(ui.validate() and studio.validate(),"possession "+studio.status.text)
		if not ok:return
		box(id+":threshold",id+":entry",Vector3(x,3,7),0,30,[440,180,240])
		box(id+":cloud",id+":drain",Vector3(x,3,6),1,90 if lab else 60,[340,180,240])
		box(id+":wake",id+":trail",Vector3(x,3,7),2,30,[440,180,240])
		if not ok:return
	var v=studio.volumes
	expect(v.open(),"select")
	v.pick(1)
	var old=v.cadence.value
	v.cadence.value=120
	expect(v.submit(v.edit.position),"edit")
	var history=studio.gear.history()
	history.undo()
	expect(studio.validate() and studio.last.volumes[0][3]==old,"undo")
	history.redo()
	expect(studio.validate() and studio.last.volumes.any(func(r):return r[3]==120),"redo")
	history.undo()
	studio.assets_panel.hide()
	studio.storey.select(1)
	studio.cutaway.button_pressed=true
	studio.slice_floor()
	v.zone_list.select(1)
	v.pick(1)
	studio.commands.pivot=Vector3(x,3,7)
	studio.commands.pinned=true
	studio.commands.update_camera(studio.camera())
	await photo(id+"-volumes")
	if not ok:return
	expect(studio.walk(),"preview "+studio.status.text)
	if not ok:return
	for i in 450:
		await tree.create_timer(.1).timeout
		if not OS.is_process_running(ui.child_pid): break
	var file=folder+"/"+id+"-draft-zone.json"
	if not FileAccess.file_exists(file): expect(false,"no draft "+id);return
	var trial=JSON.parse_string(FileAccess.get_file_as_string(file))
	expect(trial.pid==ui.child_pid and not trial.errors,"draft "+id)
	if ok: expect(studio.publish(),"publish "+studio.status.text)
	print("ENCOUNTER ",id," ",ok)

func run(dock):
	studio=dock
	tree=dock.get_tree()
	folder=OS.get_environment("LUDO_RECEIPTS")
	await wait_frames(45)
	studio.canvas()
	for i in 160:
		await tree.process_frame
		if studio.ready_canvas(): break
	studio.ui.show_editor()
	await wait_frames(4)
	studio.ui.hide()
	await build_room("ashvault",false)
	if ok: await build_room("coolant",true)
	print("ENCOUNTER KIT ok=",ok)
	tree.quit(int(not ok))
