extends SceneTree
const Records=preload("res://town/records.gd")
const Sim=preload("res://life/sim.gd")
const Store=preload("res://store.gd")
var w=Records.new()
var s=Sim.new()
var ledger=WorldLedger.new()
var bank
var failures=0
var checks=0
var stride
var elapsed=0
var calls=0
const DAY=86400

func expect(ok,label):
	checks+=1
	if not ok:
		printerr("FAIL ",label," tick ",s.state.tick)
		failures+=1

func until(t):
	var start=Time.get_ticks_usec()
	while s.state.tick<t:
		var prev=s.state.tick
		s.advance(mini(t-prev,stride),stride!=DAY)
		calls+=1
		if s.state.tick<=prev:
			expect(false,"advance")
			break
	elapsed+=Time.get_ticks_usec()-start

func verify_bank():
	var hash_before=s.digest()
	var t=Time.get_ticks_usec()
	expect(bank.save_state(ledger,s.state.tick),"write")
	var save_us=Time.get_ticks_usec()-t
	var bytes=FileAccess.get_file_as_bytes(bank.path+bank.latest().source).size()
	t=Time.get_ticks_usec()
	expect(bank.read_state(ledger),"load")
	var load_us=Time.get_ticks_usec()-t
	expect(hash_before==s.digest(),"roundtrip")
	return [save_us,load_us,bytes]

func attack():
	var inv=s.inventory
	var seller=s.region.cargo.keys()[0]
	var uid=s.region.cargo[seller]
	var bed=s.state.people[seller].home
	expect(s.buy_meal(seller,s.position(seller)),"courier purchase")
	var before=s.digest()
	for role in ["food","cash"]:
		for dst in [bed,seller,"player","ghost"]:
			expect(not inv.transfer_balance("player","player",dst,role,1),"unsupported balance")
		expect(not inv.transfer_balance(seller,seller,"player",role,1),"NPC balance")
	expect(not inv.settle(seller,bed,-1,0),"forged settlement")
	expect(not inv.transfer(seller,seller,"player",uid,1),"reservation")
	expect(not inv.transfer(seller,seller,bed,uid,1),"cargo storage")
	expect(s.digest()==before,"rollback")
	var costs=verify_bank()
	print("REPRO ",JSON.stringify({"source":seller,"destination":bed,"cash":s.state.rpg.wallet,"food":s.state.player_food,"bed":s.state.sites[bed].stock,"cargo":s.state.rpg.stacks[uid],"digest":before,"bank_bytes":costs[2]}))
	s.advance(1)
	expect(s.state.player_food==1 and s.state.sites[bed].stock==0,"no duplication")
	var after=s.digest()
	expect(bank.read_state(ledger),"rewind")
	s.advance(1)
	expect(s.digest()==after,"identical tick")
	print("REPLAY ",after," food=",s.state.player_food," bed=",s.state.sites[bed].stock)
	if not s.region.continuous: return
	for role in ["cash","food"]:
		var box=s.region.locker
		var hash_before=s.digest()
		for n in [-1,0,0.5,1000001,10]:
			expect(not inv.transfer_balance("player","player",box,role,n),"invalid amount")
		expect(s.digest()==hash_before,"unchanged on failure")
		expect(inv.transfer_balance("player","player",box,role,1),"deposit")
		expect(not inv.transfer_balance("player",box,"player",role,2),"overdraft")
		expect(inv.transfer_balance("player",box,"player",role,1),"withdrawal")
	until(DAY*2+2100)
	verify_bank()
	var old=s.digest()
	var source=bank.path+bank.latest().source
	var original=FileAccess.get_sha256(source)
	for i in [0,1,2,3,4,5,9,10,18,24,-1]:
		var bad=s.state.duplicate(true)
		bad.region.image[i]=9007199254740000
		bad.region.seal=s.region.seal(bad.region.image)
		expect(not s.restore(bad) and s.digest()==old,"invalid resealed image "+str(i))
	for k in ["commands","history","image"]:
		var bad=s.state.duplicate(true)
		bad.region[k].append(1)
		expect(not s.restore(bad) and s.digest()==old,"invalid tail "+k)
	until(3*DAY+1)
	bank.fault="partial"
	expect(not bank.save_state(ledger,s.state.tick),"failed compact write")
	expect(FileAccess.get_sha256(source)==original and bank.read_state(ledger) and s.digest()==old,"previous generation")
	print("PARTIAL previous generation intact ",original)
	var other=bank.path+(".b" if source.ends_with(".a") else ".a")
	var poisoned=JSON.parse_string(JSON.parse_string(FileAccess.get_file_as_string(source))[0])
	poisoned.generation+=1
	poisoned.simulation.region.image[0]=99
	poisoned.simulation.region.seal=s.region.seal(poisoned.simulation.region.image)
	var payload=JSON.stringify(poisoned)
	var f=FileAccess.open(other,FileAccess.WRITE)
	f.store_string(JSON.stringify([payload,payload.sha256_text()]))
	f.close()
	var rejected=FileAccess.get_sha256(other)
	bank.fault=""
	expect(not bank.read_state(ledger) and not bank.save_state(ledger,s.state.tick),"protect invalid generation")
	expect(bank.recover(ledger) and s.digest()==old and FileAccess.get_sha256(other)==rejected and FileAccess.get_sha256(source)==original,"explicit salvage")
	print("PROTECTED invalid checkpoint ",rejected," source ",original)
	bank=Store.new(bank.path+".fresh",1,w.signature)
	bank.simulation=s
	bank.fault=""
	until(3*DAY+1)
	for i in 512: expect(s.road_command(s.region.roads[0]),"command capacity")
	var full=s.digest()
	expect(not s.road_command(s.region.roads[0]) and s.digest()==full,"bound")
	verify_bank()
	until(4*DAY+1)
	expect(s.road_command(s.region.roads[0]),"capacity reset")
	verify_bank()

