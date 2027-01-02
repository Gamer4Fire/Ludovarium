extends SceneTree
const Sim=preload("res://life/sim.gd")
const Store=preload("res://store.gd")
const west="harbor:door31"
const east="harbor:door41"
const shop="harbor:market"
const clerk="harbor:bea"
const customer="harbor:lin"
var errors=[]
var output={}
var pack
var folder=((((("res://../results/m12c/" if OS.get_environment("LUDO_M12C")=="1" else "res://../results/m12b/" if OS.get_environment("LUDO_M12B")=="1" else "res://../results/m12a/" if OS.get_environment("LUDO_M12A")=="1" else "res://../results/m11e/" if OS.get_environment("LUDO_M11E")=="1" else "res://../results/m11d/" if OS.get_environment("LUDO_M11D")=="1" else "res://../results/m11c/" if OS.get_environment("LUDO_M11C")=="1" else "res://../results/m11b/" if OS.get_environment("LUDO_M11B")=="1" else "res://../results/m11a/" if OS.get_environment("LUDO_M11A")=="1" else "res://../results/m10c/" if OS.get_environment("LUDO_M10C")=="1" else "res://../results/m10b/" if OS.get_environment("LUDO_M10B")=="1" else "res://../results/m10a/" if OS.get_environment("LUDO_M10A")=="1" else "res://../results/m09b/" if OS.get_environment("LUDO_M09B")=="1" else "res://../results/m09a/" if OS.get_environment("LUDO_M09A")=="1" else "res://../results/m08e/" if OS.get_environment("LUDO_M08E")=="1" else "res://../results/m08d/" if OS.get_environment("LUDO_M08D")=="1" else "res://../results/m08c/" if OS.get_environment("LUDO_M08C")=="1" else "res://../results/m08b/" if OS.get_environment("LUDO_M08B")=="1" else "res://../results/m08a/" if OS.get_environment("LUDO_M08A")=="1" else "res://../results/m07d/" if OS.get_environment("LUDO_M07D")=="1" else "res://../results/m07c/" if OS.get_environment("LUDO_M07C")=="1" else "res://../results/m07b/") if OS.get_environment("LUDO_M07B")=="1" else "res://../results/m07a/") if OS.get_environment("LUDO_M07A")=="1" else "res://../results/m07/") if OS.get_environment("LUDO_M07")=="1" else "res://../results/m06/") if OS.get_environment("LUDO_M06")=="1" else "res://../results/m05/")
func expect(ok,issue):
	if not ok and issue not in errors:
		errors.append(issue)
		printerr("FAIL ",issue)
func instance():
	var sim=Sim.new()
	expect(sim.setup(pack)=="","setup")
	return sim

func replay(mode):
	var s=instance()
	var series=[]
	var seen={}
	var paths=[]
	var minimum=99999
	for i in 480:
		if i==8: expect(s.nav.door(s,west,false),"block route")
		if i==88: expect(s.nav.door(s,west,true),"reopen")
		if i==144: s.intervene("alarm")
		if i==224: s.intervene("alarm","",false)
		if mode==0:
			for j in 25: s.advance(1)
		elif mode==1: s.advance(25,false)
		else:
			s.advance(13,i%2==0)
			s.advance(12,i%2!=0)
		var cells=[]
		for id in s.ids:
			var p=s.location(id)
			var pt=s.nav.tile(p)
			expect(s.nav.walkable(pt),"solid "+id)
			expect(pt not in cells,"crowd overlap")
			cells.append(pt)
			if mode==0: paths.append([s.state.tick,id,p[0],p[1],s.state.people[id].task.get("op","idle")])
		if mode==0:
			for f in [6,12,18]:
				var points=[]
				for id in s.ids:
					var a=s.state.people[id].pos
					var b=s.state.steps.get(id,a)
					var point=Vector2(a[0],a[1]).lerp(Vector2(b[0],b[1]),f/25.0)
					for other in points: minimum=minf(minimum,point.distance_to(other))
					points.append(point)
		if i%20==19: series.append(s.digest())
	for entry in s.commits:
		if entry.action in ["work","sleep","buy","retrieve","escape"]:
			expect(entry.pos==s.nav.footprint[entry.target],"remote "+entry.action)
		seen[entry.action]=true
	expect(seen.has("buy") and seen.has("work") and seen.has("sleep"),"facility coverage")
	expect(s.nav.stats.detours+s.nav.stats.waits>0,"crowd exercise")
	if mode==0:
		var file=FileAccess.open(folder+"routes.csv",FileAccess.WRITE)
		file.store_line("tick,actor,x_cm,z_cm,intent")
		for row in paths: file.store_csv_line(PackedStringArray(row))
		file.close()
		output.commits=s.commits
		output.closest_cm=minimum
		expect(minimum>=64,"unsafe spacing")
	print("REPLAY ",mode," ",s.digest()," ",seen," ",s.nav.stats)
	output[str(mode)]={"hashes":series,"metrics":s.nav.stats,"final":s.digest()}
	return series

