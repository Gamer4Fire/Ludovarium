@tool
extends ScrollContainer
const Canvas="res://addons/construction/Canvas.tscn"
const Location=preload("res://town/location.gd")
const Brush=preload("res://addons/construction/brush.gd")
const Writer=preload("res://addons/construction/road_builder.gd")
var assets_panel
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
var allocation
var hint=Label.new()
var view=VBoxContainer.new()
var frames=0

func say(msg,bad=false):
	status.text=msg
	status.modulate=Color("f78371") if bad else Color("79dfba")
	return false

func button(parent,title,method):
	buttons[title]=kit.button(parent,title,method)

var volumes=preload("res://addons/construction/volume_editor.gd").new()
var duel=preload("res://addons/construction/melee_editor.gd").new()
var fx=preload("res://addons/construction/effect_editor.gd").new()
var original_labels={}
var gear=preload("res://addons/construction/equipment_editor.gd").new()
var growth=preload("res://addons/construction/growth_editor.gd").new()
var civic=preload("res://addons/construction/civic_editor.gd").new()
var storey=OptionButton.new()
var cutaway=CheckButton.new()
var surface=CheckButton.new()

func slice_floor(_i=0):
	if not active_canvas(): return
	for n in root.get_children():
		if n is Brush or n.has_meta("volume"): n.visible=not cutaway.button_pressed or n.position.y<=storey.selected*3+.01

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
	assets_panel=preload("res://addons/construction/assets_editor.gd").new()
	add_child(assets_panel)
	assets_panel.setup(self)
	button(row,"Library",func(): commands.invoke("Asset library"))
	button(row,"Stories",ui.show_editor)
	add_child(fx)
	fx.setup(self)
	add_child(duel)
	duel.setup(self)
	add_child(gear)
	gear.setup(self)
	button(view,"Items and equipment",gear.open)
	button(view,"Gameplay effects",fx.open)
	button(view,"Melee encounters",duel.open)
	button(view,"Exposure volumes",func():
		if volumes.visible: volumes.hide()
		else: volumes.open())
	view.add_child(volumes)
	volumes.setup(self)
	add_child(growth)
	growth.setup(self)
	button(view,"Character progression",growth.open)
	add_child(civic)
	civic.setup(self)
	button(view,"Factions and reputation",civic.open)
	slug.placeholder_text="Location ID"
	view.add_child(slug)
	button(view,"Copy layout",func(): copy_layout(slug.text))
	view.add_child(recent)
	recent.item_selected.connect(func(i): slug.text=recent.get_item_text(i))
	refresh_files()
	row=HBoxContainer.new()
	view.add_child(row)
	button(row,"New from story",func(): confirm_replace(fresh))
	button(row,"Open",func(): confirm_replace(reopen))
	row=HBoxContainer.new()
	view.add_child(row)
	for f in 5: storey.add_item("Ground" if not f else "Level %d / %d m"%[f,f*3])
	row.add_child(storey)
	storey.item_selected.connect(slice_floor)
	cutaway.text="Cutaway"
	row.add_child(cutaway)
	cutaway.toggled.connect(slice_floor)
	surface.text="Snap to visible horizontal tops"
	surface.tooltip_text="Click the top of a deck, module or prop. Cut away higher floors first."
	view.add_child(surface)
	button(view,"Route to selected resident or service",route_preview)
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
	commands.register("Asset library",KEY_MASK_ALT|KEY_L,func():assets_panel.popup_centered())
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
	if not lib: return
	for key in lib.palette:
		var title=key
		if key in lib.assets.entries: title=lib.assets.entries[key].kind+" / "+key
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
	if asset=="Collider":
		mat.albedo_color=Color(0,.85,1,.26)
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	box.material=mat
	var arrays=box.get_mesh_arrays()
	var verts=arrays[Mesh.ARRAY_VERTEX]
	for i in verts.size(): verts[i].y+=a[1]*(-.5 if asset in ["Deck","Ceiling"] else .5)
	arrays[Mesh.ARRAY_VERTEX]=verts
	var model=ArrayMesh.new()
	model.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	model.surface_set_material(0,mat)
	brush.mesh=model
	if asset in ["Ledger","Terminal"]:preload("res://town/reader.gd").build(brush,asset)
	brush.position.y=0
	if asset in ["Ramp","Stairs"]:
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color.a=0
		preload("res://life/incline.gd").assemble(brush,asset=="Stairs",false)
	if asset in lib.assets.entries:
		var tint=brush.tint.to_html(false) if brush is Brush else ""
		var imported=lib.assets.view(asset,tint)
		imported.set_meta("asset_view",true)
		brush.add_child(imported)
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color.a=0
		if brush is Brush:
			brush.interactive=lib.assets.entries[asset].kind=="Container"
			if lib.assets.entries[asset].kind=="Resident":
				brush.routines=lib.routines()
				if not brush.routine and brush.routines.size(): brush.routine=brush.routines[0]
			brush.set_meta("last_tint",tint)
	if asset in lib.sources:
		var item=load(lib.sources[asset]).instantiate()
		brush.add_child(item)
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color.a=.09


