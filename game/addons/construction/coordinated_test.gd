@tool
extends RefCounted
var ui
var ok=true
var owner
var world
var game
var extra
var solo

func expect(v,msg):
	if not v:
		ok=false
		printerr("FAIL ",msg," ",ui.status.text)

func stage(k,kind,x,y,title,body):
	expect(ui.author(k,kind,x,y,{"title":title,"body":body}),k)

func topic(k,src,dst,x,y,title,body,check=0,ref="",minimum=0,amount=0,who=""):
	var person=who if who else owner
	var effect=1 if amount else 0
	if game=="toll" and k=="finish": effect=2
	var n={"who":person,"title":title,"body":body,"test":check,"ref":ref,"threshold":minimum,
		"amount":amount,"effect":effect,"target":["",person,"fairwater:road_0_1"][effect]}
	expect(ui.author(k,4,x,y,n),k)
	var ns=ui.scope+":"
	expect(ui.link(ns+src,ns+k) and ui.link(ns+k,ns+dst),"wire "+k)

func quest(key,title):
	ui.quest_field.text=key
	ui.buttons["+ Quest"].pressed.emit()
	expect(ui.scope==key,"new "+key)
	ui.controls.title.text_changed.emit(title)

func design(fantasy):
	game="toll" if fantasy else "flux"
	world="fairwater" if fantasy else "vale"
	extra="ferry" if fantasy else "array"
	solo="verse" if fantasy else "tuning"
	owner="fairwater:post1" if fantasy else "vale:iris"
	var path="res://stories/"+game+".json"
	var baseline={}
	if FileAccess.file_exists(path):
		for i in ui.document.item_count:
			if ui.document.get_item_text(i)==game: ui.document.select(i)
		expect(ui.open_file(),"open existing")
		baseline=ui.saved.duplicate()
	expect(ui.begin(world,game),"open world")
	ui.saved=baseline
	ui.controls.title.text_changed.emit("The Ash Toll" if fantasy else "Flux Salvage")
	stage("offer",0,30,60,"The sealed road" if fantasy else "Below the relay","Speak to Len in Windward." if fantasy else "Find Iris in Millwater.")
	stage("active",1,620,60,"A witness on the road" if fantasy else "Tune the meter","Find Fran on the southern road to Wick, or wait for her return." if fantasy else "Show Iris your survey meter. Take it out of your locker first.")
	stage("end",3,1260,60,"Toll lifted" if fantasy else "Instrument certified","The east road is open." if fantasy else "Iris pays four scrip for the calibration.")
	topic("accept","offer","active",300,52,"Who keeps the road shut?" if fantasy else "What broke below the relay?","Fran carries the warden's release." if fantasy else "Calibrate your survey meter for me. Four scrip.")
	topic("finish","active","end",910,52,"Read Pia's release." if fantasy else "Let me calibrate the meter.","I know her seal. Go east freely." if fantasy else "The needle holds. Here is your pay.",4 if fantasy else 5,"fairwater:post2" if fantasy else "vale:token",70 if fantasy else 1,0 if fantasy else 4,"fairwater:courier2" if fantasy else owner)
	expect(ui.author("gossip",6,30,680,{"title":"How is the river?" if fantasy else "Any weather coming?","body":"The herons walked across it yesterday." if fantasy else "Red dust by morning. Cover the vents.","who":owner}),"chat")
	quest(extra,"Ferry at Dawn" if fantasy else "The Listening Array")
	stage("offer",0,30,305,"A second commission","Speak to the keeper.")
	stage("active",1,620,305,"Present the release" if fantasy else "Share your readings","Finish the road release first, then return to Len." if fantasy else "Finish the meter calibration, then ask Iris to share your data.")
	stage("end",3,1260,305,"Passage promised" if fantasy else "Broadcast complete","Your second commission is complete.")
	topic("accept","offer","active",300,300,"Can I book a crossing?" if fantasy else "Need a second survey?","Bring the road release." if fantasy else "Bring the same survey meter. I need the readings.",1 if fantasy else 5,"Trade" if fantasy else "vale:token",1)
	topic("finish","active","end",910,300,"Show the road release." if fantasy else "Send the certified readings.","Two places on the ferry are yours." if fantasy else "All stations received it. Two more scrip.",0,"",0,0 if fantasy else 2)
	ui.draw_graph()
	ui.focus(extra+":finish",true)
	ui.controls.test.item_selected.emit(6)
	var refs=ui.draft.nodes.filter(func(n): return n.kind in [4,5] and n.id!=extra+":finish")
	var index=refs.map(func(n): return n.id).find(game+":finish")
	ui.controls.ref.item_selected.emit(index)
	expect(ui.validate(),"cross quest")
	ui.buttons.Undo.pressed.emit()
	expect(not ui.validate(),"missing dependency")
	ui.buttons.Redo.pressed.emit()
	expect(ui.validate(),"restored link")
	quest(solo,"A River Rhyme" if fantasy else "Radio Check")
	stage("offer",0,30,515,"Local news","A separate favour.")
	stage("end",3,620,515,"A recorded rhyme" if fantasy else "Radio checked","You helped without accepting either commission.")
	topic("finish","offer","end",300,520,"Teach me a river rhyme." if fantasy else "Test the spare radio.","Three little eels in a ferryman's hat." if fantasy else "Five by five. Good work.",2,"Endurance" if fantasy else "Grit",4)
	ui.draw_graph()
	expect(ui.validate(),"three quests")
	if not ok: return
	expect(ui.publish(),"publish")
	var disk=FileAccess.get_sha256(path)
	ui.focus(game+":accept",false)
	ui.controls.body.text_changed.emit("UNPUBLISHED "+game)
	expect(ui.play(),"draft")
	ui.jump(owner)
	ui.try_action(game+":accept")
	ui.try_action(extra+":accept")
	expect(ui.model.stages()[0]==game+":active" and ui.model.stages()[1]==extra+":active","concurrent")
	ui.buttons.Reset.pressed.emit()
	ui.controls.stage.item_selected.emit(4)
	ui.jump(owner)
	ui.controls["Trade" if fantasy else "Repair"].text_changed.emit("9")
	if not fantasy: ui.buttons["vale:supply   /   player"].pressed.emit()
	else: ui.buttons["Buy meal at spawn"].pressed.emit()
	expect(ui.walk(),"walk")
	for i in 200:
		await ui.get_tree().create_timer(.1).timeout
		if not OS.is_process_running(ui.child_pid): break
	var receipt=OS.get_environment("LUDO_RECEIPTS")+"/"+game+"-walk.json"
	expect(FileAccess.file_exists(receipt) and JSON.parse_string(FileAccess.get_file_as_string(receipt)).pid==ui.child_pid and FileAccess.get_sha256(path)==disk,"child and unchanged publication")
	print("KIT WALK ",game," ",ok)
	ui.leave()
	ui.buttons.Undo.pressed.emit()
	ui.graph.zoom=.6
	ui.graph.scroll_offset=Vector2(-20,-60)
	ui.focus(extra+":finish",false)

