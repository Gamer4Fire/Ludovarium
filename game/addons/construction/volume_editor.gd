@tool
extends VBoxContainer
var dock
var identity=LineEdit.new()
var effect=OptionButton.new()
var phase=OptionButton.new()
var cadence=SpinBox.new()
var dimensions=[]
var edit=null
var zone_list=OptionButton.new()

func setup(host):
	dock=host
	hide()
	add_child(zone_list)
	zone_list.item_selected.connect(pick)
	identity.placeholder_text="pack:volume_id"
	identity.max_length=95
	add_child(identity)
	add_child(effect)
	effect.fit_to_longest_item=false
	for title in ["Enter","Stay (includes entry)","Exit"]: phase.add_item(title)
	add_child(phase)
	cadence.min_value=5
	cadence.max_value=1000000
	cadence.step=5
	cadence.value=60
	cadence.suffix="ticks between attempts"
	add_child(cadence)
	for axis in ["width","height","depth"]:
		var field=SpinBox.new()
		field.min_value=10
		field.max_value=2400
		field.step=1
		field.value=200
		field.suffix="cm "+axis
		add_child(field)
		dimensions.append(field)
	dock.button(self,"Place at next click",func(): dock.mode="volume";dock.say("Click the floor in the 3D view"))
	dock.button(self,"Update selected volume",func():
		if is_instance_valid(edit) and edit.get_parent()==dock.root: submit(edit.position))
	dock.button(self,"Remove volume",func():
		if is_instance_valid(edit) and edit.get_parent()==dock.root: replace(edit,null))

func open():
	if not dock.validate(): return false
	show()
	effect.clear()
	var fx=dock.candidate.sim.inventory.effects
	if fx:
		for i in fx.ids.size():
			if fx.sources[i]!=4: continue
			var id=fx.ids[i]
			effect.add_item(fx.names[id]+" / "+id)
			effect.set_item_metadata(effect.item_count-1,id)
	refresh()
	if not effect.item_count: return dock.say("Define a Gameplay effect with Automatic volume activation",true)
	return true

func refresh():
	zone_list.clear()
	zone_list.add_item("New volume")
	for node in dock.root.get_children():
		if node.has_meta("volume"):
			zone_list.add_item(node.get_meta("volume")[0])
			zone_list.set_item_metadata(zone_list.item_count-1,node.get_instance_id())
	pick(0)

func pick(i):
	edit=instance_from_id(zone_list.get_item_metadata(i)) if i else null
	identity.editable=not i
	identity.text=""
	if not i: return
	var r=record(edit)
	if not r: return
	dock.select_node(edit)
	identity.text=r[0]
	for j in effect.item_count:
		if r[1]==effect.get_item_metadata(j): effect.select(j)
	phase.select(r[2])
	cadence.value=r[3]
	for j in 3: dimensions[j].value=r[5][j]

func create(r):
	var node=MeshInstance3D.new()
	node.set_meta("volume",r.slice(0,4))
	node.name="Volume_"+r[0].replace(":","_")
	var mesh=BoxMesh.new()
	var base=ArrayMesh.new()
	var data=mesh.get_mesh_arrays()
	var points=data[Mesh.ARRAY_VERTEX]
	for j in points.size(): points[j].y+=.5
	data[Mesh.ARRAY_VERTEX]=points
	base.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	node.mesh=base
	var mat=StandardMaterial3D.new()
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color=[Color(1,.25,.08,.31),Color(.1,.8,.95,.3),Color(.7,.3,1,.34)][r[2]]
	node.material_override=mat
	node.position=Vector3(r[4][0],r[4][1],r[4][2])*.01
	node.scale=Vector3(r[5][0],r[5][1],r[5][2])*.01
	return node

func record(node):
	if not node.rotation.is_zero_approx() or not node.position.is_finite() or not node.scale.is_finite(): return []
	var row=node.get_meta("volume").duplicate()
	for v in [node.position,node.scale]:
		if v.abs().max_axis_index()>=0 and v.abs()[v.abs().max_axis_index()]>10000: return []
		row.append([roundi(v.x*100),roundi(v.y*100),roundi(v.z*100)])
	return row

func submit(at):
	if effect.selected<0: return dock.say("Choose an automatic effect",true)
	if not at.is_finite() or not dock.Location.Sim.Sheets.key(identity.text): return dock.say("Choose a namespaced volume ID",true)
	var row=[identity.text,effect.get_item_metadata(effect.selected),phase.selected,int(cadence.value),[roundi(at.x*100),roundi(at.y*100),roundi(at.z*100)],dimensions.map(func(n):return int(n.value))]
	var doc=dock.document()
	if not doc: return dock.say("Fix invalid canvas geometry first",true)
	if edit: doc.volumes.erase(record(edit))
	if not doc.has("volumes"): doc.volumes=[]
	doc.volumes.append(row)
	var error=dock.Location.new().compile_document(doc,dock.ui.draft)
	if error: return dock.say(error,true)
	replace(edit,create(row))
	return true

func replace(old,next):
	var manager=dock.kit.get_undo_redo()
	manager.create_action("Edit exposure volume",UndoRedo.MERGE_DISABLE,dock.root)
	if old:
		manager.add_do_method(dock,"remove",old)
		manager.add_undo_reference(old)
	if next:
		manager.add_do_method(dock,"insert",next)
		manager.add_do_reference(next)
		manager.add_undo_method(dock,"remove",next)
	if old: manager.add_undo_method(dock,"insert",old)
	manager.add_do_method(self,"refresh")
	manager.add_undo_method(self,"refresh")
	manager.commit_action()
	dock.validate()
