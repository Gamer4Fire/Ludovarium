@tool
extends Window
const Location=preload("res://town/location.gd")
const Assets=preload("res://town/assets.gd")
const Writer=preload("res://addons/construction/road_builder.gd")
var db=Assets.new()
var dock
var key=LineEdit.new()
var path=LineEdit.new()
var rights=LineEdit.new()
var category=OptionButton.new()
var unit=SpinBox.new()
var info=Label.new()
var files=EditorFileDialog.new()
var selected=""
var filter=LineEdit.new()
var list=ItemList.new()
var viewport=SubViewport.new()
var error=""
var pending
var stage_id=""

func setup(studio):
	dock=studio
	title="Asset library   /   private project resources"
	size=Vector2i(810,630)
	close_requested.connect(hide)
	var bg=ColorRect.new()
	bg.color=Color("20252c")
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel=HBoxContainer.new()
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT,Control.PRESET_MODE_MINSIZE,12)
	var left=VBoxContainer.new()
	left.custom_minimum_size.x=255
	panel.add_child(left)
	filter.placeholder_text="Category or definition"
	left.add_child(filter)
	filter.text_changed.connect(refresh)
	left.add_child(list)
	list.size_flags_vertical=Control.SIZE_EXPAND_FILL
	list.item_selected.connect(choose)
	var box=VBoxContainer.new()
	box.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	panel.add_child(box)
	var frame=SubViewportContainer.new()
	box.add_child(frame)
	frame.custom_minimum_size.y=180
	frame.stretch=true
	viewport.own_world_3d=true
	frame.add_child(viewport)
	viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
	key.placeholder_text="library:short_name"
	path.placeholder_text="Imported project resource"
	rights.placeholder_text="Owner, source and permitted use"
	for input in [key,path,rights]: box.add_child(input)
	var row=HBoxContainer.new()
	box.add_child(row)
	files.access=EditorFileDialog.ACCESS_RESOURCES
	files.file_mode=EditorFileDialog.FILE_MODE_OPEN_FILE
	files.filters=PackedStringArray(["*.glb,*.gltf,*.tscn,*.scn ; Imported 3D scenes"])
	add_child(files)
	files.file_selected.connect(func(p): path.text=p)
	dock.kit.button(row,"Browse",func():files.popup_centered_ratio(.7))
	row.add_child(category)
	for item in Assets.TYPES: category.add_item(item)
	dock.kit.caption(row,"mm / unit")
	unit.min_value=1
	unit.max_value=1000000
	unit.value=1000
	row.add_child(unit)
	row=HBoxContainer.new()
	box.add_child(row)
	dock.kit.button(row,"Inspect",inspect)
	dock.kit.button(row,"Admit / revise",commit)
	dock.kit.button(row,"Rollback",rollback)
	dock.kit.button(row,"Use in canvas",use_selection)
	dock.kit.button(row,"Close",hide)
	box.add_child(info)
	info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	error=db.read()
	report(error if error else "Import trusted sources into the project FileSystem first. Use separate revision filenames.")
	refresh()

func use_selection():
	if not dock.active_canvas(): return report("Open a location first")
	if not key.text in db.entries or path.text!=db.entries[key.text].path: return report("Select an admitted definition")
	dock.search.text=key.text
	dock.browse(key.text)
	if dock.palette.item_count==0: return report("Reopen the canvas")
	hide()
	dock.commands.invoke("Place")
	return true

func report(text):
	info.text=text
	return false

func refresh(query=""):
	list.clear()
	for id in db.entries:
		var label=db.entries[id].kind+" / "+id
		if query.is_empty() or label.to_lower().contains(query.to_lower()):
			list.add_item(label)
			list.set_item_metadata(list.item_count-1,id)

func choose(index):
	var id=list.get_item_metadata(index)
	var entry=db.entries[id]
	key.text=id
	path.text=entry.path
	rights.text=entry.rights
	unit.value=entry.unit
	category.select(Assets.TYPES.find(entry.kind))
	inspect()

func inspect():
	pending=null
	if error: return report(error)
	var issue=db.stage(key.text,path.text,Assets.TYPES[category.selected],int(unit.value),rights.text)
	if issue: return report(issue)
	pending=db.candidate.duplicate(true)
	stage_id=key.text
	var test=Assets.new()
	test.entries[stage_id]=pending
	for n in viewport.get_children(): n.free()
	viewport.add_child(test.view(stage_id))
	var cam=Camera3D.new()
	viewport.add_child(cam)
	var v=Vector3(.65,1.8,.65) if pending.kind=="Resident" else Assets.vec(pending.mm)
	cam.near=.001
	var center=Vector3.UP*v.y*.5
	cam.position=center+Vector3(.58,.4,1)*v.length()
	cam.look_at(center)
	var sun=DirectionalLight3D.new()
	viewport.add_child(sun)
	sun.rotation_degrees=Vector3(-38,32,0)
	viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
	var collision={"Scenery":"none","Resident":"scheduled actor","Container":"interactive box"}.get(pending.kind,"oriented bounds")
	info.text="Revision %d    /    %d triangles    /    Y up, -Z forward\n%s mm    /    %s\n%s\n%s"%[pending.revision,pending.triangles,"650 x 1800 x 650 proxy" if pending.kind=="Resident" else str(pending.mm),collision,", ".join(pending.slots),pending.hash]
	info.tooltip_text=info.text
	return true

func commit():
	if not inspect(): return false
	return install(stage_id,pending)

func rollback():
	if not key.text in db.previous: return report("No previous revision")
	return install(key.text,db.previous[key.text])

func install(id,row):
	if Assets.fingerprint(row.path)!=row.hash: return report("Source hash mismatch")
	var next=Assets.new()
	next.entries=db.entries.duplicate(true)
	next.previous=db.previous.duplicate(true)
	next.material_ids=db.material_ids.duplicate(true)
	if id in db.entries:
		var prior=db.entries[id]
		if JSON.stringify(prior,"",true)==JSON.stringify(row,"",true): return true
		if Assets.fingerprint(prior.path)!=prior.hash: return report("Changed original. Restore its bytes first")
		next.previous[id]=prior
	next.entries[id]=row
	for slot in row.slots:
		if not slot in next.material_ids: next.material_ids[slot]={"name":slot.get_slice(":",1),"policy":"imported"}
	for file in DirAccess.get_files_at("res://locations"):
		if not file.ends_with(".json"): continue
		var bundle=Location.Story.read("res://locations/"+file)
		if not Location.Story.shape(bundle,["story","design"]): return report("Unreadable location "+file)
		if not bundle.design.rows.any(func(r):return r.asset==id): continue
		if id in db.entries and db.entries[id].unit!=row.unit: return report("Cannot recalibrate a placed definition")
		var probe=Location.new()
		probe.assets=next
		var problem=probe.compile_document(bundle.design,bundle.story)
		if problem: return report(file+" / "+problem)
	if next.entries.size()>256: return report("Library size limit reached")
	var invalid=next.check_row(id,row)
	if invalid: return report(invalid)
	var writer=Writer.new()
	writer.files[Assets.PATH]=JSON.stringify({"schema":1,"assets":next.entries,"previous":next.previous,"materials":next.material_ids},"  ",true)+"\n"
	var issue=writer.publish(db.saved)
	if issue: return report(issue)
	next.saved=writer.files
	db=next
	refresh(filter.text)
	dock.refresh_assets(id)
	info.text="Installed "+id+" revision "+str(row.revision)
	return true
