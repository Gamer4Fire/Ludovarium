extends SceneTree
const Mods=preload("res://town/local_mod.gd")
var failed=0
func require(value,label):
	if not value:failed+=1;printerr("FAIL ",label)
func _initialize():
	var mods=Mods.new()
	mods.folder="user://Workshop-proof-"+Crypto.new().generate_random_bytes(12).hex_encode()
	var pack=mods.start("nightbook","First steps")
	var x=22
	for profile in ["Neighbour","Field journal"]:
		var id=mods.original.pack.id+":m"+pack.uid+"_"+str(pack.allocation.high+1)
		pack.allocation.high+=1
		pack.rows.append({"profile":profile,"changes":{},"event":"","link":"","at":[x*100,0,2000],"id":id})
		x+=2
	var path=mods.package(pack)
	require(path!="" and mods.enable(path),mods.error)
	if path:
		var previous=mods.active()
		var loc=mods.compiled
		var story=Mods.S.new()
		require(not story.prepare(loc.sim,mods.bundle.story),"bind before")
		var ledger=WorldLedger.new()
		var bank=preload("res://store.gd").new(ProjectSettings.globalize_path(mods.folder+"/save"),1,loc.resolved.signature)
		bank.story=story
		bank.simulation=loc.sim
		loc.sim.advance(3,false)
		for i in 2:require(bank.save_state(ledger,3,loc.sim.placement.spawn),"mod save")
		var digest=loc.sim.digest()
		var saved=[FileAccess.get_sha256(bank.path+".a"),FileAccess.get_sha256(bank.path+".b")]
		print("MOD SAVE ",digest," ",saved)
		for mode in ["retired","conflict","fraction","null","unknown","qty","oversize","code","access","blocked"]:
			var bad=pack.duplicate(true)
			match mode:
				"retired":bad.rows[0].id=mods.original.allocation.retired.keys()[0]
				"conflict":bad.rows[1].id=bad.rows[0].id
				"fraction":bad.rows[0].changes.hunger=47.5
				"null":bad.rows[1].changes.text=null
				"unknown":bad.rows[0].profile="Uninstalled"
				"qty":bad.rows[0].changes.hunger=101
				"oversize":bad.rows[1].changes.text="x".repeat(2049)
				"code":bad.rows[1].changes.script="res://road.gd"
				"access":bad.rows[1].link="missing:gate"
				"blocked":bad.rows[0].at=[2400,0,1900]
			require(not mods.check(bad),"accepted "+mode)
			print("REJECT ",mode," ",mods.error)
		var blocked=ProjectSettings.globalize_path(mods.folder+"/active0.stage")
		require(DirAccess.make_dir_absolute(blocked)==OK,"force stage failure")
		require(not mods.enable("") and mods.active()==previous,"write failure")
		require(DirAccess.remove_absolute(blocked)==OK,"clear disposable obstruction")
		for edit in [["requires","wrong"],["schema",1.5],["uid",[]],["rows",null]]:
			var bad=pack.duplicate(true)
			bad[edit[0]]=edit[1]
			var staged=mods.publish(mods.folder+"/broken",bad)
			require(not mods.check(bad) and (not staged or not mods.enable(mods.folder+"/broken")) and mods.active()==previous,"bad "+edit[0])
		require(mods.enable("") and mods.active().pack.is_empty(),"disable")
		require(mods.enable(path) and mods.active().pack==previous.pack,"re-enable")
		require(saved==[FileAccess.get_sha256(bank.path+".a"),FileAccess.get_sha256(bank.path+".b")],"unchanged slots")
		bank.simulation=mods.compiled.sim
		require(not story.prepare(bank.simulation,mods.bundle.story),"rebind")
		require(bank.read_state(ledger) and bank.simulation.digest()==digest,"restore mod")
		require(mods.enable(""),"cleanup")
	print("MOD failures=",failed," ",path)
	quit(int(failed>0))
