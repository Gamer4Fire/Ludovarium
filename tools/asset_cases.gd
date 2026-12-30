extends SceneTree
const Location=preload("res://town/location.gd")
const Assets=preload("res://town/assets.gd")
const Nav=preload("res://life/navigation.gd")
var fail=0
func check(condition,label):
	if not condition: fail+=1
	print("PASS " if condition else "FAIL ",label.strip_edges())

func _initialize():
	var catalog=Assets.new()
	check(catalog.read()=="","read")
	var b=Location.Story.read(Location.path("windfall"))
	var source=b.design
	var current=Location.new()
	var problem=current.compile_document(source,b.story)
	check(not problem,"published "+problem)
	if problem: quit(1); return
	for change in ["fraction","high","missing","retired","negative","huge","angle","spawn","duplicate","link","bad_tint","actor_scale","container_yaw"]:
		var d=source.duplicate(true)
		var part=d.rows.filter(func(r):return r.asset=="library:apple")[0]
		var actor=d.rows.filter(func(r):return r.asset=="library:worker")[0]
		match change:
			"fraction": d.allocation.high=1.5
			"high": d.allocation.high=2147483647
			"missing": d.allocation.high+=1
			"retired": d.allocation.retired[part.id]=part.asset
			"negative": part.scale[1]=-1
			"huge": part.at[0]=9007199254740992
			"angle": part.turn=36000
			"spawn": part.at=[24*100,0,18*100]
			"duplicate": part.id=actor.id
			"link": part.link="missing:action"
			"bad_tint": part.tint="oops"
			"actor_scale": actor.scale[2]=10
			"container_yaw": part.turn=4500
		var issue=Location.new().compile_document(d,b.story)
		check(not issue.is_empty(),change+" / "+issue.left(96))
	var ids=Location.Ids.new()
	ids.high=ids.LIMIT
	check(ids.mint("Cargo")=="" and ids.high==ids.LIMIT,"bounded allocator")
	var gap=Location.Ids.new()
	check(not gap.read({"id":"port","rows":[{"id":"town:port_4","asset":"Cargo"}]},"town",{}) and gap.mint("Cargo")=="town:port_5" and gap.retired.has("town:port_2"),"legacy gaps")
	for value in [-1,0,1.5,1000001,INF,NAN]:
		check(not catalog.stage("library:test","res://private/shopA.glb","Prop",value,"private").is_empty(),"invalid unit "+str(value))
	check(catalog.stage("library:gate","res://kit/gate.tscn","Module",1000,"local")=="","compatible packed scene")
	check(not catalog.stage("library:test","res://town/Crate.tscn","Prop",1000,"local").is_empty(),"embedded collision rejected")
	for name in ["windfall","lastmile"]:
		var bundle=Location.Story.read(Location.path(name))
		var loc=Location.new()
		var issue=loc.compile_document(bundle.design,bundle.story)
		check(not issue,name+" "+issue)
		if issue: continue
		for r in loc.placed.values():
			var entry=loc.assets.entries[r.asset]
			if entry.kind=="Scenery" or r.turn%9000==0: continue
			var point=Vector2i(r.at[0]/100,r.at[2]/100)
			check(point*2 in loc.sim.nav.fixed,"rotated solid "+r.id)
	var g=Nav.new()
	check(not g.configure({"rules":{"navigation":{"extent":[1,1],"geometry":[[10.5,4,.1,2,2,0,"ffffff",1700]]}},"definitions":[],"instances":[]}),"oblique wall")
	check(g.walkable(Vector2i(10,4)) and g.walkable(Vector2i(11,4)) and g.grid.is_point_solid(Vector2i(21,8)),"swept oblique edge")
	print("ASSET CASES failures=",fail)
	quit(int(fail>0))
