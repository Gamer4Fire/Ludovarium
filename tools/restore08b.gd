extends SceneTree
const Sim=preload("res://life/sim.gd")
const Graph=preload("res://life/story.gd")
const Store=preload("res://store.gd")
const Records=preload("res://town/records.gd")
var s=Sim.new()
var w=Records.new()
var story=Graph.new()
var fail=0
var bank
var ledger=WorldLedger.new()

func check(ok,what):
	if not ok:
		fail+=1
		printerr("FAIL ",what)

func perform(id):
	var n=story.rows()[story.ids.find(id)]
	return story.attempt(id,story.point(n.who),true)

func state():
	return JSON.stringify([s.digest(),story.snapshot()]).sha256_text()

func _initialize():
	var a=OS.get_cmdline_user_args()
	var key=a[0]
	var d=Graph.read("res://stories/"+key+".json")
	if not d or w.open(d.world) or s.setup(w.find_pack(d.world)) or story.prepare(s,d):
		quit(1)
		return
	bank=Store.new(a[2],1,w.signature)
	bank.story=story
	bank.simulation=s
	var old=d.schema==1
	if a[1]=="write":
		if old:
			for id in ["discover","bell","survey","bargain"]:
				check(perform(key+":"+id)=="Ready",id)
		else:
			var side="ferry" if s.region else "array"
			check(perform(key+":accept")=="Ready","first")
			check(perform(side+":accept")=="Ready","second")
			var previous=state()
			check(perform(side+":finish")!="Ready" and previous==state(),"dependency")
			check(bank.save_state(ledger,s.state.tick),"earlier generation")
			var digest=FileAccess.get_sha256(bank.path+".a")
			if s.region: s.advance(2100,false)
			check(perform(key+":finish")=="Ready","primary complete")
			bank.fault="partial"
			check(not bank.save_state(ledger,s.state.tick) and FileAccess.get_sha256(bank.path+".a")==digest,"partial")
			bank.fault=""
			check(bank.read_state(ledger) and state()==previous,"recover earlier")
			if s.region: s.advance(2100,false)
			check(perform(key+":finish")=="Ready" and perform(side+":finish")=="Ready","same tick")
		check(bank.save_state(ledger,s.state.tick),"save")
	else:
		check(bank.read_state(ledger),"restore")
	print("RESTORE ",state())
	var before=state()
	check(perform(key+(":bargain" if old else ":finish"))!="Ready" and before==state(),"cannot repeat")
	if a[1]=="read":
		check(bank.save_state(ledger,s.state.tick) and bank.read_state(ledger) and state()==before,"republish")
	print("PERSIST ",key," ",a[1]," failures=",fail)
	quit(int(fail!=0))
