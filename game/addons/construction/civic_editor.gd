@tool
extends Window
const Rules=preload("res://life/society.gd")
var dock
var rows=[]
var list=ItemList.new()
var kind=OptionButton.new()
var left=OptionButton.new()
var right=OptionButton.new()
var identity=LineEdit.new()
var title_edit=LineEdit.new()
var value=SpinBox.new()
var note=Label.new()
var model
var current=-1

func setup(host):
	dock=host
	title="Factions  /  membership, access and evidence"
	size=Vector2i(840,590)
	close_requested.connect(hide)
	var backdrop=ColorRect.new()
	backdrop.color=Color("202833")
	backdrop.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel=VBoxContainer.new()
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT,Control.PRESET_MODE_MINSIZE,14)
	for label in Rules.LABELS: kind.add_item(label)
	panel.add_child(kind)
	kind.item_selected.connect(func(_i): current=-1; fields())
	var line=HBoxContainer.new()
	panel.add_child(line)
	identity.placeholder_text="group:permanent_id"
	title_edit.placeholder_text="Faction name"
	identity.max_length=64
	title_edit.max_length=48
	identity.text_changed.connect(func(text):
		var clean=""
		for c in text:
			if c.to_lower() in "abcdefghijklmnopqrstuvwxyz0123456789_:" and (c!=":" or not ":" in clean): clean+=c
		if clean!=text: identity.text=clean; identity.caret_column=clean.length())
	for control in [identity,title_edit,left,right]:
		line.add_child(control)
		control.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		control.custom_minimum_size.x=230
	for menu in [left,right]: menu.fit_to_longest_item=false
	value.step=1
	value.rounded=true
	value.custom_minimum_size.x=100
	line.add_child(value)
	var buttons=HBoxContainer.new()
	panel.add_child(buttons)
	dock.kit.button(buttons,"New",func():current=-1;fields())
	dock.kit.button(buttons,"Apply",commit)
	dock.kit.button(buttons,"Remove rule",erase)
	dock.kit.button(buttons,"Undo",func():history().undo())
	dock.kit.button(buttons,"Redo",func():history().redo())
	dock.kit.button(buttons,"Close",hide)
	panel.add_child(note)
	note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	list.size_flags_vertical=Control.SIZE_EXPAND_FILL
	list.item_selected.connect(edit)
	panel.add_child(list)

func history():
	var mgr=dock.kit.get_undo_redo()
	return mgr.get_history_undo_redo(mgr.get_object_history_id(dock.root))

func open():
	if not dock.validate(): return false
	populate()
	popup_centered()
	return true

func label(id):
	return model.labels.get(id,dock.ui.labels.get(id,id.get_slice(":",1).capitalize()))+"   ["+id+"]"

func populate():
	model=dock.candidate.sim.society
	if not model:
		model=Rules.new()
		model.index(dock.candidate.sim,dock.ui.draft.nodes)
	list.clear()
	for r in rows:
		list.add_item("%s    %s  →  %s    %d"%[Rules.LABELS[r[0]],label(r[1]),label(r[2]) if r[0]!=0 else r[2],r[3]])
	current=-1
	fields()

func fill(menu,types):
	menu.clear()
	for i in model.keys.size():
		if model.types[i] in types:
			menu.add_item(label(model.keys[i]))
			menu.set_item_metadata(menu.item_count-1,model.keys[i])

func fields():
	var k=kind.selected
	value.min_value=Rules.LOW[k]
	value.max_value=Rules.HIGH[k]
	value.value=clampi(1,value.min_value,value.max_value)
	identity.visible=k==0
	title_edit.visible=k==0
	identity.editable=current<0
	left.visible=k!=0
	right.visible=k not in [0,3,4]
	fill(left,Rules.LEFT[k])
	fill(right,Rules.RIGHT[k])
	if current<0:
		identity.clear()
		title_edit.clear()
	note.text=["Permanent ID, display name and number of ranks. Rank zero means outsider.","Person and faction. Rank starts at 1.","Directed relation. −100 excludes dual membership.","Local starting score.","Wider starting reputation.","Property or shop and minimum rank.","Named observer within this many metres of the taking.","Witness and recipient. A report changes wider reputation by this amount.","Topic and faction. Minimum rank.","Topic and faction. Minimum local standing.","Topic and faction. Minimum wider reputation.","Topic and observer. 1 requires knowledge, 0 requires ignorance.","One-time progress reply and rank to grant.","One-time progress reply and wider reputation change.","Shop and faction. Minimum local score."][k]

func pick(menu,id):
	for i in menu.item_count:
		if menu.get_item_metadata(i)==id:
			menu.select(i)
			return true
	return false

func edit(i):
	current=i
	var r=rows[i]
	kind.select(r[0])
	fields()
	if not r[0]:
		identity.text=r[1]
		title_edit.text=r[2]
	else:
		pick(left,r[1])
		pick(right,r[2])
	value.value=r[3]

func reject(message):
	note.text="Cannot apply / "+message
	return false

func commit():
	var k=kind.selected
	if k and (left.selected<0 or right.selected<0): return reject("Define the referenced records first.")
	var a=identity.text if k==0 else left.get_item_metadata(left.selected)
	var b=title_edit.text if k==0 else (a if k in [3,4] else right.get_item_metadata(right.selected))
	if current>=0 and (rows[current][0]!=k or (k==0 and rows[current][1]!=a)): return reject("Faction IDs are permanent.")
	var r=[k,a,b,int(value.value)]
	var next=rows.duplicate(true)
	if current>=0: next[current]=r
	else: next.append(r)
	return change(next)

func erase():
	if current<0 or not rows[current][0]: return reject("Select a rule. Permanent IDs cannot be deleted.")
	var next=rows.duplicate(true)
	next.remove_at(current)
	return change(next)

func change(next):
	var doc=dock.document()
	doc.society={"version":1,"rows":next}
	var issue=dock.Location.new().compile_document(doc,dock.ui.draft)
	if issue: return reject(issue)
	var mgr=dock.kit.get_undo_redo()
	mgr.create_action("Edit faction rules",UndoRedo.MERGE_DISABLE,dock.root)
	mgr.add_do_method(self,"restore",next)
	mgr.add_undo_method(self,"restore",rows)
	mgr.commit_action()
	return true

func restore(next):
	rows=next
	if dock.validate(): populate()
	else: reject(dock.status.text)
