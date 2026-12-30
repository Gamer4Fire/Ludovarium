extends SceneTree
# No gameplay scene or rendering. Test published generations across processes.
const Sim=preload("res://life/sim.gd")
const Store=preload("res://store.gd")
const Records=preload("res://town/records.gd")
var failures=0
var pack
var signature
func expect(ok,message):
	if not ok:
		printerr("FAIL ",message)
		failures+=1

func fresh():
	var s=Sim.new()
	expect(s.setup(pack)=="","setup")
	return s

func restart(path,writing):
	var s=fresh()
	var f=Store.new(path,1,signature)
	var ledger=WorldLedger.new()
	f.simulation=s
	if writing:
		s.advance(2107,false)
		expect(f.save_state(ledger,2107),"journal publish")
		var hash1=s.digest()
		s.advance(1000)
		f.fault="partial"
		expect(not f.save_state(ledger,3107),"fault during next generation")
		print("JOURNAL ",hash1)
	else:
		expect(f.read_state(ledger) and s.state.tick==2107,"resume")
		print("JOURNAL ",s.digest())
		s.advance(4800-2107,false)
		print("FINAL ",s.digest())

func exercise():
	var s=fresh()
	var traveler=s.region.spec.traveler
	var events=s.state.region
	s.advance(2100)
	expect(s.road_command("pause"),"explicit pause")
	s.advance(150)
	expect(s.state.people[traveler].pos==[7200,1200] and events.eta==4350,"pause duration")
	s.advance(2100)
	expect(events.queue[traveler].place=="highroad:cairnwick","adjusted admission")
	for gate in ["highroad:brindle.gate","highroad:barrier","highroad:cairnwick.gate"]:
		s=fresh()
		var due={"highroad:brindle.gate":1200,"highroad:barrier":2700,"highroad:cairnwick.gate":4200}[gate]
		s.advance(due-1)
		expect(not s.road_command(gate),"occupied gate")
		s=fresh()
		expect(s.road_command(gate),"close "+gate)
		s.advance(5000,false)
		expect(not s.state.region.sold and s.state.region.queue[traveler].waiting==gate,"denied "+gate)
		var snapshot=JSON.parse_string(JSON.stringify(s.state))
		var restored=fresh()
		expect(restored.restore(snapshot) and restored.digest()==s.digest(),"waiting restore")
		expect(restored.road_command(gate),"reopen")
		restored.advance(5000,false)
		expect(restored.state.region.sold,"resumed "+gate)
	for tick in [1199,1200,2107,4199,4200,4434,4435,4436,4800]:
		s=fresh()
		s.advance(tick,false)
		var saved=s.state.duplicate(true)
		s.advance(4800-tick,true)
		var end=s.digest()
		expect(s.restore(saved),"reload "+str(tick))
		s.advance(4800-tick,false)
		expect(end==s.digest(),"idempotent "+str(tick))
	for field in ["position","duplicate","time","cargo","money","history","command","relationship","schedule"]:
		var bad=s.state.duplicate(true)
		match field:
			"position": bad.people[traveler].pos[0]+=1
			"duplicate": bad.region.history.append(bad.region.history.back())
			"time": bad.region.eta+=1
			"cargo": bad.rpg.stacks[s.region.spec.cargo].bag=traveler
			"money": bad.people[traveler].cash+=9
			"history": bad.region.history.clear()
			"command": bad.region.commands.append({"tick":2700,"key":"pause"})
			"relationship": bad.people[traveler].trust.clear()
			"schedule": bad.people[traveler].shift[0]+=1
		var hash1=s.digest()
		expect(not s.restore(bad) and s.digest()==hash1,"reject "+field)
	var runs=[]
	for batch in [1,2,7,120,4800]:
		var test=fresh()
		var begin=Time.get_ticks_usec()
		while test.state.tick<4800:
			test.advance(mini(batch,4800-test.state.tick),false)
		var cost=Time.get_ticks_usec()-begin
		expect(test.digest()==s.digest(),"batch "+str(batch))
		runs.append({"batch":batch,"advance_us":cost,"hash":test.digest()})
	var before=OS.get_static_memory_usage()
	var samples=[]
	var times=[]
	for i in 100:
		var test=fresh()
		var begin=Time.get_ticks_usec()
		test.advance(4800,false)
		times.append(Time.get_ticks_usec()-begin)
		samples.append(test)
	var memory=OS.get_static_memory_usage()-before
	times.sort()
	print("MEASURE ",JSON.stringify({"paused_events_through_4350":events.history.size(),"normal_events":s.state.region.history.size(),
		"single_advance_median_us":times[49],"p95_us":times[94],"held_simulations":samples.size(),
		"godot_static_delta_bytes":memory,"serialized_state_bytes":JSON.stringify(s.state).to_utf8_buffer().size(),"batches":runs}))
	var simple=Sim.new()
	expect(not simple.setup(Records.read_json("res://packs/harbor.json")) and not simple.region and not simple.state.has("region"),"no regional scheduler on existing worlds")

func _initialize():
	var args=OS.get_cmdline_user_args()
	pack=Records.read_json("res://packs/highroad.json")
	signature={"world":"highroad","packs":[{"id":pack.id,"digest":JSON.stringify(pack).sha256_text()}]}
	if args and args[0] in ["write","read"]: restart(args[1],args[0]=="write")
	else: exercise()
	print("REGIONAL failures=",failures)
	quit(failures)
