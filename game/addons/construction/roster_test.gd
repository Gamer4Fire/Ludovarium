@tool
extends "res://addons/construction/gear_test.gd"

func build_room(id,lab):
	var base="lockdown" if lab else "briar"
	var existing=FileAccess.file_exists(studio.Location.path(id))
	studio.slug.text=id if existing else base
	expect(studio.reopen(),"load "+studio.status.text)
	var ui=studio.ui
	var npc="harbor:rob" if lab else "harbor:fen"
	var prefix="beacon" if lab else "vellum"
	var pool=("quarantine" if lab else "thorns")+(":Shield" if lab else ":Life")
	var energy=("quarantine" if lab else "thorns")+(":Cells" if lab else ":Grace")
	var x=54 if lab else 17
	var panel=studio.duel
	if not existing:
		expect(studio.copy_layout(id),"clone "+studio.status.text)
		if not ok:return
		ui.controls.title.text_changed.emit("Depot watch" if lab else "The Glade")
		for n in studio.root.get_children():
			if n.get_script()==studio.Brush and n.stable_id=="harbor:sol":
				studio.move(n,Vector3(x+1,0,14))
		expect(studio.validate(),"layout "+studio.status.text)
		if not ok:return
		var fx=studio.fx
		expect(fx.open(),"effects")
		for row in [[id+":heavy","Surge" if lab else "Sweeping blow",-80 if lab else -50],[id+":jab","Jolt" if lab else "Jab",-3]]:
			var success=fx.author([2,row[0],row[1],pool,row[2],0,0,0,1,"",0,"",4,""])
			expect(success,"effect "+fx.note.text)
		fx.hide()
		if not ok:return
		expect(panel.open(),"open")
		for row in [[0,id+":sweep","Overload" if lab else "Sweep",id+":heavy",340,21,5,34,energy,3,""],[0,id+":quick","Jolt" if lab else "Jab",id+":jab",190,18,6,80,energy,1,""],[1,id+":lookout","harbor:sol",0 if lab else 1,900,80,base+":strike",id+":quick",2],[2,id+":player",1 if lab else 2,id+":sweep"]]:
			var accepted=panel.author(row)
			expect(accepted,str(row)+" "+panel.note.text)
			if not ok:return
		panel.hide()
		ui.selected=prefix+":exam"
		var node=ui.find_node(ui.selected)
		ui.set_option(node,"test",7)
		ui.set_option(node,"ref",npc)
		ui.details()
		for edit in [["title","Report the sentry's defeat"],["body","The path is open. Thank you for securing the approach."]]:
			var field=ui.controls[edit[0]]
			field.text=edit[1]
			field.text_changed.emit(edit[1])
		expect(ui.validate() and studio.validate(),"outcome "+studio.status.text)
		if not ok:return
		expect(panel.open(),"review")
	else:expect(panel.open(),"reopen")
	panel.fields(0,0)
	var prior=panel.controls[4].value
	panel.controls[4].value=prior+1
	expect(panel.commit(),"edit")
	panel.history().undo()
	expect(panel.rows[0][5]==prior,"undo")
	panel.history().redo()
	expect(panel.rows[0][5]==prior+1,"redo")
	panel.history().undo()
	panel.fields(1,5)
	await photo(id+"-kit")
	panel.hide()
	if not ok:return
	expect(studio.walk(),"preview "+studio.status.text)
	if not ok:return
	for i in 450:
		await tree.create_timer(.1).timeout
		if not OS.is_process_running(ui.child_pid): break
	var file=folder+"/"+id+"-draft-fight.json"
	if not FileAccess.file_exists(file): expect(false,"no draft "+id);return
	var trial=JSON.parse_string(FileAccess.get_file_as_string(file))
	expect(trial.pid==ui.child_pid and not trial.errors,"draft "+id)
	if ok: expect(studio.publish(),"publish "+studio.status.text)
	print("ROSTER ",id," ",ok)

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
	await build_room("glade",false)
	if ok: await build_room("depot",true)
	print("ROSTER KIT ok=",ok)
	tree.quit(int(not ok))
