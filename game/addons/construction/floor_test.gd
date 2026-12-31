@tool
extends "res://addons/construction/location_test.gd"

func floor_pick(f):
	studio.storey.select(f)
	studio.storey.item_selected.emit(f)

func piece(asset,x,z,scale=Vector3.ONE,turn=false):
	var n=click(asset,x,z)
	if turn: studio.commands.invoke("Turn 90")
	if scale!=Vector3.ONE: inspect(n,"scale",scale)
	return n

func build(id,lab):
	var graph=studio.ui
	studio.slug.text=id
	if FileAccess.file_exists(studio.Location.path(id)):
		expect(studio.reopen(),"open")
		await wait_frames(3)
		if ok:
			var target=studio.root.get_children().filter(func(n):return n.get_script()==studio.Brush and n.asset=="Deck")[0]
			studio.select_node(target)
			expect(studio.duplicate_piece(),"duplicate deck")
			var copy=studio.selected()[0]
			var mgr=studio.kit.get_undo_redo()
			var history=mgr.get_history_undo_redo(mgr.get_object_history_id(studio.root))
			history.undo()
			expect(not copy.is_inside_tree(),"undo")
			history.redo()
			expect(copy.is_inside_tree() and copy.position.y==3,"redo")
			history.undo()
			print("UPPER DUPLICATE UNDO REDO ",ok)
			await finish(id,lab)
		return
	expect(graph.begin("harbor",id),"story")
	graph.controls.title.text_changed.emit("Ion Relay" if lab else "The Copper Kettle")
	expect(graph.author("outside",0,10,70,{"title":"Request access"}),"start")
	expect(graph.author("inside",3,680,70,{"title":"Upstairs access"}),"end")
	expect(graph.author("pass",4,330,60,{"title":"Can I use the relay?" if lab else "Any rooms left?","body":"Your badge now opens the seal." if lab else "Take the stairs. Ask upstairs for a key.","who":"harbor:bea"}),"pass")
	expect(graph.link(id+":outside",id+":pass") and graph.link(id+":pass",id+":inside"),"connections")
	graph.draw_graph()
	expect(studio.fresh(),"fresh")
	if not ok: return
	studio.tint.color=Color("415265" if lab else "997953")
	await wait_frames(4)
	var x=42 if lab else 24
	var wall="Alloy" if lab else "Plaster"
	var cam=studio.camera()
	var initial=cam.global_transform
	cam.position=Vector3(x+2,24,31)
	cam.look_at(Vector3(x,1,10))
	piece("Spawn",x,19)
	piece("harbor:bea",x-2,18)
	piece("harbor:gia",x+5,19)
	piece("harbor:lin",x-4,7)
	piece("Ramp" if lab else "Stairs",x,14)
	for f in [0,1]:
		floor_pick(f)
		if f==1:
			piece("Deck",x,6,Vector3(3,1,2.5))
			piece("harbor:market",x,4)
			var clerk=piece("library:worker",x-4,7)
			inspect(clerk,"display_name","Nell" if not lab else "Nova")
			var gate=piece("Door",x,9)
			inspect(gate,"unlock_after",id+":pass")
			for side in [-1,1]:
				piece(wall,x+side*3.6,9,Vector3(1.2,.93,1))
				piece(wall,x+side*2,3.5,Vector3(1.2,.93,1),true)
			piece("library:bin" if lab else "library:apple",x+4,5)
			expect(studio.duplicate_piece(),"duplicate upstairs")
			var copy=studio.selected()[0]
			var mgr=studio.kit.get_undo_redo()
			var history=mgr.get_history_undo_redo(mgr.get_object_history_id(studio.root))
			history.undo()
			expect(not copy.is_inside_tree(),"undo")
			history.redo()
			expect(copy.is_inside_tree() and copy.position.y==3,"redo")
			history.undo()
			print("UPPER DUPLICATE UNDO REDO ",ok)
		for side in [-1,1]:
			piece(wall,x+side*6,6,Vector3(2.5,.93,1),true)
			if not f: piece("Console" if lab else "library:bench",x+side*3,5)
			piece("Strut" if lab else "Timber",x+side*5.7,10.8,Vector3(1,.86,1))
		piece(wall,x,1,Vector3(3,.93,1))
		if lab: piece("Light",x+4,2)
		else: piece("library:bale",x-5,3)
	floor_pick(2)
	piece("Ceiling",x,6,Vector3(3,1,2.5))
	floor_pick(0)
	cam.global_transform=initial
	expect(studio.validate(),"layers")
	if not ok: return
	await finish(id,lab)