func refresh_assets(id):
	if not active_canvas(): return
	lib.assets=assets_panel.db
	var dims=Location.Assets.vec(lib.assets.entries[id].mm)
	lib.palette[id]=[dims.x,dims.y,dims.z,"d4a35c"]
	for n in root.get_children():
		if n is Brush and n.asset==id: refresh_view(n)
	browse(search.text)
	previous=""

func refresh_view(n):
	for child in n.get_children():
		if child.has_meta("asset_view"): child.free()
	var pos=n.position
	shape(n,n.asset)
	n.position=pos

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
		if n is Brush or n.has_meta("guide") or n.has_meta("volume"): n.free()
	guide=null
	commands.pinned=false
	lib=next
	original_labels={}
	volumes.hide()
	duel.rows=[]
	duel.hide()
	fx.rows=[]
	fx.hide()
	gear.rows=[]
	gear.hide()
	growth.rows=[]
	growth.hide()
	civic.rows=[]
	civic.hide()
	storey.select(0)
	cutaway.button_pressed=false
	surface.button_pressed=false
	active=id
	slug.text=id
	saved={}
	ids.clear()
	allocation=Location.Ids.new()
	allocation.prefix=lib.pack.id+":"+id+"_"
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
	return load_document(bundle,path)

func copy_layout(new_id):
	if not new_id.is_valid_identifier() or new_id.length()>32 or FileAccess.file_exists(Location.path(new_id)) or not validate(): return false
	var design=last.duplicate(true)
	var old=lib.pack.id+":"+design.id+"_"
	var prefix=lib.pack.id+":"+new_id+"_"
	design.id=new_id
	for row in design.rows:
		if row.id.begins_with(old): row.id=prefix+row.id.trim_prefix(old)
	for id in design.allocation.retired.keys():
		design.allocation.retired[prefix+id.trim_prefix(old)]=design.allocation.retired[id]
		design.allocation.retired.erase(id)
	slug.text=new_id
	return load_document({"design":design,"story":ui.draft.duplicate(true)},"")

