extends SceneTree
func _initialize():
	var loc=preload("res://town/location.gd").new()
	var doc=loc.Story.read(loc.path("nightbook"))
	print(loc.compile_document(doc.design,doc.story))
	var sim=loc.sim
	sim.advance(600,false)
	sim.state.gates[loc.gates.keys()[0]]=true
	sim.nav.sync(sim.state.gates)
	for i in 70:
		print(sim.state.tick,sim.ids.map(func(k):return [k,sim.position(k),sim.state.people[k].cash]))
		sim.advance(600,false)
	quit()
