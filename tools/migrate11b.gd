extends SceneTree
const Location=preload("res://town/location.gd")
const Store=preload("res://store.gd")
func _initialize():
	var args=OS.get_cmdline_user_args()
	var write=args[0]=="write"
	if write and not ProjectSettings.load_resource_pack(args[2]):quit(1);return
	var loc=Location.new()
	var graph=loc.Story.new()
	var doc=loc.Story.read(loc.path("briar"))
	if loc.compile_document(doc.design,doc.story) or graph.prepare(loc.sim,doc.story):quit(1);return
	var sim=loc.sim
	var ledger=WorldLedger.new()
	var bank=Store.new(args[1],1,loc.resolved.signature)
	bank.story=graph
	bank.simulation=sim
	var m=sim.melee
	var at=sim.position(m.foe)+Vector3.BACK
	m.player_at=at
	if write:
		if not m.action(sim,0,1):quit(1);return
		sim.advance(15,false)
		if not bank.save_state(ledger,15,at):quit(1);return
	elif not bank.read_state(ledger):printerr(bank.reason);quit(1);return
	var before=sim.digest()
	sim.advance(9,false)
	if sim.state.rpg.actors[m.foe].current.Life!=19 or sim.state.rpg.actors.player.current.Grace!=16:quit(1);return
	print("STATE ",before," ",sim.digest())
	print("11A MIGRATION PASS")
	quit()