func run_days(first,last):
	var rows=[]
	if first==0:
		var seller=s.region.cargo.keys()[0] if s.region.cargo else s.region.spec.traveler
		expect(s.buy_meal(seller,s.position(seller)),"meal")
		for role in ["food","cash"]:
			expect(s.inventory.transfer_balance("player","player",s.region.locker,role,1),"locker")
	else:
		expect(bank.read_state(ledger) and s.state.tick==first*DAY+(3000 if first==30 else 2100),"fresh restore")
		print("RESTORED ",first," ",s.digest())
	for d in range(first,last):
		var base=d*DAY
		if d in [4,30,64]:
			if d!=first:
				until(base+1)
				expect(s.road_command(s.region.roads[1]),"closure")
				until(base+3000)
			print("CLOSURE ",s.state.tick," ",s.state.region.queue[s.region.spec.traveler])
			expect(s.state.region.history.any(func(e): return e.actor==s.region.spec.traveler and e.event=="blocked"),"blocked")
			expect(s.road_command(s.region.roads[1]),"reopen")
		if d in [2,31,65]:
			until(base+2100)
			expect(s.state.region.queue[s.region.spec.traveler].moving,"travel")
			verify_bank()
		until(base+DAY)
		var costs=verify_bank()
		var r=s.state.region
		var stock={}
		for id in s.ids: stock[id]=[s.state.people[id].cash,s.state.people[id].food]
		var events=[]
		for e in r.history:
			if e.event in ["meal","meal purchased","sale","wage","home","insufficient funds","blocked","closed","opened"]:
				events.append([e.tick,e.actor,e.event,e.target,e.amount])
		rows.append({"day":d+1,"hash":s.digest(),"save_us":costs[0],"load_us":costs[1],"bank_bytes":costs[2],
			"checkpoint_bytes":JSON.stringify(r.image).length(),"history_bytes":JSON.stringify(r.history).length(),
			"events":events,"count":r.history.size(),"cash_food":stock,"eaten":s.state.eaten,"box":s.state.rpg.supplies.duplicate(true),
			"player":[s.state.rpg.wallet,s.state.player_food],"stacks":s.state.rpg.stacks.duplicate(true)})
	if last<90:
		until(last*DAY+1)
		if last==30: expect(s.road_command(s.region.roads[1]),"save closed")
		until(last*DAY+(3000 if last==30 else 2100))
		if last==60: expect(s.state.region.queue[s.region.spec.traveler].moving,"save in transit")
		verify_bank()
	print("DAYS ",JSON.stringify({"restart":s.digest(),"rows":rows,"calls":calls,"sim_us":elapsed,"cpu":OS.get_processor_name(),"peak":OS.get_static_memory_peak_usage()}))

func _initialize():
	var args=OS.get_cmdline_user_args()
	if w.open(args[0]) or s.setup(w.find_pack(args[0])):
		quit(1)
		return
	bank=Store.new(args[1],1,w.signature)
	bank.simulation=s
	stride=int(args[2])
	if args.size()==3: attack()
	else: run_days(int(args[3]),int(args[4]))
	print("TERM ",args[0]," checks=",checks," failures=",failures)
	quit(int(failures!=0))
