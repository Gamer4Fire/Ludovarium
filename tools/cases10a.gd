extends SceneTree
const Location=preload("res://town/location.gd")
const Story=preload("res://life/story.gd")
const Store=preload("res://store.gd")
var failures=0
var tests=0

func check(ok,label):
	tests+=1
	if not ok:
		failures+=1
		printerr("FAIL ",label)

func study():
	var doc=Story.read(OS.get_environment("LUDO_RECEIPTS")+"/ordinary-skill.json")
	var loc=Location.new()
	var graph=Story.new()
	var issue=loc.compile_document(doc.design,doc.story)
	check(not issue and not graph.prepare(loc.sim,doc.story),"Script "+issue)
	if issue: return
	var pos=graph.point("harbor:bea")
	for action in ["contract","first","first","second","exam"]:
		if action=="first":
			var before=loc.sim.digest()
			check(graph.attempt("scribe:exam",pos,true)!="Ready" and before==loc.sim.digest(),"unmet")
		check(graph.attempt("scribe:"+action,pos,true)=="Ready",action)
	var n=doc.story.nodes.filter(func(x):return x.id=="scribe:exam")[0]
	n.ref="ink:Script"
	check(not Location.new().compile_document(doc.design,doc.story),"full id")
	n.threshold=4
	issue=Location.new().compile_document(doc.design,doc.story)
	check("scribe:exam" in issue,"contradiction "+issue)
	print("SCRIPT 1 -> 3, impossible 4 / ",issue)
	n.threshold=2
	n.ref="ink:Insight"
	check(Location.new().compile_document(doc.design,doc.story)!="","typed skill")

func exercise(id):
	var doc=Story.read(Location.path(id))
	var loc=Location.new()
	var graph=Story.new()
	var issue=loc.compile_document(doc.design,doc.story)
	check(not issue and not graph.prepare(loc.sim,doc.story),id+issue)
	if issue: return
	var sim=loc.sim
	var inv=sim.inventory
	var a=id+":a"
	var b=id+":b"
	var c=id+":c"
	var d=id+":d"
	var p="player"
	var ground=inv.equipment.GROUND
	for edit in [[d,4,0],[d,4,1000000],[d,4,1000001],[d,4,1.5],[d,4,true],[a,5,-1],[a,5,10001],[a,5,10000],[a,3,"missing"],[id+":anatomy",3,1],[id+":coat",4,8],[id+":shell",3,9223372036854775807]]:
		var variant=doc.design.duplicate(true)
		for r in variant.equipment.rows:
			if r[1]==edit[0] and int(r[0]) in [0,1,2,5]: r[edit[1]]=edit[2]; break
		issue=Location.new().compile_document(variant,doc.story)
		check(issue.is_empty()==(edit[2] in [1000000,10000]),str(edit)+issue)
		print(id," ",edit," ",issue)
	for i in 100:
		var serial=inv.equipment.serial
		check(inv.wear(p,b,true) and inv.effective(p).Reading==3 and inv.equipment.serial==serial+1,"equip")
		check(inv.wear(p,b,false) and inv.effective(p).Reading==1 and inv.equipment.serial==serial+2,"remove")
	check(inv.wear(p,a,true) and inv.wear(p,b,true),"layer")
	var before=sim.digest()
	check(not inv.wear(p,c,true,a) and not inv.wear(p,b,true) and not inv.wear(p,id+":e",false) and not inv.wear(p,d,true),"conflicts")
	for n in [-1,0,2,true,1.5,1000001]:
		check(not inv.transfer(p,p,ground,b,n),"bad quantity")
	for edit in [["count",2],["condition",8051],["bag",ground],["worn",2]]:
		var forged=sim.state.duplicate(true)
		forged.rpg.stacks[b][edit[0]]=edit[1]
		check(not sim.restore(forged),"forged "+str(edit))
	check(not inv.transfer_balance(p,p,ground,"cash",1) and not inv.transfer_balance(p,p,inv.equipment.RETIRED,"cash",1),"no hidden payments")
	check(not inv.dispose(b,"sell","missing") and sim.digest()==before,"rollback")
	check(inv.wear(p,c,true,b) and inv.wear(p,b,true,c),"replace")
	check(inv.dispose(b,"drop") and inv.effective(p).Reading==1 and inv.transfer(p,ground,p,b,1),"drop")
	check(inv.transfer(p,p,ground,d,2) and sim.state.rpg.stacks[d].count==4,"split")
	check(inv.wear(p,b,true),"wear to sell")
	var bank=Store.new(OS.get_cmdline_user_args()[0]+"/"+id,1,loc.resolved.signature)
	var ledger=WorldLedger.new()
	bank.story=graph
	bank.simulation=sim
	before=sim.digest()
	check(bank.save_state(ledger,0,sim.placement.spawn),"save")
	var wallet=sim.state.rpg.wallet
	var cash=inv.balance("harbor:bea","cash")
	check(inv.dispose(b,"sell","harbor:bea") and inv.effective(p).Reading==1 and sim.state.rpg.wallet==wallet+6 and inv.balance("harbor:bea","cash")==cash-6 and sim.state.rpg.stacks[b].condition==8050,"sell "+str(cash))
	check(inv.dispose(a,"retire") and not inv.transfer(p,inv.equipment.RETIRED,p,a,1),"retire")
	bank.fault="partial"
	check(not bank.save_state(ledger,0,sim.placement.spawn) and bank.read_state(ledger) and sim.digest()==before and inv.effective(p).Reading==3,"save rollback "+bank.reason)
	print(id," 100 cycles, split, replace, drop, sale, retire and partial recovery ",sim.digest())

func _initialize():
	study()
	for id in ["vellum","beacon"]: exercise(id)
	print("EQUIPMENT CASES failures=",failures," checks=",tests)
	quit(int(failures>0))
