extends SceneTree
const Location=preload("res://town/location.gd")
const Story=preload("res://life/story.gd")
const Store=preload("res://store.gd")
var failures=0
func expect(ok,label):
	if not ok: failures+=1
	print("PASS " if ok else "FAIL ",label)

func issue(d):
	return Location.new().compile_document(d.design,d.story)

func factions():
	var d=Story.read(Location.path("guildhall"))
	var rows=d.design.society.rows
	rows.append([8,"guildhall:join","guild:weavers",1])
	var message=issue(d)
	expect("guildhall:join" in message and "guild:weavers" in message,"exact self dependency "+message)
	var failure=d.duplicate(true)
	failure.design.society.rows.pop_back()
	var exit=Story.node("guildhall:leave",3,1000,400)
	var quit_action=Story.node("guildhall:refuse",4,200,400)
	quit_action.source="guildhall:outside"
	quit_action.dest=exit.id
	quit_action.who="harbor:bea"
	failure.story.nodes.append_array([exit,quit_action])
	expect(not issue(failure),"intentional failure exit")
	var starting=d.duplicate(true)
	starting.design.society.rows.append([1,"player","guild:weavers",1])
	var loc=Location.new()
	var g=Story.new()
	expect(not loc.compile_document(starting.design,starting.story) and not g.prepare(loc.sim,starting.story) and g.attempt("guildhall:join",g.point("harbor:bea"),true)=="Ready","starting membership")
	var alt=d.duplicate(true)
	var branch=alt.story.nodes.filter(func(n):return n.id=="guildhall:join")[0].duplicate(true)
	branch.id="guildhall:sponsor"
	branch.title="Seek an independent sponsor"
	branch.dest=branch.source
	branch.mark=2
	alt.story.nodes.append(branch)
	alt.design.society.rows.append([12,branch.id,"guild:weavers",1])
	expect(not issue(alt),"alternate sponsor")
	rows[-1]=[8,"guildhall:join","guild:dyers",1]
	rows.append([12,"guildhall:advance","guild:dyers",1])
	message=issue(d)
	expect("guildhall:join" in message and "guildhall:advance" in message,"two step cycle "+message)
	rows.pop_back()
	rows.pop_back()
	for r in rows:
		if r[0]==2 and r[1]=="guild:weavers": r[3]=-100
	rows.append([1,"player","guild:dyers",1])
	message=issue(d)
	expect("membership conflict" in message,"hostile ranks "+message)

func play(id,path,writing):
	var d=Story.read(Location.path(id))
	var loc=Location.new()
	var graph=Story.new()
	var err=loc.compile_document(d.design,d.story)
	expect(not err and not graph.prepare(loc.sim,d.story),"compile "+id+" "+err)
	if err: return
	var sim=loc.sim
	var inv=sim.inventory
	var bank=Store.new(path,1,loc.resolved.signature)
	bank.simulation=sim
	bank.story=graph
	var ledger=WorldLedger.new()
	var where=graph.point("harbor:bea")
	var before=sim.digest()
	var log=graph.snapshot()
	var action=func(k):return graph.attempt(id+":"+k,where,true)
	if writing:
		expect(action.call("second")!="Ready" and action.call("exam")!="Ready" and sim.digest()==before and graph.snapshot()==log,"insufficient funds or points")
		expect(action.call("contract")=="Ready" and action.call("first")=="Ready","first reward")
		before=sim.digest()
		expect(action.call("contract")!="Ready" and before==sim.digest(),"duplicate reward")
		expect(bank.save_state(ledger,0,sim.placement.spawn),"save")
		var original=FileAccess.get_sha256(path+".a")
		bank.fault="before_publish"
		expect(not bank.save_state(ledger,0,sim.placement.spawn) and original==FileAccess.get_sha256(path+".a"),"interrupted stage")
		var f=FileAccess.open(path+".b.stage",FileAccess.WRITE)
		f.store_string("[")
		f.close()
		var bad=sim.state.duplicate(true)
		bad.rpg.progress.counts[0]=1
		expect(not sim.restore(bad) and before==sim.digest(),"forged counters")
		bad=sim.state.duplicate(true)
		bad.rpg.actors.player.stats.Lore+=1
		expect(not sim.restore(bad) and before==sim.digest(),"forged sheet")
		var changed=d.duplicate(true)
		changed.design.growth.rows[-1][3]-=1
		var revision=Location.new()
		expect(not revision.compile_document(changed.design,d.story),"changed requirements")
		var other=Store.new(path,1,revision.resolved.signature)
		other.simulation=sim
		other.story=graph
		expect(not other.read_state(ledger) and not other.save_state(ledger,0,sim.placement.spawn) and original==FileAccess.get_sha256(path+".a"),"incompatible content protected")
		if id=="scribe":
			expect(inv.change("player","Focus",-10),"deplete focus")
			before=sim.digest()
			expect(action.call("first")!="Ready" and before==sim.digest(),"insufficient focus")
	else:
		expect(bank.read_state(ledger),"fresh process restore past corrupt stage")
		if id=="scribe": expect(action.call("first")=="Ready","partial practice retained")
		expect(action.call("second")=="Ready" and action.call("exam")=="Ready","finish")
		before=sim.digest()
		expect(action.call("first")!="Ready" and action.call("second")!="Ready" and before==sim.digest(),"cap or duplicate perk")
		expect(bank.save_state(ledger,0,sim.placement.spawn) and bank.read_state(ledger) and before==sim.digest(),"replay")
		print("FINAL ",id," ",before)
		if id=="signal":
			var tampered=bank.latest()
			tampered.erase("source")
			tampered.generation+=1
			tampered.story.log=[]
			tampered.story.stage="signal:outside"
			tampered.binding=bank.binding(tampered)
			var payload=JSON.stringify(tampered,"",true,true)
			var forged=FileAccess.open(path+".a",FileAccess.WRITE)
			forged.store_string(JSON.stringify([payload,payload.sha256_text()]))
			forged.close()
			var protected_bank=FileAccess.get_sha256(path+".a")
			expect(not bank.read_state(ledger) and not bank.save_state(ledger,0,sim.placement.spawn) and FileAccess.get_sha256(path+".a")==protected_bank and before==sim.digest(),"checksummed reward without matching quest protected")
	var rows=d.design.growth.rows
	for bad in [[0,"harbor:bea","Conflict",1],[1,"sheet:Insight","Shadow",4],[14,"sheet:Lore","sheet:Lore",1001],[1,"test:fake","Bad",1.5],[1,"test:fake","Bad",true],[3,"missing:pool","sheet:Lore",1],[1,"test:key","Bad",9223372036854775807],[1,"test:key","Bad"]]:
		rows.append(bad)
		expect(issue(d)!="","reject "+str(bad))
		rows.pop_back()
	if id=="signal":
		for bad in [[7,"signal:contract","relay:clearance",10],[10,"signal:contract","relay:clearance",2],[10,"relay:receiver","relay:cipher",1],[8,"relay:debt","Cost",4],[10,"signal:exam","relay:clearance",5]]:
			rows.append(bad)
			var why=issue(d)
			expect(why!="","reject "+str(bad)+" / "+why)
			rows.pop_back()
	else:
		rows.append([10,"scribe:second","ink:Script",3])
		rows.append([10,"scribe:first","ink:Script",3])
		expect(issue(d)!="","closed practice cycle")