func load_document(bundle,path):
	if not Location.Story.shape(bundle,["design","story"]): return say("Could not open "+path,true)
	var check=Location.new()
	var error=check.compile_document(bundle.design,bundle.story)
	if error: return say(error,true)
	if not begin(slug.text,bundle.story): return false
	allocation=check.allocation
	original_labels=bundle.design.get("original_labels",{}).duplicate()
	if not original_labels and check.sim.inventory.growth:
		for row in check.sim.inventory.growth.source.rows:
			if row[0] in check.sim.inventory.growth.DEFS: original_labels[row[1]]=row[2]
	duel.rows=Location.Sim.integers(bundle.design.get("melee",[]))
	fx.rows=Location.Sim.integers(bundle.design.get("effects",{}).get("rows",[]))
	gear.rows=Location.Sim.integers(bundle.design.get("equipment",{}).get("rows",[]))
	growth.rows=Location.Sim.integers(bundle.design.get("growth",{}).get("rows",[]))
	civic.rows=Location.Sim.integers(bundle.design.get("society",{}).get("rows",[]))
	ui.begin(bundle.story.world,bundle.story.id.get_slice(":",0))
	ui.draft=Location.Sim.integers(bundle.story)
	ui.draw_graph()
	tint.color=Color(bundle.design.ground)
	for r in bundle.design.rows:
		var n=place(r.asset,Vector3(r.at[0],r.at[1],r.at[2])*.01,r.id,false)
		n.scale=Vector3(r.scale[0],r.scale[1],r.scale[2])*.01
		if r.asset in lib.assets.entries:
			n.rotation.y=deg_to_rad(r.turn*.01)
			n.tint=Color(r.tint)
			n.routine=r.get("routine",n.routine)
			refresh_view(n)
		else: n.rotation.y=r.turn*PI*.5
		n.prerequisite=r.link
		n.contents=r.get("text","")
		n.event=r.get("event","")
		n.display_name=r.label
	for row in Location.Sim.integers(bundle.design.get("volumes",[])): insert(volumes.create(row))
	if path: saved[path]=FileAccess.get_file_as_string(path)
	return validate()

func select_node(n):
	var selection=EditorInterface.get_selection()
	selection.clear()
	selection.add_node(n)

func insert(n):
	root.add_child(n,true)
	n.owner=root
	if n.has_meta('prior_index'): root.move_child(n,mini(n.get_meta('prior_index'),root.get_child_count()-1))
	select_node(n)

func remove(n):
	EditorInterface.get_selection().remove_node(n)
	n.set_meta("prior_index",n.get_index())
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
	b.stable_id=id if id else allocation.mint(asset)
	if not b.stable_id or b.stable_id in allocation.retired or (id and id not in lib.templates and allocation.issued.get(id)!=asset):
		b.free()
		say("Exhausted or retired placement identity "+id,true)
		return null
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
	if b.asset not in ["Ledger","Terminal","Door"] and not b.interactive: return
	var visits=PackedStringArray([""])
	var choices=PackedStringArray([""])
	for action in ui.draft.nodes:
		if action.kind in [4,5]: choices.append(action.id)
		if action.kind==5:visits.append(action.id)
	if b.choices!=choices or b.visits!=visits:
		b.visits=visits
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
	if not copy: return false
	copy.scale=original.scale
	copy.rotation=original.rotation
	copy.prerequisite=original.prerequisite
	copy.contents=original.contents
	copy.display_name=original.display_name
	copy.tint=original.tint
	copy.routine=original.routine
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

func surface_hit(origin,ray):
	if ray.y>=-.0001: return null
	var best=null
	for n in root.get_children():
		if not n is Brush or not n.visible or not n.mesh or n.asset in ["Stairs","Ramp","Spawn","Door","Ceiling"] or n.asset in lib.templates: continue
		if n.asset in lib.assets.entries and lib.assets.entries[n.asset].kind=="Resident": continue
		var bounds=n.get_aabb()
		var y=n.to_global(bounds.end).y
		if best!=null and best.y>=y: continue
		var hit=Plane(Vector3.UP,y).intersects_ray(origin,ray)
		if hit!=null and bounds.grow(.0001).has_point(n.to_local(hit)): best=hit
	return best

