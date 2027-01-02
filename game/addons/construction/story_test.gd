@tool
extends RefCounted
# Repeatable Kit authoring demonstration. Uses editor records and typed ports.
var ui
var ok=true
var ns=""
var town=""
var speaker=""
func expect(value,label):
	if not value:
		printerr("FAIL ",label," ",ui.status.text)
		ok=false

func id(k): return ns+":"+k
func place(k): return town+":"+k

func stage(key,kind,x,y,title,text):
	expect(ui.author(key,kind,x,y,{"title":title,"body":text}),key)

func beat(key,src,dst,x,y,who,title,text,test=0,ref="",minimum=0,mark=0,effect=0,amount=0):
	var person=place(who)
	var target=[ "",person,place("road_0_1") ][effect]
	expect(ui.author(key,5 if key=="survey" else 4,x,y,{"title":title,"body":text,"who":person,"test":test,"ref":ref,"threshold":minimum,"mark":mark,"effect":effect,"amount":amount,"target":target}),key)
	expect(ui.link(id(src),id(key)) and ui.link(id(key),id(dst)),"connect "+key)

func design(fantasy):
	ns="reedlight" if fantasy else "deadband"
	town="fairwater" if fantasy else "vale"
	speaker="post1" if fantasy else "iris"
	var baseline={}
	if FileAccess.file_exists("res://stories/"+ns+".json"):
		for i in ui.document.item_count:
			if ui.document.get_item_text(i)==ns: ui.document.select(i)
		expect(ui.open_file(),"reopen")
		baseline=ui.saved.duplicate()
	expect(ui.begin(town,ns),"world")
	ui.saved=baseline
	if fantasy:
		ui.draft.title="The Last Reedlight"
		stage("rumour",0,40,340,"A lantern in daylight","Ask Len at Windward why the road east is barred.")
		stage("proof",1,600,340,"Two halves of a ward","Ring the bell with Len. Follow the south road to Wick and visit the bed just east of its plaza.")
		stage("broken",2,1180,680,"The watch refuses","Len wants a pledge. Ask for another hearing.")
		stage("pass",3,1750,120,"An open causeway","The watch has lifted the east barrier. Walk to Fairwater.")
		stage("vow",3,1750,450,"Keeper of the flame","The road stays sealed. The lantern passes to the next keeper.")
		beat("discover","rumour","proof",315,325,speaker,"Why light a lamp at noon?","The marsh forgot the sun. Bring me the sound of a bell and the colour of a dream.")
		beat("bell","proof","proof",385,40,speaker,"Let me ring the silver bell.","A clean note. Even the reeds turn to listen.",2,"Endurance",5,1)
		beat("survey","proof","proof",690,40,"town3.bed","Read the dream at the bedside","The coverlet is sewn with blue fire.",0,"",0,1)
		beat("witness","proof","proof",350,610,"courier2","Can Pia vouch for the ward?","I trust Pia with my life. She marked the wick herself.",4,place("post2"),70,2)
		beat("false","proof","proof",60,620,speaker,"Tell me Pia's secret name.","I never heard it.",3,place("post2"),1,2)
		beat("bargain","proof","pass",1030,100,speaker,"Trade the dream for passage.","A fair price. Take the eastern causeway.",1,"Trade",1,0,2)
		beat("keep","proof","vow",1050,330,speaker,"I will guard the light instead.","Then keep it burning until the frost.",6,id("bell"),1)
		beat("bluff","proof","broken",700,665,speaker,"The duke demands passage!","The duke is a heron. Try again.")
		beat("repair","broken","proof",960,920,speaker,"Forgive me. I will speak plainly.","We all lose our way in the reeds.")
	else:
		ui.draft.title="Deadband Nine"
		stage("rumour",0,35,260,"Static at the well","Find Iris near the west workshops. Ask about the signal.")
		stage("proof",1,620,255,"Trace the dead relay","Check the meter with Iris and inspect the cache by the south wall at x26. Otto knows the station.")
		stage("broken",2,1210,590,"Locked out","The relay rejects the override. Ask Iris for the reset code.")
		stage("pass",3,1490,60,"A voice beyond the dust","The emergency channel is live. Iris pays two scrip.")
		stage("vow",3,1490,345,"Quiet hours","The repeater is off. Iris pays one scrip for the spare parts.")
		beat("discover","rumour","proof",320,275,speaker,"Who is calling on channel nine?","Same three words every night. Bring your meter and check the fuse cache.")
		beat("bell","proof","proof",300,30,speaker,"Calibrate my survey meter.","It reads a buried carrier. Good.",5,place("token"),1,1)
		beat("survey","proof","proof",610,30,"chest","Inspect the fuse cache","The relay fuse has been reversed.",0,"",0,1)
		beat("witness","proof","proof",315,560,"otto","Have you seen the archive?","The original channel code is stamped on the door.",3,place("archive"),1,2)
		beat("false","proof","proof",38,565,speaker,"Can I decrypt it by ear?","Too much static.",2,"Focus",8,2)
		beat("bargain","proof","pass",990,70,speaker,"Two scrip to fix the receiver.","Agreed. Listen! They made it across the flats.",1,"Repair",6,0,1,2)
		beat("keep","proof","vow",990,300,speaker,"Strip it for parts instead.","Silence at last. Take a scrip.",2,"Grit",8,0,1,1)
		beat("bluff","proof","broken",680,550,speaker,"Force a manual override.","That siren means we have one more try.")
		beat("repair","broken","proof",925,835,speaker,"Read me the reset sequence.","Nine. Zero. Nine. Breathe.")
	ui.draw_graph()
	expect(ui.validate(),"validate")
	ui.focus(id("bargain"),false)
	var n=ui.find_node(id("bargain"))
	var edit=ui.controls["Minimum units"]
	var old=n.threshold
	for bad in ["2.5","1e2","-2","999999999999999999999","9.00000000000000001"]:
		edit.text=bad
		edit.text_changed.emit(bad)
		expect(n.threshold==old and edit.text==str(old),"paste "+bad)
	var count=ui.graph.get_connection_list().size()
	var a=ui.graph.get_node("card1")
	var b=ui.graph.get_node("card10")
	ui.graph.disconnection_request.emit(a.name,0,b.name,0)
	expect(not ui.validate(),"disconnect")
	ui.graph.connection_request.emit(a.name,0,b.name,0)
	expect(ui.validate() and ui.graph.get_connection_list().size()==count,"reconnect")
	var card=ui.graph.get_node("card1")
	var original=card.position_offset
	card.position_offset+=Vector2(12,8)
	card.dragged.emit(original,card.position_offset)
	ui.buttons.Undo.pressed.emit()
	expect(ui.find_node(id("proof")).x==int(original.x),"undo drag")
	ui.buttons.Redo.pressed.emit()
	expect(ui.find_node(id("proof")).x==int(original.x)+12,"redo drag")
	var condition=ui.controls.test
	condition.select(2)
	condition.item_selected.emit(2)
	expect(ui.find_node(id("bargain")).test==2,"typed selector")
	ui.buttons.Undo.pressed.emit()
	ui.focus(id("bargain"),false)
	ui.controls.body.text_changed.emit("Temporary draft line")
	expect(ui.play(),"unsaved")
	ui.jump(place(speaker))
	ui.try_action(id("discover"))
	expect(ui.model.stage().id==id("proof"),"preview")
	ui.try_action(id("bell"))
	ui.jump(place("town3.bed" if fantasy else "chest"))
	expect(ui.model.done(id("survey")),"visit")
	ui.jump(place(speaker))
	ui.try_action(id("bargain"))
	expect(ui.model.stage().id==id("pass"),"effect")
	expect(ui.model.note=="Temporary draft line","unsaved line")
	ui.buttons["+10 s"].pressed.emit()
	expect(ui.sim.state.tick==600,"advance")
	ui.buttons.Reset.pressed.emit()
	expect(not ui.model.core.journal() and ui.sim.state.tick==0,"reset")
	ui.controls.stage.item_selected.emit(1)
	expect(ui.model.stage().id==id("proof"),"seed stage")
	var stat="Trade" if fantasy else "Repair"
	ui.controls[stat].text_changed.emit("7")
	expect(ui.sim.state.rpg.actors.player.stats[stat]==7,"stat")
	if not fantasy:
		ui.buttons["vale:token   /   player"].pressed.emit()
		expect(ui.sim.state.rpg.stacks["vale:token"].bag=="vale:locker","inventory")
	ui.buttons.Run.pressed.emit()
	ui.buttons.Pause.pressed.emit()
	expect(ui.paused,"pause")
	ui.leave()
	ui.buttons.Undo.pressed.emit()
	expect(ui.find_node(id("bargain")).body!="Temporary draft line","undo preview text")
	if ok: expect(ui.publish(),"publish")
	print("STUDIO ",ns," ports=",count," undo, redo, paste, preview, reset, publish=",ok)

