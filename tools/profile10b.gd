extends SceneTree
const Location=preload("res://town/location.gd")
const Story=preload("res://life/story.gd")
const Store=preload("res://store.gd")
func _initialize():
	var a=OS.get_cmdline_user_args()
	var folder=OS.get_environment("LUDO_RECEIPTS")+"/"
	if a[0]!="current" and not ProjectSettings.load_resource_pack(a[2]): quit(1); return
	var ledger=WorldLedger.new()
	for mode in ["original","label","changed"]:
		var doc=Story.read(folder+"custom-"+("original" if mode=="original" else "label")+".json")
		if a[0]!="current": doc.design.erase("original_labels")
		if mode=="changed":
			for r in doc.design.growth.rows:
				if r[0]==11: r[3]+=1
		var loc=Location.new()
		var graph=Story.new()
		var error=loc.compile_document(doc.design,doc.story)
		if error or graph.prepare(loc.sim,doc.story): printerr(error); quit(1); return
		var bank=Store.new(a[1],1,loc.resolved.signature)
		bank.story=graph
		bank.simulation=loc.sim
		if a[0]=="09B":
			if graph.attempt("scribe:contract",graph.point("harbor:bea"),true)!="Ready" or not bank.save_state(ledger,0,loc.sim.placement.spawn): quit(1); return
			print("STATE ",loc.sim.digest())
			break
		var expected=mode=="original" or (mode=="label" and a[0]=="current")
		var accepted=bank.read_state(ledger)
		print(a[0]," ",doc.design.id," ",mode," accepted=",accepted," ",bank.reason)
		if accepted!=expected: quit(1); return
		if accepted: print("STATE ",loc.sim.digest())
		elif bank.save_state(ledger,0,loc.sim.placement.spawn): quit(1); return
	print("PROFILE PASS")
	quit()
