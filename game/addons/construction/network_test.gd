@tool
extends RefCounted
var ui
var ok=true
func expect(value,label):
	if not value:
		ok=false
		printerr("FAIL ",label," ",ui.status.text)

func click(cell):
	var e=InputEventMouseButton.new()
	e.pressed=true
	e.button_index=MOUSE_BUTTON_LEFT
	e.position=ui.pixel(cell)
	ui.map.gui_input.emit(e)

func text(key,value):
	var field=ui.controls[key]
	field.text=value
	field.text_changed.emit(value)

func press(key): ui.buttons[key].pressed.emit()

func build(id,points,labels,merchants,daily=false):
	press("New")
	ui.world.text=id
	for i in 4:
		if i==3: press("Junction")
		click(points[i])
		text("town"+str(i+1),labels[i])
		if i<3: text("post"+str(i+1),merchants[i])
		if i==1: ui.controls.shift.value=85
		if daily and i==1: ui.controls.coins.value=27
		if i==2: ui.controls.fatigue.value=40
	press("Road")
	for edge in [[0,1],[0,2],[2,3],[3,1]]:
		click(points[edge[0]])
		click(points[edge[1]])
	press("Closure")
	click(points[0])
	click(points[1])
	press("Undo")
	expect(not ui.draft.edges[0][2],"undo")
	press("Redo")
	expect(ui.draft.edges[0][2],"redo")
	for i in 2:
		var worker=daily and (i==1 or id in ["uplands","ridgeway"])
		press("+ Work" if worker else "+ Delivery")
		text("courier"+str(i+1),merchants[3+i])
		if worker:
			ui.controls.price.value=4
			ui.controls.meals.value=18
			ui.controls.finish.value=500
			if id in ["uplands","ridgeway"] and i==1:
				ui.controls.dst.select(0)
				ui.controls.dst.item_selected.emit(0)
		else: text("goods",["Indigo dye","Bronze bell"][i])
		if not worker: ui.controls.price.value=9+i
		if i==1: ui.controls.hunger.value=30
		if id=="fenloop" and i==1:
			ui.controls.dst.select(2)
			ui.controls.dst.item_selected.emit(2)
	if daily: ui.controls.finish.value=3
	else:
		ui.controls.dst.select(0)
		ui.controls.dst.item_selected.emit(0)
	expect(not ui.validate_design(),"invalid destination or window")
	print("INVALID ",ui.status.text)
	press("Undo")
	if id in ["fairwater","ridgeway"]:
		ui.trips.item_selected.emit(1)
		ui.controls.days.value=12
		ui.controls.continuing.button_pressed=true
		press("Undo")
		expect(not ui.draft.has("continuing"),"finite restored")
		press("Redo")
		expect(ui.draft.continuing,"continuous restored")
		print("07D CALENDAR ",id," undo redo ",ok)
	press("Validate & simulate")
	print("PREVIEW ",ui.status.text)
	press("Save network")
	print("SAVE ",ui.status.text)
	expect(ui.status.text.contains("Saved"),"publish")
	if not ok: return
	expect(not ui.kit.source.open(id),"select")
	var signature=ui.kit.source.signature.duplicate(true)
	press("Open Kit selection")
	text("town1","New Anchorage")
	text("post1","Ari North")
	var before=ui.saved
	var changed=ui.validate_design()
	if not changed:
		expect(false,"rename")
		return
	for path in before:
		if not path.contains("/worlds/"): expect(before[path]==changed.files[path],"stable "+path)
	print("RENAME ",id," records preserved=",ok)
	press("Undo")
	press("Undo")
	expect(ui.publish() and not ui.kit.source.open(id) and ui.kit.source.signature==signature,"round trip")
	ui.trips.item_selected.emit(1)

