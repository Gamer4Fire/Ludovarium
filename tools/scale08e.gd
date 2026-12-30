extends SceneTree
const Loc=preload("res://town/location.gd")
func _initialize():
	var lib=Loc.Assets.new()
	var error=lib.read()
	if error: printerr(error); quit(1); return
	var r=lib.entries["library:apple"]
	var b=Loc.Story.read(Loc.path("windfall"))
	var result=Loc.new().compile_document(b.design,b.story)
	if lib.inspect_scene(r.path,r.unit): quit(1); return
	print("STALE" if not result else "REJECTED"," ",r.mm," actual ",lib.triple(lib.bounds.size)," ",result)
	var ext="res://external.gltf"
	var issue=lib.stage("library:external",ext,"Prop",1000,"Private test")
	if issue: printerr(issue); quit(1); return
	var row=lib.candidate
	if Loc.Assets.verify(row): quit(1); return
	for test in ["orientation","material","animation"]:
		var scan=Loc.Assets.new()
		var subject=lib.entries["library:worker"] if test=="animation" else row
		if scan.inspect_scene(subject.path,subject.unit): quit(1); return
		var model=scan.source.instantiate()
		match test:
			"orientation": model.rotate_y(PI)
			"material":
				var part=model.find_children("*","MeshInstance3D",true,false)[0]
				part.get_active_material(0).albedo_color=Color.MAGENTA
			"animation":
				var player=model.find_children("*","AnimationPlayer",true,false)[0]
				player.get_animation("Walk").length+=.1
		scan.bounds=null
		scan.slots=[]
		scan.clips=[]
		scan.count=0
		scan.derived=[]
		if scan.visit(model,Transform3D.IDENTITY) or scan.seal(subject.path)==subject.settings: quit(1); return
		model.free()
		print("PASS derived ",test)
	var sidecar=ext+".import"
	var cfg=ConfigFile.new()
	cfg.load(sidecar)
	cfg.set_value("remap","uid","uid://abcdefg")
	cfg.save(sidecar)
	if Loc.Assets.verify(row): quit(1); return
	print("PASS ignored generated UID")
	cfg.set_value("params","animation/fps",24)
	cfg.save(sidecar)
	if not Loc.Assets.verify(row): quit(1); return
	print("PASS importer drift")
	for dep in ["res://shape.bin","res://paint.png"]:
		var path=ProjectSettings.globalize_path(dep)
		if DirAccess.rename_absolute(path,path+".hidden")!=OK or Loc.Assets.fingerprint(ext): quit(1); return
		if DirAccess.rename_absolute(path+".hidden",path)!=OK: quit(1); return
		print("PASS missing ",dep)
		var f=FileAccess.open(dep,FileAccess.READ_WRITE)
		var first=f.get_8()
		f.seek(0)
		f.store_8(255-first)
		f.flush()
		if Loc.Assets.fingerprint(ext)==row.hash: quit(1); return
		f.seek(0)
		f.store_8(first)
		f.close()
		if Loc.Assets.fingerprint(ext)!=row.hash: quit(1); return
		print("PASS changed ",dep)
	for text in ['{"buffers":1}','{"buffers":[{"uri":9}]}','{"buffers":[{"uri":"../../other"}]}','{"buffers":[null]}']:
		var f=FileAccess.open(ext,FileAccess.WRITE)
		f.store_string(text)
		f.close()
		if Loc.Assets.fingerprint(ext): quit(1); return
	print("EXTERNAL PASS")
	quit()
