extends SceneTree
func _initialize():
	var loc=preload("res://town/location.gd").new()
	var doc=loc.Story.read(loc.path("ashvault"))
	doc.design.volumes[0]=["vault:stair","ashvault:entry",0,5,[2400,25,1650],[100,300,1000]]
	var issue=loc.compile_document(doc.design,doc.story)
	if issue: printerr(issue);quit(1);return
	var sim=loc.sim
	for p in [Vector3(24,1,15),Vector3(24,2.25,12.5)]:
		print(p," supported ",sim.placement.supported(p,{})," exposed ",sim.exposure.contains(sim,sim.exposure.zones["vault:stair"],p))
	quit()
