extends "res://town/workshop_proof.gd"

func option(key,index):
	var control=kit.options[key]
	control.select(index)
	control.item_selected.emit(index)
	check(kit.selected=="House" and kit.status.modulate!=Color("ffab94"),key)
	print("OPTION ",key," ",index," ",kit.status.text)

func focus():
	kit.map.center=Vector3(34,0,15)
	kit.map.refresh()

func run(host):
	kit=host
	tree=host.get_tree()
	started=Time.get_ticks_msec()
	folder=OS.get_environment("LUDO_RECEIPTS")
	await tree.process_frame
	kit.title_input.text="Timber lodge"
	press("New Mod")
	await tree.process_frame
	focus()
	press("House")
	click(31,12)
	click(37,18)
	if not kit.pack.has("house"):printerr(kit.status.text);tree.quit(1);return
	var uid=kit.pack.uid
	var original=kit.service.compiled.buildings[uid]
	var generated=kit.service.load_file(folder+"/cottage.ludomod")
	check(generated.house==kit.pack.house,"identical design")
	var other=kit.Mods.new()
	check(other.check(generated),other.error)
	check(other.compiled.buildings[generated.uid].pieces==original.pieces and other.compiled.buildings[generated.uid].cubic_cm==original.cubic_cm,"match programmatic generator")
	press("Book")
	click(36,15)
	var item=kit.pack.rows[0].duplicate(true)
	press("House")
	option("window",1)
	option("door",1)
	option("window",2)
	press("Density")
	kit.density_fields[2].value=610
	confirm()
	option("wall",1)
	option("roof",1)
	option("width",3)
	press("Undo")
	check(kit.pack.house.width==6,"undo")
	press("Redo")
	var h=kit.pack.house
	check(h.density[2]==610 and h.width==8 and h.door==3 and h.window==3 and h.wall==1 and h.roof==1 and kit.pack.uid==uid and item==kit.pack.rows[0],"edit stability")
	var plan=kit.service.compiled.buildings[uid]
	check(original.pieces[2]==plan.pieces[2],"west foundation")
	print("MASS ",plan.mass_mg)
	print("BILL ",JSON.stringify(plan.cubic_cm))
	await capture("lodge")
	press("Show roof")
	await capture("roof")
	await walk(true)
	press("Package")
	if not kit.package_path:tree.quit(1);return
	DirAccess.copy_absolute(ProjectSettings.globalize_path(kit.package_path),folder+"/lodge.ludomod")
	press("Install & enable")
	confirm()
	await walk(false)
	kit.open_package(folder+"/cottage.ludomod")
	check(kit.selected=="House","auto focus")
	press("House")
	option("base",1)
	press("Undo")
	check(kit.pack==generated,"reopen headless")
	print("HOUSE KIT failures=",failures," ms=",Time.get_ticks_msec()-started)
	tree.quit(int(failures>0))

func walk(draft):
	press("Playtest" if draft else "Launch game")
	for j in 300:
		await tree.create_timer(.1).timeout
		if not OS.is_process_running(kit.preview_pid):break
	var log=FileAccess.get_file_as_string(kit.service.folder+"/run.log")
	FileAccess.open(folder+("/draft-house.txt" if draft else "/published-house.txt"),FileAccess.WRITE).store_string(log)
	check("HOUSE ENTER true" in log and "ERROR:" not in log and ("draft="+str(draft)) in log,"entrance")
	print(log.right(240))

static func traverse(host):
	var samples=[]
	var now=Time.get_ticks_usec()
	var cb=func():samples.append(Time.get_ticks_usec())
	host.get_tree().process_frame.connect(cb)
	host.controls.capture(true)
	host.controls.yaw=0
	host.controls.first=true
	for code in [KEY_SHIFT,KEY_D,KEY_W]:
		var key=InputEventKey.new()
		key.keycode=code
		key.pressed=true
		host._input(key)
		if code==KEY_SHIFT:continue
		for i in 260:
			await host.get_tree().physics_frame
			if (code==KEY_D and host.player.position.x>=33.98) or (code==KEY_W and host.player.position.z<=15.5):break
		key.pressed=false
		host._input(key)
	host.get_tree().process_frame.disconnect(cb)
	print("FRAMES ",now," ",JSON.stringify(samples))
	var pos=host.player.position
	print("HOUSE ENTER ",absf(pos.x-34)<.2 and absf(pos.z-15.5)<.2 and absf(pos.y)<.1," ",pos)
	host.get_tree().quit()
