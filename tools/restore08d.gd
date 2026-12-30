extends SceneTree
const Location=preload("res://town/location.gd")
const Story=preload("res://life/story.gd")
const Store=preload("res://store.gd")
var failed=false

func expect(ok,label):
	if not ok: failed=true
	print("PASS " if ok else "FAIL ",label)

func _initialize():
	var a=OS.get_cmdline_user_args()
	var b=Story.read(Location.path(a[0]))
	var design=b.design
	if a[1]=="read":
		# The editor's disposable migration kept the original nodes and graph.
		var migrated=Story.read(a[3])
		design=migrated.design
		expect(design.schema==2,"allocation migration")
	var loc=Location.new()
	var issue=loc.compile_document(design,b.story)
	if issue:
		printerr("FAIL ",issue)
		quit(1)
		return
	var graph=Story.new()
	var sim=loc.sim
	expect(not graph.prepare(sim,b.story),"graph")
	var bank=Store.new(a[2],1,loc.resolved.signature)
	bank.simulation=sim
	bank.story=graph
	var ledger=WorldLedger.new()
	var gate=loc.gates.keys()[0]
	var action=loc.gates[gate]
	if a[1]=="write":
		expect(graph.attempt(action,graph.point("harbor:bea"),true)=="Ready","grant")
		expect(sim.nav.door(sim,gate,true),"open")
		expect(bank.save_state(ledger,sim.state.tick),"write original")
	else:
		expect(bank.read_state(ledger),"restore original bank")
		expect(graph.done(action) and sim.state.gates[gate],"original gate and quest")
		expect(bank.save_state(ledger,sim.state.tick) and bank.read_state(ledger),"republish")
	print("BANK ",a[0]," ",gate," ",sim.digest()," ",JSON.stringify(graph.snapshot()))
	print("ARCHIVED ok=",not failed)
	quit(int(failed))
