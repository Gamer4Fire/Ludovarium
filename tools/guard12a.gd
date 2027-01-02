extends SceneTree
const L=preload("res://town/location.gd")
const Store=preload("res://store.gd")
const F="harbor:fen"
const G="harbor:gia"
const S="harbor:sol"
const B="harbor:bea"
var failures=0
var checks=0
func verify(ok,label):
	checks+=1
	if not ok:
		printerr("FAIL ",label)
		failures+=1

func build(name):
	var loc=L.new()
	var doc=L.Story.read(L.path(name))
	var issue=loc.compile_document(doc.design,doc.story)
	verify(not issue,issue)
	return loc

func residents():
	var sim=build("yard").sim
	var m=sim.melee
	var rob="harbor:rob"
	verify(sim.inventory.change(rob,"Shield",-61),"reduce shield")
	sim.advance(19,false)
	verify(m.down(sim,rob) and m.phase(sim,3)=="Recovery","npc lethal")
	sim.advance(85,false)
	verify(sim.inventory.change(rob,"Shield",62),"revive")
	verify(m.phase(sim,3)=="Recovery" and sim.state.rpg.actors[S].current.Cells==11,"npc wait")
	sim.advance(1,false)
	print("boundary ",sim.state.duel," ",sim.position(S)," ",sim.position(rob))
	verify(m.phase(sim,3)=="Wind-up" and sim.state.rpg.actors[S].current.Cells==10,"npc fresh charge")
	for id in [rob,S]:
		verify(sim.inventory.change(id,"Shield",-sim.state.rpg.actors[id].current.Shield),"same tick fall")
	verify(not sim.state.duel.has("rest") and not sim.state.duel.pending and m.valid(sim.state),"both down")
	print("NPC recovery and same-tick defeat ",sim.digest())

func _initialize():
	residents()
	var args=OS.get_cmdline_user_args()
	var loc=build("yard")
	var sim=loc.sim
	var m=sim.melee
	var graph=L.Story.new()
	verify(not graph.prepare(sim,L.Story.read(L.path("yard")).story),"graph")
	var bank=Store.new(args[0],1,loc.resolved.signature)
	bank.simulation=sim
	bank.story=graph
	var ledger=WorldLedger.new()
	m.player_at=Vector3(54,0,18)
	if args[1]=="read":
		verify(bank.read_state(ledger),"restore "+bank.reason)
	else:
		sim.advance(10,false)
		verify(m.select(sim) and m.select(sim,true) and m.action(sim,0,1),"charge")
		sim.advance(21,false)
		verify(m.down(sim,"harbor:rob"),"impact")
		verify(bank.save_state(ledger,31,m.player_at),"write "+bank.reason)
	var doc=L.Story.read(L.path("nightbook"))
	for row in doc.design.rows:
		if row.has("event"):row.link="kettle:tell"
	var error=L.new().compile_document(doc.design,doc.story)
	print("ACCESS ",error)
	verify(error.contains("kettle:tell") and error.contains("kettle:entry"),"cycle")
	var second=doc.design.rows.filter(func(r):return r.has("event"))[0].duplicate(true)
	var first=doc.design.rows.filter(func(r):return r.has("event"))[0]
	var event=doc.story.nodes.filter(func(n):return n.id=="kettle:entry")[0].duplicate(true)
	event.id="kettle:another"
	event.title="Second volume"
	event.who="harbor:cot"
	event.dest=event.source
	event.mark=2
	doc.story.nodes.append(event)
	doc.design.allocation.high+=1
	second.id="harbor:nightbook_"+str(int(doc.design.allocation.high))
	second.at=[2200,0,2000]
	second.event=event.id
	second.link=first.event
	first.link=second.event
	doc.design.rows.append(second)
	error=L.new().compile_document(doc.design,doc.story)
	print("MUTUAL ",error)
	verify(error.contains("kettle:another") and error.contains("kettle:entry"),"mutual access")
	second.link="kettle:pass"
	first.link="kettle:pass"
	event.dest="kettle:return"
	event.mark=0
	error=L.new().compile_document(doc.design,doc.story)
	# Both paths can still complete if the report accepts either source.
	var report=doc.story.nodes.filter(func(n):return n.id=="kettle:tell")[0]
	report.test=0
	report.threshold=0
	report.ref=""
	error=L.new().compile_document(doc.design,doc.story)
	verify(not error,"alternate "+error)
	var before_state=sim.digest()
	var hashes=[FileAccess.get_sha256(bank.path+".a"),FileAccess.get_sha256(bank.path+".b")]
	for value in [null,[],false]:
		var bad=sim.state.duplicate(true)
		if value is bool:bad.duel.erase("turns")
		else:bad.duel.turns=value
		verify(not sim.restore(bad) and sim.digest()==before_state,"malformed turns")
		var probe=Store.new(args[0]+str(typeof(value))+args[1],1,loc.resolved.signature)
		probe.simulation=sim
		probe.story=graph
		verify(probe.save_state(ledger,31,m.player_at) and probe.save_state(ledger,31,m.player_at),"two generation setup")
		var entry=probe.latest()
		var path=probe.path+entry.source
		entry.erase("source")
		entry.simulation=bad
		entry.binding=probe.binding(entry)
		var payload=JSON.stringify(entry,"",true,true)
		FileAccess.open(path,FileAccess.WRITE).store_string(JSON.stringify([payload,payload.sha256_text()]))
		var pair=[FileAccess.get_sha256(probe.path+".a"),FileAccess.get_sha256(probe.path+".b")]
		verify(not probe.read_state(ledger) and not probe.save_state(ledger,31,m.player_at) and before_state==sim.digest(),"reject unsafe bank")
		verify(pair==[FileAccess.get_sha256(probe.path+".a"),FileAccess.get_sha256(probe.path+".b")],"both banks")
		print("INVALID TURNS ",typeof(value)," preserved ",pair)
	verify(hashes==[FileAccess.get_sha256(bank.path+".a"),FileAccess.get_sha256(bank.path+".b")],"unchanged banks")
	for pair in [["depot:quick",10],["depot:sweep",32],["depot:sweep",1.5],["missing:id",10]]:
		var bad=sim.state.duplicate(true)
		bad.duel.rest.player=pair
		verify(not m.valid(bad),"invalid rest")
	verify(m.select(sim) and m.foe==S,"switch")
	m.facing=(sim.position(S)-m.player_at).normalized()
	for tick in [31,69,70]:
		sim.advance(tick-sim.state.tick,false)
		var before=sim.digest()
		var charged=m.action(sim,0,1)
		print(tick," charge=",charged," ",sim.state.rpg.actors.player.current," ",sim.digest())
		verify(charged if tick==70 else (not charged and before==sim.digest()),str(tick))
	print("REST failures=",failures)
	quit(int(failures>0))
