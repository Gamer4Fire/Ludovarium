extends SceneTree
const Mods=preload("res://town/local_mod.gd")
const Store=preload("res://store.gd")
var failures=0
func check(value,label):
	if not value:failures+=1;printerr("FAIL ",label)
func trial(args,mode):
	var mods=Mods.new()
	var data=mods.load_file(args[1])
	if mode!="write":data.rows[0].changes.label="Norah"
	if mode=="rule":data.rows[0].changes.hunger=48
	check(mods.check(data),mods.error)
	var loc=mods.compiled
	var sim=loc.sim
	var graph=Mods.S.new()
	check(not graph.prepare(sim,mods.bundle.story),"story")
	var bank=Store.new(args[2]+"-"+data.uid,1,loc.resolved.signature)
	bank.story=graph
	bank.simulation=sim
	var ledger=WorldLedger.new()
	if mode=="write":
		for i in 2:
			sim.advance(3,false)
			check(bank.save_state(ledger,sim.state.tick,sim.placement.spawn),"publish")
	else:
		var digest=sim.digest()
		var before=[FileAccess.get_sha256(bank.path+".a"),FileAccess.get_sha256(bank.path+".b")]
		var ok=bank.read_state(ledger)
		print(mode," read=",ok," ",bank.reason," ",before)
		if mode=="rule":
			check(not ok and not bank.save_state(ledger,0,sim.placement.spawn) and sim.digest()==digest,"rule rejection")
		else:check(ok and sim.state.tick==6,"rename")
		check(not "" in before and before==[FileAccess.get_sha256(bank.path+".a"),FileAccess.get_sha256(bank.path+".b")],"banks")
	if mode!="rule":print("DIGEST ",sim.digest())
func _initialize():
	var args=OS.get_cmdline_user_args()
	if args[0]!="current" and not ProjectSettings.load_resource_pack(args[3]):quit(1);return
	for mode in (["rule","rename"] if args[0]=="current" else [args[0]]):trial(args,mode)
	print("PACK MIGRATION failures=",failures)
	quit(int(failures>0))
