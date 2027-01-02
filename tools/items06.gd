extends SceneTree
const Sim=preload("res://life/sim.gd")
const Catalog=preload("res://life/sheets.gd")
const Store=preload("res://store.gd")
const World=preload("res://town/records.gd")
const P="player"
var failures=0
var checks=0
func expect(ok,label):
	checks+=1
	if not ok:
		printerr("FAIL ",label)
		failures+=1
	else: print("PASS ",label)

func exercise(w):
	var world=World.new()
	expect(not world.open(w),"world "+w)
	var pack=world.find_pack(w)
	var doc=Catalog.read(w)
	var sim=Sim.new()
	expect(not sim.setup(pack),"bind "+doc.title)
	var book=sim.inventory
	var bag=w+":locker"
	var token=w+":token"
	var stack=w+":supply"
	var other=sim.ids[0]
	var shop=w+(":market" if w=="harbor" else ":bakery")
	var protected=w+(":relic" if w=="harbor" else ":archive")
	var pool=doc.pools[0]
	var stat=doc.attributes.keys()[0]
	var skill=doc.skills.keys()[0]
	var a=book.inspect(P)
	print("INITIAL ",a)
	expect(a.current[pool]==(70 if w=="harbor" else 66) and a.derived[doc.pools[1]]==(43 if w=="harbor" else 35),"derived pools")
	expect(book.change(P,pool,-5) and book.change(P,stat,-3) and book.inspect(P).current[pool]==book.inspect(P).derived[pool],"pool clamps at new maximum")
	expect(book.change(P,skill,2) and book.inspect(P).derived[doc.pools[1]]>a.derived[doc.pools[1]],"skill formula")
	expect(book.change(P,pool,-1) and book.change(P,pool,1),"spend and recover")
	var before=sim.digest()
	expect(not book.change(P,pool,1) and not book.change(P,pool,-999) and before==sim.digest(),"pool overflow and underflow atomic")
	expect(book.definitions[w+":parts"].limit==8,"resolved override")
	for mode in ["duplicate","dangling","owner","formula","limit","unique"]:
		var bad=doc.duplicate(true)
		match mode:
			"duplicate": bad.layers[1].items[0].override=false
			"dangling": bad.layers.reverse()
			"owner": bad.containers[bag].owner="missing"
			"formula": bad.derived[pool].terms["unknown"]=1
			"limit": bad.layers[1].items[0].limit=5
			"unique": bad.instances[token].count=2
		expect(Sim.new().setup(pack,bad)!="","reject "+mode)
	expect(book.transfer(P,P,bag,token,1),"unique deposit")
	before=sim.digest()
	expect(not book.transfer(P,P,bag,token,1) and not book.transfer(other,bag,other,token,1) and before==sim.digest(),"double spend and unauthorized withdrawal")
	expect(book.transfer(P,P,bag,stack,2) and book.transfer(P,P,bag,stack,1),"split and merge")
	expect(sim.state.rpg.stacks["split:1"].count==3 and sim.state.rpg.stacks[stack].count==3,"exact quantities")
	before=sim.digest()
	for amount in [0,-1,1.5,4]:
		expect(not book.transfer(P,P,bag,stack,amount) and sim.digest()==before,"invalid count "+str(amount))
	expect(not book.transfer(P,P,protected,stack,1) and sim.digest()==before,"protected")
	var small=doc.duplicate(true)
	small.containers[bag].capacity=1
	var limited=Sim.new()
	expect(not limited.setup(pack,small) and limited.inventory.transfer(P,P,bag,token,1),"single slot")
	var snapshot=limited.digest()
	expect(not limited.inventory.transfer(P,P,bag,stack,2) and limited.digest()==snapshot,"capacity rollback including split serial")
	expect(not book.settle(P,shop,1,-1) and sim.digest()==before,"insufficient funds rolls back meal leg")
	var stock=sim.state.sites[shop].stock
	expect(book.settle(P,shop,1,0) and sim.state.player_food==1 and sim.state.sites[shop].stock==stock-1,"shared food slot")
	expect(book.transfer_balance(P,P,bag,"food",1) and book.balance(bag,"food")==1 and sim.state.player_food==0,"shared food to container")
	var donor=""
	for id in sim.ids:
		if book.balance(id,"cash")>0: donor=id
	expect(donor!="" and book.transfer_balance(donor,donor,P,"cash",1),"shared currency transfer")
	var proceeds=sim.state.sites[shop].cash
	expect(book.settle(P,shop,1,-1) and book.balance(P,"cash")==0 and sim.state.sites[shop].cash==proceeds+1 and sim.state.player_food==1,"two-leg settlement")
	var path=ProjectSettings.globalize_path((((("res://../results/m12c/" if OS.get_environment("LUDO_M12C")=="1" else "res://../results/m12b/" if OS.get_environment("LUDO_M12B")=="1" else "res://../results/m12a/" if OS.get_environment("LUDO_M12A")=="1" else "res://../results/m11e/" if OS.get_environment("LUDO_M11E")=="1" else "res://../results/m11d/" if OS.get_environment("LUDO_M11D")=="1" else "res://../results/m11c/" if OS.get_environment("LUDO_M11C")=="1" else "res://../results/m11b/" if OS.get_environment("LUDO_M11B")=="1" else "res://../results/m11a/" if OS.get_environment("LUDO_M11A")=="1" else "res://../results/m10c/" if OS.get_environment("LUDO_M10C")=="1" else "res://../results/m10b/" if OS.get_environment("LUDO_M10B")=="1" else "res://../results/m10a/" if OS.get_environment("LUDO_M10A")=="1" else "res://../results/m09b/" if OS.get_environment("LUDO_M09B")=="1" else "res://../results/m09a/" if OS.get_environment("LUDO_M09A")=="1" else "res://../results/m08e/" if OS.get_environment("LUDO_M08E")=="1" else "res://../results/m08d/" if OS.get_environment("LUDO_M08D")=="1" else "res://../results/m08c/" if OS.get_environment("LUDO_M08C")=="1" else "res://../results/m08b/" if OS.get_environment("LUDO_M08B")=="1" else "res://../results/m08a/" if OS.get_environment("LUDO_M08A")=="1" else "res://../results/m07d/" if OS.get_environment("LUDO_M07D")=="1" else "res://../results/m07c/" if OS.get_environment("LUDO_M07C")=="1" else "res://../results/m07b/") if OS.get_environment("LUDO_M07B")=="1" else "res://../results/m07a/") if OS.get_environment("LUDO_M07A")=="1" else "res://../results/m07/") if OS.get_environment("LUDO_M07")=="1" else "res://../results/m06/")+w+"-"+str(OS.get_process_id())+".save")
	var file=Store.new(path,1,world.signature)
	file.simulation=sim
	expect(file.save_state(WorldLedger.new()),"save")
	var hash1=sim.digest()
	expect(book.transfer(P,bag,P,"split:1",3) and book.transfer(P,bag,P,token,1),"withdraw")
	file.fault="partial"
	expect(not file.save_state(WorldLedger.new()),"interruption")
	file.fault=""
	var fresh=Sim.new()
	file.simulation=fresh
	expect(not fresh.setup(pack) and file.read_state(WorldLedger.new()) and fresh.digest()==hash1,"durable ownership, pools, currency and stacks")
	expect(fresh.inventory.transfer(P,bag,P,token,1) and fresh.state.rpg.stacks[token].bag==P,"restored service bound to live state")
	for mode in ["copy","missing","unknown","inflated","pool"]:
		var broken=sim.state.duplicate(true)
		match mode:
			"copy": broken.rpg.stacks["split:2"]=broken.rpg.stacks[token].duplicate()
			"missing": broken.rpg.stacks.erase(token)
			"unknown": broken.rpg.stacks[token].bag="unknown"
			"inflated": broken.rpg.stacks[stack].count+=1
			"pool": broken.rpg.actors[P].current[pool]=-1
		var digest=sim.digest()
		expect(not sim.restore(broken) and sim.digest()==digest,"restore rollback "+mode)
	var revised=doc.duplicate(true)
	revised.layers[1].items[0].limit=9
	var changed=Sim.new()
	file.simulation=changed
	expect(not changed.setup(pack,revised) and not file.read_state(WorldLedger.new()) and not file.save_state(WorldLedger.new()),"changed override blocks load and overwrite")
	file.simulation=sim
	expect(file.read_state(WorldLedger.new()) and sim.digest()==hash1,"original bank intact")
	# Reconstruct the pre-extension schema-4 envelope using the unchanged pack signature.
	var entry=file.latest()
	entry.erase("source")
	entry.simulation.erase("rpg")
	var payload=JSON.stringify(entry)
	var legacy=FileAccess.open(path+".a",FileAccess.WRITE)
	legacy.store_string(JSON.stringify([payload,payload.sha256_text()]))
	legacy.close()
	expect(file.read_state(WorldLedger.new()) and sim.state.player_food==1 and sim.state.sites[shop].cash==proceeds+1 and sim.state.rpg==book.seed,"legacy balances preserved and new records seeded")
	expect(file.save_state(WorldLedger.new()) and file.latest().simulation.has("rpg"),"upgraded next generation")
	for suffix in [".a",".b",".b.stage"]:
		if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(path+suffix)

func _initialize():
	for world in ["harbor","vale"]: exercise(world)
	print("ITEMS failures=",failures," checks=",checks)
	quit(failures)
