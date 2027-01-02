extends RefCounted
var kit
var tree
var failures=0
var folder
var started

func check(ok,what):
	if not ok:
		failures+=1
		printerr("FAIL ",what)

func press(key):
	var b=kit.ui[key]
	check(not b.disabled and b.is_visible_in_tree(),key)
	b.pressed.emit()
	print("STEP ",Time.get_ticks_msec()-started," ",key)

func capture(tag):
	await tree.process_frame
	await tree.process_frame
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		kit.get_viewport().get_texture().get_image().save_png(folder+"/"+tag+".png")

func click(x,z):
	var event=InputEventMouseButton.new()
	event.position=kit.map.camera.unproject_position(Vector3(x,0,z))
	check(Rect2(Vector2.ZERO,kit.map.size).has_point(event.position),"map focus")
	event.button_index=MOUSE_BUTTON_LEFT
	event.pressed=true
	event.position+=kit.map.global_position
	kit.get_viewport().push_input(event,true)
	event.pressed=false
	kit.get_viewport().push_input(event,true)
	print("MAP ",x," ",z)

func select_profile(i):
	var control=kit.options.Profile
	control.select(i)
	control.item_selected.emit(i)

func confirm():
	for child in kit.get_children():
		if child is ConfirmationDialog and child.visible:
			child.confirmed.emit()
			child.hide()
			return
	check(false,"confirmation")

func launch(draft,title,counts):
	press("Playtest" if draft else "Launch game")
	for j in 350:
		await tree.create_timer(.1).timeout
		if not OS.is_process_running(kit.preview_pid):break
	var log=FileAccess.get_file_as_string(kit.service.folder+"/run.log")
	check(("WORKSHOP LIVE "+title+" draft="+str(draft)) in log and not "ERROR:" in log and (not counts or counts in log) and (not draft or "slot=isolated" in log),"child "+title)
	if title!="Original":check("LORE READ true" in log,"read page without quest credit")
	print(log.right(680))

func author(index,title):
	kit.games.select(index)
	kit.title_input.text=title
	press("New Mod")
	await tree.process_frame
	var x=24 if index==0 else 42
	var service=kit.service
	var base=service.original.sim
	var residents=base.ids.size()
	var pages=base.readings.size()
	kit.search.text="npc"
	kit.search.text_changed.emit("npc")
	check(not kit.cards.Book.visible,"search")
	press("Resident")
	click(x-2,20)
	if not kit.selected:check(false,"resident");return
	var id=kit.selected
	check(id in service.compiled.sim.ids and service.compiled.sim.advance(1,false)==null,"functional default")
	kit.name_edit.text="Reed" if not index else "Sky"
	kit.name_edit.text_changed.emit(kit.name_edit.text)
	kit.details.value=47
	press("Apply")
	select_profile(index+1)
	var first=kit.pack.rows[0].duplicate(true)
	check(first.id==id and first.changes.hunger==47 and first.changes.label==kit.name_edit.text,"retained overrides")
	press("Advanced…")
	kit.preset_edit.text="My resident"
	confirm()
	check("My resident" in kit.pack.profiles,"copy")
	press("Undo")
	press("Redo")
	kit.search.text=""
	kit.search.text_changed.emit("")
	press("Terminal" if index else "Book")
	click(x,20)
	if kit.selected==id:check(false,"readable");return
	var reader_id=kit.selected
	check(service.compiled.sim.readings.has("@"+reader_id),"unbound default")
	select_profile(1)
	press("Advanced…")
	for field in ["event","link"]:
		var menu=kit.quest_menus[field]
		menu.select(1)
		menu.item_selected.emit(1)
	confirm()
	check(kit.pack.rows[1].event and kit.pack.rows[1].link,"quest selectors")
	press("Undo")
	check(not kit.pack.rows[1].event and not kit.pack.rows[1].link,"undo binding to lore")
	kit.details.text="Night shift begins at 20:00." if index else "The inn was built from timber salvaged after the flood."
	kit.details.text_changed.emit()
	press("Apply")
	press("Move")
	click(x+1,20)
	press("Undo")
	press("Redo")
	check(kit.selected==reader_id and kit.pack.rows[0].id==id and kit.pack.rows[0].profile=="My resident","other instance and move")
	press("Validate")
	await capture("workspace-"+str(index))
	var counts="actors="+str(residents+1)+" pages="+str(pages+1)
	await launch(true,title,counts)
	press("Package")
	var path=kit.package_path
	if not path:check(false,"package");return
	DirAccess.copy_absolute(ProjectSettings.globalize_path(path),folder+"/"+kit.pack.base+".ludomod")
	press("Home")
	kit.open_package(path)
	check(kit.pack.rows[1].id==reader_id,"reopen")
	press("Install & enable")
	confirm()
	await launch(false,title,counts)
	press("Disable mod")
	check(not service.active().pack,"disable")
	await launch(false,"Original","")
	print("FLOW ",index," ",Time.get_ticks_msec()-started," ms")

func run(host):
	kit=host
	tree=host.get_tree()
	started=Time.get_ticks_msec()
	folder=OS.get_environment("LUDO_RECEIPTS")
	await capture("kit-home")
	await author(0,"The innkeeper's shelf")
	if not failures:await author(1,"Relief crew")
	print("WORKSHOP failures=",failures)
	tree.quit(int(failures>0))

static func read_page(host):
	var before=host.story.snapshot()
	var item=host.story.nearest(host.player.position)
	var key=InputEventKey.new()
	key.keycode=KEY_X
	key.pressed=true
	host._unhandled_key_input(key)
	var opened=item and not item.event and host.conversation.reading and host.conversation.label.text.begins_with(item.text)
	host._unhandled_key_input(key)
	print("LORE READ ",opened and before==host.story.snapshot() and not host.conversation.reading)

func installed(host):
	for key in ["Try the inn","Try sci-fi"]:
		if not key in host.ui:host.get_tree().quit(1);return
		host.ui[key].pressed.emit()
		await host.get_tree().process_frame
		if not host.pack or not host.validate_mod():host.get_tree().quit(1);return
		print("INSTALLED ",host.pack.title," ",host.pack.uid)
		host.ui.Home.pressed.emit()
		await host.get_tree().process_frame
	print("INSTALLED KIT OK")
	host.get_tree().quit()
