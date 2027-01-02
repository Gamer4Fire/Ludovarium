@tool
extends EditorPlugin

const World=preload("res://town/records.gd")
var panel:VBoxContainer
var worlds=OptionButton.new()
var packs=OptionButton.new()
var filter=LineEdit.new()
var library=ItemList.new()
var placements=ItemList.new()
var details=TextEdit.new()
var status=Label.new()
var cell_x=SpinBox.new()
var cell_z=SpinBox.new()
var u=SpinBox.new()
var v=SpinBox.new()
var source=World.new()
var history=UndoRedo.new()
var editing=""
var section=""
var resident_window=preload("res://addons/construction/residents.gd").new()
var sheets=preload("res://addons/construction/sheets.gd").new()
var story_editor=preload("res://addons/construction/story_editor.gd").new()
var network=preload("res://addons/construction/network_editor.gd").new()
var road=preload("res://addons/construction/road_editor.gd").new()
var smoke=false
var testing_path=""
var disk=""
var loaded={}

func button(parent,title,callback):
	var b=Button.new()
	b.text=title
	parent.add_child(b)
	b.pressed.connect(callback)
	return b

func caption(parent,title):
	var label=Label.new()
	label.text=title
	parent.add_child(label)

func message(text,failed=false):
	status.text=text
	status.tooltip_text=text
	status.modulate=Color("ff977c") if failed else Color("94dfb6")

var locations
func _forward_3d_gui_input(cam,event):
	if locations and locations.input_camera(cam,event): return EditorPlugin.AFTER_GUI_INPUT_STOP
	return EditorPlugin.AFTER_GUI_INPUT_PASS

