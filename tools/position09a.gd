extends SceneTree
const Location=preload("res://town/location.gd")
const Story=preload("res://life/story.gd")
const Store=preload("res://store.gd")
var failures=0

func expect(ok,label):
	if not ok: failures+=1
	print("PASS " if ok else "FAIL ",label)

func hashes(bank):
	var files=[]
	for ext in Store.SUFFIXES:
		if FileAccess.file_exists(bank.path+ext): files.append([ext,FileAccess.get_sha256(bank.path+ext)])
	return files

func _initialize():
	var args=OS.get_cmdline_user_args()
	if args[1]=="write": expect(ProjectSettings.load_resource_pack(args[3]),"private sources mounted")
	var loc=Location.new()
	var doc=Story.read(Location.path(args[0]))
	var issue=loc.compile_document(doc.design,doc.story)
	if issue: printerr(issue); quit(1); return
	var sim=loc.sim
	var graph=Story.new()
	expect(not graph.prepare(sim,doc.story),"prepare")
	var bank=Store.new(args[2],1,loc.resolved.signature)
	var ledger=WorldLedger.new()
	bank.story=graph
	bank.simulation=sim
	var x=loc.spawn.x
	var ground=Vector3(x,.06,19)
	var upper=Vector3(x,2.99,6)
	var incline=Vector3(x,1.53,14)
	var gate=loc.gates.keys()[0]
	var action=loc.gates[gate]
	if args[1]=="write":
		expect(graph.attempt(action,graph.point("harbor:bea"),true)=="Ready","grant")
		expect(sim.nav.door(sim,gate,true),"open")
		for y in [-1000,1000000]:
			expect(bank.save_state(ledger,0,Vector3(x,y,19)) and bank.read_state(ledger) and bank.restored_position.y==y,"08E reproduction "+str(y))
		expect(bank.save_state(ledger,0,incline) and bank.save_state(ledger,0,upper),"original banks")
	else:
		expect(bank.read_state(ledger) and bank.restored_position==upper and graph.done(action) and sim.state.gates[gate],"08E upper bank")
		var previous=bank.decode(bank.path+".a")
		previous.source=".a"
		expect(bank.activate(ledger,previous) and bank.restored_position==incline,"08E mid-incline")
		for pos in [ground,upper,incline,Vector3(x,1,19),Vector3(x,-.04,19),Vector3(x,3.8,6)]:
			expect(bank.save_state(ledger,0,pos) and bank.read_state(ledger) and bank.restored_position==pos,"valid "+str(pos))
		var written=hashes(bank)
		var state=[sim.digest(),graph.snapshot(),ledger.snapshot(),bank.restored_position]
		for p in [Vector3(x,-1000,19),Vector3(x,1000000,19),Vector3(x,-.041,19),Vector3(x,8,19),Vector3(x,2.7,6),Vector3(x,1,14),Vector3(-.1,0,19),Vector3(x,0,25),Vector3(NAN,0,19),Vector3(0,INF,19)]:
			expect(not bank.save_state(ledger,0,p) and hashes(bank)==written and [sim.digest(),graph.snapshot(),ledger.snapshot(),bank.restored_position]==state,"protected "+str(p))
		for y in [-1000,1000000]:
			var bad=bank.latest()
			bad.erase("source")
			bad.position=[x,y,19]
			bad.generation+=1
			bad.binding=bank.binding(bad)
			var payload=JSON.stringify(bad,"",true,true)
			var f=FileAccess.open(bank.path+".b",FileAccess.WRITE)
			f.store_string(JSON.stringify([payload,payload.sha256_text()]))
			f.close()
			var snapshot=hashes(bank)
			var original=sim.digest()
			expect(not bank.read_state(ledger) and not bank.save_state(ledger,0,ground) and original==sim.digest() and snapshot==hashes(bank),"unsafe activation "+str(y))
			expect(bank.call("recover",ledger,true) and bank.restored_position==ground and bank.recovered_from==".b" and snapshot==hashes(bank),"explicit rescue")
	print("BANK ",args[0]," ",sim.digest()," ",JSON.stringify(graph.snapshot()))
	print("POSITION failures=",failures)
	quit(int(failures>0))
