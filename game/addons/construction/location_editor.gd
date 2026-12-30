@tool
extends ScrollContainer
const Canvas="res://addons/construction/Canvas.tscn"
const Location=preload("res://town/location.gd")
const Brush=preload("res://addons/construction/brush.gd")
const Writer=preload("res://addons/construction/road_builder.gd")
var commands=preload("res://addons/construction/commands.gd").new()
var kit
var ui
var root
var lib
var status=Label.new()
var slug=LineEdit.new()
var recent=OptionButton.new()
var saved={}
var tint=ColorPickerButton.new()
var search=LineEdit.new()
var palette=ItemList.new()
var preview=SubViewport.new()
var mode=""
var ids={}
var guide
var step=SpinBox.new()
var active=""
var last
var candidate
var buttons={}
var previous=""
var serial=0
var hint=Label.new()
var view=VBoxContainer.new()
var frames=0

func say(msg,bad=false):
	status.text=msg
	status.modulate=Color("f78371") if bad else Color("79dfba")
	return false

func button(parent,title,method):
	buttons[title]=kit.button(parent,title,method)

func setup(host):
	kit=host
	process_priority=9999
	ui=kit.story_editor
	name="Locations"
	custom_minimum_size.x=248
	horizontal_scroll_mode=SCROLL_MODE_DISABLED
	add_child(view)
	view.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var row=HBoxContainer.new()
	view.add_child(row)
	button(row,"3D canvas",canvas)
	button(row,"Stories",ui.show_editor)
	slug.placeholder_text="Location ID"
	view.add_child(slug)
	view.add_child(recent)
	recent.item_selected.connect(func(i): slug.text=recent.get_item_text(i))
	refresh_files()
	row=HBoxContainer.new()
	view.add_child(row)
	button(row,"New from story",func(): confirm_replace(fresh))
	button(row,"Open",func(): confirm_replace(reopen))
	view.add_child(status)
	status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	view.add_child(hint)
	hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var frame=SubViewportContainer.new()
	frame.custom_minimum_size=Vector2(180,112)
	view.add_child(frame)
	frame.stretch=true
	preview.own_world_3d=true
	frame.add_child(preview)
	preview.render_target_update_mode=SubViewport.UPDATE_ONCE
	search.placeholder_text="Find piece or resident"
	view.add_child(search)
	search.text_changed.connect(browse)
	palette.custom_minimum_size.y=132
	view.add_child(palette)
	palette.item_selected.connect(show_piece)
	palette.item_activated.connect(func(i): show_piece(i); commands.invoke("Place"))
	row=HBoxContainer.new()
	view.add_child(row)
	kit.caption(row,"Snap (m)")
	step.min_value=.01
	step.max_value=4
	step.step=.01
	step.value=1
	row.add_child(step)
	tint.color=Color("88994f")
	tint.custom_minimum_size.x=46
	tint.tooltip_text="Ground colour"
	row.add_child(tint)
	commands.register("Place",KEY_P|KEY_MASK_ALT,func(): mode="place"; say("Click ground. Esc cancels."))
	commands.register("Check",KEY_V|KEY_MASK_ALT,validate)
	commands.register("Grid and collision",KEY_G|KEY_MASK_ALT,overlay)
	commands.register("Walk draft",KEY_T|KEY_MASK_ALT,walk)
	commands.register("Publish location",KEY_MASK_CTRL|KEY_MASK_ALT|KEY_P,publish)
	commands.register("Focus selection",KEY_MASK_ALT|KEY_F,focus)
	commands.register("Duplicate offset",KEY_MASK_ALT|KEY_D,duplicate_piece)
	commands.register("Turn 90",KEY_MASK_ALT|KEY_R,turn)
	commands.register("Next object",KEY_MASK_ALT|KEY_N,next_object)
	commands.mount(view,say)
	say("Open 3D canvas. Open a local settlement story or a saved location.")

func confirm_replace(action):
	if not active_canvas():
		action.call()
		return
	var dialog=ConfirmationDialog.new()
	dialog.dialog_text="Replace the canvas? Unsaved location changes will be discarded."
	add_child(dialog)
	dialog.confirmed.connect(action)
	dialog.visibility_changed.connect(func():
		if not dialog.visible: dialog.queue_free())
	dialog.popup_centered()

