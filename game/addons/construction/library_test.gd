@tool
extends RefCounted
var ok=true
var ui
var tree
var folder
var panel
var helper=preload("res://addons/construction/location_test.gd").new()

func expect(value,label):
	if not value:
		printerr("FAIL ",label," / ",ui.status.text," / ",panel.info.text)
		ok=false

func admit(id,file,kind,unit=1000):
	panel.key.text="library:"+id
	panel.path.text="res://private/"+file+".glb"
	panel.category.select(panel.Assets.TYPES.find(kind))
	panel.unit.value=unit
	panel.rights.text="Private review / "+("Kevin Iglesias - Human Animations" if kind=="Resident" else "Synty Studios / "+("Farm" if id in ["apple","orchard","bale","silo","fence","tower"] else "City"))
	var result=panel.commit()
	print("ADMIT ",id," ",result," ",panel.info.text)
	if result: print(JSON.stringify(panel.db.entries[panel.key.text]))
	return result

func library():
	for id in ["apple","orchard","bale","silo","tower","fence","taxi","bin","shop","palm","bench","hydrant","worker"]:
		var kind="Prop"
		if id in ["apple","bin"]: kind="Container"
		if id in ["orchard","palm"]: kind="Scenery"
		if id in ["silo","fence","tower","shop"]: kind="Module"
		if id=="worker": kind="Resident"
		var source="Walker" if id=="worker" else id+"A"
		expect(admit(id,source,kind,100000 if id in ["palm","shop","hydrant","bin","bench"] else 1000),id)
	panel.popup_centered()
	panel.filter.text_changed.emit("taxi")
	expect(panel.list.item_count==1,"search taxi")
	panel.filter.text_changed.emit("")
	expect(panel.list.item_count>=13,"all definitions")
	for i in panel.list.item_count:
		if panel.list.get_item_metadata(i)=="library:taxi":
			panel.list.select(i)
			panel.list.item_selected.emit(i)
	await helper.photo("library")
	panel.hide()

func run(studio):
	ui=studio
	panel=ui.assets_panel
	tree=studio.get_tree()
	folder=OS.get_environment("LUDO_RECEIPTS")
	helper.studio=studio
	helper.tree=tree
	helper.folder=folder
	await helper.wait_frames(60)
	ui.canvas()
	for i in 160:
		await tree.process_frame
		if ui.ready_canvas(): break
	ui.ui.show_editor()
	await helper.wait_frames(4)
	ui.ui.hide()
	ui.step.value=.1
	await library()
	if ok:
		await location("windfall",true)
	if ok:
		await location("lastmile",false)
	if ok: revision()
	print("ASSETS ok=",ok)
	tree.quit(int(not ok))

