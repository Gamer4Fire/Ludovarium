@tool
extends "res://addons/construction/growth_test.gd"

func predicate(id,stat,threshold):
	var ui=studio.ui
	ui.selected=id
	var n=ui.find_node(id)
	ui.set_option(n,"test",1)
	ui.set_option(n,"ref",stat)
	ui.details()
	var field=ui.controls["Minimum units"]
	field.text=str(threshold)
	field.text_changed.emit(field.text)
	expect(n.ref==stat and n.threshold==threshold and ui.validate() and studio.validate(),"typed predicate "+id+" "+studio.status.text)

func capture_document(label):
	var f=FileAccess.open(folder+"/"+label+".json",FileAccess.WRITE)
	f.store_string(JSON.stringify({"design":studio.document(),"story":studio.ui.draft}))
	f.close()

func revisions():
	studio.slug.text="scribe"
	expect(studio.reopen(),"open scribe")
	panel=studio.growth
	expect(panel.open(),"open rules")
	panel.edit(panel.rows.find_custom(func(r):return r[1]=="ink:Script" and r[0]==1))
	panel.title_edit.text="Calligraphy"
	expect(panel.commit(),"rename")
	capture_document("label-only")
	panel.history().undo()
	panel.edit(panel.rows.find_custom(func(r):return r[0]==10))
	expect(panel.erase(),"remove growth gate")
	panel.hide()
	predicate("scribe:exam","Script",3)
	if not ok: return
	capture_document("ordinary-skill")
	print("SAME SKILL ",studio.ui.labels.get("Script")," ",studio.status.text)
	expect(studio.reopen(),"discard revisions")

func kit(row):
	if not ok: return
	var accepted=studio.gear.author(row)
	expect(accepted,str(row)+" "+studio.gear.note.text)

func assemble(id,lab):
	var graph=studio.ui
	studio.slug.text=id
	if FileAccess.file_exists(studio.Location.path(id)):
		expect(studio.reopen(),"reopen")
	else:
		expect(graph.begin("harbor",id),"district")
		graph.controls.title.text_changed.emit("Signal Watch" if lab else "The Herald's Office")
		var who="harbor:lin"
		expect(graph.author("start",0,20,60,{"title":"Find the field equipment"}),"start")
		expect(graph.author("finish",3,620,60,{"title":"Clearance granted"}),"finish")
		expect(graph.author("exam",4,320,60,{"title":"Resolve the distress signal" if lab else "Interpret the royal seal","body":"Dispatch received.","who":who}),"gate")
		expect(graph.author("advice",6,320,380,{"title":"What do I need?","body":"Wear the decoder visor." if lab else "Wear the herald's cuirass.","who":who}),"advice")
		for pair in [["start","exam"],["exam","finish"]]: expect(graph.link(id+":"+pair[0],id+":"+pair[1]),"edge")
		graph.draw_graph()
		expect(studio.fresh(),"fresh")
		if not ok: return
		var x=54 if lab else 17
		studio.tint.color=Color("506070" if lab else "c9aa72")
		studio.place("Spawn",Vector3(x,0,10))
		studio.place(who,Vector3(x+1,0,8))
		studio.place("harbor:market",Vector3(x+2,0,6))
		studio.place("harbor:bea",Vector3(x-3,0,9))
		studio.place("harbor:cupboard",Vector3(x-4,0,10))
		for i in [-4,0,4]:
			studio.place("Alloy" if lab else "Plaster",Vector3(x+i,0,4))
			studio.place("Strut" if lab else "Timber",Vector3(x+i-1.9,0,4.3))
			studio.place("Canopy" if lab else "Shingles",Vector3(x+i,3.25,6))
		studio.place("library:taxi" if lab else "library:orchard",Vector3(x-7,0,11))
		expect(studio.validate(),"layout "+studio.status.text)
		if not ok: return
		panel=studio.growth
		expect(panel.open(),"stats")
		rule(1,id+":Reading","Signal analysis" if lab else "Heraldry",1)
		panel.hide()
		expect(studio.gear.open(),"items")
		var p=id+":anatomy"
		var body=id+":coat"
		var extra=id+":outer"
		var head=id+":head"
		var seal=id+":seal"
		var top=id+":shell"
		var bottom=id+":cloth"
		kit([0,p,"Field crew" if lab else "Courtiers",3])
		kit([1,body,p,0,0,0,"B-chest"])
		kit([1,extra,p,0,1,0,"B-chest"])
		kit([1,head,p,1,0,1,"B-head"])
		kit([1,seal,p,2,0,0,"B-hips"])
		for person in ["player",who]: kit([6,person,p])
		kit([2,bottom,"Sealed undersuit" if lab else "Dyed wool coat",650,3,1,1,"df652d" if lab else "184c77"])
		kit([2,top,"Decoder visor" if lab else "Herald's cuirass",1250 if lab else 3400,6,1,5 if lab else 2,"40c4d9" if lab else "c99039"])
		kit([2,id+":other","Air supply" if lab else "Velvet hood",400,2,1,4 if lab else 3,"d1aa24" if lab else "893546"])
		kit([2,id+":bundle","Seals",25,1,1000000,0,"787878"])
		kit([3,bottom,body])
		kit([3,top,head if lab else extra])
		if not lab: kit([3,top,seal])
		kit([3,id+":other",extra if lab else head])
		kit([4,bottom,"sheet:Might",2])
		kit([4,top,id+":Reading",2])
		kit([7,top,"sheet:Will",4])
		kit([5,id+":a",bottom,"player",1,9135,0])
		kit([5,id+":b",top,"player",1,8050,0])
		kit([5,id+":c",top,"player",1,6150,0])
		kit([5,id+":d",id+":bundle","player",6,10000,0])
		kit([5,id+":e",id+":other",who,1,9500,1])
		kit([5,id+":f",bottom,who,1,8750,1])
		if not ok: return
		studio.gear.hide()
		predicate(id+":exam","Reading",3)
	if not ok: return
	var window=studio.gear
	expect(window.open(),"edit")
	var pos=window.rows.find_custom(func(r):return r[0]==5 and r[1]==id+":b")
	window.fields(5,pos)
	window.controls[-1].select(1)
	expect(window.commit() and window.model.views.player.stats.Reading==3,"modifier preview")
	window.history().undo()
	expect(window.model.views.player.stats.Reading==1,"undo")
	window.history().redo()
	expect(window.model.views.player.stats.Reading==3,"redo")
	await photo(id+"-equipment")
	window.history().undo()
	window.hide()
	print("EQUIPMENT EDIT ",id," ",ok)
	if not ok: return
	expect(studio.walk(),"draft "+graph.status.text)
	if not ok: return
	for i in 240:
		await tree.create_timer(.1).timeout
		if not OS.is_process_running(graph.child_pid): break
	var file=folder+"/"+id+"-draft-gear.json"
	if not FileAccess.file_exists(file): expect(false,"missing preview"); return
	var data=JSON.parse_string(FileAccess.get_file_as_string(file))
	expect(data.pid==graph.child_pid and data.errors==[],"preview "+id)
	if ok: expect(studio.publish(),"publish "+id)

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
	revisions()
	if ok: await assemble("vellum",false)
	if ok: await assemble("beacon",true)
	print("GEAR KIT ok=",ok)
	tree.quit(int(not ok))
