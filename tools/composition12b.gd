extends SceneTree
const Mods=preload("res://town/local_mod.gd")
const Store=preload("res://store.gd")
var service=Mods.new()
var failures=0
func check(ok,label):
	if not ok:failures+=1;printerr("FAIL ",label)

func verify_fail(result,previous,label):
	var issue=service.error
	check(not result and service.active()==previous,label)
	print("REJECT ",label," / ",issue)

func _initialize():
	var args=OS.get_cmdline_user_args()
	var folder=OS.get_environment("LUDO_RECEIPTS")
	var a=service.load_file(folder+"/nightbook.ludomod")
	var b=service.load_file(folder+"/market.ludomod")
	var tech=service.load_file(folder+"/lifepod.ludomod")
	service.folder=args[0]
	var write=args[1]=="write"
	if write:
		check(service.activate(tech.base,[tech.uid],tech),"other profile")
		check(service.activate(a.base,[a.uid],a),"install A")
		check(service.activate(a.base,[b.uid,a.uid],b),"install B")
	var prior=service.active()
	check(prior.games[tech.base].enabled==[tech.uid] and prior.games[a.base].enabled.size()==2,"both games")
	check(service.compose([b,a]),service.error)
	var sig=service.compiled.resolved.signature
	check(service.compose([a,b]) and sig==service.compiled.resolved.signature,"commutative")
	check(a.rows[0].id!=b.rows[0].id and a.rows[0].id.ends_with("_1") and b.rows[0].id.ends_with("_1"),"scope")
	var alternate=a.duplicate(true)
	alternate.rows[0].changes.label="New display name"
	alternate.edits[0].value="New caption"
	alternate.rows[1].changes.text="Different text"
	if not write:
		check(service.compose([alternate,b]) and sig==service.compiled.resolved.signature,"cosmetics")
	var loc=service.compiled
	var ledger=WorldLedger.new()
	var sim=loc.sim
	var story=Mods.S.new()
	check(not story.prepare(sim,service.bundle.story),"bind")
	var bank=Store.new(args[0]+"/"+prior.pack.uid,1,loc.resolved.signature)
	bank.story=story
	bank.simulation=sim
	if write:
		for j in 2:
			sim.advance(10,false)
			check(bank.save_state(ledger,sim.state.tick,sim.placement.spawn),"save")
	else:check(bank.read_state(ledger),"fresh restore "+bank.reason)
	print("COMPOSED ",sim.digest()," ",prior.pack.uid," ",service.order)
	var hashes=[FileAccess.get_sha256(bank.path+".a"),FileAccess.get_sha256(bank.path+".b")]
	var conflict=b.duplicate(true)
	conflict.edits.append({"id":"harbor:bea","field":"label","value":"Conflicting name"})
	var refused=service.activate(a.base,[a.uid,b.uid],conflict)
	check(a.title in service.error and b.title in service.error,"both authors")
	verify_fail(refused,prior,"same field")
	var missing=b.duplicate(true)
	missing.dependencies=["c".repeat(32)]
	verify_fail(service.activate(a.base,[a.uid,b.uid],missing),prior,"missing")
	var overlapping=b.duplicate(true)
	overlapping.rows[0].at=a.rows[0].at
	verify_fail(service.activate(a.base,[a.uid,b.uid],overlapping),prior,"overlap")
	var wrong=b.duplicate(true)
	wrong.rows[0].id=a.rows[0].id
	verify_fail(service.activate(a.base,[a.uid,b.uid],wrong),prior,"scope forgery")
	verify_fail(service.compose([a,a]),prior,"two copies")
	var dependent=b.duplicate(true)
	dependent.dependencies=[a.uid]
	check(service.compose([dependent,a]) and service.order==[a.uid,b.uid],"topological order")
	var cycle=a.duplicate(true)
	cycle.dependencies=[b.uid]
	verify_fail(service.compose([cycle,dependent]),prior,"cycle")
	if not write:
		check(service.activate(a.base,[a.uid,b.uid],dependent),"update deps")
		var installed=service.active()
		verify_fail(service.activate(a.base,[b.uid]),installed,"disabled prerequisite")
		verify_fail(service.activate(a.base,[a.uid,b.uid],cycle),installed,"installed cycle")
		var changed=a.duplicate(true)
		changed.rows[0].changes.hunger=48
		check(service.compose([changed,b]),"rule compiles")
		bank.content=service.compiled.resolved.signature
		bank.simulation=service.compiled.sim
		check(not story.prepare(bank.simulation,service.bundle.story),"changed graph")
		check(not bank.read_state(ledger) and not bank.save_state(ledger,0,sim.placement.spawn),"reject changed rule")
	check(hashes==[FileAccess.get_sha256(bank.path+".a"),FileAccess.get_sha256(bank.path+".b")],"both banks")
	print("BANKS ",hashes)
	print("COMPOSE failures=",failures)
	quit(int(failures>0))