var guard=preload("res://addons/construction/export_guard.gd").new()
func _enter_tree():
	add_export_plugin(guard)
	set_input_event_forwarding_always_enabled()
	locations=preload("res://addons/construction/location_editor.gd").new()
	locations.setup(self)
	add_control_to_dock(DOCK_SLOT_RIGHT_BL,locations)
	if "location-studio" in OS.get_cmdline_user_args(): location_test.call_deferred()
	if "id-studio" in OS.get_cmdline_user_args(): id_test.call_deferred()
	if "contacts-studio" in OS.get_cmdline_user_args():contacts_test.call_deferred()
	if "quest-studio" in OS.get_cmdline_user_args():quest_test.call_deferred()
	if "roster-studio" in OS.get_cmdline_user_args():roster_test.call_deferred()
	if "duel-studio" in OS.get_cmdline_user_args(): duel_test.call_deferred()
	if "encounter-studio" in OS.get_cmdline_user_args(): encounter_test.call_deferred()
	if "effects-studio" in OS.get_cmdline_user_args(): effects_test.call_deferred()
	if "gear-studio" in OS.get_cmdline_user_args(): gear_test.call_deferred()
	if "growth-studio" in OS.get_cmdline_user_args(): growth_test.call_deferred()
	if "civic-studio" in OS.get_cmdline_user_args(): civic_test.call_deferred()
	if "floor-studio" in OS.get_cmdline_user_args(): floor_test.call_deferred()
	if "asset-studio" in OS.get_cmdline_user_args(): asset_test.call_deferred()
	smoke="kit-check" in OS.get_cmdline_user_args()
	panel=VBoxContainer.new()
	panel.name="ConstructionKit"
	panel.custom_minimum_size=Vector2(800,270)
	var bar=HBoxContainer.new()
	panel.add_child(bar)
	panel.add_child(story_editor)
	button(bar,"Stories",story_editor.show_editor)
	if "coordinated-test" in OS.get_cmdline_user_args(): coordinated_test.call_deferred()
	if "kit-story" in OS.get_cmdline_user_args(): story_test.call_deferred()
	panel.add_child(network)
	network.kit=self
	button(bar,"Network",func(): network.popup_centered())
	panel.add_child(road)
	road.owner_kit=self
	button(bar,"Road studio",func(): road.popup_centered())
	if "kit-network" in OS.get_cmdline_user_args(): test_network.call_deferred()
	if "kit-road" in OS.get_cmdline_user_args(): road_test.call_deferred()
	caption(bar,"World")
	bar.add_child(worlds)
	caption(bar,"Write pack")
	bar.add_child(packs)
	button(bar,"Reload",refresh)
	button(bar,"Validate",validate_world)
	button(bar,"Undo",func(): history.undo())
	button(bar,"Redo",func(): history.redo())
	bar=HBoxContainer.new()
	panel.add_child(bar)
	button(bar,"Open cell",open_cell)
	button(bar,"Play world",play)
	panel.add_child(resident_window)
	resident_window.setup(self)
	button(bar,"Residents",resident_window.show_pack)
	button(bar,"Import settlement",pick_recipe)
	panel.add_child(sheets)
	button(bar,"Actors & items",edit_sheets)
	if "kit-sheets" in OS.get_cmdline_user_args(): import_sheets.call_deferred()
	if "kit-import" in OS.get_cmdline_user_args(): import_recipe.call_deferred(OS.get_cmdline_user_args()[-1])
	var columns=HBoxContainer.new()
	columns.size_flags_vertical=Control.SIZE_EXPAND_FILL
	panel.add_child(columns)
	for title in ["Definitions & assets","Placed instances","Record inspector"]:
		var column=VBoxContainer.new()
		column.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		columns.add_child(column)
		caption(column,title)
		match columns.get_child_count():
			1:
				filter.placeholder_text="Search names, IDs or scene paths"
				column.add_child(filter)
				column.add_child(library)
				library.size_flags_vertical=Control.SIZE_EXPAND_FILL
				filter.text_changed.connect(func(_text): browse())
				library.item_selected.connect(select_library)
			2:
				column.add_child(placements)
				placements.size_flags_vertical=Control.SIZE_EXPAND_FILL
				placements.item_selected.connect(select_placement)
				var area=GridContainer.new()
				area.columns=4
				column.add_child(area)
				for pair in [["Cell X",cell_x],["Z",cell_z],["Local X",u],["Z",v]]:
					caption(area,pair[0])
					area.add_child(pair[1])
					if pair[1] in [u,v]:
						pair[1].step=.01
						pair[1].max_value=23.99
						pair[1].value=12
				var row=HBoxContainer.new()
				column.add_child(row)
				button(row,"Place selected",place)
				button(row,"Move here",move_here)
			3:
				column.add_child(details)
				details.size_flags_vertical=Control.SIZE_EXPAND_FILL
				details.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
				details.placeholder_text="Select a definition, source scene or placed instance."
				var row=HBoxContainer.new()
				column.add_child(row)
				button(row,"Apply record",func(): apply_edit(false))
				button(row,"Save as new ID",func(): apply_edit(true))
				button(row,"Remove",remove_record)
	status.clip_text=true
	panel.add_child(status)
	add_control_to_bottom_panel(panel,"Construction Kit")
	for name in World.names(): worlds.add_item(name)
	worlds.item_selected.connect(load_world)
	packs.item_selected.connect(func(_i): refresh())
	if worlds.item_count: load_world(0)
	if smoke: smoke_test.call_deferred()

func contacts_test():
	await load("res://addons/construction/contacts_test.gd").new().run(locations)

func quest_test():
	await load("res://addons/construction/quest_test.gd").new().run(locations)

func roster_test():
	await load("res://addons/construction/roster_test.gd").new().run(locations)

func duel_test():
	await load("res://addons/construction/duel_test.gd").new().run(locations)

func encounter_test():
	await load("res://addons/construction/encounter_test.gd").new().run(locations)

func effects_test():
	await load("res://addons/construction/effect_test.gd").new().run(locations)

func gear_test():
	await load("res://addons/construction/gear_test.gd").new().run(locations)

func growth_test():
	await load("res://addons/construction/growth_test.gd").new().run(locations)

func civic_test():
	await load("res://addons/construction/civic_test.gd").new().run(locations)

func floor_test():
	await load("res://addons/construction/floor_test.gd").new().run(locations)

func asset_test():
	await preload("res://addons/construction/library_test.gd").new().run(locations)

func id_test():
	await preload("res://addons/construction/id_test.gd").new().run(locations)

func location_test():
	await preload("res://addons/construction/location_test.gd").new().run(locations)

func _exit_tree():
	remove_export_plugin(guard)
	remove_control_from_docks(locations)
	locations.queue_free()
	history.clear_history()
	history.free()
	remove_control_from_bottom_panel(panel)
	panel.queue_free()

func world_name():
	return worlds.get_item_text(worlds.selected)
func pack_name():
	return packs.get_item_text(packs.selected)
func path_for(key):
	return ProjectSettings.globalize_path("res://packs/"+key+".json") if testing_path.is_empty() else testing_path

