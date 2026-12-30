extends SceneTree
# Lossless breakpoint capture of every native tick. Keep a new row on
# velocity changes, postings, changes of activity and event boundaries.
func _initialize():
	var world=OS.get_cmdline_user_args()[0]
	var sim=preload("res://life/sim.gd").new()
	var records=preload("res://town/records.gd").new()
	if records.open(world) or sim.setup(records.find_pack(world)):
		quit(1)
		return
	var paths={}
	var prev={}
	for id in sim.ids: paths[id]=[]
	var last=0
	for t in 8201:
		if t: sim.advance(1,false)
		var n=sim.state.region.history.size()
		for id in sim.ids:
			var a=sim.state.people[id]
			var p=a.pos
			var q=prev.get(id,p)
			var delta=[p[0]-q[0],p[1]-q[1],a.cash,a.food,sim.state.region.queue[id].activity]
			if n!=last or paths[id].is_empty() or paths[id].back()[3]!=delta or t==8200:
				paths[id].append([t,p[0],p[1],delta])
			prev[id]=p
		last=n
	print("PATHS ",JSON.stringify({"paths":paths,"hash":sim.digest()}))
	quit()
