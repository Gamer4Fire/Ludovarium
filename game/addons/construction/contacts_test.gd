@tool
extends "res://addons/construction/gear_test.gd"
var factions=preload("res://addons/construction/civic_test.gd").new()

func room(id,lab):
	var base="depot" if lab else "glade"
	var existing=FileAccess.file_exists(studio.Location.path(id))
	studio.slug.text=id if existing else base
	expect(studio.reopen(),"load")
	var panel=studio.duel
	var ui=studio.ui
	if not existing:
		expect(studio.copy_layout(id),"copy "+studio.status.text)
		if not ok:return
		var actor="harbor:rob" if lab else "harbor:fen"
		var other="harbor:sol"
		var origin="lockdown" if lab else "briar"
		var pos={actor:Vector3(54,0,16) if lab else Vector3(17,0,13),other:Vector3(55,0,16) if lab else Vector3(18,0,13)}
		if not lab:pos["harbor:gia"]=Vector3(16,0,14)
		for n in studio.root.get_children():
			if n.get_script()==studio.Brush and n.stable_id in pos:studio.move(n,pos[n.stable_id])
		ui.selected=""
		ui.details()
		ui.controls.title.text_changed.emit("The Freight Line" if lab else "An Orchard Dispute")
		ui.selected=ui.draft.nodes.filter(func(n):return n.kind==0)[0].id
		ui.details()
		for pair in [["title","Watch the depot" if lab else "Watch the orchard"],["body","Rob has a grudge against Sol. Intervene or walk away." if lab else "Fen and the pickers are at odds. Gia will defend Sol if she sees an attack."]]:
			ui.controls[pair[0]].text_changed.emit(pair[1])
		if not lab:
			factions.panel=studio.civic
			expect(studio.civic.open(),"factions")
			for r in [[0,"orchard:watch","Watch",2],[0,"orchard:pick","Pickers",2],[1,actor,"orchard:watch",1],[1,other,"orchard:pick",1],[1,"harbor:gia","orchard:pick",1],[2,"orchard:watch","orchard:pick",-75]]:
				if not factions.rule.callv(r):expect(false,"faction "+studio.civic.note.text);return
			studio.civic.hide()
		expect(panel.open(),"roles "+studio.status.text)
		for index in [2,5]:
			panel.fields(1,index)
			panel.controls[2].select(2)
			panel.controls[7].select(1)
			expect(panel.commit(),"participant "+panel.note.text)
			if not ok:return
		var rows=[[1,id+":bystander","harbor:bea",0,600,90,origin+":strike",origin+":reply",1],[4,id+":protect",other,1,0,0]]
		if lab:
			rows.append([3,id+":grudge",actor,other,1])
		else:
			rows.append_array([[1,id+":ally","harbor:gia",2,700,135,origin+":strike",origin+":reply",2],[4,id+":guard",actor,1,0,1],[4,id+":witness","harbor:gia",1,1,1]])
		for row in rows:
			expect(panel.author(row),"add "+str(row)+" "+panel.note.text)
			if not ok:return
	else:
		if not lab:
			for n in studio.root.get_children():
				if n.get_script()==studio.Brush and n.stable_id=="harbor:gia" and n.position!=Vector3(16,0,14):
					studio.move(n,Vector3(16,0,14))
		expect(panel.open(),"review")
	var index=panel.rows.size()-1
	panel.fields(panel.rows[index][0],index)
	var old=panel.rows.duplicate(true)
	panel.controls[-1].select(1-panel.controls[-1].selected)
	expect(panel.commit(),"edit "+panel.note.text)
	panel.history().undo()
	expect(panel.rows==old,"undo")
	panel.history().redo()
	expect(panel.rows!=old,"redo")
	panel.history().undo()
	await photo(id+"-contacts")
	panel.hide()
	if not ok:return
	expect(studio.walk(),"draft "+studio.status.text)
	if not ok:return
	for j in 350:
		await tree.create_timer(.1).timeout
		if not OS.is_process_running(ui.child_pid):break
	var path=folder+"/"+id+"-draft-local.json"
	if not FileAccess.file_exists(path):expect(false,"no draft");return
	var proof=JSON.parse_string(FileAccess.get_file_as_string(path))
	expect(proof.pid==ui.child_pid and not proof.errors,"walk")
	if ok:expect(studio.publish(),"publish "+studio.status.text)
	print("CONTACTS ROOM ",id," ",ok)

func run(dock):
	studio=dock
	tree=dock.get_tree()
	folder=OS.get_environment("LUDO_RECEIPTS")
	await wait_frames(45)
	studio.canvas()
	for i in 160:
		await tree.process_frame
		if studio.ready_canvas():break
	studio.ui.show_editor()
	await wait_frames(4)
	studio.ui.hide()
	await room("copse",false)
	if ok:await room("yard",true)
	print("CONTACTS KIT ok=",ok)
	tree.quit(int(not ok))
