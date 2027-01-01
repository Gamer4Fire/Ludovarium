extends SceneTree
const Location=preload("res://town/location.gd")
const Story=preload("res://life/story.gd")
const Store=preload("res://store.gd")
func _initialize():
	var a=OS.get_cmdline_user_args()
	var write=a[0]=="write"
	if write and not ProjectSettings.load_resource_pack(a[2]): quit(1); return
	var ledger=WorldLedger.new()
	var doc=Story.read(Location.path("thorns"))
	var loc=Location.new()
	var graph=Story.new()
	if loc.compile_document(doc.design,doc.story) or graph.prepare(loc.sim,doc.story): quit(1);return
	var sim=loc.sim
	var inv=sim.inventory
	var bank=Store.new(a[1],1,loc.resolved.signature)
	bank.story=graph
	bank.simulation=sim
	var p="player"
	var g=inv.equipment.GROUND
	if write:
		if not inv.transfer(p,p,g,"vellum:d",2) or not inv.transfer(p,p,g,"vellum:d",4) or not inv.transfer(p,g,p,"split:1",6): quit(1);return
		if inv.effects.request(inv,"thorns:restore",p,p,1) or not inv.effects.request(inv,"thorns:boost",p,p,1): quit(1);return
		sim.advance(30,false)
		if not bank.save_state(ledger,30,sim.placement.spawn): quit(1);return
	elif not bank.read_state(ledger): printerr(bank.reason);quit(1);return
	print("STATE ",sim.digest()," ",JSON.stringify(sim.state.rpg.stacks["split:1"]))
	if not write:
		if inv.quantity(p,"vellum:d")!=0 or inv.quantity(p,"vellum:bundle")!=6: quit(1);return
		var before=sim.state.rpg.stacks.duplicate(true)
		if not inv.effects.request(inv,"thorns:restore",p,p,2) or before!=sim.state.rpg.stacks: quit(1);return
	print(a[0]," 10B MIGRATION PASS")
	quit()
