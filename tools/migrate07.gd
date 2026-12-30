extends SceneTree
# The writer runs out of an archived PCK. Reader runs in the current project.
func _initialize():
	var args=OS.get_cmdline_user_args()
	var writer=args[0]=="write"
	var version=args[1]
	var failures=0
	for w in ["vale","harbor"]:
		var prefix=args[2]+"/"+version+"-"+w+".save"
		var world=load("res://town/records.gd").new()
		var sim=load("res://life/sim.gd").new()
		if world.open(w)!="" or sim.setup(world.find_pack(w))!="":
			printerr("FAIL setup")
			quit(1)
			return
		var f=load("res://store.gd").new(prefix,1,world.signature)
		f.simulation=sim
		var ledger=WorldLedger.new()
		if writer:
			sim.advance(284)
			sim.state.player_food=3
			if version=="06":
				if not sim.inventory.transfer("player","player",w+":locker",w+":token",1): failures+=1
			if not f.save_state(ledger,284): failures+=1
			var receipt=FileAccess.open(prefix+".sha",FileAccess.WRITE)
			receipt.store_string(sim.digest())
			receipt.close()
		else:
			var digest=FileAccess.get_file_as_string(prefix+".sha")
			var original=FileAccess.get_sha256(prefix+".a")
			if not f.read_state(ledger):
				printerr("FAIL restore ",f.reason)
				quit(1)
				return
			var legacy=sim.state.duplicate(true)
			if version=="05": legacy.erase("rpg")
			if JSON.stringify(legacy,"",true).sha256_text()!=digest: failures+=1
			if sim.inventory.balance("player","food")!=3 or sim.state.tick!=284: failures+=1
			var bag=w+":locker" if version=="06" else "player"
			if sim.state.rpg.stacks[w+":token"].bag!=bag: failures+=1
			sim.advance(400,false)
			var final=sim.digest()
			if not f.save_state(ledger,684) or FileAccess.get_sha256(prefix+".a")!=original: failures+=1
			if not f.read_state(ledger) or sim.digest()!=final: failures+=1
		print("BANK ",version," ",args[0]," ",w," ",sim.digest())
	print("MIGRATION failures=",failures)
	quit(failures)