func variants(id,path):
	var doc=Story.read(OS.get_environment("LUDO_RECEIPTS")+"/"+id+"-variant.json")
	var loc=Location.new()
	var graph=Story.new()
	expect(not loc.compile_document(doc.design,doc.story) and not graph.prepare(loc.sim,doc.story),"validated settings")
	var sim=loc.sim
	var inv=sim.inventory
	var pos=graph.point("harbor:bea")
	var act=func(k):return graph.attempt(id+":"+k,pos,true)
	expect(act.call("contract")=="Ready","payment")
	if id=="scribe":
		var size=JSON.stringify(sim.state.rpg.progress).length()
		var start=Time.get_ticks_usec()
		for i in 600:
			if act.call("first")!="Ready": expect(false,"practice "+str(i)); break
		var cost=Time.get_ticks_usec()-start
		var finish=JSON.stringify(sim.state.rpg.progress).length()
		expect(sim.state.rpg.actors.player.stats.Script==3 and finish-size==2 and act.call("first")!="Ready","600 uses / checkpoint characters %d to %d / %d us"%[size,finish,cost])
		var bank=Store.new(path,1,loc.resolved.signature)
		bank.story=graph
		bank.simulation=sim
		var ledger=WorldLedger.new()
		var digest=sim.digest()
		expect(bank.save_state(ledger,0,sim.placement.spawn) and bank.read_state(ledger) and digest==sim.digest(),"long practice save")
	else:
		expect(act.call("first")=="Ready" and inv.change("player","Mana",-42),"receiver and low mana")
		var before=sim.digest()
		expect(act.call("second")!="Ready" and sim.digest()==before and inv.growth.evaluate(sim.state.rpg).points==2,"failed joint resource and point cost")
		expect(inv.change("player","Mana",1) and act.call("second")=="Ready" and inv.growth.evaluate(sim.state.rpg).points==0 and sim.state.rpg.actors.player.current.Mana==0,"joint cost exactly once")
		var contradictory=doc.duplicate(true)
		for r in contradictory.design.growth.rows:
			if r[0]==8 and r[1]=="relay:cipher": r[3]=3
		var message=issue(contradictory)
		expect("advancement points" in message or "relay:cipher" in message,"unaffordable perk chain "+message)

func _initialize():
	var args=OS.get_cmdline_user_args()
	if args[1]=="write":
		factions()
		for n in ["scribe","signal"]: variants(n,args[0]+"/"+n+"-variant")
	for n in ["scribe","signal"]: play(n,args[0]+"/"+n,args[1]=="write")
	print("ADVANCEMENT failures=",failures)
	quit(int(failures>0))
