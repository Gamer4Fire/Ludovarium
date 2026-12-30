extends RefCounted
const Store=preload("res://store.gd")
const World=preload("res://town/records.gd")

func run(suite):
	var host=suite.host
	await suite.relocate(host.player.position)
	if "cycle" in host.args:
		var tree=host.get_tree()
		var route=tree.get_meta("route",[])
		route.append(host.world_id)
		tree.set_meta("route",route)
		var ids=World.names()
		var expected=ids[(ids.find("salt")+route.size()-1)%ids.size()]
		if host.world_id!=expected or host.grid.errors or not host.grid.settled():
			printerr("FAIL switch ",route)
			tree.quit(1)
		elif route.size()==ids.size()+1:
			print("SWITCH ",route," failures=0")
			tree.quit()
		else:
			host.auto_test=false
			host.controls.capture(true)
			var event=InputEventKey.new()
			event.pressed=true
			event.keycode=KEY_F6
			host._unhandled_key_input(event)
		return
	suite.expect(host.world_id=="salt" and host.hero.speed==2.65 and host.grid.live.size()==2,"launch")
	suite.expect(World.names().has("salt") and host.actors.has("salt:keeper"),"discovery")
	var model=host.objects["salt:p0"].get_child(1)
	var height=1.6 if "original" in host.args else 2.4
	suite.expect(abs(model.mesh.get_aabb().size.y-height)<.01,"mesh revision")
	suite.expect(is_equal_approx(model.material_override.roughness,.21),"material")
	suite.expect(host.objects["salt:p0"].global_position==Vector3(8,0,9),"placement")
	var glass=World.new()
	suite.expect(glass.open("glass")=="","load glass")
	var ledger=WorldLedger.new()
	ledger.toggle("glass:relay")
	var path=ProjectSettings.globalize_path("user://test031-"+str(OS.get_process_id())+"-"+str(Time.get_ticks_usec()))
	var legacy=Store.new(path)
	suite.expect(legacy.save_state(ledger,17,Vector3.ONE),"v2")
	var file=Store.new(path,1,glass.signature)
	suite.expect(file.read_state(ledger) and file.restored_ticks==17,"migration")
	suite.expect(file.save_state(ledger,18,Vector3.ONE) and file.latest().schema==3,"upgrade")
	var saved=file.latest()
	suite.expect(saved.content.packs.map(func(p): return p.id)==["core","glass","nightshift"],"load order")
	var before=[FileAccess.get_sha256(path+".a"),FileAccess.get_sha256(path+".b")]
	for fault in ["override","version","removed","dependency","order","world"]:
		var temp=World.new()
		var pack=glass.find_pack("nightshift").duplicate(true)
		if fault=="override": pack.definitions[0].label="Other beacon"
		if fault=="version": pack.version+=1
		if fault=="dependency":
			pack.requires=["missing"]
			suite.expect(temp.open("glass",{"nightshift":pack})!="","dependency refused")
		elif fault=="removed":
			var reduced=glass.find_pack("glass").duplicate(true)
			reduced.instances.remove_at(0)
			suite.expect(temp.open("glass",{"glass":reduced})=="","removed record fixture")
		else: suite.expect(temp.open("glass",{"nightshift":pack})=="","fixture")
		var sig=temp.signature if fault!="dependency" else glass.signature.duplicate(true)
		if fault=="dependency": sig.packs.pop_back()
		if fault=="order": sig.packs.reverse()
		if fault=="world": sig=host.world.signature
		var wrong=Store.new(path,1,sig)
		var blank=WorldLedger.new()
		suite.expect(not wrong.read_state(blank) and blank.snapshot().is_empty() and not wrong.save_state(blank),fault)
		suite.expect(before==[FileAccess.get_sha256(path+".a"),FileAccess.get_sha256(path+".b")],"unchanged "+fault)
	var restored=WorldLedger.new()
	suite.expect(file.read_state(restored) and restored.opened("glass:relay") and file.restored_ticks==18,"recover")
	for suffix in [".a",".b"]: DirAccess.remove_absolute(path+suffix)
	print("FOUNDATION world=",host.world_id," height=",height," migration=2-3 incompatible=6 failures=",suite.errors.size())
	host.get_tree().quit(suite.errors.size())
