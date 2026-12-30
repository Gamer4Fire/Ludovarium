extends SceneTree
const Records=preload("res://town/records.gd")
const Sim=preload("res://life/sim.gd")
const Store=preload("res://store.gd")
func _initialize():
	var args=OS.get_cmdline_user_args()
	var w=Records.new()
	var s=Sim.new()
	if w.open(args[1]) or s.setup(w.find_pack(args[1])):
		quit(1)
		return
	var bank=Store.new(args[2],1,w.signature)
	bank.simulation=s
	var ledger=WorldLedger.new()
	var ok=true
	if args[0]=="write":
		if s.region:
			var seller=s.region.cargo.keys()[0]
			ok=s.buy_meal(seller,s.position(seller)) and s.inventory.transfer_balance("player","player",s.region.locker,"food",1)
			s.advance(86400*32+2100,false)
		else:
			s.advance(420,false)
		ok=ok and bank.save_state(ledger,s.state.tick)
	else: ok=bank.read_state(ledger)
	print("MID ",s.digest())
	s.advance(1000,false)
	print("END ",s.digest())
	if args[0]=="read": ok=ok and bank.save_state(ledger,s.state.tick) and bank.read_state(ledger)
	print("BANK07D ",args[1]," ",args[0]," ok=",ok)
	quit(int(not ok))