func input_camera(cam,event):
	if not active_canvas(): return false
	if commands.key(event) or commands.navigate(event,cam): return true
	if commands.pinned and commands.mode==0 and event is InputEventMouseButton: commands.pinned=false
	if event is InputEventKey and event.keycode==KEY_ESCAPE: mode=""
	if mode not in ["place","volume"] or not event is InputEventMouseButton or not event.pressed or event.button_index!=MOUSE_BUTTON_LEFT: return false
	var p=Plane(Vector3.UP,storey.selected*3).intersects_ray(cam.project_ray_origin(event.position),cam.project_ray_normal(event.position))
	if surface.button_pressed:
		p=surface_hit(cam.project_ray_origin(event.position),cam.project_ray_normal(event.position))
		if p==null: say("Choose a visible flat top or disable surface snap",true)
	if p!=null and (mode=="volume" or palette.get_selected_items().size()):
		var snap=step.value
		var point=p.snapped(Vector3.ONE*snap)
		point.y=snappedf(p.y,.01) if surface.button_pressed else storey.selected*3
		if mode=="volume": volumes.submit(point)
		else: place(palette.get_item_metadata(palette.get_selected_items()[0]),point)
	mode=""
	return true

func document():
	var zones=[]
	var records=[]
	for n in root.get_children():
		if n is Brush:
			if ids.get(n.stable_id)!=n.get_instance_id():
				n.stable_id=allocation.mint(n.asset)
				if not n.stable_id: return {}
				ids[n.stable_id]=n.get_instance_id()
			refresh_links(n)
			if n.asset in lib.assets.entries and n.get_meta("last_tint","")!=n.tint.to_html(false): refresh_view(n)
			var row=n.record()
			if not row: return {}
			records.append(row)
		elif n.has_meta("volume"):
			var zone=volumes.record(n)
			if not zone: return {}
			zones.append(zone)
		elif not n.has_meta("guide"):
			return {}
	var design={"schema":2,"id":active,"rows":records,"ground":tint.color.to_html(false),"allocation":allocation.snapshot(records)}
	if original_labels and growth.rows.any(func(r):return r[0] in [0,1,2,4,8,16] and original_labels.get(r[1],r[2])!=r[2]): design.original_labels=original_labels.duplicate()
	if zones: design.volumes=zones
	if duel.rows: design.melee=duel.rows.duplicate(true)
	if fx.rows: design.effects={"version":1,"rows":fx.rows.duplicate(true)}
	if gear.rows: design.equipment={"version":1,"rows":gear.rows.duplicate(true)}
	if growth.rows: design.growth={"version":1,"rows":growth.rows.duplicate(true)}
	if civic.rows: design.society={"version":1,"rows":civic.rows.duplicate(true)}
	return design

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
	ui.sim=candidate.sim
	ui.model.catalog(candidate.sim)
	for uid in candidate.sim.inventory.seed.stacks.keys()+candidate.sim.inventory.fungible(): ui.labels[uid]=candidate.sim.inventory.display(uid)
	var growth_data=candidate.sim.inventory.growth
	if growth_data:
		for key in growth_data.initial: ui.labels[growth_data.names[key]]=growth_data.labels[key]
	ui.labels.merge(candidate.resolved.config.get("names",{}),true)
	say("Valid / "+str(last.rows.size())+" placements\n"+"\n".join(candidate.warnings.slice(0,4)))
	return true

func route_preview():
	var list=selected()
	if list.size()!=1 or not validate(): return
	var key=list[0].stable_id
	var sim=candidate.sim
	var nav=sim.nav
	var dest=sim.state.people[key].pos if key in sim.ids else nav.footprint.get(key)
	if not dest: return say("Choose a resident or service",true)
	var steps=nav.route(nav.cm(candidate.spawn),dest)
	if not steps: return say("No route from spawn. Check locked doors and landings.",true)
	if is_instance_valid(guide): guide.free()
	guide=candidate.overlay(steps)
	guide.set_meta("guide",true)
	root.add_child(guide)
	say("Route from spawn / %d edges"%(steps.size()-1))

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
	if FileAccess.file_exists(path) and not saved.has(path): return say("Reopen the existing location to retain identity history",true)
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
	ui.playing=true
	ui.seeds.clear()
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
