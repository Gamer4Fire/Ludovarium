extends SceneTree
const Sim=preload("res://life/sim.gd")
const Store=preload("res://store.gd")
const Records=preload("res://town/records.gd")

func _initialize():
	var path=OS.get_cmdline_user_args()[0]
	var w=Records.new()
	var s=Sim.new()
	if w.open("highroad") or s.setup(w.find_pack("highroad")):
		quit(1)
		return
	var save=Store.new(path,1,w.signature)
	save.simulation=s
	var ledger=WorldLedger.new()
	s.advance(2107,false)
	if not s.road_command("pause"):
		quit(1)
		return
	s.advance(3000,false)
	if not save.save_state(ledger,5107):
		quit(1)
		return
	var current=save.latest()
	current.erase("source")
	var baseline=s.digest()
	if not save.read_state(ledger) or s.digest()!=baseline:
		quit(1)
		return
	var failures=0
	for key in ["history","position","clock","cargo","owner","revision","relationship","pack","deadline","command","price","unsafe","tiny","outer"]:
		var bad=current.duplicate(true)
		bad.generation+=1
		var data=bad.simulation
		var id=s.region.spec.traveler
		match key:
			"deadline": data.region.queue[id].due+=0.5
			"command": data.region.commands[0].tick+=0.25
			"price": data.region.receipt.price=9.5
			"unsafe": data.region.commands[0].tick=9007199254740992
			"history": data.region.history.append(data.region.history.back())
			"position": data.people[id].pos[0]+=4
			"clock": bad.ticks+=1
			"outer": bad.ticks+=0.1
			"cargo": data.rpg.stacks.erase(s.region.spec.cargo)
			"owner": data.rpg.stacks[s.region.spec.cargo].bag=id
			"revision": data.revision+=1
			"relationship": data.people[id].trust.clear()
			"pack": bad.content.packs[0].version+=1
		var payload=JSON.stringify(bad)
		if key=="tiny":
			var before=payload
			payload=payload.replace('"price":9.0','"price":9.00000000000000001')
			if before==payload: failures+=1
		var f=FileAccess.open(path+".b",FileAccess.WRITE)
		f.store_string(JSON.stringify([payload,payload.sha256_text()]))
		f.close()
		var hashes=FileAccess.get_sha256(path+".a")+FileAccess.get_sha256(path+".b")
		var refused=not save.read_state(ledger) and not save.save_state(ledger,5107)
		var intact=hashes==FileAccess.get_sha256(path+".a")+FileAccess.get_sha256(path+".b") and baseline==s.digest()
		print("BANK ",key," refused=",refused," intact=",intact)
		if not refused or not intact: failures+=1
	print("BANK failures=",failures)
	quit(failures)
