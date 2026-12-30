@tool
extends RefCounted
var studio
var ok=true
var folder
var tree

func expect(value,msg):
	if not value:
		ok=false
		printerr("FAIL ",msg," ",studio.status.text)

func wait_frames(count):
	for i in count: await tree.process_frame

func photo(label):
	await wait_frames(6)
	RenderingServer.force_draw()
	EditorInterface.get_base_control().get_viewport().get_texture().get_image().save_png(folder+"/"+label+".png")

# Replay the dock palette, viewport ray and inspector transforms.
func click(piece,x,z):
	var list=studio.palette
	for i in list.item_count:
		if list.get_item_metadata(i)==piece:
			list.select(i)
			list.item_selected.emit(i)
			break
	studio.commands.invoke("Place")
	var e=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=true
	var camera=studio.camera()
	e.position=camera.unproject_position(Vector3(x,studio.storey.selected*3,z))
	expect(studio.input_camera(camera,e),"click "+piece)
	var node=studio.selected()[0]
	expect(node.asset==piece and node.position.is_equal_approx(Vector3(x,studio.storey.selected*3,z)),"hit "+piece+" "+str(node.position))
	return node

func inspect(brush,key,value):
	var u=studio.kit.get_undo_redo()
	u.create_action("Edit "+key,UndoRedo.MERGE_DISABLE,studio.root)
	u.add_do_property(brush,key,value)
	u.add_undo_property(brush,key,brush.get(key))
	u.commit_action()

func replay(row):
	var piece=click(row[0],row[1],row[2])
	if row.size()>3: inspect(piece,"position",Vector3(row[1],row[3],row[2]))
	if row.size()>4 and row[4]: studio.commands.invoke("Turn 90")
	if row.size()>5: inspect(piece,"scale",row[5])

