extends SceneTree
const Sim=preload("res://life/sim.gd")
const Records=preload("res://town/records.gd")
const Store=preload("res://store.gd")
var errors=0

func expect(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok: errors+=1

func _initialize():
	var w=Records.new()
	var sim=Sim.new()
	if w.open("saltway") or sim.setup(w.find_pack("saltway")):
		quit(1)
		return
	var network=sim.region
	var path=OS.get_cmdline_user_args()[0]
	var bank=Store.new(path,1,w.signature)
	bank.simulation=sim
	var ledger=WorldLedger.new()
	var gate=network.roads[1]
	var courier=network.spec.traveler
	var buyer=sim.state.people[courier].known[0]
	expect(sim.road_command(gate),"close remaining exit")
	sim.advance(1000,false)
	expect(sim.state.region.queue[courier].activity=="no route","blocked and stationary")
	expect(sim.road_command(gate),"unblock")
	sim.advance(800,false)
	expect(sim.state.region.queue[courier].moving,"resume after closure")
	var baseline=sim.digest()
	expect(not network.native.advance(2300.5) and not network.native.toggle(0.75) and not network.native.advance(9007199254740992),"reject native fractional time, index and overflow")
	var bad_fields=network.fields.duplicate()
	bad_fields[3]=1.1
	expect(not network.native.configure(bad_fields),"typed decoder refuses fractional rules")
	expect(not sim.inventory.transfer(courier,courier,buyer,network.spec.cargo,1) and not sim.inventory.transfer_balance(courier,courier,buyer,"food",1) and sim.digest()==baseline,"cannot double-spend a scheduled holding")
	expect(bank.save_state(ledger,1800),"stage moving generation")
	sim.advance(7000,false)
	var final=sim.digest()
	expect(bank.save_state(ledger,8800) and sim.state.region.sales==2,"second generation after both sales")
	var other=Sim.new()
	other.setup(w.find_pack("saltway"))
	bank.simulation=other
	expect(other.road_command(gate),"independent initial gate")
	for i in 1000: other.advance(1,true)
	expect(other.road_command(gate),"reopen with one-tick steps")
	for i in 800: other.advance(1,true)
	expect(other.digest()==baseline,"partition invariant")
	for i in 7000: other.advance(1,true)
	expect(other.digest()==final,"post-sale invariant")
	expect(bank.read_state(ledger) and other.digest()==final,"restore post-sale generation")
	var valid=bank.latest()
	valid.erase("source")
	for key in ["amount","order","deadline","command","cargo","balance","hunger","clock"]:
		var invalid=valid.duplicate(true)
		var data=invalid.simulation
		var journal=data.region
		match key:
			"amount":
				for e in journal.history:
					if e.event=="sale": e.amount+=0.5
			"order": journal.history.reverse()
			"deadline": journal.queue[courier].due+=0.5
			"command": journal.commands[0].tick+=0.1
			"cargo": data.rpg.stacks[network.spec.cargo].bag=courier
			"balance": data.people[buyer].cash+=1
			"hunger": data.people[buyer].hunger+=1
			"clock": data.tick=-1
		invalid.generation+=1
		var payload=JSON.stringify(invalid)
		var f=FileAccess.open(path+".b",FileAccess.WRITE)
		f.store_string(JSON.stringify([payload,payload.sha256_text()]))
		f.close()
		var hashes=FileAccess.get_sha256(path+".a")+FileAccess.get_sha256(path+".b")
		var refused=not bank.read_state(ledger) and not bank.save_state(ledger,8800)
		expect(refused and other.digest()==final and hashes==FileAccess.get_sha256(path+".a")+FileAccess.get_sha256(path+".b"),"immutable generations "+key)
	other.advance(750)
	sim.advance(750)
	expect(other.digest()==sim.digest(),"failed operations left native service unchanged")
	print("NETWORK BANK errors=",errors)
	quit(errors)