func refresh_files():
	recent.clear()
	if DirAccess.dir_exists_absolute("res://locations"):
		for file in DirAccess.get_files_at("res://locations"):
			if file.ends_with(".json"): recent.add_item(file.get_basename())
	recent.select(-1)
	recent.text="Select published location"

func canvas():
	EditorInterface.open_scene_from_path(Canvas)
	EditorInterface.set_main_screen_editor("3D")

func ready_canvas():
	root=EditorInterface.get_edited_scene_root()
	return root and root.scene_file_path==Canvas

func active_canvas():
	return is_instance_valid(root) and root==EditorInterface.get_edited_scene_root() and root.scene_file_path==Canvas and not active.is_empty()

func browse(query=""):
	palette.clear()
	for key in lib.palette:
		var title=key
		if key in lib.templates: title=lib.base.index.catalog()[lib.templates[key].definition].label+" / "+key
		if query=="" or title.to_lower().contains(query.to_lower()):
			palette.add_item(title)
			palette.set_item_metadata(palette.item_count-1,key)
	if palette.item_count:
		palette.select(0)
		show_piece(0)

func shape(brush,asset):
	var a=lib.palette[asset]
	var box=BoxMesh.new()
	box.size=Vector3(a[0],a[1],a[2])
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color(a[3])
	box.material=mat
	var arrays=box.get_mesh_arrays()
	var verts=arrays[Mesh.ARRAY_VERTEX]
	for i in verts.size(): verts[i].y+=a[1]*.5
	arrays[Mesh.ARRAY_VERTEX]=verts
	var model=ArrayMesh.new()
	model.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	model.surface_set_material(0,mat)
	brush.mesh=model
	brush.position.y=0
	if asset in lib.sources:
		var item=load(lib.sources[asset]).instantiate()
		brush.add_child(item)
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color.a=.09


func show_piece(i):
	for child in preview.get_children(): child.free()
	var mesh=MeshInstance3D.new()
	preview.add_child(mesh)
	shape(mesh,palette.get_item_metadata(i))
	var cam=Camera3D.new()
	preview.add_child(cam)
	cam.position=Vector3(.7,.42,1)*mesh.get_aabb().size.length()
	cam.look_at(Vector3.UP*mesh.get_aabb().size.y*.5)
	var light=DirectionalLight3D.new()
	preview.add_child(light)
	light.rotation_degrees=Vector3(-45,25,0)
	preview.render_target_update_mode=SubViewport.UPDATE_ONCE

func fresh():
	if not ui.draft or not ui.validate(): return say("First validate a settlement in Stories",true)
	if not begin(slug.text,ui.draft): return false
	for row in lib.templates.values(): place(row.id,Vector3(row.x,0,row.z),row.id,false)
	place("Spawn",Vector3(lib.base.config.spawn[0],0,lib.base.config.spawn[1]),"",false)
	return true

func begin(id,graph):
	if not ready_canvas(): return say("Open 3D canvas first",true)
	if not id.is_valid_identifier() or id.length()>32: return say("Enter an ID up to 32 characters",true)
	var next=Location.new()
	var error=next.library(graph.world)
	if error: return say(error,true)
	EditorInterface.get_selection().clear()
	kit.get_undo_redo().clear_history(kit.get_undo_redo().get_object_history_id(root))
	for n in root.get_children():
		if n is Brush or n.has_meta("guide"): n.free()
	guide=null
	commands.pinned=false
	lib=next
	active=id
	slug.text=id
	saved={}
	ids.clear()
	serial=0
	previous=""
	search.clear()
	browse()
	var floor_view=MeshInstance3D.new()
	floor_view.mesh=PlaneMesh.new()
	floor_view.mesh.size=Vector2(lib.base.size)*24
	floor_view.position=Vector3(lib.base.size.x*12,-.02,lib.base.size.y*12)
	floor_view.set_meta("guide",true)
	root.add_child(floor_view)
	var material=StandardMaterial3D.new()
	floor_view.material_override=material
	for i in lib.base.size.x:
		for j in lib.base.size.y:
			var boundary=MeshInstance3D.new()
			boundary.mesh=BoxMesh.new()
			boundary.mesh.size=Vector3(.08,.02,24)
			boundary.position=Vector3(i*24,0,j*24+12)
			boundary.set_meta("guide",true)
			root.add_child(boundary)
	say("Choose a piece and Place. Use Godot transform tools.")
	return true

