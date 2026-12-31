@tool
extends Window
const Gear=preload("res://life/equipment.gd")
var dock
var rows=[]
var list=ItemList.new()
var form=GridContainer.new()
var kind=OptionButton.new()
var controls=[]
var note=Label.new()
var model
var current=-1

func setup(host):
	dock=host
	title="Items and equipment"
	size=Vector2i(920,666)
	close_requested.connect(hide)
	var bg=ColorRect.new()
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color=Color("202833")
	var body=VBoxContainer.new()
	add_child(body)
	body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT,Control.PRESET_MODE_MINSIZE,14)
	for text in Gear.KINDS: kind.add_item(text)
	body.add_child(kind)
	kind.item_selected.connect(func(k): fields(k))
	form.columns=4
	body.add_child(form)
	var bar=HBoxContainer.new()
	body.add_child(bar)
	dock.kit.button(bar,"New",func():fields(kind.selected))
	dock.kit.button(bar,"Apply",commit)
	dock.kit.button(bar,"Remove rule",erase)
	dock.kit.button(bar,"Undo",func():history().undo())
	dock.kit.button(bar,"Redo",func():history().redo())
	dock.kit.button(bar,"Close",hide)
	note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	body.add_child(note)
	list.size_flags_vertical=Control.SIZE_EXPAND_FILL
	list.item_selected.connect(func(i): fields(rows[i][0],i))
	body.add_child(list)

func history():
	var m=dock.kit.get_undo_redo()
	return m.get_history_undo_redo(m.get_object_history_id(dock.root))

func open():
	if not dock.validate(): return false
	populate()
	popup_centered()
	return true

func populate():
	model=dock.candidate.sim.inventory.equipment
	if not model:
		model=Gear.new()
		model.collect(dock.candidate.sim,dock.candidate.resolved)
	list.clear()
	for r in rows:
		list.add_item(Gear.KINDS[r[0]]+"   "+str(r.slice(1))+"   "+(model.summary(r[1]) if r[0]==2 else ""))
	fields(kind.selected)

func cell(label,node):
	var l=Label.new()
	l.text=label
	form.add_child(l)
	form.add_child(node)
	node.custom_minimum_size.x=245
	node.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	controls.append(node)
	return node

func text_box(label,permanent=false):
	var t=cell(label,LineEdit.new())
	t.max_length=64 if permanent else 48
	t.editable=not permanent or current<0
	if permanent:
		t.placeholder_text="pack:permanent_id"
		t.text_changed.connect(func(value):
			var clean=""
			for c in value:
				if c.to_lower() in "abcdefghijklmnopqrstuvwxyz0123456789_:" and (c!=":" or not ":" in clean): clean+=c
			if value!=clean: t.text=clean; t.caret_column=clean.length())

func integer(label,lo,hi):
	var s=cell(label,SpinBox.new())
	s.min_value=lo
	s.max_value=hi
	s.step=1
	s.rounded=true

func menu(label,values,options=[]):
	var m=cell(label,OptionButton.new())
	m.fit_to_longest_item=false
	for i in values.size():
		var v=values[i]
		var text=options[i] if options else str(v)
		if not options and model.labels.has(v): text=model.labels[v]+"  ["+str(v)+"]"
		m.add_item(text)
		m.set_item_metadata(i,v)

func fields(k,index=-1):
	current=index
	kind.select(k)
	for node in form.get_children():
		form.remove_child(node)
		node.queue_free()
	controls.clear()
	var inv=dock.candidate.sim.inventory
	if k in [0,1,2,5]: text_box("Stable ID",true)
	if k in [0,2]: text_box("Name")
	match k:
		0: menu("Rigs",[1,2,3],["Runner","Walker","Runner + Walker"])
		1:
			menu("Profile",model.profiles.keys())
			integer("Body zone",0,31)
			integer("Layer",0,7)
			menu("Overlap",[0,1],["Layered","Exclusive zone"])
			menu("Anchor",Gear.BONES)
		2:
			integer("Grams",0,1000000)
			integer("Coins",0,1000000)
			integer("Stack cap",1,1000000)
			menu("Attachment",range(Gear.SHAPES.size()),Gear.SHAPES)
			cell("Tint",ColorPickerButton.new()).edit_alpha=false
		3:
			menu("Item",model.items.keys())
			menu("Slot",model.slots.keys())
		4,7:
			menu("Item",model.items.keys())
			menu("Stat",model.fields.map(func(x):return inv.stat_key(x)))
			integer("Points",1,1000)
		5:
			menu("Item",model.items.keys())
			menu("Owner",model.actors+inv.schema.containers.keys())
			integer("Quantity",1,1000000)
			integer("Condition / 10k",0,10000)
			controls[-1].value=10000
			menu("Worn",[0,1],["In bag","Equipped"])
		6:
			menu("Actor",model.actors,model.actors.map(func(x):return x+" / "+model.rig_types[x]))
			menu("Profile",model.profiles.keys())
	if index>=0: fill(rows[index])
	var v=model.views.get("player")
	note.text="Use the same zone for layers on one part. Slot order sets the first attachment anchor."
	if v: note.text+="\nPlayer   "+str(v.grams)+" g   "+str(v.stats)+"   "+str(v.maxima)

func fill(row):
	if controls.size()+1!=row.size(): return false
	for i in controls.size():
		var node=controls[i]
		var v=row[i+1]
		if node is OptionButton:
			var j=range(node.item_count).find_custom(func(idx):return node.get_item_metadata(idx)==v)
			if j<0: return reject("Unknown selector "+str(v))
			node.select(j)
		elif node is SpinBox:
			if not v is int or v<node.min_value or v>node.max_value: return reject("Integer outside bounds")
			node.value=v
		elif node is LineEdit: node.text=v
		else: node.color=Color(v)
	return true

func author(row):
	fields(row[0])
	return fill(row) and commit()

func reject(why):
	note.text="Cannot apply / "+why
	return false

func commit():
	var row=[kind.selected]
	for n in controls:
		if n is OptionButton:
			if n.selected<0: return reject("Define the referenced record first")
			row.append(n.get_item_metadata(n.selected))
		elif n is LineEdit: row.append(n.text)
		elif n is SpinBox: row.append(int(n.value))
		else: row.append(n.color.to_html(false))
	var next=rows.duplicate(true)
	if current<0: next.append(row)
	else:
		if row[0] in [0,1,2,5] and row[1]!=rows[current][1]: return reject("Permanent ID")
		if row[0]==5 and row[2]!=rows[current][2]: return reject("An instance cannot change archetype")
		next[current]=row
	return change(next)

func erase():
	if current<0 or rows[current][0] in [0,1,2,5]: return reject("Select a non-definition rule")
	var next=rows.duplicate(true)
	next.remove_at(current)
	return change(next)

func change(next):
	var doc=dock.document()
	doc.equipment={"version":1,"rows":next}
	var issue=dock.Location.new().compile_document(doc,dock.ui.draft)
	if issue: return reject(issue)
	var m=dock.kit.get_undo_redo()
	m.create_action("Edit equipment",UndoRedo.MERGE_DISABLE,dock.root)
	m.add_do_method(self,"restore",next)
	m.add_undo_method(self,"restore",rows)
	m.commit_action()
	return true

func restore(next):
	rows=next
	if dock.validate(): populate()
	else: reject(dock.status.text)
