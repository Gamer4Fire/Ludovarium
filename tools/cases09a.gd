extends SceneTree
const Location=preload("res://town/location.gd")
const Story=preload("res://life/story.gd")
const Store=preload("res://store.gd")
var failures=0
func expect(ok,label):
	if not ok: failures+=1
	print("PASS " if ok else "FAIL ",label)

func exercise(id):
	print(id)
	var doc=Story.read(Location.path(id))
	var rows=doc.design.society.rows
	var group=rows[0][1]
	var rival=rows[1][1]
	for bad in [[1,"unknown:person",group,1],[0,group,"Alias",1],[1,"player",group,0],[14,"harbor:market",group,9223372036854775807],[8,id+":join",group,1.5],[1,"player",group,true],[1,"player",group],[12,id+":welcome",group,1],[11,id+":welcome","harbor:lin",1]]:
		var altered=doc.design.duplicate(true)
		altered.society.rows.append(bad)
		expect(Location.new().compile_document(altered,doc.story)!="","reject "+str(bad))
	var conflict=doc.design.duplicate(true)
	for r in conflict.society.rows:
		if r[0]==2 and r[1]==group: r[3]=-100
	conflict.society.rows.append([1,"player",rival,1])
	var blocked=Location.new()
	var issue=blocked.compile_document(conflict,doc.story)
	expect("membership conflict" in issue,"rival member blocked at publication")
	# Isolated invalid candidate retained only to exercise the native runtime backstop.
	var check=Story.new()
	expect(not check.prepare(blocked.sim,doc.story),"rival prepare")
	var before=blocked.sim.digest()
	var initial=check.snapshot()
	var result=check.attempt(id+":join",check.point("harbor:bea"),true)
	expect(result=="World refused action" and before==blocked.sim.digest() and initial==check.snapshot(),"join rollback "+result)
	conflict.society.rows.append([1,"player",group,1])
	expect(Location.new().compile_document(conflict,doc.story)!="","dual membership")
	var loc=Location.new()
	expect(not loc.compile_document(doc.design,doc.story),"original")
	var sim=loc.sim
	var service=sim.society
	var graph=Story.new()
	expect(not graph.prepare(sim,doc.story),"prepare")
	var pantry="harbor:cupboard"
	var point=graph.point(pantry)
	var shop="harbor:market"
	before=sim.digest()
	expect(not sim.inventory.settle("player",shop,1,0) and not sim.intervene("take",shop) and not service.report("harbor:lin") and not service.take(sim,pantry,point,false) and not service.take(sim,pantry,point+Vector3.UP*4,true) and sim.digest()==before,"access and report rollback")
	var stock=sim.state.sites[pantry].stock
	sim.state.sites[pantry].stock=0
	before=sim.digest()
	expect(not service.take(sim,pantry,point,true) and sim.digest()==before and service.view.known==[],"empty pantry atomic")
	sim.state.sites[pantry].stock=stock
	expect(service.take(sim,pantry,point,true) and service.report("harbor:lin"),"report")
	var log=sim.state.civic
	expect(not service.review(log+[log[1]],0) and not service.review([log[1]],0) and not service.review([[1,log[0][1],0,1]],0) and not service.review([[1,log[0][1],0.5,0]],0),"event sequence and types")
	var speaker=graph.point("harbor:bea")
	for key in ["gossip","gossip","join","advance"]:
		expect(graph.attempt(id+":"+key,speaker,true)=="Ready",key)
	expect(sim.state.civic.size()==4 and service.consistent(sim.state.civic,graph.snapshot().log),"one-time effects")
	var path=OS.get_cmdline_user_args()[0]+"/"+id
	var ledger=WorldLedger.new()
	var bank=Store.new(path,1,loc.resolved.signature)
	bank.story=graph
	bank.simulation=sim
	expect(bank.save_state(ledger,0,loc.sim.placement.spawn),"save")
	var edition=Story.read(OS.get_environment("LUDO_RECEIPTS")+"/"+id+"-rename.json")
	var renamed=Location.new()
	expect(not renamed.compile_document(edition.design,edition.story) and renamed.sim.society.labels[group]!=service.labels[group],"Kit edition")
	var restored=Story.new()
	expect(not restored.prepare(renamed.sim,edition.story),"new edition prepare")
	var reader=Store.new(path,1,renamed.resolved.signature)
	reader.simulation=renamed.sim
	reader.story=restored
	expect(reader.read_state(ledger) and renamed.sim.digest()==sim.digest() and restored.snapshot()==graph.snapshot() and renamed.sim.society.view==service.view and renamed.sim.inventory.bags[pantry].owner=="harbor:lin","rename preserves journal, owners and affiliations")

func _initialize():
	for name in ["guildhall","outpost"]: exercise(name)
	print("SOCIAL CASES failures=",failures)
	quit(int(failures>0))