func run(kit):
	ui=kit.story_editor
	ui.show_editor()
	for i in 8: await kit.get_tree().process_frame
	for i in ui.document.item_count:
		if ui.document.get_item_text(i)=="deadband": ui.document.select(i)
	expect(ui.open_file(),"Deadband")
	ui.focus("deadband:bell",false)
	ui.controls.test.item_selected.emit(6)
	ui.set_option(ui.find_node("deadband:bell"),"ref","deadband:bargain")
	expect(not ui.validate() and ui.status.text.contains("deadband:bell") and ui.status.text.contains("deadband:bargain"),"dependency cycle")
	print("DEADLOCK ",ui.status.text)
	ui.graph.zoom=.62
	ui.graph.scroll_offset=Vector2(90,-50)
	for i in 6: await kit.get_tree().process_frame
	RenderingServer.force_draw()
	ui.get_texture().get_image().save_png(OS.get_environment("LUDO_RECEIPTS")+"/blocked.png")
	if ok: await design(false)
	if ok: await design(true)
	for i in 8: await kit.get_tree().process_frame
	RenderingServer.force_draw()
	ui.get_texture().get_image().save_png(OS.get_environment("LUDO_RECEIPTS")+"/quests.png")
	ui.hide()
	print("COORDINATED KIT ok=",ok)
	kit.get_tree().quit(int(not ok))
