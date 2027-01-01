extends SceneTree
const L=preload("res://town/location.gd")
const Store=preload("res://store.gd")
var failed=0
func insist(test,label):
	if not test:failed+=1;printerr("FAIL ",label)
func hashes(bank):
	return [FileAccess.get_sha256(bank.path+".a"),FileAccess.get_sha256(bank.path+".b")]
func trial(mode,prefix):
	var loc=L.new()
	var graph=L.Story.new()
	var doc=L.Story.read(loc.path("nightbook"))
	var rows=doc.story.nodes
	var rules=loc.compile_document(doc.design,doc.story)
	insist(not rules and not graph.prepare(loc.sim,doc.story),"original")
	var initial=graph.matrix.duplicate(true)
	var sim=loc.sim
	var bank=Store.new(prefix,1,loc.resolved.signature)
	bank.story=graph
	bank.simulation=sim
	var ledger=WorldLedger.new()
	var at=sim.placement.spawn
	var original=graph.signature
	if mode=="write":
		insist(bank.save_state(ledger,0,at),"first")
		insist(graph.attempt("kettle:pass",at,true)=="Ready","accept")
		sim.advance(3,false)
		insist(bank.save_state(ledger,3,at),"second")
	else:
		var before=hashes(bank)
		var pass_node=rows.filter(func(n):return n.id=="kettle:pass")[0]
		var report=rows.filter(func(n):return n.id=="kettle:tell")[0]
		match mode:
			"body","old-body":rows[0].body+=" This is an extra sentence."
			"label":
				doc.story.title="Another display title"
				pass_node.title="I will investigate."
			"reward":pass_node.amount=3
			"condition":
				report.test=0
				report.ref=""
				report.threshold=0
			"topic":report.title=pass_node.title
		var issue=graph.prepare(sim,doc.story)
		var changed=mode in ["reward","condition","topic"]
		insist(not issue,mode+" compile "+issue)
		var digest=sim.digest()
		if changed or mode=="old-body":
			insist(graph.signature!=original and not bank.read_state(ledger) and not bank.save_state(ledger,0,at),mode+" refused")
			insist(sim.digest()==digest and not graph.done("kettle:pass"),"rollback")
		else:
			insist(initial==graph.matrix and bank.read_state(ledger) and graph.done("kettle:pass") and sim.inventory.balance("player","cash")==2,"accepted "+mode)
		insist(hashes(bank)==before and not "" in before,"bank preservation")
		print(mode," original=",original," candidate=",graph.signature," banks=",before)
	if mode in ["write","body","label"]:print("RESUME ",sim.digest()," ",JSON.stringify(graph.snapshot()))
func _initialize():
	var args=OS.get_cmdline_user_args()
	if args[0]!="read" and not ProjectSettings.load_resource_pack(args[2]):quit(1);return
	for mode in (["reward","condition","topic","body","label"] if args[0]=="read" else [args[0]]):trial(mode,args[1])
	print("MIGRATION failures=",failed)
	quit(int(failed>0))
