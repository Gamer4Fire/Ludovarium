extends SceneTree
const Sim=preload("res://life/sim.gd")
const Catalog=preload("res://life/sheets.gd")
const Store=preload("res://store.gd")
var failures=0
var checks=0

func expect(ok,label):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",label)
	else: print("PASS ",label)

func test(w):
	var doc=Catalog.read(w)
	var pack=JSON.parse_string(FileAccess.get_file_as_string("res://packs/"+w+".json"))
	var sim=Sim.new()
	var token=w+":token"
	var locker=w+":locker"
	var meal=w+":food"
	var player="player"
	expect(sim.setup(pack)=="",w+" load")
	sim.state.player_food=2
	sim.state.rpg.wallet=3
	var inv=sim.inventory
	var digest=sim.digest()
	for id in [meal,w+":money",w+":parts","split:1","food"]:
		var bad=doc.duplicate(true)
		bad.instances[id]=bad.instances[token]
		bad.instances.erase(token)
		expect(sim.setup(pack,bad)!="" and sim.digest()==digest and sim.inventory==inv,"reject catalog "+id)
		var broken=sim.state.duplicate(true)
		broken.rpg.stacks[id]=broken.rpg.stacks[token]
		broken.rpg.stacks.erase(token)
		expect(not sim.restore(broken) and sim.digest()==digest,"reject save "+id)
		expect(not inv.transfer(player,player,locker,id,1) and sim.digest()==digest,"reject instance key "+id)
	var reserved=doc.duplicate(true)
	reserved.layers.append({"id":"split","version":1,"items":[{"id":"split:future","name":"unsafe","limit":1}]})
	expect(sim.setup(pack,reserved)!="" and sim.digest()==digest,"reserved split namespace")
	expect(not inv.transfer_balance(player,player,locker,meal,1) and not inv.transfer_balance(player,player,locker,token,1) and sim.digest()==digest,"slot rejects both ID kinds")
	expect(inv.transfer(player,player,locker,token,1) and inv.balance(player,"food")==2 and inv.balance(player,"cash")==3,"unique moves alone")
	expect(inv.transfer_balance(player,player,locker,"food",1) and inv.transfer_balance(player,player,locker,"cash",1),"typed balances")
	var view=inv.inspect(locker)
	expect(token in view.instances and view.balances.food.definition==meal and view.balances.food.count==1 and view.balances.cash.count==1,"distinct inspection")
	var path=ProjectSettings.globalize_path(((("res://../results/m12c/" if OS.get_environment("LUDO_M12C")=="1" else "res://../results/m12b/" if OS.get_environment("LUDO_M12B")=="1" else "res://../results/m12a/" if OS.get_environment("LUDO_M12A")=="1" else "res://../results/m11e/" if OS.get_environment("LUDO_M11E")=="1" else "res://../results/m11d/" if OS.get_environment("LUDO_M11D")=="1" else "res://../results/m11c/" if OS.get_environment("LUDO_M11C")=="1" else "res://../results/m11b/" if OS.get_environment("LUDO_M11B")=="1" else "res://../results/m11a/" if OS.get_environment("LUDO_M11A")=="1" else "res://../results/m10c/" if OS.get_environment("LUDO_M10C")=="1" else "res://../results/m10b/" if OS.get_environment("LUDO_M10B")=="1" else "res://../results/m10a/" if OS.get_environment("LUDO_M10A")=="1" else "res://../results/m09b/" if OS.get_environment("LUDO_M09B")=="1" else "res://../results/m09a/" if OS.get_environment("LUDO_M09A")=="1" else "res://../results/m08e/" if OS.get_environment("LUDO_M08E")=="1" else "res://../results/m08d/" if OS.get_environment("LUDO_M08D")=="1" else "res://../results/m08c/" if OS.get_environment("LUDO_M08C")=="1" else "res://../results/m08b/" if OS.get_environment("LUDO_M08B")=="1" else "res://../results/m08a/" if OS.get_environment("LUDO_M08A")=="1" else "res://../results/m07d/" if OS.get_environment("LUDO_M07D")=="1" else "res://../results/m07c/" if OS.get_environment("LUDO_M07C")=="1" else "res://../results/m07b/") if OS.get_environment("LUDO_M07B")=="1" else "res://../results/m07a/") if OS.get_environment("LUDO_M07A")=="1" else "res://../results/m07/")+w+"-"+str(OS.get_process_id())+".save")
	var f=Store.new(path,1,{"world":w})
	f.simulation=sim
	expect(f.save_state(WorldLedger.new()),"write bank")
	var bad=f.latest()
	bad.erase("source")
	bad.simulation.rpg.stacks[meal]=bad.simulation.rpg.stacks[token]
	bad.simulation.rpg.stacks.erase(token)
	bad.generation+=1
	var payload=JSON.stringify(bad)
	var bank=FileAccess.open(path+".b",FileAccess.WRITE)
	bank.store_string(JSON.stringify([payload,payload.sha256_text()]))
	bank.close()
	digest=sim.digest()
	var original=FileAccess.get_sha256(path+".a")+FileAccess.get_sha256(path+".b")
	expect(not f.read_state(WorldLedger.new()) and not f.save_state(WorldLedger.new()) and sim.digest()==digest and original==FileAccess.get_sha256(path+".a")+FileAccess.get_sha256(path+".b"),"checksummed ambiguous bank immutable")
	for suffix in [".a",".b"]: DirAccess.remove_absolute(path+suffix)

func _initialize():
	for w in ["harbor","vale"]: test(w)
	print("IDENTITY failures=",failures," checks=",checks)
	quit(failures)
