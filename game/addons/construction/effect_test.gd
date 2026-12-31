@tool
extends "res://addons/construction/gear_test.gd"

func integrations():
	studio.slug.text="scribe"
	expect(studio.reopen() and studio.copy_layout("customstudy"),"copy "+studio.status.text)
	if not ok: return
	capture_document("custom-original")
	panel=studio.growth
	expect(panel.open(),"open growth")
	panel.edit(panel.rows.find_custom(func(r):return r[1]=="ink:Script" and r[0]==1))
	panel.title_edit.text="Calligraphy"
	expect(panel.commit(),"custom label")
	capture_document("custom-label")
	panel.hide()
	studio.slug.text="vellum"
	expect(studio.reopen(),"open Vellum")
	var ui=studio.ui
	ui.selected="vellum:exam"
	var n=ui.find_node(ui.selected)
	ui.set_option(n,"test",5)
	ui.set_option(n,"ref","vellum:b")
	ui.details()
	var field=ui.controls["Minimum units"]
	field.text="1"
	field.text_changed.emit("1")
	expect(ui.validate() and studio.validate() and n.ref=="vellum:b" and n.test==5 and n.threshold==1,"possession "+studio.status.text)
	print("CARRYING ",ui.labels.get("vellum:b")," ",studio.status.text)
	capture_document("carrying")
	expect(studio.walk(),"carrying draft")
	for i in 200:
		await tree.create_timer(.1).timeout
		if not OS.is_process_running(ui.child_pid): break
	var path=folder+"/carrying-ui.json"
	if not FileAccess.file_exists(path): expect(false,"carrying receipt"); return
	var trial=JSON.parse_string(FileAccess.get_file_as_string(path))
	expect(trial.pid==ui.child_pid and not trial.errors,"carrying controls")

func build_example(id,lab):
	var base="beacon" if lab else "vellum"
	var stat=id+(":Interface" if lab else ":Faith")
	var pool=id+(":Shield" if lab else ":Life")
	var category=id+(":radiation" if lab else ":venom")
	var cost=id+(":Cells" if lab else ":Grace")
	var window=studio.fx
	var existing=FileAccess.file_exists(studio.Location.path(id))
	studio.slug.text=id if existing else base
	expect(studio.reopen(),"open "+studio.status.text)
	if not existing:
		expect(studio.copy_layout(id),"copy "+studio.status.text)
		if not ok: return
		studio.ui.controls.title.text_changed.emit("Quarantine Pier" if lab else "Shrine of Thorns")
		panel=studio.growth
		expect(panel.open(),"open character")
		rule(1,stat,"Neural link" if lab else "Devotion",4 if lab else 2)
		rule(2,pool,"Suit integrity" if lab else "Heartwood",50 if lab else 30)
		rule(3,pool,stat,3 if lab else 5)
		rule(2,cost,"Battery cells" if lab else "Grace",12 if lab else 18)
		panel.hide()
		expect(studio.gear.open(),"gear")
		kit([4,base+":cloth",stat,1])
		var supply=studio.gear.rows.find_custom(func(r):return r[1]==base+":bundle" and r[0]==2)
		studio.gear.fields(2,supply)
		studio.gear.controls[1].text="Medical injector" if lab else "Healing herbs"
		expect(studio.gear.commit(),"supply label")
		studio.gear.hide()
		expect(window.open(),"open effects")
		for row in [[0,category,"Ionizing radiation" if lab else "Poison"],
			[1,category,"player",5000 if lab else 2500],
			[1,category,"harbor:bea",10000],
			[2,id+":restore","Inject sealant" if lab else "Healing poultice",pool,8 if lab else 6,0,0,0,1,cost,2 if lab else 1,"",1,base+":d"],
			[3,id+":boost","Neural overclock" if lab else "Blessing of roots",stat,4 if lab else 2,240 if lab else 300,0,1 if lab else 0,1 if lab else 2,cost,4 if lab else 3,"",0,""],
			[2,id+":expose","Inspect leaking reactor" if lab else "Touch thorn shrine",pool,-12 if lab else -8,180,60,1,1,"",0,category,2,"harbor:cupboard"]]:
			var accepted=window.author(row)
			expect(accepted,str(row)+" "+window.note.text)
			if not ok:return
		window.hide()
		predicate(base+":exam",stat.get_slice(":",1),8 if lab else 4)
	if not ok: return
	for edit in [["advice","body","Activate Neural overclock before asking me to decode the signal." if lab else "Ask for the Blessing of roots in your inventory, then bring me the seal."],["start","title","Contain the breach" if lab else "Seek the thorn shrine"],["start","body","Inspect the leaking reactor beside the cupboard. Use the medical injector after exposure." if lab else "Touch the shrine beside the cupboard. Use a healing poultice after exposure."]]:
		var ui=studio.ui
		ui.selected=base+":"+edit[0]
		ui.details()
		var control=ui.controls[edit[1]]
		control.text=edit[2]
		control.text_changed.emit(edit[2])
		expect(ui.validate() and studio.validate(),"guidance "+studio.status.text)
	expect(window.open(),"reopen")
	window.fields(3,4)
	window.controls[4].value=360
	expect(window.commit(),"duration")
	window.history().undo()
	expect(window.rows[4][5]!=360,"undo")
	window.history().redo()
	expect(window.rows[4][5]==360,"redo")
	window.history().undo()
	await photo(id+"-effects")
	window.hide()
	if not ok: return
	expect(studio.walk(),"draft "+studio.status.text)
	if not ok: return
	for i in 360:
		await tree.create_timer(.1).timeout
		if not OS.is_process_running(studio.ui.child_pid): break
	var file=folder+"/"+id+"-draft-fx.json"
	if not FileAccess.file_exists(file): expect(false,"missing "+file); return
	var data=JSON.parse_string(FileAccess.get_file_as_string(file))
	expect(data.pid==studio.ui.child_pid and data.errors==[],"preview "+id)
	if ok: expect(studio.publish(),"publish "+id)
	print("EFFECT WORLD ",id," ",ok)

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
	await integrations()
	if ok: await build_example("thorns",false)
	if ok: await build_example("quarantine",true)
	print("EFFECT KIT ok=",ok)
	tree.quit(int(not ok))
