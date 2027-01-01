@tool
extends "res://addons/construction/gear_test.gd"

func build_room(id,lab):
	var base="quarantine" if lab else "thorns"
	var existing=FileAccess.file_exists(studio.Location.path(id))
	studio.slug.text=id if existing else base
	expect(studio.reopen(),"load "+studio.status.text)
	var ui=studio.ui
	var npc="harbor:rob" if lab else "harbor:fen"
	var prefix="beacon" if lab else "vellum"
	var pool=base+(":Shield" if lab else ":Life")
	var energy=base+(":Cells" if lab else ":Grace")
	var x=54 if lab else 17
	var panel=studio.duel
	if not existing:
		expect(studio.copy_layout(id),"clone "+studio.status.text)
		if not ok:return
		ui.controls.title.text_changed.emit("Dockside lockdown" if lab else "The Briar Trial")
		for n in studio.root.get_children():
			if n.get_script()!=studio.Brush:continue
			if n.stable_id==npc:studio.move(n,Vector3(x,0,13))
			if n.asset=="Spawn":studio.move(n,Vector3(x,0,19))
		for side in [-1,1]:studio.place("Console" if lab else "Stone",Vector3(x+side*3,0,15))
		expect(studio.validate(),"arena "+studio.status.text)
		if not ok:return
		var gear=studio.gear
		expect(gear.open(),"equipment")
		var index=gear.rows.find_custom(func(r):return r[1]==prefix+":a")
		var stock=gear.rows[index].duplicate()
		stock[6]=1
		gear.fields(5,index)
		expect(gear.fill(stock) and gear.commit(),"equip "+gear.note.text)
		gear.hide()
		if not ok:return
		var fx=studio.fx
		expect(fx.open(),"effects")
		for row in [[id+":impact","Arc impulse" if lab else "Staff blow",-32 if lab else -21],[id+":counter","Discharge" if lab else "Rebuke",-9 if lab else -6]]:
			var success=fx.author([2,row[0],row[1],pool,row[2],0,0,0,1,"",0,"",4,""])
			expect(success,"effect "+fx.note.text)
		fx.hide()
		if not ok:return
		expect(panel.open(),"open")
		for row in [[0,id+":strike","Pulse fist" if lab else "Staff strike",id+":impact",245 if lab else 220,10 if lab else 16,7,30,energy,2,prefix+":a"],[0,id+":reply","Shock" if lab else "Lunge",id+":counter",150,24,8,55,energy,1,""],[1,id+":guard",npc,1,900,90,id+":strike",id+":reply"]]:
			var accepted=panel.author(row)
			expect(accepted,str(row)+" "+panel.note.text)
			if not ok:return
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
	panel.fields(1,2)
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
	print("DUEL ",id," ",ok)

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
	await build_room("briar",false)
	if ok: await build_room("lockdown",true)
	print("DUEL KIT ok=",ok)
	tree.quit(int(not ok))