func load_world(_i):
	var error=source.open(world_name())
	if error:
		message(error,true)
		return
	packs.clear()
	for key in source.index.pack_order():
		packs.add_item(key)
		if key==source.config.edit: packs.select(packs.item_count-1)
	cell_x.max_value=source.size.x-1
	cell_z.max_value=source.size.y-1
	cell_x.value=int(source.config.spawn[0]/24)
	cell_z.value=int(source.config.spawn[1]/24)
	refresh()

func refresh():
	if packs.selected<0: return
	disk=FileAccess.get_file_as_string(path_for(pack_name()))
	loaded=World.parse_source(disk)
	if not loaded is Dictionary or loaded.get("id")!=pack_name():
		message("Invalid source pack",true)
		return
	var error=source.open(world_name(),{pack_name():loaded})
	if error:
		message(error,true)
		return
	editing=""
	section=""
	details.clear()
	placements.clear()
	for item in loaded.instances:
		var i=placements.add_item("%s    [%d, %d]"%[item.id,floori(item.x/24),floori(item.z/24)])
		placements.set_item_metadata(i,item.id)
	browse()
	message("Ready   /   "+world_name()+"   /   "+str(loaded.instances.size())+" placements in "+pack_name())

func browse():
	library.clear()
	var definitions=source.index.catalog()
	var ids=definitions.keys()
	ids.sort()
	for id in ids:
		var record=definitions[id]
		if filter.text.is_empty() or (id+" "+record.label+" "+record.scene).containsn(filter.text):
			var i=library.add_item(record.label+"   ·   "+id)
			library.set_item_metadata(i,id)
			library.set_item_tooltip(i,record.scene)
	for dir in ["art","private","kit","town"]:
		for file in DirAccess.get_files_at("res://"+dir):
			var path="res://"+dir+"/"+file
			if file.get_extension() in ["glb","tscn","scn"] and (filter.text.is_empty() or path.containsn(filter.text)):
				var i=library.add_item("Asset   /   "+file)
				library.set_item_metadata(i,path)

func inspect_record(row,group):
	editing=row.id
	section=group
	details.text=JSON.stringify(row,"  ")
	message("Editing "+editing+"   ·   Apply validates before writing")

func select_library(i):
	var id=library.get_item_metadata(i)
	if id.begins_with("res://"):
		inspect_record({"id":pack_name()+":new","kind":"prop","label":id.get_file().get_basename(),"scene":id,"size":[1,1,1]},"definitions")
		editing=""
		message("New object   ·   Set a unique ID and dimensions, then Save as new ID")
		return
	for row in loaded.definitions:
		if row.id==id:
			inspect_record(row,"definitions")
			return
	var def=source.index.catalog()[id]
	def.override=true
	inspect_record(def,"definitions")
	editing=""
	message("Inherited   ·   Place it, or Apply record to override it in a dependent pack")

func select_placement(i):
	for row in loaded.instances:
		if row.id==placements.get_item_metadata(i):
			cell_x.value=floori(row.x/24)
			cell_z.value=floori(row.z/24)
			u.value=fposmod(row.x,24)
			v.value=fposmod(row.z,24)
			inspect_record(row,"instances")
			return

func pick_recipe():
	var picker=EditorFileDialog.new()
	picker.access=EditorFileDialog.ACCESS_FILESYSTEM
	picker.file_mode=EditorFileDialog.FILE_MODE_OPEN_FILE
	picker.filters=PackedStringArray(["*.json ; Settlement recipe"])
	panel.add_child(picker)
	picker.file_selected.connect(import_recipe)
	picker.visibility_changed.connect(func():
		if not picker.visible: picker.queue_free())
	picker.popup_centered_ratio(.65)

func import_recipe(path):
	var error=preload("res://addons/construction/settlement.gd").create(path)
	if not error:
		var name=World.read_json(path).world.id
		worlds.clear()
		for key in World.names(): worlds.add_item(key)
		for i in worlds.item_count:
			if worlds.get_item_text(i)==name:
				worlds.select(i)
				load_world(i)
		error=validate_all("",{})
		if not "kit-import" in OS.get_cmdline_user_args(): EditorInterface.get_resource_filesystem().scan()
	message(error if error else "Imported and validated "+path,not error.is_empty())
	if "kit-import" in OS.get_cmdline_user_args():
		print("AUTHOR ",world_name()," ",status.text)
		get_tree().quit(int(not error.is_empty()))

