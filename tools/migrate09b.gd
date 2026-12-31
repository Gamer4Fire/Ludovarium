extends SceneTree
const Location=preload("res://town/location.gd")
const Story=preload("res://life/story.gd")
const Store=preload("res://store.gd")

func _initialize():
	var a=OS.get_cmdline_user_args()
	if a[1]=="write" and not ProjectSettings.load_resource_pack(a[3]): quit(1); return
	var loc=Location.new()
	var doc=Story.read(Location.path(a[0]))
	var graph=Story.new()
	var issue=loc.compile_document(doc.design,doc.story)
	if issue or graph.prepare(loc.sim,doc.story): printerr(issue); quit(1); return
	var sim=loc.sim
	var bank=Store.new(a[2],1,loc.resolved.signature)
	var ledger=WorldLedger.new()
	bank.story=graph
	bank.simulation=sim
	if a[1]=="write":
		if not sim.society.take(sim,"harbor:cupboard",graph.point("harbor:cupboard"),true) or not sim.society.report("harbor:lin") or graph.attempt(a[0]+":join",graph.point("harbor:bea"),true)!="Ready" or not bank.save_state(ledger,0,sim.placement.spawn): quit(1); return
	elif not bank.read_state(ledger): printerr(bank.reason); quit(1); return
	print("BANK ",a[0]," ",sim.digest()," ",JSON.stringify(graph.snapshot())," ",JSON.stringify(sim.society.view))
	if a[1]=="read":
		if sim.inventory.growth or sim.state.rpg.has("progress") or graph.attempt(a[0]+":advance",graph.point("harbor:bea"),true)!="Ready" or not bank.save_state(ledger,0,sim.placement.spawn) or not bank.read_state(ledger): quit(1); return
	print("09A MIGRATION PASS")
	quit()
