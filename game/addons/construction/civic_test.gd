@tool
extends "res://addons/construction/location_test.gd"
var panel

func rule(k,a,b,v):
	panel.current=-1
	panel.kind.select(k)
	panel.kind.item_selected.emit(k)
	if k==0:
		panel.identity.text=a
		panel.title_edit.text=b
	else:
		expect(panel.pick(panel.left,a) and panel.pick(panel.right,b),"references "+a+" "+b)
	panel.value.value=v
	if not panel.commit():
		expect(false,panel.note.text)
		return false
	return true

func create(id,lab):
	var graph=studio.ui
	studio.slug.text=id
	if FileAccess.file_exists(studio.Location.path(id)):
		expect(studio.reopen(),"reopen")
	else:
		expect(graph.begin("harbor",id),"district")
		graph.controls.title.text_changed.emit("Cinder Exchange" if lab else "Hall of Weavers")
		var who="harbor:bea"
		var group="exchange:wardens" if lab else "guild:weavers"
		var rival="exchange:salvage" if lab else "guild:dyers"
		for pair in [["outside",0],["member",1],["trusted",3]]:
			expect(graph.author(pair[0],pair[1],20+540*["outside","member","trusted"].find(pair[0]),60,{"title":pair[0].capitalize()}),"stage")
		var lines=[["join","Request station clearance" if lab else "Sign the guild roll","Welcome. Your first rank grants limited access."],["advance","Request a field badge" if lab else "Take the journeyman oath","The stores are now open to you."],["gossip","Any incident reports?","A witness identified you at the stores."],["welcome","What is this place?","We keep the pumps working." if lab else "We supply the river towns with cloth."]]
		for i in lines.size():
			var r=lines[i]
			expect(graph.author(r[0],4 if i<2 else 6,285+(i%2)*540,60+int(i/2)*320,{"who":who,"title":r[1],"body":r[2]}),"dialogue")
		for edge in [["outside","join"],["join","member"],["member","advance"],["advance","trusted"]]:
			expect(graph.link(id+":"+edge[0],id+":"+edge[1]),"connect")
		graph.draw_graph()
		expect(studio.fresh(),"new game "+graph.status.text)
		if not ok: return
		studio.tint.color=Color("495763" if lab else "b39a69")
		var x=54 if lab else 17
		studio.place("Spawn",Vector3(x,0,10))
		studio.place("harbor:cupboard",Vector3(x,0,12))
		studio.place("harbor:lin",Vector3(x-2,0,10))
		studio.place("harbor:market",Vector3(x+6,0,8))
		studio.place(who,Vector3(x+5,0,10))
		studio.place("harbor:gia",Vector3(x+9,0,16))
		for i in [-4,0,4,8]:
			studio.place("Alloy" if lab else "Plaster",Vector3(x+i,0,5))
			studio.place("Strut" if lab else "Timber",Vector3(x+i-1.9,0,5.3))
			studio.place("Canopy" if lab else "Shingles",Vector3(x+i,3.25,7))
		for i in [-4,3,9]:
			studio.place("Cargo" if lab else "library:bale",Vector3(x+i,0,13))
		studio.place("library:taxi" if lab else "library:orchard",Vector3(x-7,0,12))
		expect(studio.validate(),"placed")
		if not ok: return
		panel=studio.civic
		expect(panel.open(),"open factions")
		rule(0,group,"Wardens" if lab else "Weavers",4 if lab else 3)
		rule(0,rival,"Salvagers" if lab else "Dyers",2)
		if lab:
			rule(0,"exchange:medics","Medics",3)
			rule(1,"harbor:gia","exchange:medics",2)
		rule(1,who,group,3)
		rule(1,"harbor:lin",group,1)
		rule(2,group,rival,-100 if lab else -45)
		rule(2,rival,group,15)
		rule(3,group,group,15 if lab else 0)
		rule(4,group,group,10)
		rule(5,"harbor:cupboard",group,2)
		rule(5,"harbor:market",group,2 if lab else 1)
		rule(6,"harbor:cupboard","harbor:lin",7 if lab else 4)
		rule(7,"harbor:lin",who,-20 if lab else -7)
		rule(12,id+":join",group,1)
		rule(8,id+":advance",group,1)
		rule(9,id+":join",group,-30)
		rule(10,id+":advance",group,-20)
		rule(11,id+":gossip",who,1)
		rule(12,id+":advance",group,2)
		rule(13,id+":advance",group,5)
		rule(14,"harbor:market",group,-15)
		if not ok: return
		panel.edit(panel.rows.size()-1)
		panel.value.value=-12
		expect(panel.commit(),"change service threshold")
		panel.history().undo()
		expect(panel.rows[-1][3]==-15,"undo")
		panel.history().redo()
		expect(panel.rows[-1][3]==-12,"redo")
		print("EDIT ",id," undo redo ",ok," rows ",panel.rows.size())
		await photo(id+"-rules")
		panel.hide()
	if not ok: return
	panel=studio.civic
	expect(panel.open(),"reopen for edition")
	panel.edit(0)
	var original=panel.title_edit.text
	panel.title_edit.text=original+" Union"
	expect(panel.commit(),"rename")
	var edition=FileAccess.open(folder+"/"+id+"-rename.json",FileAccess.WRITE)
	edition.store_string(JSON.stringify({"design":studio.document(),"story":graph.draft}))
	edition.close()
	panel.history().undo()
	expect(panel.rows[0][2]==original and studio.validate(),"undo rename")
	panel.hide()
	expect(studio.walk(),"draft "+graph.status.text)
	if not ok: return
	for i in 180:
		await tree.create_timer(.1).timeout
		if not OS.is_process_running(graph.child_pid): break
	var file=folder+"/"+id+"-draft-social.json"
	if not FileAccess.file_exists(file): expect(false,"missing preview"); return
	var data=JSON.parse_string(FileAccess.get_file_as_string(file))
	expect(data.pid==graph.child_pid and data.errors==[],"draft "+id)
	if ok: expect(studio.publish(),"publish "+id)

func run(dock):
	studio=dock
	tree=studio.get_tree()
	folder=OS.get_environment("LUDO_RECEIPTS")
	await wait_frames(45)
	studio.canvas()
	for i in 160:
		await tree.process_frame
		if studio.ready_canvas(): break
	studio.ui.show_editor()
	await wait_frames(4)
	studio.ui.hide()
	await create("guildhall",false)
	if ok: await create("outpost",true)
	print("CIVIC KIT ok=",ok)
	tree.quit(int(not ok))