func coordinates(row):
	var old=[row.get("x",0),row.get("z",0)]
	row.x=cell_x.value*24+u.value
	row.z=cell_z.value*24+v.value
	for key in ["use","post"]:
		if row.has(key):
			row[key][0]+=row.x-old[0]
			row[key][1]+=row.z-old[1]

func place():
	var selected=library.get_selected_items()
	if selected.is_empty(): return message("Select a definition",true)
	var id=library.get_item_metadata(selected[0])
	if id.begins_with("res://"): return message("Create the definition first",true)
	var row={"id":pack_name()+":placed."+str(Time.get_ticks_usec())+"."+str(randi()),"definition":id}
	coordinates(row)
	var next=loaded.duplicate(true)
	next.instances.append(row)
	commit(next,"Place "+id)

func move_here():
	if section!="instances": return message("Select a placement first",true)
	var next=loaded.duplicate(true)
	for row in next.instances:
		if row.id==editing:
			coordinates(row)
			commit(next,"Move "+editing)
			return

func apply_edit(as_new):
	if section.is_empty(): return message("No selection",true)
	var parser=JSON.new()
	if not LifePlanner.new().validate_source(details.text,section) or parser.parse(details.text)!=OK or not parser.data is Dictionary:
		return message("Invalid record JSON   ·   "+parser.get_error_message(),true)
	var row=parser.data
	var next=loaded.duplicate(true)
	if as_new or editing.is_empty():
		if as_new: row.erase("override")
		next[section].append(row)
	else:
		if row.get("id")!=editing: return message("IDs are permanent. Use Save as new ID.",true)
		for i in next[section].size():
			if next[section][i].id==editing: next[section][i]=row
	commit(next,"Edit "+section)

func remove_record():
	if editing.is_empty(): return message("Select a local record",true)
	var next=loaded.duplicate(true)
	next[section]=next[section].filter(func(row): return row.id!=editing)
	commit(next,"Remove "+editing)

func validate_all(key,value):
	var prefixes=[]
	for i in worlds.item_count:
		var name=worlds.get_item_text(i)
		var candidate=World.new()
		var error=candidate.open(name,{key:value})
		if error: return name+"   /   "+error
		if candidate.config.save.to_lower() in prefixes: return "Duplicate save prefix"
		prefixes.append(candidate.config.save.to_lower())
		if key.is_empty():
			var entry=load(candidate.config.entry).instantiate()
			var correct=entry.get("world_id")==name
			entry.free()
			if not correct: return "Launch scene mismatch for "+name
			for z in candidate.size.y:
				for x in candidate.size.x:
					var scene=load(candidate.config.cells+"/%d_%d.tscn"%[x,z])
					if not scene is PackedScene or not scene.can_instantiate(): return "Invalid cell in "+name
	return ""

func validate_world():
	var error=validate_all("",{})
	message(error if error else "All saved worlds and references valid",not error.is_empty())

func commit(next,title):
	var error=validate_all(pack_name(),next)
	if error: return message(error,true)
	var path=path_for(pack_name())
	if FileAccess.get_file_as_string(path)!=disk: return message("Pack changed outside the kit. Reload first.",true)
	var text=JSON.stringify(next,"  ",false)+"\n"
	history.create_action(title)
	history.add_do_method(write_change.bind(path,disk,text))
	history.add_undo_method(write_change.bind(path,text,disk))
	history.commit_action()

func write_change(path,before,after):
	if FileAccess.get_file_as_string(path)!=before: return message("External change detected. Reload.",true)
	var candidate=World.parse_source(after)
	if not candidate is Dictionary: return message("Invalid pack source",true)
	var error=validate_all(candidate.id,candidate)
	if error: return message(error,true)
	var file=FileAccess.open(path+".pending",FileAccess.WRITE)
	if not file: return message("Cannot write "+path,true)
	file.store_string(after)
	file.flush()
	file.close()
	if FileAccess.get_file_as_string(path+".pending")!=after or not SaveCommit.new().publish(path+".pending",path):
		return message("Commit failed",true)
	refresh()

func open_cell():
	EditorInterface.open_scene_from_path(source.config.cells+"/%d_%d.tscn"%[cell_x.value,cell_z.value])

func play():
	var error=validate_all("",{})
	if error: return message(error,true)
	EditorInterface.play_custom_scene(source.config.entry)

