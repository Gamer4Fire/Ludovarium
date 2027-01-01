@tool
extends "res://addons/construction/equipment_editor.gd"
const Effects=preload("res://life/effects.gd")

func setup(host):
	super.setup(host)
	title="Gameplay effects"
	size=Vector2i(1024,760)
	kind.clear()
	for name in Effects.KINDS: kind.add_item(name)

func populate():
	var inv=dock.candidate.sim.inventory
	model=inv.effects
	if not model:
		model=Effects.new()
		model.collect(inv)
	model.names.merge(dock.candidate.resolved.config.get("names",{}),true)
	model.labels=model.names
	list.clear()
	for row in rows:
		var title=model.names.get(row[1],row[1])+"  ["+row[1]+"]"
		if row[0]==1: title+="    "+row[2]+"   "+str(row[3])+" / 10000"
		if row[0]>1: title+="    "+model.names[row[3]]+"  %+d   •   %d ticks   •   "%[row[4],row[5]]+Effects.POLICIES[row[7]]
		list.add_item(Effects.KINDS[row[0]]+"   "+title)
	fields(kind.selected)

func fields(k,index=-1):
	current=index
	kind.select(k)
	for node in form.get_children():
		form.remove_child(node)
		node.queue_free()
	controls.clear()
	if k==1:
		menu("Category",model.categories)
		menu("Actor",model.people)
		integer("Basis points",0,10000)
		note.text="10000 grants immunity. Damage rounds down to whole points."
		if index>=0: fill(rows[index])
		return
	text_box("Stable ID",true)
	text_box("Title")
	note.text="Name a damage category, then define optional resistance per actor."
	if k>=2:
		menu("Field",model.stat_names if k==3 else model.pool_names)
		integer("Signed points",-1000 if k==3 else -1000000,1000 if k==3 else 1000000)
		integer("Ticks",0,1000000)
		integer("Pulse every",0,0 if k==3 else 1000000)
		menu("Stacking",[0,1,2],Effects.POLICIES)
		integer("Limit",1,16)
		menu("Cost pool",[""]+model.pool_names)
		integer("Cost",0,1000000)
		menu("Damage type",[""]+model.categories)
		menu("Activation",[0,1,2,3,4],Effects.TRIGGERS)
		menu("Origin",[""]+model.commodities+model.items+model.sites)
		integer("Units consumed",0,1000000)
		for node in controls:
			if node is SpinBox: node.value_changed.connect(func(_v): preview())
			if node is OptionButton: node.item_selected.connect(func(_i): preview())
		preview()
	if index>=0: fill(rows[index])
	if k>=2: preview()

func preview():
	if controls.size()!=14: return
	var duration=int(controls[4].value)
	var period=int(controls[5].value)
	var units=int(controls[3].value)
	var stat=kind.selected==3
	var span="until cancelled" if stat else "immediate"
	if duration: span=str(duration)+" ticks"
	if period: span+=" / "+str(int(duration/period))+" pulses"
	note.text="%+d points • "%units+span+" • "+Effects.POLICIES[controls[6].selected]+" • cost "+str(int(controls[9].value))+"\nUse pulse 0 for stats or instant resources. Refresh and exclusive require limit 1. Leave unused selectors blank."

func fill(row):
	return super.fill(row+[0] if row.size()==14 else row)

func commit():
	if current>=0 and kind.selected!=1 and controls[0].text!=rows[current][1]: return reject("Permanent ID")
	return super.commit()

func erase():
	if current<0: return reject("Select a rule")
	var next=rows.duplicate(true)
	next.remove_at(current)
	return change(next)

func change(next):
	for r in next:
		if r.size()==15 and r[12]!=3:
			if r[14]!=0: return reject("Only Consume quantity can spend units")
			r.pop_back()
	var doc=dock.document()
	if next: doc.effects={"version":1,"rows":next}
	else: doc.erase("effects")
	var issue=dock.Location.new().compile_document(doc,dock.ui.draft)
	if issue: return reject(issue)
	var m=dock.kit.get_undo_redo()
	m.create_action("Edit gameplay effects",UndoRedo.MERGE_DISABLE,dock.root)
	m.add_do_method(self,"restore",next)
	m.add_undo_method(self,"restore",rows)
	m.commit_action()
	return true