func reopen():
	if not slug.text.is_valid_identifier(): return false
	var path=Location.path(slug.text)
	var bundle=Location.Story.read(path)
	if not Location.Story.shape(bundle,["design","story"]): return say("Could not open "+path,true)
	var check=Location.new()
	var error=check.compile_document(bundle.design,bundle.story)
	if error: return say(error,true)
	if not begin(slug.text,bundle.story): return false
	ui.begin(bundle.story.world,bundle.story.id.get_slice(":",0))
	ui.draft=Location.Sim.integers(bundle.story)
	ui.draw_graph()
	tint.color=Color(bundle.design.ground)
	for r in bundle.design.rows:
		var n=place(r.asset,Vector3(r.at[0],r.at[1],r.at[2])*.01,r.id,false)
		n.scale=Vector3(r.scale[0],r.scale[1],r.scale[2])*.01
		n.rotation.y=r.turn*PI*.5
		n.prerequisite=r.link
		n.display_name=r.label
	saved[path]=FileAccess.get_file_as_string(path)
	return validate()

func mint():
	serial+=1
	var key=lib.pack.id+":"+active+"_"+str(serial)
	while key in ids:
		serial+=1
		key=lib.pack.id+":"+active+"_"+str(serial)
	return key

func select_node(n):
	var selection=EditorInterface.get_selection()
	selection.clear()
	selection.add_node(n)

func insert(n):
	root.add_child(n,true)
	n.owner=root
	select_node(n)

func remove(n):
	EditorInterface.get_selection().remove_node(n)
	root.remove_child(n)

func place(asset,at,id="",undo=true):
	if not active_canvas() or not asset in lib.palette: return null
	if asset in lib.templates or asset=="Spawn":
		for n in root.get_children():
			if n is Brush and n.asset==asset:
				move(n,at)
				select_node(n)
				return n
		if asset!="Spawn": id=asset
	var b=Brush.new()
	b.stable_id=id if id else mint()
	ids[b.stable_id]=b.get_instance_id()
	b.asset=asset
	b.name=asset.replace(":","_")
	b.display_name=asset.get_slice(":",1).capitalize() if ":" in asset else asset
	shape(b,asset)
	b.position=at
	refresh_links(b)
	if not undo: insert(b)
	else:
		var u=kit.get_undo_redo()
		u.create_action("Place "+asset,UndoRedo.MERGE_DISABLE,root)
		u.add_do_method(self,"insert",b)
		u.add_do_reference(b)
		u.add_undo_method(self,"remove",b)
		u.commit_action()
	return b

func refresh_links(b):
	if b.asset!="Door": return
	var choices=PackedStringArray([""])
	for action in ui.draft.nodes:
		if action.kind in [4,5]: choices.append(action.id)
	if b.choices!=choices:
		b.choices=choices
		b.notify_property_list_changed()

func move(n,point):
	var u=kit.get_undo_redo()
	u.create_action("Relocate "+n.stable_id,UndoRedo.MERGE_DISABLE,root)
	u.add_do_property(n,"position",point)
	u.add_undo_property(n,"position",n.position)
	u.commit_action()

func selected():
	return EditorInterface.get_selection().get_selected_nodes().filter(func(n): return n is Brush and n.get_parent()==root)

func duplicate_piece():
	var list=selected()
	if list.size()!=1 or list[0].asset in lib.templates or list[0].asset=="Spawn": return say("Select a single module or door. Named records cannot be cloned.",true)
	var original=list[0]
	var copy=place(original.asset,original.position+Vector3.RIGHT*step.value)
	copy.scale=original.scale
	copy.rotation=original.rotation
	copy.prerequisite=original.prerequisite
	copy.display_name=original.display_name
	return true

