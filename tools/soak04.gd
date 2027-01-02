extends SceneTree
const Sim=preload("res://life/sim.gd")
var failures=[]

func check(ok,why):
	if not ok and why not in failures: failures.append(why)

func accounting(s):
	var money=0
	var meals=s.state.eaten+s.state.player_food
	for id in s.ids:
		var a=s.state.people[id]
		check(a.cash>=0 and a.food>=0,"wallet")
		money+=a.cash
		meals+=a.food
		check(s.traces[id].size()<=32,"trace")
	for id in s.places:
		var t=s.state.sites[id]
		check(t.cash>=0 and t.stock>=0,"supply")
		money+=t.cash
		meals+=t.stock
	var owners={}
	for key in s.state.leases:
		var lock=s.state.leases[key]
		check(lock.until>s.state.tick and s.state.people[lock.owner].task.get("target")==key,"lease")
		check(not owners.has(lock.owner),"nested claim")
		owners[lock.owner]=true
	check(s.state.sites["vale:archive"].stock==1,"protected")
	return [money,meals]

func _initialize():
	var pack=JSON.parse_string(FileAccess.get_file_as_string("res://packs/vale.json"))
	var sim=Sim.new()
	check(sim.setup(pack)=="","setup")
	var supply=accounting(sim)
	var file=FileAccess.open((((((("res://../results/m12c/soak.csv" if OS.get_environment("LUDO_M12C")=="1" else "res://../results/m12b/soak.csv" if OS.get_environment("LUDO_M12B")=="1" else "res://../results/m12a/soak.csv" if OS.get_environment("LUDO_M12A")=="1" else "res://../results/m11e/soak.csv" if OS.get_environment("LUDO_M11E")=="1" else "res://../results/m11d/soak.csv" if OS.get_environment("LUDO_M11D")=="1" else "res://../results/m11c/soak.csv" if OS.get_environment("LUDO_M11C")=="1" else "res://../results/m11b/soak.csv" if OS.get_environment("LUDO_M11B")=="1" else "res://../results/m11a/soak.csv" if OS.get_environment("LUDO_M11A")=="1" else "res://../results/m10c/soak.csv" if OS.get_environment("LUDO_M10C")=="1" else "res://../results/m10b/soak.csv" if OS.get_environment("LUDO_M10B")=="1" else "res://../results/m10a/soak.csv" if OS.get_environment("LUDO_M10A")=="1" else "res://../results/m09b/soak.csv" if OS.get_environment("LUDO_M09B")=="1" else "res://../results/m09a/soak.csv" if OS.get_environment("LUDO_M09A")=="1" else "res://../results/m08e/soak.csv" if OS.get_environment("LUDO_M08E")=="1" else "res://../results/m08d/soak.csv" if OS.get_environment("LUDO_M08D")=="1" else "res://../results/m08c/soak.csv" if OS.get_environment("LUDO_M08C")=="1" else "res://../results/m08b/soak.csv" if OS.get_environment("LUDO_M08B")=="1" else "res://../results/m08a/soak.csv" if OS.get_environment("LUDO_M08A")=="1" else "res://../results/m07d/soak.csv" if OS.get_environment("LUDO_M07D")=="1" else "res://../results/m07c/soak.csv" if OS.get_environment("LUDO_M07C")=="1" else "res://../results/m07b/soak.csv") if OS.get_environment("LUDO_M07B")=="1" else "res://../results/m07a/soak.csv") if OS.get_environment("LUDO_M07A")=="1" else "res://../results/m07/soak.csv") if OS.get_environment("LUDO_M07")=="1" else "res://../results/m06/soak.csv") if OS.get_environment("LUDO_M06")=="1" else "res://../results/m05/soak.csv") if OS.get_environment("LUDO_M05")=="1" else "res://../results/m04/soak.csv"),FileAccess.WRITE)
	file.store_line("hour,tick,commits,decisions,failed,leases,trace_entries,variant_bytes,engine_static_bytes,hash")
	var serial=0
	for h in 168:
		for i in 3600:
			sim.advance(1,h%2==0)
			if serial!=sim.state.serial:
				check(accounting(sim)==supply,"conservation")
				serial=sim.state.serial
		var count=0
		for id in sim.ids: count+=sim.traces[id].size()
		file.store_csv_line(PackedStringArray([h+1,sim.state.tick,serial,sim.counters.decisions,sim.counters.failed,sim.state.leases.size(),count,var_to_bytes(sim.state).size(),Performance.get_monitor(Performance.MEMORY_STATIC),sim.digest()]))
	file.close()
	check(sim.counters.max_age<=3 and sim.commits.size()<=256,"overload")
	print("SOAK ticks=",sim.state.tick," commits=",serial," failures=",failures.size()," ",failures)
	quit(failures.size())
