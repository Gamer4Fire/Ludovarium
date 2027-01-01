extends SceneTree
const Location=preload("res://town/location.gd")
const Store=preload("res://store.gd")
func _initialize():
	var args=OS.get_cmdline_user_args()
	var write=args[0]=="write"
	if write and not ProjectSettings.load_resource_pack(args[2]):quit(1);return
	var loc=Location.new()
	var graph=loc.Story.new()
	var doc=loc.Story.read(loc.path("ashvault"))
	if loc.compile_document(doc.design,doc.story) or graph.prepare(loc.sim,doc.story): quit(1);return
	var s=loc.sim
	var ledger=WorldLedger.new()
	var bank=Store.new(args[1],1,loc.resolved.signature)
	bank.story=graph
	bank.simulation=s
	var at=Vector3(24,3,7)
	s.exposure.player_at=at
	if write:
		s.advance(71,false)
		if not bank.save_state(ledger,71,at):quit(1);return
	elif not bank.read_state(ledger):printerr(bank.reason);quit(1);return
	var state=s.state.duplicate(true)
	state.erase("trails")
	print("STATE ",JSON.stringify(state,"",true).sha256_text())
	var hp=s.state.rpg.actors.player.current.Vitality
	s.advance(3,false)
	if hp!=s.state.rpg.actors.player.current.Vitality:quit(1);return
	print("10C MIGRATION PASS")
	quit()