func smoke_test():
	for i in 10: await get_tree().process_frame
	while EditorInterface.get_resource_filesystem().is_scanning(): await get_tree().process_frame
	var failures=[]
	if validate_all("",{})!="": failures.append("worlds")
	var admitted=library.item_count
	if admitted<source.index.catalog().size()+5: failures.append("assets")
	testing_path=ProjectSettings.globalize_path((((((("res://../results/m12c/editor.save" if OS.get_environment("LUDO_M12C")=="1" else "res://../results/m12b/editor.save" if OS.get_environment("LUDO_M12B")=="1" else "res://../results/m12a/editor.save" if OS.get_environment("LUDO_M12A")=="1" else "res://../results/m11e/editor.save" if OS.get_environment("LUDO_M11E")=="1" else "res://../results/m11d/editor.save" if OS.get_environment("LUDO_M11D")=="1" else "res://../results/m11c/editor.save" if OS.get_environment("LUDO_M11C")=="1" else "res://../results/m11b/editor.save" if OS.get_environment("LUDO_M11B")=="1" else "res://../results/m11a/editor.save" if OS.get_environment("LUDO_M11A")=="1" else "res://../results/m10c/editor.save" if OS.get_environment("LUDO_M10C")=="1" else "res://../results/m10b/editor.save" if OS.get_environment("LUDO_M10B")=="1" else "res://../results/m10a/editor.save" if OS.get_environment("LUDO_M10A")=="1" else "res://../results/m09b/editor.save" if OS.get_environment("LUDO_M09B")=="1" else "res://../results/m09a/editor.save" if OS.get_environment("LUDO_M09A")=="1" else "res://../results/m08e/editor.save" if OS.get_environment("LUDO_M08E")=="1" else "res://../results/m08d/editor.save" if OS.get_environment("LUDO_M08D")=="1" else "res://../results/m08c/editor.save" if OS.get_environment("LUDO_M08C")=="1" else "res://../results/m08b/editor.save" if OS.get_environment("LUDO_M08B")=="1" else "res://../results/m08a/editor.save" if OS.get_environment("LUDO_M08A")=="1" else "res://../results/m07d/editor.save" if OS.get_environment("LUDO_M07D")=="1" else "res://../results/m07c/editor.save" if OS.get_environment("LUDO_M07C")=="1" else "res://../results/m07b/editor.save") if OS.get_environment("LUDO_M07B")=="1" else "res://../results/m07a/editor.save") if OS.get_environment("LUDO_M07A")=="1" else "res://../results/m07/editor.save") if OS.get_environment("LUDO_M07")=="1" else "res://../results/m06/editor.save") if OS.get_environment("LUDO_M06")=="1" else "res://../results/m05/editor.save") if OS.get_environment("LUDO_M05")=="1" else "res://../results/m03/editor.save"))
	var file=FileAccess.open(testing_path,FileAccess.WRITE)
	file.store_string(disk)
	file.close()
	refresh()
	var count=loaded.instances.size()
	filter.text="core:crate"
	browse()
	if library.item_count!=1: failures.append("search")
	library.select(0)
	select_library(0)
	place()
	if loaded.instances.size()!=count+1:
		printerr("Placement rejected ",status.text)
		failures.append("place")
	select_placement(count)
	cell_x.value=0
	u.value=3
	move_here()
	if loaded.instances.back().x!=3: failures.append("move")
	history.undo()
	if loaded.instances.back().x==3: failures.append("undo")
	history.redo()
	if loaded.instances.back().x!=3: failures.append("redo")
	select_placement(count)
	details.text=details.text.replace("core:crate","unknown:bad")
	apply_edit(false)
	if loaded.instances.back().definition!="core:crate": failures.append("validation")
	select_placement(count)
	remove_record()
	if loaded.instances.size()!=count: failures.append("remove")
	filter.text="res://kit/battery"
	browse()
	select_library(0)
	var record=World.parse_source(details.text,section)
	record.id=pack_name()+":editor.smoke"
	details.text=JSON.stringify(record)
	apply_edit(true)
	if not source.index.catalog().has(record.id): failures.append("definition")
	history.undo()
	if source.index.catalog().has(record.id): failures.append("undo definition")
	if "life-kit" in OS.get_cmdline_user_args():
		await check_resident(failures)
	print("KIT failures=",failures.size()," ",failures," ",status.text)
	get_tree().quit(failures.size())

