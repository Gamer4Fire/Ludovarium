extends SceneTree
# This external driver also runs with the unmodified 07C DLL and packed game.
const R=preload("res://town/records.gd")
const S=preload("res://life/sim.gd")
const Store=preload("res://store.gd")
func _initialize():
	var args=OS.get_cmdline_user_args()
	var w=R.new()
	var s=S.new()
	if w.open(args[1]) or s.setup(w.find_pack(args[1])):
		quit(1)
		return
	var slot=Store.new(args[2],1,w.signature)
	var ledger=WorldLedger.new()
	slot.simulation=s
	var ok=true
	if args[0]=="write":
		var seller=s.region.cargo.keys()[0] if s.region.cargo else s.region.spec.traveler
		ok=s.buy_meal(seller,s.position(seller))
		s.advance(150)
		ok=ok and s.road_command(s.region.roads[0])
		s.advance(1950)
		ok=ok and slot.save_state(ledger,s.state.tick,Vector3(14.25,0,12.875))
	else:
		ok=slot.read_state(ledger) and slot.restored_position==Vector3(14.25,0,12.875)
	print("MID ",s.digest())
	s.advance(604800-s.state.tick,false)
	print("END ",s.digest())
	if args[0]=="read":
		ok=ok and slot.save_state(ledger,s.state.tick) and slot.read_state(ledger)
	ok=ok and s.state.region.sales==s.region.cargo.size() and s.state.player_food==1
	print("BANK07C ",args[1]," ",args[0]," ok=",ok)
	quit(int(not ok))