func run(kit):
	ui=kit.story_editor
	ui.show_editor()
	for i in 12: await kit.get_tree().process_frame
	design(false)
	if ok: design(true)
	if ok:
		ui.graph.zoom=0.55
		ui.focus(id("bargain"),false)
		ui.graph.scroll_offset=Vector2(-10,-10)
		for i in 12: await kit.get_tree().process_frame
		RenderingServer.force_draw()
		ui.get_texture().get_image().save_png(ProjectSettings.globalize_path(("res://../results/m12c/stories.png" if OS.has_environment("LUDO_M12C") else "res://../results/m12b/stories.png" if OS.has_environment("LUDO_M12B") else "res://../results/m12a/stories.png" if OS.has_environment("LUDO_M12A") else "res://../results/m11e/stories.png" if OS.has_environment("LUDO_M11E") else "res://../results/m11d/stories.png" if OS.has_environment("LUDO_M11D") else "res://../results/m11c/stories.png" if OS.has_environment("LUDO_M11C") else "res://../results/m11b/stories.png" if OS.has_environment("LUDO_M11B") else "res://../results/m11a/stories.png" if OS.has_environment("LUDO_M11A") else "res://../results/m10c/stories.png" if OS.has_environment("LUDO_M10C") else "res://../results/m10b/stories.png" if OS.has_environment("LUDO_M10B") else "res://../results/m10a/stories.png" if OS.has_environment("LUDO_M10A") else "res://../results/m09b/stories.png" if OS.has_environment("LUDO_M09B") else "res://../results/m09a/stories.png" if OS.has_environment("LUDO_M09A") else "res://../results/m08e/stories.png" if OS.has_environment("LUDO_M08E") else "res://../results/m08d/stories.png" if OS.has_environment("LUDO_M08D") else "res://../results/m08c/stories.png" if OS.has_environment("LUDO_M08C") else "res://../results/m08b/stories.png" if OS.has_environment("LUDO_M08B") else "res://../results/m08a/stories.png")))
	ui.hide()
	print("STORY KIT ok=",ok)
	kit.get_tree().quit(int(not ok))
