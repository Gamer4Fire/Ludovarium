extends SceneTree
const Location=preload("res://town/location.gd")
const Story=preload("res://life/story.gd")
const Store=preload("res://store.gd")

func _initialize():
	var a=OS.get_cmdline_user_args()
	if a[1]=="write" and not ProjectSettings.load_resource_pack(a[3]): printerr("failed line 8"); quit(1); return
	var loc=Location.new()
	var doc=Story.read(Location.path(a[0]))
	var folder=OS.get_environment("LUDO_RECEIPTS")+"/"
	if a[0]=="scribe" and a[1]=="read": doc=Story.read(folder+"label-only.json")
	var graph=Story.new()
	var issue=loc.compile_document(doc.design,doc.story)
	if issue or graph.prepare(loc.sim,doc.story): printerr(issue); printerr("failed line 15"); quit(1); return
	var sim=loc.sim
	var bank=Store.new(a[2],1,loc.resolved.signature)
	var ledger=WorldLedger.new()
	bank.story=graph
	bank.simulation=sim
	var who=graph.rows().filter(func(n):return n.kind==4)[0].who
	var point=graph.point(who)
	if a[1]=="write":
		for action in ["contract","first"]:
			if graph.attempt(a[0]+":"+action,point,true)!="Ready": printerr("failed line 25"); quit(1); return
		if not bank.save_state(ledger,0,sim.placement.spawn): printerr("failed line 26"); quit(1); return
		if a[0]=="scribe":
			var variant=Story.read(folder+"ordinary-skill.json")
			var error=Location.new().compile_document(variant.design,variant.story)
			print("09B predicate ",error)
			if not "Missing ref at scribe:exam" in error: printerr("failed line 31"); quit(1); return
			var renamed=Story.read(folder+"label-only.json")
			renamed.design.erase("original_labels")
			var old=Location.new()
			if old.compile_document(renamed.design,renamed.story) or old.resolved.signature==loc.resolved.signature: printerr("failed line 34"); quit(1); return
			bank=Store.new(a[2],1,old.resolved.signature)
			bank.story=graph
			bank.simulation=sim
			if bank.read_state(ledger): printerr("failed line 38"); quit(1); return
			print("09B rename rejected ",bank.reason)
	elif not bank.read_state(ledger): printerr(bank.reason); printerr("failed line 40"); quit(1); return
	print("BANK ",a[0]," ",sim.digest()," ",JSON.stringify(graph.snapshot()))
	if a[1]=="read":
		if sim.inventory.equipment: printerr("failed line 43"); quit(1); return
		var changed=doc.duplicate(true)
		for row in changed.design.growth.rows:
			if int(row[0]) in [11,7]: row[3]+=1; break
		var other=Location.new()
		var changed_error=other.compile_document(changed.design,changed.story)
		if changed_error: printerr(changed_error); quit(1); return
		var bad=Store.new(a[2],1,other.resolved.signature)
		bad.story=graph
		bad.simulation=other.sim
		if bad.read_state(ledger) or bad.save_state(ledger,0,sim.placement.spawn): printerr("unexpected compatibility"); quit(1); return
		print("Changed rule protected / ",bad.reason)
		if not bank.read_state(ledger): printerr("failed line 53"); quit(1); return
		for action in (["first","second","exam"] if a[0]=="scribe" else ["second","exam"]):
			if graph.attempt(a[0]+":"+action,point,true)!="Ready": printerr("failed line 55"); quit(1); return
		if not bank.save_state(ledger,0,sim.placement.spawn) or not bank.read_state(ledger): printerr("failed line 56"); quit(1); return
	print("09B MIGRATION PASS")
	quit()
