extends SceneTree
const Mods=preload("res://town/local_mod.gd")
const Store=preload("res://store.gd")
var failures=0
func check(ok,label):
	if not ok:
		failures+=1
		printerr("FAIL ",label)

func _initialize():
	var args=OS.get_cmdline_user_args()
	var write=args[0]=="write"
	if write and not ProjectSettings.load_resource_pack(args[3]):quit(1);return
	var m=Mods.new()
	m.folder=args[1]
	var a=m.load_file(args[2]+"/NightShelf.ludomod")
	var b=m.load_file(args[2]+"/MarketDay.ludomod")
	if write:
		check(m.activate(a.base,[a.uid],a),m.error)
		check(m.activate(a.base,[a.uid,b.uid],b),m.error)
	else:
		b.dependencies=[a.uid]
		check(m.activate(a.base,[a.uid,b.uid],b),m.error)
	var active=m.active()
	check(m.resolve_game(active),m.error)
	print("TRAVERSAL ",m.order)
	var loc=m.compiled
	var bank=Store.new(args[1]+"/"+active.pack.uid,1,loc.resolved.signature)
	var ledger=WorldLedger.new()
	bank.story=Mods.S.new()
	bank.simulation=loc.sim
	check(not bank.story.prepare(loc.sim,m.bundle.story),"graph")
	if write:
		for i in 2:
			loc.sim.advance(10,false)
			check(bank.save_state(ledger,loc.sim.state.tick,loc.sim.placement.spawn),"disk write")
	else:check(bank.read_state(ledger),bank.reason)
	loc.sim.advance(40,false)
	print("RESULT ",loc.sim.digest()," ",active.pack.uid)
	if not write:
		var hashes=[FileAccess.get_sha256(bank.path+".a"),FileAccess.get_sha256(bank.path+".b")]
		b.dependencies=[]
		check(m.activate(a.base,[a.uid,b.uid],b),m.error)
		a.dependencies=[b.uid]
		a.rows[1].at=[2200,0,1800]
		check(m.check(a) and m.preview(a),m.error)
		var path=m.package(a)
		check(path and m.enable(path),m.error)
		check(m.resolve_game(m.active()),m.error)
		print("CONTEXT ",m.compiled.sim.position("harbor:bea")," ",a.rows[1].at)
		var prior=m.active()
		bank.content=m.compiled.resolved.signature
		bank.simulation=m.compiled.sim
		check(not bank.read_state(ledger) and not bank.save_state(ledger,0,m.compiled.sim.placement.spawn),"rule drift")
		check(hashes==[FileAccess.get_sha256(bank.path+".a"),FileAccess.get_sha256(bank.path+".b")],"banks")
		for kind in ["overlap","missing"]:
			var invalid=a.duplicate(true)
			if kind=="missing":invalid.dependencies=["e".repeat(32)]
			else:invalid.rows[1].at=[2100,0,1800]
			check(not m.package(invalid) and not m.activate(a.base,[a.uid,b.uid],invalid) and m.active()==prior,kind)
		print("PRESERVED ",hashes)
	print("CONTEXT failures=",failures)
	quit(int(failures!=0))
