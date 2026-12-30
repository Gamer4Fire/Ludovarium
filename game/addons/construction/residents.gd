@tool
extends AcceptDialog
const Sim=preload("res://life/sim.gd")
var people=OptionButton.new()
var editor=TextEdit.new()
var trace=TextEdit.new()
var status=Label.new()
var fields={}
var sites=OptionButton.new()
var kit
var preview
var current=""
var snapshot

func action_button(parent,title,callback):
	var b=Button.new()
	b.text=title
	b.pressed.connect(callback)
	parent.add_child(b)

func setup(owner_plugin):
	kit=owner_plugin
	title="Construction Kit    /    Residents"
	min_size=Vector2i(960,520)
	get_ok_button().text="Close"
	var column=VBoxContainer.new()
	add_child(column)
	var bar=HBoxContainer.new()
	column.add_child(bar)
	bar.add_child(people)
	people.item_selected.connect(select)
	action_button(bar,"Apply",func(): save(false))
	action_button(bar,"Duplicate",func(): save(true))
	action_button(bar,"Reset preview",reset)
	action_button(bar,"+ 300 ticks",func(): advance(300))
	action_button(bar,"Live trace",live)
	var actions=HBoxContainer.new()
	column.add_child(actions)
	actions.add_child(sites)
	action_button(actions,"Toggle access",func(): change("open"))
	action_button(actions,"Take stock",func(): change("take"))
	action_button(actions,"Alarm",func(): change("alarm"))
	action_button(actions,"Displace",func(): change("displace"))
	var split=HSplitContainer.new()
	split.size_flags_vertical=Control.SIZE_EXPAND_FILL
	column.add_child(split)
	var left=VBoxContainer.new()
	left.custom_minimum_size.x=400
	split.add_child(left)
	var grid=GridContainer.new()
	grid.columns=4
	left.add_child(grid)
	for key in ["thrift","social","hunger","fatigue","food","cash","reserve"]:
		var title_label=Label.new()
		title_label.text=key.capitalize()
		grid.add_child(title_label)
		var field=SpinBox.new()
		field.max_value=100
		grid.add_child(field)
		fields[key]=field
	editor.size_flags_vertical=Control.SIZE_EXPAND_FILL
	left.add_child(editor)
	trace.editable=false
	trace.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
	trace.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	split.add_child(trace)
	column.add_child(status)
	status.clip_text=true

func show_pack():
	if not kit.loaded.has("rules"):
		kit.message("Choose a settlement pack with residents",true)
		return
	people.clear()
	sites.clear()
	for row in kit.loaded.instances:
		if row.has("mind"): people.add_item(row.id)
		if row.has("site"): sites.add_item(row.id)
	var index=0
	for i in people.item_count:
		if people.get_item_text(i)==kit.editing: index=i
	people.select(index)
	reset()
	select(index)
	if not kit.smoke: popup_centered(Vector2i(1060,600))

func select(i):
	current=people.get_item_text(i)
	for row in kit.loaded.instances:
		if row.id!=current: continue
		var extra=row.duplicate(true)
		for key in fields:
			fields[key].value=row.mind[key]
			extra.mind.erase(key)
		editor.text=JSON.stringify(extra,"  ")
	render()

func candidate():
	var row=preload("res://town/records.gd").parse_source(editor.text,"instances")
	if not row is Dictionary or not row.get("mind") is Dictionary: return {}
	for key in fields: row.mind[key]=int(fields[key].value)
	return row

func save(as_new):
	var row=candidate()
	if not row or not row.get("id") is String:
		status.text="Invalid resident JSON"
		return
	var next=kit.loaded.duplicate(true)
	if as_new:
		if row.id==current:
			row.id=kit.pack_name()+":resident_"+str(next.instances.size())
			row.x+=1
		next.instances.append(row)
	else:
		if current!=row.id:
			status.text="Use Duplicate to create a different ID"
			return
		for i in next.instances.size():
			if next.instances[i].id==current: next.instances[i]=row
	var issue=kit.validate_all(kit.pack_name(),next)
	if issue:
		status.text=issue
		return
	kit.commit(next,"Edit resident "+row.id)
	if kit.loaded!=JSON.parse_string(JSON.stringify(next)):
		status.text=kit.status.text
		return
	kit.editing=row.id
	show_pack()

func reset():
	snapshot=null
	preview=Sim.new()
	var error=preview.setup(kit.loaded)
	if error:
		status.text=error
		return
	advance(2)

func change(op):
	if snapshot: reset()
	var key=sites.get_item_text(sites.selected)
	if op=="alarm": preview.intervene(op,"",not preview.state.alarm)
	elif op=="displace": preview.intervene(op,current,[1800,1200])
	else: preview.intervene(op,key,not preview.state.sites[key].open)
	advance(3)

func advance(ticks):
	if snapshot: reset()
	preview.advance(ticks,false)
	render()

func live():
	var data=JSON.parse_string(FileAccess.get_file_as_string("user://millwater-trace.json")) if FileAccess.file_exists("user://millwater-trace.json") else null
	if not data is Dictionary or data.get("pack")!=kit.pack_name():
		status.text="Press F8 during play to export a trace for this pack"
		return
	snapshot=data
	render()

func render():
	if not current: return
	var source=snapshot if snapshot else preview
	status.text=("F8 snapshot" if snapshot else "Sandbox of saved records")+"    /    Tick "+str(source.state.tick)+"    /    Apply edits to restart preview. Close for kit undo."
	var rows=source.traces.get(current,[]).duplicate()
	if source.state.has("region"):
		for e in source.state.region.history:
			if e.actor==current or e.get("target")==current: rows.append(e)
	rows.reverse()
	trace.text=JSON.stringify({"recent":rows,"current":source.state.people.get(current,{})},"  ",false)
	trace.scroll_vertical=0