func turn():
	if not selected(): return
	var u=kit.get_undo_redo()
	u.create_action("Turn modules",UndoRedo.MERGE_DISABLE,root)
	for n in selected():
		u.add_do_property(n,"rotation",n.rotation+Vector3.UP*PI*.5)
		u.add_undo_property(n,"rotation",n.rotation)
	u.commit_action()

func camera(): return EditorInterface.get_editor_viewport_3d(0).get_camera_3d()

func focus():
	if not selected(): return
	commands.pivot=selected()[0].position
	commands.pinned=true
	commands.update_camera(camera())

func next_object():
	var all=root.get_children().filter(func(n):return n is Brush)
	if not all: return
	var i=all.find(selected()[0]) if selected() else -1
	select_node(all[(i+1)%all.size()])

func input_camera(cam,event):
	if not active_canvas(): return false
	if commands.key(event) or commands.navigate(event,cam): return true
	if commands.pinned and commands.mode==0 and event is InputEventMouseButton: commands.pinned=false
	if event is InputEventKey and event.keycode==KEY_ESCAPE: mode=""
	if mode!="place" or not event is InputEventMouseButton or not event.pressed or event.button_index!=MOUSE_BUTTON_LEFT: return false
	var p=Plane(Vector3.UP,0).intersects_ray(cam.project_ray_origin(event.position),cam.project_ray_normal(event.position))
	if p!=null and palette.get_selected_items().size():
		var snap=step.value
		place(palette.get_item_metadata(palette.get_selected_items()[0]),p.snapped(Vector3.ONE*snap))
	mode=""
	return true

func document():
	var records=[]
	for n in root.get_children():
		if n is Brush:
			if ids.get(n.stable_id)!=n.get_instance_id():
				n.stable_id=mint()
				ids[n.stable_id]=n.get_instance_id()
			refresh_links(n)
			records.append(n.record())
		elif not n.has_meta("guide"):
			return {}
	return {"schema":1,"id":active,"rows":records,"ground":tint.color.to_html(false)}

func validate():
	if not active_canvas(): return say("Open the location first",true)
	last=document()
	if not last: return say("Unsupported scene node. Place through the library.",true)
	candidate=Location.new()
	var error=candidate.compile_document(last,ui.draft)
	for n in root.get_children():
		if n is Brush:
			n.material_overlay=null
			if error.contains(n.stable_id):
				var red=StandardMaterial3D.new()
				red.albedo_color=Color.RED
				red.no_depth_test=true
				n.material_overlay=red
	if error: return say(error,true)
	say("Valid / "+str(last.rows.size())+" placements")
	return true

func overlay():
	if is_instance_valid(guide):
		guide.free()
		guide=null
		return
	if not validate(): return
	guide=candidate.overlay()
	guide.set_meta("guide",true)
	root.add_child(guide)

func publish():
	if not validate(): return false
	var w=Writer.new()
	var path=Location.path(active)
	w.files[path]=JSON.stringify({"design":last,"story":ui.draft},"  ",true)+"\n"
	var issue=w.publish(saved)
	if issue: return say(issue,true)
	saved=w.files
	refresh_files()
	say("Published / -- location="+active)
	return true

func walk():
	if not validate(): return false
	ui.leave()
	if not ui.play(): return say(ui.status.text,true)
	ui.sim=candidate.sim
	ui.model=Location.Story.new()
	var error=ui.model.prepare(ui.sim,ui.draft)
	if error: return say(error,true)
	ui.position3=Vector3(candidate.spawn.x,0,candidate.spawn.y)
	var started=ui.walk(last)
	ui.leave()
	say(ui.status.text,not started)
	return started

func _process(_delta):
	if not active_canvas(): return
	commands.update_camera(camera())
	frames+=1
	if frames%12: return
	for node in root.get_children():
		if node.has_meta("guide") and node is MeshInstance3D and node.mesh is PlaneMesh:
			node.material_override.albedo_color=tint.color
	if selected():
		var obj=selected()[0]
		hint.text=obj.stable_id+" / cell "+str(Vector2i(floori(obj.position.x/24),floori(obj.position.z/24)))
	var signature=JSON.stringify(document())+JSON.stringify(ui.draft)
	if signature!=previous:
		previous=signature
		if is_instance_valid(guide): guide.free()
		validate()
