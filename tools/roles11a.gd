extends SceneTree
func _initialize():
	for n in ["thorns","quarantine"]:
		var loc=preload("res://town/location.gd").new()
		var doc=loc.Story.read(loc.path(n))
		print(loc.compile_document(doc.design,doc.story))
		var s=loc.sim
		print("posts ",s.nav.posts," pools ",s.inventory.effects.pool_names)
		for id in s.ids: print(id," ",s.state.people[id].essential," ",s.state.rpg.actors[id].current)
	quit()