func location(id,farm):
	var graph=ui.ui
	var path=ui.Location.path(id)
	ui.slug.text=id
	if FileAccess.file_exists(path):
		expect(ui.reopen(),"reopen "+id)
		if not ok: return
	else:
		expect(graph.begin("harbor",id),"story")
		graph.controls.title.text_changed.emit("Windfall Orchard" if farm else "Last Mile Depot")
		expect(graph.author("outside",0,10,70,{"title":"Request permission"}),"start")
		expect(graph.author("inside",3,680,70,{"title":"Manifest signed"}),"end")
		expect(graph.author("pass",4,330,60,{"title":"May I inspect today's harvest?" if farm else "Is the terminal ready?","body":"Help yourself to the windfalls." if farm else "The keys are in the bins.","who":"harbor:bea"}),"reply")
		expect(graph.link(id+":outside",id+":pass") and graph.link(id+":pass",id+":inside"),"connections")
		graph.draw_graph()
		expect(ui.fresh(),"begin")
		if not ok: return
		ui.tint.color=Color("a7ad56" if farm else "525663")
		await helper.wait_frames(4)
		var cam=ui.camera()
		var initial=cam.global_transform
		cam.position=Vector3(28,23,34)
		cam.look_at(Vector3(24,0,11))
		helper.click("Spawn",24,18)
		helper.click("harbor:lin",17,19)
		var door=helper.click("Door",24,10)
		helper.inspect(door,"unlock_after",id+":pass")
		var worker=helper.click("library:worker",22,14)
		helper.inspect(worker,"display_name","Rose" if farm else "Pax")
		var parts=[["silo",16,5,0],["tower",30,10,0],["fence",21.6,10,0],["fence",26.4,10,0],["bale",19,13,27],["bale",18,15,27],["orchard",27,13,45],["orchard",20,9,12],["orchard",30,5,0],["orchard",24,4,55],["orchard",27,6,22],["orchard",14,13,70],["fence",18,10,0],["fence",30,15,90]] if farm else [["shop",17,6,180],["shop",23,5,180],["shop",30,5,180],["taxi",18,13,32],["taxi",30,11,81],["bench",21,10,0],["bench",27,10,0],["palm",27,13,0],["palm",21,12,55],["hydrant",26,16,0],["hydrant",22,10,0],["palm",19,6,20],["palm",32,5,0]]
		for part in parts:
			var n=helper.click("library:"+part[0],part[1],part[2])
			helper.inspect(n,"rotation",Vector3.UP*deg_to_rad(part[3]))
		for x in [21,27]:
			var box=helper.click("library:apple" if farm else "library:bin",x,16)
			helper.inspect(box,"unlock_after",id+":pass")
			if x==21: helper.inspect(box,"tint",Color("ffd7ab"))
		cam.global_transform=initial
		expect(ui.validate(),"placements "+id)
		if not ok: return
		graph.set_option(graph.find_node(id+":pass"),"who",worker.stable_id)
		expect(ui.validate(),"actor binding")
		if not ok: return
		ui.select_node(worker)
		ui.focus()
		await helper.photo(id+"-editor")
	for node in ui.root.get_children():
		if node.get_script()==ui.Brush and node.asset=="library:worker":
			helper.inspect(node,"routine_template",node.routines[0 if farm else -1])
	if not farm:
		for node in ui.root.get_children():
			if node.get_script()==ui.Brush and node.asset=="library:shop": helper.inspect(node,"rotation",Vector3.ZERO)
	# Walk a private edit before the first publication.
	var prop=ui.root.get_children().filter(func(n):return n.get_script()==ui.Brush and n.asset in ["library:bale","library:taxi"])[0]
	var old=prop.position
	ui.move(prop,old+Vector3(.1,0,0))
	expect(ui.walk(),"walk "+graph.status.text)
	if not ok: return
	for i in 250:
		await tree.create_timer(.1).timeout
		if not OS.is_process_running(graph.child_pid): break
	var proof=folder+"/"+id+"-draft.json"
	var receipt=JSON.parse_string(FileAccess.get_file_as_string(proof)) if FileAccess.file_exists(proof) else {}
	expect(receipt.get("pid")==graph.child_pid and receipt.get("reset",false) and receipt.get("errors")==[],"draft "+id)
	if not ok: return
	ui.move(prop,old)
	expect(ui.publish(),"publish "+id)
	print("PUBLISHED ",id," ",ui.status.text)

func revision():
	var path=ui.Location.path("windfall")
	var before=FileAccess.get_sha256(path)
	var id="library:apple"
	var first=panel.db.entries[id].hash
	expect(not admit("apple","towerA","Container"),"reject incompatible")
	expect(panel.db.entries[id].hash==first,"rollback refusal")
	expect(admit("apple","appleB","Container"),"revision")
	var second=panel.db.entries[id].hash
	expect(second!=first and panel.rollback() and panel.db.entries[id].hash==first,"rollback")
	expect(admit("apple","appleB","Container") and panel.db.entries[id].hash==second,"reapply")
	expect(FileAccess.get_sha256(path)==before,"byte stable placements")
	ui.slug.text="windfall"
	expect(ui.reopen(),"read revised")
	print("REVISION ",first," -> ",second," location=",before," rollback and reapply ",ok)
