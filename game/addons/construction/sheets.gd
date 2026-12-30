@tool
extends Window
const Sim=preload("res://life/sim.gd")
const Catalog=preload("res://life/sheets.gd")
var source=TextEdit.new()
var preview=TextEdit.new()
var list=OptionButton.new()
var status=Label.new()
var pack
var path
var original
var sim

func _init():
	title="Actors and items"
	size=Vector2i(920,560)
	visible=false
	close_requested.connect(hide)
	var panel=VBoxContainer.new()
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bar=HBoxContainer.new()
	panel.add_child(bar)
	for pair in [["Validate & preview",validate_source],["Publish records",publish],["Inspect F8 snapshot",snapshot]]:
		var b=Button.new()
		b.text=pair[0]
		b.pressed.connect(pair[1])
		bar.add_child(b)
	bar.add_child(list)
	list.item_selected.connect(inspect)
	var split=HSplitContainer.new()
	panel.add_child(split)
	split.size_flags_vertical=Control.SIZE_EXPAND_FILL
	for edit in [source,preview]:
		split.add_child(edit)
		edit.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		edit.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
	preview.editable=false
	panel.add_child(status)

func open_pack(data):
	pack=data
	path="res://packs/"+pack.id+".rpg.json"
	original=FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""
	source.text=original if original else JSON.stringify(Catalog.read(pack.id),"  ",false)
	validate_source()

func validate_source():
	var parsed=JSON.new()
	if not LifePlanner.new().validate_source(source.text,"content") or parsed.parse(source.text)!=OK or not parsed.data is Dictionary:
		status.text="Expected a JSON object at line "+str(parsed.get_error_line())
		return false
	var candidate=Sim.new()
	var error=candidate.setup(pack,parsed.data)
	if error:
		status.text=error
		return false
	sim=candidate
	list.clear()
	for id in sim.inventory.bags: list.add_item(id)
	inspect(0)
	status.text="Valid starting state   /   "+sim.inventory.schema.title
	return true

func inspect(index):
	var id=list.get_item_text(index)
	var view=sim.inventory.inspect(id)
	view.definitions=sim.inventory.definitions
	preview.text=JSON.stringify(view,"  ",false)

func snapshot():
	if not validate_source(): return
	var file="user://millwater-trace.json"
	if FileAccess.file_exists(file):
		var data=JSON.parse_string(FileAccess.get_file_as_string(file))
		if data is Dictionary and data.get("pack")==pack.id and sim.restore(data.get("state")):
			inspect(list.selected)
			status.text="Snapshot tick "+str(sim.state.tick)
			return
	status.text="Take an F8 snapshot with this world and ruleset first"

func publish():
	if not validate_source(): return false
	var current=FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""
	if current!=original:
		status.text="External edit detected. Reopen the tool."
		return false
	if current==source.text: return true
	var stage=path+".pending"
	var f=FileAccess.open(stage,FileAccess.WRITE)
	if f:
		f.store_string(source.text)
		f.close()
	if not f or FileAccess.get_file_as_string(stage)!=source.text or not SaveCommit.new().publish(ProjectSettings.globalize_path(stage),ProjectSettings.globalize_path(path)):
		status.text="Publish failed"
		return false
	original=source.text
	status.text="Published "+path
	return true