func design(id,ship):
	var ui=studio.ui
	var path=studio.Location.path(id)
	if FileAccess.file_exists(path):
		studio.slug.text=id
		expect(studio.reopen(),"reload")
		if not ok: return
		var graph=ui.draft
		var last=studio.saved.duplicate()
		studio.begin(id,graph)
		studio.saved=last
	else: studio.slug.text=id
	var baseline=studio.saved.duplicate()
	expect(ui.begin("harbor",id),"graph")
	ui.controls.title.text_changed.emit("Nadir Station" if ship else "Hawthorn Row")
	expect(ui.author("outside",0,10,70,{"title":"Request access"}),"start")
	expect(ui.author("inside",3,680,70,{"title":"Clearance granted"}),"end")
	expect(ui.author("pass",4,330,60,{"title":"Can I enter the lab?" if ship else "May I cross the courtyard?","body":"Your suit is clear." if ship else "The hall is yours.","who":"harbor:bea"}),"reply")
	expect(ui.link(id+":outside",id+":pass") and ui.link(id+":pass",id+":inside"),"connections")
	ui.draw_graph()
	expect(studio.fresh(),"new")
	if not ok: return
	studio.saved=baseline
	studio.tint.color=Color("303d53" if ship else "829650")
	await wait_frames(3)
	var cam=studio.camera()
	var old=cam.global_transform
	cam.position=Vector3(27,22,32)
	cam.look_at(Vector3(22,0,11))
	click("Spawn",23,17)
	click("harbor:bea",20,14)
	var gate=click("Door",23,11)
	inspect(gate,"unlock_after",id+":pass")
	inspect(gate,"display_name","Pressure seal" if ship else "Watch gate")
	if ship:
		for row in [["Alloy",20,11],["Alloy",26,11],["Alloy",18,13,0,1],["Alloy",18,17,0,1],["Alloy",28,13,0,1],["Alloy",28,17,0,1],["Alloy",20,19],["Alloy",24,19],["Alloy",27,19],["Canopy",20,13,3],["Canopy",24,13,3],["Canopy",27,13,3],["Canopy",20,17,3],["Canopy",24,17,3],["Canopy",27,17,3],["Light",23,11,2.7],["Light",18,15,2,1],["Light",28,15,2,1],["Cargo",26,13],["Console",19,17],["Light",26,11.2,2.3],["Light",20,11.2,2.3],["Strut",21.8,11.3],["Strut",24.2,11.3],["Strut",19,11.3],["Strut",27,11.3],["Console",26,12],["Light",26,12.4,.7,0,Vector3(.55,1,.5)],["Strut",18.2,16],["Strut",27.8,16],["Light",23,6,2],["Alloy",23,5],["Alloy",19,5],["Alloy",27,5],["Cargo",22,7],["Cargo",21,7],["Cargo",21,7,1]]:
			replay(row)
	else:
		for row in [["Plaster",20,11],["Plaster",26,11],["Timber",22,11],["Timber",24,11],["Beam",23,11,2.7],["Shingles",20,11,3],["Shingles",26,11,3],["Window",20,11.2,1.1],["Plaster",18,9,0,1],["Plaster",20,7],["Plaster",26,7],["Plaster",28,9,0,1],["Shingles",20,8,3.1],["Shingles",26,8,3.1],["Stone",27,14],["Stone",27,16],["Cargo",19,12],["Plaster",13,13],["Plaster",13,9],["Plaster",11,11,0,1],["Shingles",13,11,3],["Timber",15,13],["Window",13,13.2,1.1],["Window",26,11.2,1.1],["Timber",28,11],["Timber",18,11],["Beam",20,11.2,2.5],["Beam",26,11.2,2.5],["Beam",20,11.2,.25],["Beam",26,11.2,.25],["Timber",20,11.3],["Timber",26,11.3],["Shingles",20,10,3.4,0,Vector3(.78,1,.82)],["Shingles",26,10,3.4,0,Vector3(.78,1,.82)],["Timber",27,9,3],["Stone",27,9,5.7],["Plaster",23,4],["Shingles",23,4,3],["Window",23,4.2,1.1],["Timber",21,4],["Timber",25,4],["Cargo",18,13],["Cargo",19,12,1]]:
			replay(row)
	cam.global_transform=old
	if not ok: return
	expect(studio.validate(),"validate")
	if not ok: return
	expect(studio.publish(),"publish")
	if not ok: return
	var digest=FileAccess.get_sha256(path)
	var stable=gate.stable_id
	studio.select_node(gate)
	studio.commands.invoke("Duplicate offset")
	var clone=studio.selected()[0]
	expect(clone.stable_id!=stable and clone.prerequisite==gate.prerequisite,"duplicate and link")
	EditorInterface.get_selection().add_node(gate)
	expect(studio.selected().size()==2,"multi-select")
	studio.commands.invoke("Turn 90")
	expect(absf(clone.rotation.y)>1 and absf(gate.rotation.y)>1,"group turn")
	var mgr=studio.kit.get_undo_redo()
	var scene_history=mgr.get_history_undo_redo(mgr.get_object_history_id(studio.root))
	scene_history.undo()
	scene_history.undo()
	expect(not clone.is_inside_tree() and is_zero_approx(gate.rotation.y),"undo group")
	studio.select_node(gate)
	studio.move(gate,Vector3(25,0,11))
	var undo=studio.kit.get_undo_redo()
	var history=undo.get_history_undo_redo(undo.get_object_history_id(studio.root))
	history.undo()
	expect(gate.position.x==23,"undo across cells")
	history.redo()
	expect(gate.position.x==25 and gate.stable_id==stable and gate.prerequisite==id+":pass","redo across cells")
	# Clear the new aperture, keeping authored actors and the old lintel.
	for n in studio.root.get_children():
		if n.get_script()==studio.Brush and n!=gate and n.position.x>=24 and absf(n.position.z-11)<1.51:
			studio.move(n,n.position+Vector3.RIGHT*2)
	studio.place("Alloy" if ship else "Plaster",Vector3(22,0,11))
	studio.select_node(gate)
	studio.move(gate,Vector3(-4,0,11))
	expect(not studio.validate(),"reject outside grid")
	print("REJECT ",studio.status.text)
	history.undo()
	expect(studio.validate(),"draft")
	if not ok: return
	studio.commands.invoke("Focus selection")
	var c=studio.commands
	var profile=c.active
	c.switch("Custom")
	c.navigation(1)
	var down=InputEventMouseButton.new()
	down.button_index=MOUSE_BUTTON_LEFT
	down.alt_pressed=true
	down.pressed=true
	var drag=InputEventMouseMotion.new()
	drag.relative=Vector2(15,0)
	var angle=c.yaw
	expect(studio.input_camera(cam,down) and studio.input_camera(cam,drag) and c.yaw!=angle,"custom orbit")
	down.pressed=false
	studio.input_camera(cam,down)
	c.yaw=angle
	c.switch(profile)
	print("EDIT duplicate, group rotate, undo, redo, orbit and linked gate ",gate.stable_id)
	studio.commands.invoke("Focus selection")
	await wait_frames(15)
	studio.commands.invoke("Grid and collision")
	await photo(id+"-canvas")
	expect(studio.walk(),"walk "+ui.status.text)
	if not ok: return
	for i in 240:
		await tree.create_timer(.1).timeout
		if not OS.is_process_running(ui.child_pid): break
	var proof=folder+"/"+id+"-draft.json"
	var result=JSON.parse_string(FileAccess.get_file_as_string(proof)) if FileAccess.file_exists(proof) else {}
	expect(result.get("pid")==ui.child_pid and result.get("reset",false) and result.get("cell")==1 and result.get("errors")==[],"child")
	inspect(gate,"display_name","discard this")
	expect(studio.reopen() and FileAccess.get_sha256(path)==digest,"discard")
	expect(studio.last.rows.any(func(r):return r.id==stable and r.at[0]==2300 and r.label!="discard this" and r.link==id+":pass"),"reopen")
	print("LOCATION STUDIO ",id," ",ok," ",stable)

func run(dock):
	studio=dock
	folder=OS.get_environment("LUDO_RECEIPTS")
	tree=studio.get_tree()
	await wait_frames(55)
	studio.canvas()
	for i in 160:
		await tree.process_frame
		if studio.ready_canvas(): break
	print('ROOT ',EditorInterface.get_edited_scene_root(),' ',EditorInterface.get_open_scenes())
	studio.ui.show_editor()
	await wait_frames(4)
	studio.ui.hide()
	studio.step.value=.1
	var c=studio.commands
	var saved=c.active
	var old=c.config.get_value("Custom","navigation",0)
	c.switch("Custom")
	var chord=c.binding("Next object")
	expect(c.bind("Next object",KEY_MASK_ALT|KEY_MASK_SHIFT|KEY_N),"rebind")
	c.navigation(2)
	c.switch("Godot")
	c.switch("Custom")
	var disk=ConfigFile.new()
	expect(disk.load(c.settings_path)==OK and disk.get_value("Custom","navigation")==2,"saved profile")
	expect(c.mode==2 and c.binding("Next object")==(KEY_MASK_ALT|KEY_MASK_SHIFT|KEY_N),"profile")
	c.bind("Next object",chord)
	c.navigation(old)
	c.switch(saved)
	print("PROFILE restored ",saved)
	await design("hawthorn",false)
	if ok: await design("nadir",true)
	print("LOCATION KIT ok=",ok)
	tree.quit(int(not ok))