func check_resident(failures):
	history.clear_history()
	testing_path=""
	for i in worlds.item_count:
		if worlds.get_item_text(i)=="vale":
			worlds.select(i)
			load_world(i)
	testing_path=ProjectSettings.globalize_path((((((("res://../results/m12c/ninth.json" if OS.get_environment("LUDO_M12C")=="1" else "res://../results/m12b/ninth.json" if OS.get_environment("LUDO_M12B")=="1" else "res://../results/m12a/ninth.json" if OS.get_environment("LUDO_M12A")=="1" else "res://../results/m11e/ninth.json" if OS.get_environment("LUDO_M11E")=="1" else "res://../results/m11d/ninth.json" if OS.get_environment("LUDO_M11D")=="1" else "res://../results/m11c/ninth.json" if OS.get_environment("LUDO_M11C")=="1" else "res://../results/m11b/ninth.json" if OS.get_environment("LUDO_M11B")=="1" else "res://../results/m11a/ninth.json" if OS.get_environment("LUDO_M11A")=="1" else "res://../results/m10c/ninth.json" if OS.get_environment("LUDO_M10C")=="1" else "res://../results/m10b/ninth.json" if OS.get_environment("LUDO_M10B")=="1" else "res://../results/m10a/ninth.json" if OS.get_environment("LUDO_M10A")=="1" else "res://../results/m09b/ninth.json" if OS.get_environment("LUDO_M09B")=="1" else "res://../results/m09a/ninth.json" if OS.get_environment("LUDO_M09A")=="1" else "res://../results/m08e/ninth.json" if OS.get_environment("LUDO_M08E")=="1" else "res://../results/m08d/ninth.json" if OS.get_environment("LUDO_M08D")=="1" else "res://../results/m08c/ninth.json" if OS.get_environment("LUDO_M08C")=="1" else "res://../results/m08b/ninth.json" if OS.get_environment("LUDO_M08B")=="1" else "res://../results/m08a/ninth.json" if OS.get_environment("LUDO_M08A")=="1" else "res://../results/m07d/ninth.json" if OS.get_environment("LUDO_M07D")=="1" else "res://../results/m07c/ninth.json" if OS.get_environment("LUDO_M07C")=="1" else "res://../results/m07b/ninth.json") if OS.get_environment("LUDO_M07B")=="1" else "res://../results/m07a/ninth.json") if OS.get_environment("LUDO_M07A")=="1" else "res://../results/m07/ninth.json") if OS.get_environment("LUDO_M07")=="1" else "res://../results/m06/ninth.json") if OS.get_environment("LUDO_M06")=="1" else "res://../results/m05/ninth.json") if OS.get_environment("LUDO_M05")=="1" else "res://../results/m04/ninth.json"))
	var f=FileAccess.open(testing_path,FileAccess.WRITE)
	f.store_string(disk)
	f.close()
	refresh()
	var tool=resident_window
	tool.show_pack()
	var row=tool.candidate()
	row.id="vale:reviewer"
	row.x=15
	row.z=12
	row.mind.shift=[100,5000]
	tool.editor.text=JSON.stringify(row)
	tool.fields.food.value=1
	tool.fields.thrift.value=7
	tool.save(true)
	if tool.preview.ids.size()!=9:
		failures.append("ninth")
		return
	history.undo()
	if loaded.instances.any(func(item): return item.id=="vale:reviewer"): failures.append("undo NPC")
	history.redo()
	editing=row.id
	tool.show_pack()
	tool.fields.thrift.value=4
	tool.save(false)
	history.undo()
	editing=row.id
	tool.show_pack()
	if tool.fields.thrift.value!=7: failures.append("undo traits")
	tool.advance(298)
	var hash_value=tool.preview.digest()
	if not tool.trace.text.contains("eat@vale:reviewer"): failures.append("decision trace")
	var out=FileAccess.open((((((("res://../results/m12c/editor.txt" if OS.get_environment("LUDO_M12C")=="1" else "res://../results/m12b/editor.txt" if OS.get_environment("LUDO_M12B")=="1" else "res://../results/m12a/editor.txt" if OS.get_environment("LUDO_M12A")=="1" else "res://../results/m11e/editor.txt" if OS.get_environment("LUDO_M11E")=="1" else "res://../results/m11d/editor.txt" if OS.get_environment("LUDO_M11D")=="1" else "res://../results/m11c/editor.txt" if OS.get_environment("LUDO_M11C")=="1" else "res://../results/m11b/editor.txt" if OS.get_environment("LUDO_M11B")=="1" else "res://../results/m11a/editor.txt" if OS.get_environment("LUDO_M11A")=="1" else "res://../results/m10c/editor.txt" if OS.get_environment("LUDO_M10C")=="1" else "res://../results/m10b/editor.txt" if OS.get_environment("LUDO_M10B")=="1" else "res://../results/m10a/editor.txt" if OS.get_environment("LUDO_M10A")=="1" else "res://../results/m09b/editor.txt" if OS.get_environment("LUDO_M09B")=="1" else "res://../results/m09a/editor.txt" if OS.get_environment("LUDO_M09A")=="1" else "res://../results/m08e/editor.txt" if OS.get_environment("LUDO_M08E")=="1" else "res://../results/m08d/editor.txt" if OS.get_environment("LUDO_M08D")=="1" else "res://../results/m08c/editor.txt" if OS.get_environment("LUDO_M08C")=="1" else "res://../results/m08b/editor.txt" if OS.get_environment("LUDO_M08B")=="1" else "res://../results/m08a/editor.txt" if OS.get_environment("LUDO_M08A")=="1" else "res://../results/m07d/editor.txt" if OS.get_environment("LUDO_M07D")=="1" else "res://../results/m07c/editor.txt" if OS.get_environment("LUDO_M07C")=="1" else "res://../results/m07b/editor.txt") if OS.get_environment("LUDO_M07B")=="1" else "res://../results/m07a/editor.txt") if OS.get_environment("LUDO_M07A")=="1" else "res://../results/m07/editor.txt") if OS.get_environment("LUDO_M07")=="1" else "res://../results/m06/editor.txt") if OS.get_environment("LUDO_M06")=="1" else "res://../results/m05/editor.txt") if OS.get_environment("LUDO_M05")=="1" else "res://../results/m04/editor.txt"),FileAccess.WRITE)
	out.store_line(hash_value)
	out.close()
	tool.change("alarm")
	if not tool.preview.state.alarm: failures.append("alarm preview")
	print("RESIDENTS ",tool.preview.ids.size()," tick=300 hash=",hash_value)