func _initialize():
	pack=JSON.parse_string(FileAccess.get_file_as_string("res://packs/harbor.json"))
	var normal=replay(0)
	expect(replay(1)==normal and replay(2)==normal,"parity")
	var s=instance()
	var a=s.state.people[customer]
	s.advance(120)
	expect(a.task.op=="buy","opening target")
	var path=s.nav.route(a.pos,a.task.dest)
	expect(path.any(func(at): return at in s.nav.doors[west]),"initial entrance")
	s.nav.door(s,west,false)
	var revised=s.nav.route(a.pos,a.task.dest)
	expect(revised.any(func(at): return at in s.nav.doors[east]) and not revised.any(func(at): return at in s.nav.doors[west]),"detour")
	s.nav.door(s,east,false)
	s.advance(60)
	expect(s.nav.route(a.pos,s.state.sites[shop].pos).is_empty() and a.task.get("op")!="buy","sealed room")
	output.invalidation=s.traces[customer]
	s=instance()
	s.advance(1)
	s.state.people[clerk].pos=[700,900]
	expect(not s.staffed(shop) and s.reason(customer,"buy",shop,true)=="unstaffed","remote clerk")
	expect(not s.intervene("take",shop),"remote transfer")
	s.state.people[clerk].wake=2
	s.advance(1600)
	expect(s.staffed(shop),"clerk return")
	output.staff=s.traces[clerk]
	s=instance()
	var guest=s.state.people[customer]
	guest.known=["harbor:rob"]
	guest.trust={"harbor:rob":90}
	s.advance(1600)
	expect(s.commits.any(func(e): return e.id==customer and e.action=="request" and s.near(e.pos,[5400,1700],150)),"physical handoff")
	output.contact=s.traces[customer]
	s=instance()
	a=s.state.people["harbor:fen"]
	a.hunger=49
	s.rules.needs[0]=12
	s.advance(1)
	expect(a.task.get("op")=="work","on shift")
	s.advance(149)
	expect(a.task.get("op")=="buy","reassess without interrupt")
	output.needs=s.traces["harbor:fen"]
	s=instance()
	s.advance(84)
	expect(s.state.steps.size()>0,"moving snapshot")
	s.nav.door(s,west,false)
	var path_name=ProjectSettings.globalize_path(folder+"nav-"+str(OS.get_process_id())+".save")
	var sig={"world":"harbor","packs":[{"id":pack.id,"version":pack.version}]}
	var save=Store.new(path_name,1,sig)
	save.simulation=s
	expect(save.save_state(WorldLedger.new(),s.state.tick),"write")
	s.advance(25)
	save.fault="partial"
	expect(not save.save_state(WorldLedger.new(),s.state.tick),"power loss")
	var restored=instance()
	save.simulation=restored
	expect(save.read_state(WorldLedger.new()) and not restored.state.gates[west],"restore")
	restored.advance(25,false)
	expect(restored.digest()==s.digest(),"position replay")
	restored.advance(1300,false)
	s.advance(1300,true)
	expect(restored.digest()==s.digest(),"transaction replay")
	var broken=s.state.duplicate(true)
	broken.gates.erase(west)
	var valid=s.digest()
	expect(not s.restore(broken) and valid==s.digest(),"malformed save rollback")
	expect(not s.intervene("take","harbor:relic") and not s.intervene("displace",clerk,[800,900]),"protected")
	output.save=valid
	for suffix in [".a",".b.stage"]:
		if FileAccess.file_exists(path_name+suffix): DirAccess.remove_absolute(path_name+suffix)
	output.errors=errors
	var receipt=FileAccess.open(folder+"simulation.json",FileAccess.WRITE)
	receipt.store_string(JSON.stringify(output,"  "))
	receipt.close()
	print("NAVIGATION failures=",errors.size()," ",errors)
	quit(errors.size())
