@tool
extends "res://addons/construction/location_test.gd"
var panel

func rule(k,a,b,v):
	panel.current=-1
	panel.kind.select(k)
	panel.kind.item_selected.emit(k)
	if k in panel.Growth.DEFS:
		panel.identity.text=a
		panel.title_edit.text=b
	else:
		expect(panel.pick(panel.left,a) and (not panel.Growth.RIGHT[k] or panel.pick(panel.right,b)),"references "+a+" "+b)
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
		graph.controls.title.text_changed.emit("Echo Station" if lab else "Archive of Ash")
		var who="harbor:bea"
		for pair in [["outside",0],["member",1],["trusted",3]]:
			expect(graph.author(pair[0],pair[1],20+540*["outside","member","trusted"].find(pair[0]),60,{"title":pair[0].capitalize()}),"stage")
		var topics=[["contract","Report the emergency frequency","300 XP. Pick two specializations."],["exam","Decode the lost dispatch","The relay is online. You have my clearance."],["first","Buy receiver training (1 point)","Your receiver picks up the weak signal."],["second","Buy cipher analysis (2 points)","You can now decode the dispatch."]] if lab else [["contract","Deliver the signed letter","Two coins for delivery. Try copying glyphs and take a lesson."],["exam","Translate the sealed manuscript","Your translation earns a seat in the archive."],["first","Copy a glyph (1 focus)","Two copies improve your script."],["second","Take a lesson (2 coins)","Your script improves."]]
		for i in topics.size():
			var r=topics[i]
			var fields={"who":who,"title":r[1],"body":r[2]}
			if not lab and i==0: fields.merge({"effect":1,"amount":2,"target":who})
			expect(graph.author(r[0],4 if i<2 else 6,285+(i%2)*540,60+int(i/2)*320,fields),"dialogue")
		for edge in [["outside","contract"],["contract","member"],["member","exam"],["exam","trusted"]]:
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
		panel=studio.growth
		expect(panel.open(),"open")
		if lab:
			rule(4,"relay:clearance","Clearance",100)
			rule(5,"relay:clearance","",4)
			rule(6,"relay:clearance","",1)
			rule(7,id+":contract","relay:clearance",300)
			rule(8,"relay:receiver","Receiver",1)
			rule(8,"relay:cipher","Cipher analysis",2)
			rule(10,"relay:receiver","relay:clearance",2)
			rule(10,"relay:cipher","relay:receiver",1)
			rule(9,"relay:receiver","sheet:Lore",1)
			rule(9,"relay:cipher","sheet:Lore",1)
			rule(15,id+":first","relay:receiver",1)
			rule(15,id+":second","relay:cipher",1)
			rule(10,id+":exam","relay:cipher",1)
			rule(10,id+":exam","sheet:Lore",5)
		else:
			rule(0,"ink:Insight","Insight",3)
			rule(1,"ink:Script","Script",1)
			rule(2,"ink:Focus","Focus",4)
			rule(3,"ink:Focus","ink:Insight",2)
			rule(3,"ink:Focus","ink:Script",1)
			rule(14,"ink:Script","",3)
			rule(11,id+":first","ink:Script",2)
			rule(13,id+":first","ink:Focus",1)
			rule(12,id+":second","ink:Script",2)
			rule(10,id+":exam","ink:Script",3)
		if not ok: return
		var original=panel.rows[-1][3]
		panel.edit(panel.rows.size()-1)
		panel.value.value=original-1
		expect(panel.commit(),"edit")
		panel.history().undo()
		expect(panel.rows[-1][3]==original,"undo")
		panel.history().redo()
		expect(panel.rows[-1][3]==original-1,"redo")
		panel.history().undo()
		print("GROWTH EDIT ",id," undo redo ",ok," ",panel.preview.text)
		await photo(id+"-rules")
		panel.hide()
	if not ok: return
	panel=studio.growth
	expect(panel.open(),"settings preview")
	var before=panel.rows.duplicate(true)
	await photo(id+"-overview")
	if lab:
		rule(13,id+":second","sheet:Mana",2)
	else:
		panel.edit(panel.rows.find_custom(func(r):return r[0]==13))
		expect(panel.erase(),"remove cost")
		panel.edit(panel.rows.find_custom(func(r):return r[0]==11))
		panel.value.value=300
		expect(panel.commit(),"long practice curve")
	var fixture=FileAccess.open(folder+"/"+id+"-variant.json",FileAccess.WRITE)
	fixture.store_string(JSON.stringify({"design":studio.document(),"story":graph.draft}))
	fixture.close()
	panel.history().undo()
	if not lab: panel.history().undo()
	expect(panel.rows==before and studio.validate(),"restore unchanged settings")
	panel.hide()
	print("TEMPORARY EDIT ",id," restored=",ok)
	expect(studio.walk(),"draft "+graph.status.text)
	if not ok: return
	for i in 180:
		await tree.create_timer(.1).timeout
		if not OS.is_process_running(graph.child_pid): break
	var file=folder+"/"+id+"-draft-growth.json"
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
	studio.slug.text="guildhall"
	expect(studio.reopen(),"guildhall")
	panel=studio.civic
	expect(panel.open(),"factions")
	panel.kind.select(8)
	panel.kind.item_selected.emit(8)
	expect(panel.pick(panel.left,"guildhall:join") and panel.pick(panel.right,"guild:weavers"),"rank rule")
	panel.value.value=1
	expect(not panel.commit() and "guildhall:join" in panel.note.text and "guild:weavers" in panel.note.text,"dependency feedback")
	print("KIT BLOCK ",panel.note.text)
	await photo("rank-cycle")
	panel.hide()
	await create("scribe",false)
	if ok: await create("signal",true)
	print("GROWTH KIT ok=",ok)
	tree.quit(int(not ok))