func run(kit):
	ui=kit.network
	if OS.has_environment("LUDO_OLD_BANK"): old_bank(kit)
	ui.popup_centered()
	for i in 8: await kit.get_tree().process_frame
	build("fenloop",[[4,3],[4,0],[2,3],[2,0]],["Wind Ferry","Rush Port","Osiers","Levee"],["Fenn","Fern","Sel","Nell","Bran"])
	if ok: build("saltway",[[0,0],[4,0],[0,2],[4,2]],["Copper Quay","Saltmere","Reed Hall","East Turn"],["Orin","Vera","Mira","Elia","Tomas"])
	if ok and "kit-daily" in OS.get_cmdline_user_args():
		build("uplands",[[0,3],[3,3],[0,1],[3,1]],["Mere","Beacon Hill","Yarrow","Crossing"],["Lani","Orel","Faye","Ira","Dax"],true)
		if ok: build("bellford",[[0,0],[3,0],[0,2],[3,2]],["Vale End","Bellford","Sedge","Long Bend"],["Kent","Rue","Glen","Aden","Wren"],true)
	if ok and OS.get_environment("LUDO_M07D")=="1":
		build("ridgeway",[[0,3],[3,3],[0,1],[3,1]],["Woodbank","Gorse Hill","Briar","Gully"],["Ren","Oak","Pip","May","Dell"],true)
		if ok: build("fairwater",[[0,0],[3,0],[0,2],[3,2]],["Windward","Fairwater","Wick","Flint"],["Len","Pia","Mae","Dean","Fran"],true)
	if ok:
		for i in 12: await kit.get_tree().process_frame
		RenderingServer.force_draw()
		ui.get_texture().get_image().save_png(ProjectSettings.globalize_path(("res://../results/m12c/network.png" if OS.get_environment("LUDO_M12C")=="1" else "res://../results/m12b/network.png" if OS.get_environment("LUDO_M12B")=="1" else "res://../results/m12a/network.png" if OS.get_environment("LUDO_M12A")=="1" else "res://../results/m11e/network.png" if OS.get_environment("LUDO_M11E")=="1" else "res://../results/m11d/network.png" if OS.get_environment("LUDO_M11D")=="1" else "res://../results/m11c/network.png" if OS.get_environment("LUDO_M11C")=="1" else "res://../results/m11b/network.png" if OS.get_environment("LUDO_M11B")=="1" else "res://../results/m11a/network.png" if OS.get_environment("LUDO_M11A")=="1" else "res://../results/m10c/network.png" if OS.get_environment("LUDO_M10C")=="1" else "res://../results/m10b/network.png" if OS.get_environment("LUDO_M10B")=="1" else "res://../results/m10a/network.png" if OS.get_environment("LUDO_M10A")=="1" else "res://../results/m09b/network.png" if OS.get_environment("LUDO_M09B")=="1" else "res://../results/m09a/network.png" if OS.get_environment("LUDO_M09A")=="1" else "res://../results/m08e/network.png" if OS.get_environment("LUDO_M08E")=="1" else "res://../results/m08d/network.png" if OS.get_environment("LUDO_M08D")=="1" else "res://../results/m08c/network.png" if OS.get_environment("LUDO_M08C")=="1" else "res://../results/m08b/network.png" if OS.get_environment("LUDO_M08B")=="1" else "res://../results/m08a/network.png" if OS.get_environment("LUDO_M08A")=="1" else "res://../results/m07d/network.png" if OS.get_environment("LUDO_M07D")=="1" else "res://../results/m07c/network.png" if OS.get_environment("LUDO_M07C")=="1" else "res://../results/m07b/network.png")))
		press("Save & play")
		await kit.get_tree().create_timer(4).timeout
		expect(EditorInterface.is_playing_scene(),"live playtest")
		if EditorInterface.is_playing_scene(): EditorInterface.stop_playing_scene()
	print("NETWORK KIT ok=",ok)
	kit.get_tree().quit(int(not ok))

func old_bank(kit):
	var road=kit.road
	expect(not kit.source.open("highroad"),"open legacy")
	road.open_selected()
	var original=road.state.duplicate()
	var signature=kit.source.signature.duplicate(true)
	for pair in [["seller","Iven North"],["west","New Brindle"],["who_e","Perrin Sun"]]:
		var f=road.fields[pair[0]]
		f.text=pair[1]
		f.text_changed.emit(pair[1])
	expect(road.publish(),"publish rename")
	var w=preload("res://town/records.gd").new()
	expect(not w.open("highroad") and w.signature==signature,"legacy signature")
	var sim=preload("res://life/sim.gd").new()
	expect(not sim.setup(w.find_pack("highroad")),"bind")
	var bank=preload("res://store.gd").new(OS.get_environment("LUDO_OLD_BANK"),1,w.signature)
	bank.simulation=sim
	expect(bank.read_state(WorldLedger.new()) and sim.state.tick==2107,"read archived 07A generation")
	print("07B READER ",sim.digest()," names=",JSON.stringify(w.config.get("names")))
	sim.advance(3000,false)
	expect(sim.state.region.sold and sim.state.rpg.stacks["highroad:consignment"].bag=="highroad:perrin","same ownership")
	print("MIGRATED ",JSON.stringify(sim.state.region.history))
	expect(not kit.source.open("highroad"),"reopen")
	road.open_selected()
	expect(road.state.seller=="Iven North" and road.state.west=="New Brindle","restore edited labels")
	for k in ["seller","west","who_e"]: road.edit(k,original[k])
	expect(road.publish(),"return original names")
