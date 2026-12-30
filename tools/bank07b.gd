extends SceneTree
const Sim=preload("res://life/sim.gd")
const Records=preload("res://town/records.gd")
const Store=preload("res://store.gd")

func _initialize():
	var w=Records.new()
	var sim=Sim.new()
	if w.open("highroad") or sim.setup(w.find_pack("highroad")):
		quit(1)
		return
	var f=Store.new(OS.get_cmdline_user_args()[0],1,w.signature)
	f.simulation=sim
	sim.advance(2107,false)
	var ok=f.save_state(WorldLedger.new(),2107)
	print("07A WRITER ",sim.digest()," ",ok)
	quit(int(not ok))
