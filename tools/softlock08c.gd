extends SceneTree
const Location=preload("res://town/location.gd")
var failures=0
func check(test,msg):
	if not test: failures+=1
	print("PASS " if test else "FAIL ",msg)
func _initialize():
	var b=Location.Story.read(Location.path("hawthorn"))
	var loc=Location.new()
	check(loc.compile_document(b.design,b.story)=="","base")
	var graph=Location.Story.new()
	var d=Location.Sim.integers(b.story)
	var a=d.nodes[2]
	var alt=a.duplicate()
	alt.id="hawthorn:b"
	alt.title="Alternate"
	var merged=Location.Story.node("hawthorn:merge",1,300,300)
	var exit=a.duplicate()
	exit.id="hawthorn:exit"
	exit.source=merged.id
	exit.test=6
	exit.ref=alt.id
	exit.threshold=1
	exit.title="Exit"
	a.dest=merged.id
	alt.dest=merged.id
	d.nodes.append_array([alt,merged,exit])
	var msg=graph.prepare(loc.sim,d)
	check(msg.contains("Trapped history") and msg.contains(a.id) and msg.contains(alt.id) and msg.contains(exit.id),msg)
	var fail=Location.Story.node("hawthorn:failure",3,300,500)
	var escape=a.duplicate()
	escape.source=merged.id
	escape.dest=fail.id
	escape.id="hawthorn:leave"
	escape.title="Leave"
	d.nodes.append_array([escape,fail])
	check(graph.prepare(loc.sim,d)=="","explicit failure ending")
	for field in ["link","turn","at","id","asset","scale"]:
		var doc=b.design.duplicate(true)
		var gate=doc.rows.filter(func(r):return r.asset=="Door")[0]
		gate[field]={"link":"hawthorn:unknown","turn":1.5,"at":[-1,0,0],"id":doc.rows[0].id,"asset":"unknown","scale":[1,1,1]}[field]
		var issue=Location.new().compile_document(doc,d)
		check(not issue.is_empty(),issue.left(115))
	print("HISTORIES failures=",failures)
	quit(int(failures>0))