func edit_sheets():
	if not source.config.has("simulation"): return message("Select a living settlement first",true)
	sheets.open_pack(source.find_pack(source.config.simulation))
	sheets.popup_centered()

func import_sheets():
	var failures=0
	for arg in OS.get_cmdline_user_args():
		if not arg.ends_with(".rpg.json"): continue
		var id=arg.get_file().trim_suffix(".rpg.json")
		if not id.is_valid_identifier(): failures+=1; continue
		var data=World.read_json("res://packs/"+id+".json")
		if not data is Dictionary or not FileAccess.file_exists(arg): failures+=1; continue
		sheets.open_pack(data)
		sheets.source.text=FileAccess.get_file_as_string(arg)
		if (sheets.original and sheets.original!=sheets.source.text) or not sheets.publish():
			printerr("FAIL ",id," changed or invalid ",sheets.status.text)
			failures+=1
			continue
		print("SHEETS ",id," ",sheets.status.text," ",sheets.sim.inventory.inspect("player"))
	print("KIT SHEETS failures=",failures)
	get_tree().quit(failures)


func road_test():
	await get_tree().process_frame
	if DisplayServer.get_name()=="headless": road.visible=true
	else: road.popup_centered()
	for i in 8: await get_tree().process_frame
	var ok=true
	# Drive the visible fields, button signals and map input, including a bad layout.
	for pair in [["world","highroad"],["west","Brindle"],["east","Cairnwick"],["who_w","Orla"],["who_e","Perrin"],["seller","Iven"],["cargo","Sunstone"]]:
		var field=road.fields[pair[0]]
		field.text=pair[1]
		field.text_changed.emit(field.text)
	road.fields.shift_e.value=240
	road.fields.price.value=9
	for x in [29,36,96,156,163]:
		var click=InputEventMouseButton.new()
		click.pressed=true
		click.button_index=MOUSE_BUTTON_LEFT
		click.position=Vector2(24+x*(road.map.size.x-48)/192,64)
		road.map.gui_input.emit(click)
	road.connect_button.pressed.emit()
	road.undo_button.pressed.emit()
	ok=ok and not road.state.connected
	road.redo_button.pressed.emit()
	ok=ok and road.state.connected
	road.fields.purse.value=1
	var rejected=not road.validate_design()
	print("REJECT ",road.last_error)
	ok=ok and rejected
	road.undo_button.pressed.emit()
	road.fields.origin.select(1)
	road.fields.origin.item_selected.emit(1)
	var reverse=road.validate_design()
	ok=ok and reverse!=null
	if reverse:
		var trip=preload("res://life/sim.gd").new()
		var error=trip.setup(reverse.pack,reverse.catalog)
		if not error:
			trip.advance(5000,false)
			ok=ok and trip.state.region.sold and trip.state.region.receipt.buyer=="highroad:orla"
			print("REVERSE ",trip.state.region.receipt)
		else: ok=false
	road.undo_button.pressed.emit()
	print("ROAD DESIGN ",JSON.stringify(road.state))
	road.publish_button.pressed.emit()
	print("PUBLISH ",road.status.text)
	ok=ok and road.status.text.contains("Saved")
	if ok:
		var expected=road.state.duplicate()
		source.open("highroad")
		road.reset()
		road.open_selected()
		ok=road.state==expected and not road.saved.is_empty()
		print("REOPEN ",ok)
		road.select_marker(2)
		road.nudge(1)
		ok=ok and road.state.stop==97
		road.undo_button.pressed.emit()
		ok=ok and road.state==expected
		print("NUDGE AND UNDO ",ok)
	if "kit-live" in OS.get_cmdline_user_args() and ok:
		for i in 20: await get_tree().process_frame
		RenderingServer.force_draw()
		road.get_texture().get_image().save_png(ProjectSettings.globalize_path((("res://../results/m12c/studio.png" if OS.get_environment("LUDO_M12C")=="1" else "res://../results/m12b/studio.png" if OS.get_environment("LUDO_M12B")=="1" else "res://../results/m12a/studio.png" if OS.get_environment("LUDO_M12A")=="1" else "res://../results/m11e/studio.png" if OS.get_environment("LUDO_M11E")=="1" else "res://../results/m11d/studio.png" if OS.get_environment("LUDO_M11D")=="1" else "res://../results/m11c/studio.png" if OS.get_environment("LUDO_M11C")=="1" else "res://../results/m11b/studio.png" if OS.get_environment("LUDO_M11B")=="1" else "res://../results/m11a/studio.png" if OS.get_environment("LUDO_M11A")=="1" else "res://../results/m10c/studio.png" if OS.get_environment("LUDO_M10C")=="1" else "res://../results/m10b/studio.png" if OS.get_environment("LUDO_M10B")=="1" else "res://../results/m10a/studio.png" if OS.get_environment("LUDO_M10A")=="1" else "res://../results/m09b/studio.png" if OS.get_environment("LUDO_M09B")=="1" else "res://../results/m09a/studio.png" if OS.get_environment("LUDO_M09A")=="1" else "res://../results/m08e/studio.png" if OS.get_environment("LUDO_M08E")=="1" else "res://../results/m08d/studio.png" if OS.get_environment("LUDO_M08D")=="1" else "res://../results/m08c/studio.png" if OS.get_environment("LUDO_M08C")=="1" else "res://../results/m08b/studio.png" if OS.get_environment("LUDO_M08B")=="1" else "res://../results/m08a/studio.png" if OS.get_environment("LUDO_M08A")=="1" else "res://../results/m07d/studio.png" if OS.get_environment("LUDO_M07D")=="1" else "res://../results/m07c/studio.png" if OS.get_environment("LUDO_M07C")=="1" else "res://../results/m07b/studio.png") if OS.get_environment("LUDO_M07B")=="1" else "res://../results/m07a/studio.png")))
		road.test_button.pressed.emit()
		await get_tree().create_timer(4).timeout
		ok=EditorInterface.is_playing_scene()
		print("PLAYTEST running=",ok)
		if ok: EditorInterface.stop_playing_scene()
	print("ROAD KIT ok=",ok)
	get_tree().quit(int(not ok))

func test_network():
	await preload("res://addons/construction/network_test.gd").new().run(self)

func story_test():
	await preload("res://addons/construction/story_test.gd").new().run(self)

func coordinated_test():
	await preload("res://addons/construction/coordinated_test.gd").new().run(self)
