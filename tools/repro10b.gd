extends SceneTree
const Location=preload("res://town/location.gd")
const Story=preload("res://life/story.gd")
func _initialize():
	var doc=Story.read(Location.path("vellum"))
	var loc=Location.new()
	var error=loc.compile_document(doc.design,doc.story)
	if error: printerr(error); quit(1); return
	var exam=doc.story.nodes.filter(func(n):return n.id=="vellum:exam")[0]
	exam.test=5
	exam.ref="vellum:b"
	exam.threshold=1
	var graph=Story.new()
	print("linked ",graph.prepare(loc.sim,doc.story)," held ",graph.value(exam))
	print("fresh ",Location.new().compile_document(doc.design,doc.story))
	quit()
