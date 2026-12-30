extends SceneTree
const Story=preload("res://life/story.gd")
const Store=preload("res://store.gd")
const Sim=preload("res://life/sim.gd")
const Records=preload("res://town/records.gd")
var errors=0
var checks=0
func check(ok,label):
	checks+=1
	if not ok:
		printerr("FAIL ",label)
		errors+=1
	else: print("PASS ",label)

func _initialize():
	var w=Records.new()
	var s=Sim.new()
	var a=Story.new()
	var d=Story.read("res://stories/deadband.json")
	check(not w.open("vale") and not s.setup(w.find_pack("vale")) and not a.prepare(s,d),"compile")
	var bank=Store.new(OS.get_cmdline_user_args()[0],1,w.signature)
	bank.simulation=s
	bank.story=a
	var ledger=WorldLedger.new()
	var first=a.snapshot()
	for pair in [["who","vale:nobody"],["test",7],["test",-1],["threshold",6.5],["threshold",1e100],["threshold",0],["threshold",true],["threshold",1001],["ref","vale:iris"],["dest","deadband:bell"],["source",""],["effect",2],["target","vale:otto"],["amount",1001],["amount",0],["mark",2],["code","ignore"],["id","deadband:rumour"]]:
		var bad=d.duplicate(true)
		bad.nodes[10][pair[0]]=pair[1]
		check(a.prepare(s,bad)!="" and a.snapshot()==first,"reject "+str(pair))
	for token in ["1.00000000000000001","1e999","9007199254740992","-1.01"]:
		check(Records.parse_source('{"threshold":'+token+'}',"save")==null,"exact "+token)
	check(Records.parse_source('{"id":1,"id":2}',"save")==null,"duplicate field")
	var conflict=d.duplicate(true)
	conflict.nodes[11].title=conflict.nodes[10].title
	check(a.prepare(s,conflict)!="","conflicting topic")
	var unused=d.duplicate(true)
	unused.nodes.append(Story.node("deadband:lost",1,0,0))
	check(a.prepare(s,unused)!="","unreachable")
	var native=StoryGraph.new()
	var matrix=a.matrix.duplicate(true)
	matrix[10][6]=4.5
	check(native.compile_graph(a.kinds,matrix,false)!=0,"native fraction")
	var who="vale:iris"
	var loc=a.point(who)
	var begin="deadband:discover"
	check(a.attempt(begin,Vector3(99,0,0),true)!="Ready" and a.snapshot()==first,"remote")
	check(a.attempt(begin,loc,true)=="Ready","discover")
	check(a.attempt("deadband:bargain",loc,true)!="Ready","required")
	check(a.attempt("deadband:false",loc,true)!="Ready","stat")
	check(s.inventory.transfer("player","player","vale:locker","vale:token",1),"stow")
	check(a.attempt("deadband:bell",loc,true)!="Ready","missing item")
	check(s.inventory.transfer("player","vale:locker","player","vale:token",1),"return")
	check(a.attempt("deadband:bell",loc,true)=="Ready","reconnect")
	check(a.trigger(a.point("vale:chest"))!=null,"location")
	var cash=s.state.people[who].cash
	check(s.inventory.transfer_balance(who,who,"player","cash",cash),"exhaust funds")
	var old=a.snapshot()
	var hash_before=s.digest()
	check(a.attempt("deadband:bargain",loc,true)!="Ready" and a.snapshot()==old and s.digest()==hash_before,"unfunded rollback")
	check(s.inventory.transfer_balance("player","player",who,"cash",cash),"restore funds")
	check(bank.save_state(ledger,0),"pre transition")
	check(a.attempt("deadband:bargain",loc,true)=="Ready" and s.state.rpg.wallet==2,"award")
	var final=a.snapshot()
	var digest=s.digest()
	check(bank.save_state(ledger,0),"post transition")
	for mode in ["duplicate","unknown","future","stage","observation"]:
		var bad=final.duplicate(true)
		match mode:
			"duplicate": bad.log.append(bad.log.back())
			"unknown": bad.log[0][0]="deadband:lost"
			"future": bad.log[0][1]=1
			"stage": bad.stage="deadband:proof"
			"observation": bad.log.back()[2]=0
		check(a.candidate(bad,0)==null and a.snapshot()==final and s.digest()==digest,"journal "+mode)
	var payload=JSON.parse_string(JSON.parse_string(FileAccess.get_file_as_string(bank.path+".b"))[0])
	payload.story.log.append(payload.story.log.back())
	payload.binding=bank.binding(payload)
	var text=JSON.stringify(payload)
	var f=FileAccess.open(bank.path+".b",FileAccess.WRITE)
	f.store_string(JSON.stringify([text,text.sha256_text()]))
	f.close()
	var prior=FileAccess.get_sha256(bank.path+".b")
	check(not bank.read_state(ledger) and not bank.save_state(ledger,0) and a.snapshot()==final and s.digest()==digest and FileAccess.get_sha256(bank.path+".b")==prior,"invalid protected generation")
	check(bank.recover(ledger) and a.snapshot()==old and s.state.rpg.wallet==0,"explicit salvage")
	print("ADVERSARY checks=",checks," failures=",errors)
	quit(errors)
