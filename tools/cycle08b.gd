extends SceneTree
func _initialize():
	var sim=preload("res://life/sim.gd").new()
	var graph=preload("res://life/story.gd").new()
	var world=preload("res://town/records.gd").new()
	if world.open("vale") or sim.setup(world.find_pack("vale")):
		quit(1)
		return
	var d=graph.read("res://stories/deadband.json")
	for n in d.nodes:
		if n.id=="deadband:bell":
			n.test=6
			n.ref="deadband:bargain"
			n.threshold=1
	var error=graph.prepare(sim,d)
	print("BELL requires BARGAIN accepted=",error==""," ",error)
	quit(int(error==""))
