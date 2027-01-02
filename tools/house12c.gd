extends SceneTree
const Mods=preload("res://town/local_mod.gd")
const Store=preload("res://store.gd")
const Builder=preload("res://town/construction.gd")
var errors=0
func check(ok,message):
	if not ok:
		errors+=1
		printerr("FAIL ",message)

func _initialize():
	var args=OS.get_cmdline_user_args()
	var m=Mods.new()
	m.folder=args[1]
	var write=args[0]=="write"
	var path=OS.get_environment("LUDO_RECEIPTS")+"/cottage.ludomod"
	var pack
	if write:
		pack=m.start("nightbook","Roadside cottage")
		pack.house=Builder.rectangle(Vector3(31,0,12),Vector3(37,0,18))
		for field in pack.house:
			var bad=pack.duplicate(true)
			bad.house[field]=1.5
			check(not m.check(bad),field)
		for size in [-1,0,4,13,2147483648]:
			var bad=pack.duplicate(true)
			bad.house.width=size
			check(not m.check(bad),"size")
		var file=m.package(pack)
		if not file:printerr(m.error);quit(1);return
		DirAccess.copy_absolute(file,path)
		check(m.enable(file),m.error)
	else:
		pack=m.load_file(path)
		check(m.resolve_game(m.active()),m.error)
	var loc=m.compiled
	var plan=loc.buildings[pack.uid]
	var bank=Store.new(args[1]+"/inside",1,loc.resolved.signature)
	var ledger=WorldLedger.new()
	bank.story=Mods.S.new()
	bank.simulation=loc.sim
	check(not bank.story.prepare(loc.sim,m.bundle.story),"graph")
	var inside=Vector3(33,0,16)
	if write:
		loc.sim.advance(7,false)
		check(bank.save_state(ledger,7,inside),"inside")
	else:
		check(bank.read_state(ledger) and bank.restored_position==inside,bank.reason)
		print("RESTORED ",bank.restored_position)
		var paint=pack.duplicate(true)
		paint.house.colors[2]="aabbcc"
		check(m.check(paint) and m.compiled.resolved.signature==loc.resolved.signature,"cosmetic")
		bank.content=m.compiled.resolved.signature
		bank.simulation=m.compiled.sim
		check(not bank.story.prepare(bank.simulation,m.bundle.story),"rebind paint")
		check(bank.read_state(ledger) and bank.restored_position==inside,"paint restore")
		print("PAINT RESTORED ",bank.restored_position)
		var changed=pack.duplicate(true)
		changed.house.door=3
		check(m.check(changed) and m.compiled.resolved.signature!=loc.resolved.signature,"door drift")
		var blocked=pack.duplicate(true)
		blocked.house.x=21
		blocked.house.z=12
		check(not m.check(blocked),"blocks stairs")
		print("REFUSED ",m.error)
		for pair in [["door",1],["window",5],["roof",2],["wall",-1],["base",2],["density",[0,2,3,4,5,6]],["density",[30001,2,3,4,5,6]],["colors",[]]]:
			var invalid=pack.duplicate(true)
			invalid.house[pair[0]]=pair[1]
			check(not m.check(invalid),"invalid "+str(pair))
			print("REFUSED ",pair," ",m.error)
	print("PLAN ",pack.uid," ",JSON.stringify(plan.pieces)," ",JSON.stringify(plan.cubic_cm)," ",loc.sim.digest())
	print("HOUSE errors=",errors)
	quit(int(errors>0))
