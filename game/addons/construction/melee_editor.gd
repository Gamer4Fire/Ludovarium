@tool
extends "res://addons/construction/equipment_editor.gd"
func setup(host):
	super.setup(host)
	title="Melee encounters"
	kind.clear()
	kind.add_item("Strike")
	kind.add_item("Resident role")
	kind.add_item("Player policy")
	kind.add_item("Personal stance")
	kind.add_item("Reaction policy")

func populate():
	var s=dock.candidate.sim
	model=s.inventory.effects
	if not model:
		note.text="Define an automatic instant damage effect first."
		return
	model.labels=model.names.duplicate()
	model.labels.merge(dock.candidate.resolved.config.get("names",{}),true)
	list.clear()
	for r in rows:
		if r[0]==0:
			model.labels[r[1]]=r[2]
			list.add_item("%s / %s   %d cm   %d ticks   %s"%[r[2],r[1],r[4],r[5]+r[6]+r[7],model.labels[r[3]]])
		elif r[0]==3:list.add_item("%s → %s / %s"%[r[2],r[3],"Enemy" if r[4]==1 else "Ally"])
		elif r[0]==4:list.add_item(r[2]+" / Reactions   "+r[1])
		elif r[0]==2:list.add_item(r[1]+" / Player   "+("Recoverable" if r[2]==2 else "Permanent"))
		else:list.add_item(r[1]+" / "+r[2]+"   "+["Neutral","Enemy of player","Participant"][r[3]])
	fields(kind.selected)

func fields(k,index=-1):
	current=index
	kind.select(k)
	for node in form.get_children():
		form.remove_child(node)
		node.queue_free()
	controls.clear()
	if not model:return
	text_box("Stable ID",true)
	if k==0:
		text_box("Action")
		menu("Damage",model.ids.filter(func(id):
			var i=model.ids.find(id)
			var r=model.rules[i]
			return model.sources[i]==4 and not r[0] and r[2]<0 and not r[3]))
		integer("Reach cm",10,500)
		for key in ["Wind-up","Active","Recovery"]:integer(key,1,3600)
		menu("Pay from",model.pool_names)
		integer("Cost",0,1000000)
		var inv=dock.candidate.sim.inventory
		menu("Must wear",[""]+model.items.filter(func(uid):return inv.item_reference(uid)==uid and inv.seed.stacks[uid].has("worn")))
		note.text="60 ticks per second. Set damage in Gameplay effects using Automatic volume, zero cost and zero duration. Blank gear allows unarmed use."
	elif k>=3:
		var active=rows.filter(func(r):return r[0]==1 and r[3]!=0).map(func(r):return r[2])
		menu("Observer",active)
		if k==3:
			menu("Other",["player"]+active)
			menu("Stance",[1,2],["Enemy","Ally"])
			note.text="Directed. Personal stance takes precedence over faction relations. Allies can defend one another if they witness a strike."
		else:
			for label in ["Defend self","Aid allies","Use factions"]:menu(label,[0,1],["Off","On"])
			note.text="Use Membership and Relation in Factions. Witnesses need sight of both actors. Memory uses the observer’s role duration."
	elif k==2:
		menu("Defeat",[1,2],["Permanent","Heal to recover"])
		menu("Second strike",[""]+rows.filter(func(r):return r[0]==0).map(func(r):return r[1]))
		note.text="Player policy applies across all relationships. B changes action while idle."
	else:
		menu("Resident",dock.candidate.sim.ids)
		menu("Relationship",[0,1,2],["Neutral","Enemy of player","Participant"])
		integer("Sight cm",10,3000)
		integer("Memory ticks",1,3600)
		var ids=rows.filter(func(r):return r[0]==0).map(func(r):return r[1])
		menu("Player action",ids)
		menu("NPC action",ids)
		menu("Defeat",[1,2],["Permanent","Heal to recover"])
		note.text="Up to eight residents. Neutral actors cannot be defeated. Essential residents, staff and dialogue speakers are protected. Disengagement follows lost sight and memory expiry."
	if index>=0:fill(rows[index])

func fill(row):
	return super.fill(row+[1] if row[0]==1 and row.size()==8 else row)

func commit():
	if current>=0 and controls[0].text!=rows[current][1]:return reject("Permanent ID")
	return super.commit()

func erase():
	if current<0:return reject("Choose a rule")
	var next=rows.duplicate(true)
	next.remove_at(current)
	return change(next)

func change(next):
	var doc=dock.document()
	if next:doc.melee=next
	else:doc.erase("melee")
	var issue=dock.Location.new().compile_document(doc,dock.ui.draft)
	if issue:return reject(issue)
	var m=dock.kit.get_undo_redo()
	m.create_action("Edit encounter",UndoRedo.MERGE_DISABLE,dock.root)
	m.add_do_method(self,"restore",next)
	m.add_undo_method(self,"restore",rows)
	m.commit_action()
	return true
