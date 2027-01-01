extends SceneTree
const Location=preload("res://town/location.gd")
const Story=preload("res://life/story.gd")
func _initialize():
	for name in ["kettle","thorns"]:
		var doc=Story.read(Location.path(name))
		var loc=Location.new()
		if name=="kettle": doc.design.effects={"version":1,"rows":[[2,"test:steam","Steam","sheet:Vitality",-5,180,60,1,1,"",0,"",2,"harbor:market"]]}
		var issue=loc.compile_document(doc.design,doc.story)
		if issue: printerr(issue); quit(1); return
		var inv=loc.sim.inventory
		var p="player"
		if name=="kettle":
			var s=Story.new()
			s.prepare(loc.sim,doc.story)
			print("market ",loc.sim.state.sites["harbor:market"].pos," physical ",s.point("harbor:market"))
			for pos in [Vector3(25,3,6),Vector3(25,0,134),Vector3(24,0,6)]:
				print(pos," accepted ",inv.effects.request(inv,"test:steam",p,p,inv.state.rpg.fx.sequence+1,false,pos))
		else:
			var g=inv.equipment.GROUND
			print("split ",inv.transfer(p,p,g,"vellum:d",2)," merge ",inv.transfer(p,p,g,"vellum:d",4)," recover ",inv.transfer(p,g,p,"split:1",6))
			print("herbs ",inv.state.rpg.stacks.get("split:1")," original exists ",inv.state.rpg.stacks.has("vellum:d")," usable ",inv.effects.request(inv,"thorns:restore",p,p,1))
	quit()
