@tool
extends "res://addons/construction/civic_editor.gd"
const Growth=preload("res://life/growth.gd")
const HELP=["Starting player and resident value","Starting skill","Base maximum before terms","Pool gains this signed amount per stat point","XP for each level after level 1","Maximum level, including starting level","Points earned for each new level","One-time progress action and awarded XP","Point cost, paid once","Add after learning, up to stat cap","Minimum stat or level, or 1 for a perk","Repeatable activity and uses per skill point","Trainer topic and coins per skill point","Activity and current resource units per attempt","Maximum effective value","Repeatable trainer topic grants perk once","Base value before signed terms"]
var preview=Label.new()

func setup(host):
	super.setup(host)
	title="Character progression"
	identity.placeholder_text="pack:stat_id"
	title_edit.placeholder_text="Display name"
	kind.clear()
	for name in Growth.LABELS: kind.add_item(name)
	preview.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	list.get_parent().add_child(preview)
	size=Vector2i(860,620)

func populate():
	model=dock.candidate.sim.inventory.growth
	if not model:
		model=Growth.new()
		model.index(dock.candidate.sim,dock.ui.draft.nodes)
		preview.text="Choose an existing sheet value or define a new permanent record."
	else: preview.text="Starting character   /   "+model.describe(dock.candidate.sim.state.rpg)
	list.clear()
	for r in rows:
		list.add_item("%s    %s  →  %s    %d"%[Growth.LABELS[r[0]],label(r[1]),r[2] if r[0] in Growth.DEFS else label(r[2]),r[3]])
	current=-1
	fields()

func fields():
	var k=kind.selected
	if k<0: return
	value.min_value=Growth.LOW[k]
	value.max_value=Growth.HIGH[k]
	value.value=1
	identity.visible=k in Growth.DEFS
	title_edit.visible=identity.visible
	identity.editable=current<0
	left.visible=k not in Growth.DEFS
	right.visible=not Growth.RIGHT[k].is_empty()
	fill(left,Growth.LEFT[k])
	fill(right,Growth.RIGHT[k])
	if current<0:
		identity.clear()
		title_edit.clear()
	note.text=HELP[k]+"   /   "+str(Growth.LOW[k])+" to "+str(Growth.HIGH[k])

func edit(i):
	current=i
	var r=rows[i]
	kind.select(r[0])
	fields()
	if r[0] in Growth.DEFS:
		identity.text=r[1]
		title_edit.text=r[2]
	else:
		pick(left,r[1])
		pick(right,r[2])
	value.value=r[3]

func commit():
	var k=kind.selected
	var define=k in Growth.DEFS
	if not define and (left.selected<0 or (Growth.RIGHT[k] and right.selected<0)): return reject("Define the referenced records first.")
	var a=identity.text if define else left.get_item_metadata(left.selected)
	var b=title_edit.text if define else (a if not Growth.RIGHT[k] else right.get_item_metadata(right.selected))
	if current>=0 and (rows[current][0]!=k or (define and rows[current][1]!=a)): return reject("Permanent identity cannot change.")
	var next=rows.duplicate(true)
	var entry=[k,a,b,int(value.value)]
	if current>=0: next[current]=entry
	else: next.append(entry)
	return change(next)

func erase():
	if current<0 or rows[current][0] in Growth.DEFS: return reject("Select a rule. Permanent definitions cannot be removed.")
	var next=rows.duplicate(true)
	next.remove_at(current)
	return change(next)

func change(next):
	var doc=dock.document()
	doc.erase("growth")
	if next: doc.growth={"version":1,"rows":next}
	var issue=dock.Location.new().compile_document(doc,dock.ui.draft)
	if issue: return reject(issue)
	var mgr=dock.kit.get_undo_redo()
	mgr.create_action("Edit character progression",UndoRedo.MERGE_DISABLE,dock.root)
	mgr.add_do_method(self,"restore",next)
	mgr.add_undo_method(self,"restore",rows)
	mgr.commit_action()
	return true