func finish(id,lab):
	var graph=studio.ui
	var cam=studio.camera()
	var x=42 if lab else 24
	var initial=cam.global_transform
	cam.position=Vector3(x+2,24,31)
	cam.look_at(Vector3(x,1,10))
	if not studio.root.get_children().any(func(n):return n.get_script()==studio.Brush and n.asset=="Beam"):
		floor_pick(1)
		studio.cutaway.button_pressed=true
		studio.surface.button_pressed=true
		var item=piece("library:hydrant" if lab else "library:bale",x+5,2)
		expect(item.position.y==3,"snap to deck")
		print("SURFACE ",item.asset," at ",item.position)
		studio.surface.button_pressed=false
		studio.cutaway.button_pressed=false
		if not lab:
			piece("harbor:cot",x-4,3)
			piece("harbor:bunk",x+4,3)
			var basket=studio.root.get_children().filter(func(n):return n.get_script()==studio.Brush and n.asset=="library:apple")[0]
			studio.move(basket,Vector3(x+5,3,7))
		else:
			piece("Console",x-4,4)
			piece("Cargo",x+5,7)
		for side in [-1,1]:
			for f in [0,1]:
				floor_pick(f)
				var trim=piece("Light" if lab else "Beam",x+side*3.6,9.2,Vector3(1.55 if lab else 1.17,.8,1))
				inspect(trim,"position",trim.position+Vector3.UP*2.45)
				if f==1:
					var glass=piece("Window",x+side*3.6,9.2,Vector3(1.6,.85,1))
					inspect(glass,"position",glass.position+Vector3.UP*1.1)
					piece("Strut" if lab else "Timber",x+side*1.5,9.2,Vector3(.8,.85,.8))
				else:
					piece("Cargo" if lab else "Stone",x+side*3,8)
					piece("Strut" if lab else "Timber",x+side*3.6,9.2,Vector3(.7,.86,.7))
		floor_pick(1)
		var lintel=piece("Beam",x,9.2,Vector3(.65,.6,.8))
		inspect(lintel,"position",lintel.position+Vector3.UP*2.62)
		if not lab:
			floor_pick(2)
			for side in [-1,1]: piece("Shingles",x+side*3,6,Vector3(1.28,1,2.12))
		floor_pick(0)
	cam.global_transform=initial
	expect(studio.validate(),"furnished")
	if not ok: return
	print("FURNISHED ",id," ",studio.last.rows.size())
	var target=studio.root.get_children().filter(func(n):return n.get_script()==studio.Brush and n.asset=="library:worker")[0]
	studio.select_node(target)
	studio.route_preview()
	studio.focus()
	await photo(id+"-layers")
	studio.overlay()
	expect(studio.walk(),"draft")
	if not ok: return
	for i in 460:
		await tree.create_timer(.1).timeout
		if not OS.is_process_running(graph.child_pid): break
	var proof=folder+"/"+id+"-draft.json"
	var receipt=JSON.parse_string(FileAccess.get_file_as_string(proof)) if FileAccess.file_exists(proof) else {}
	expect(receipt.get("pid")==graph.child_pid and receipt.get("errors")==[],"walk "+id)
	if ok and not FileAccess.file_exists(studio.Location.path(id)): expect(studio.publish(),"publish")

func run(dock):
	studio=dock
	tree=studio.get_tree()
	folder=OS.get_environment("LUDO_RECEIPTS")
	await wait_frames(60)
	studio.canvas()
	for i in 160:
		await tree.process_frame
		if studio.ready_canvas(): break
	studio.ui.show_editor()
	await wait_frames(4)
	studio.ui.hide()
	studio.step.value=.1
	await build("kettle",false)
	if ok: await build("relay",true)
	print("FLOORS ok=",ok)
	tree.quit(int(not ok))
