extends SceneTree
const L=preload("res://town/location.gd")
func _initialize():
	var args=OS.get_cmdline_user_args()
	if not ProjectSettings.load_resource_pack(args[0]):quit(1);return
	var identity=load(args[1])
	for family in ["stories","locations"]:
		for path in DirAccess.get_files_at("res://"+family):
			if not path.ends_with(".json"):continue
			var data=L.Story.read("res://"+family+"/"+path)
			var graph=L.Story.new()
			var sim
			var key=""
			if family=="locations":
				var loc=L.new()
				var issue=loc.compile_document(data.design,data.story)
				if issue:printerr(issue);quit(1);return
				sim=loc.sim
				key=data.design.id
				data=data.story
			else:
				var world=L.World.new()
				sim=L.Sim.new()
				if world.open(data.world) or sim.setup(world.find_pack(world.config.simulation)):quit(1);return
			if graph.prepare(sim,data):quit(1);return
			print("PROFILE ",key,"/",identity.digest(graph.draft,graph.keys)," ",graph.signature)
	print("PROFILE PASS")
	quit()
