@tool
extends RefCounted
const World=preload("res://town/records.gd")
const Story=preload("res://life/story.gd")
const Sim=preload("res://life/sim.gd")
# Dimensions in metres. The navigation compiler accepts upright orthogonal boxes.
const PARTS={
	"Plaster":[4,3,.25,"e8cd96"],"Timber":[.36,3.2,.36,"593428"],"Shingles":[5,.34,5,"973f2b"],
	"Stone":[2,.6,.5,"98897a"],"Window":[1.3,1,.15,"48999a"],"Beam":[4,.26,.36,"603a29"],
	"Alloy":[4,3,.25,"526480"],"Strut":[.26,3,.34,"1c2d43"],"Canopy":[4,.3,4,"273448"],
	"Light":[3,.12,.12,"62fbff"],"Console":[1.5,1,.75,"22324b"],"Cargo":[1,1,1,"b76336"],
	"Door":[2.4,2.6,.32,"764421"],"Spawn":[.5,.2,.5,"39ef77"]}
var resolved
var sim
var gates={}
var palette=PARTS.duplicate(true)
var sources={}
var templates={}
var door=""
var pack
var base
var spawn
var boxes={}

static func path(id): return "res://locations/"+id+".json"

func library(world):
	base=World.new()
	var error=base.open(world)
	if error: return error
	pack=base.find_pack(base.config.get("simulation","")).duplicate(true)
	if not pack or not pack.rules.has("navigation") or pack.rules.has("network") or pack.rules.has("journey"): return "Choose a local navigation settlement"
	for def in pack.definitions:
		if def.kind=="door":
			door=def.id
			sources.Door=def.scene
	for row in pack.instances:
		if not (row.has("mind") or row.has("site")): continue
		var def=base.index.catalog()[row.definition]
		templates[row.id]=row
		sources[row.id]=def.scene
		palette[row.id]=[.65,1.8,.65,"5cbeae"] if row.has("mind") else def.size+["a77f43"]
	if not door: return "A door definition is required"
	palette.Door=base.index.catalog()[door].size+["764421"]
	return ""

func compile_document(doc,story):
	if not Story.shape(doc,["schema","id","ground","rows"]) or doc.schema!=1 or not doc.id is String or not doc.id.is_valid_identifier() or doc.id.length()>32 or not doc.rows is Array or doc.rows.size()>256 or not Sim.discrete(doc): return "Invalid location header or too many objects"
	doc=Sim.integers(doc.duplicate(true))
	if not doc.ground is String or not Color.html_is_valid(doc.ground): return "Invalid ground colour"
	if not story is Dictionary or not story.get("world") is String: return "Select an adventure"
	var problem=library(story.world)
	if problem: return problem
	var nav=pack.rules.navigation
	nav.geometry=[]
	nav.paint=[]
	nav.ground=doc.ground
	pack.instances=[]
	var ids={}
	var occupied={}
	var taken={}
	for r in doc.rows:
		if not Story.shape(r,["id","asset","label","at","scale","turn","link"]) or not r.asset is String or not r.asset in palette or not r.id is String or not Sim.Sheets.key(r.id) or ids.has(r.id): return "Unknown asset or duplicate placement "+str(r)
		var key=r.id
		ids[key]=true
		if not r.label is String or not r.label.strip_edges() or r.label.length()>72 or not r.link is String or (r.link!="" and r.asset!="Door"): return "Check label or link on "+key
		if not r.at is Array or r.at.size()!=3 or not r.scale is Array or r.scale.size()!=3 or not number(r.turn,0,3): return "Bad transform "+key
		for i in 3:
			if not number(r.at[i],0,307200) or not number(r.scale[i],5,1200): return "Bad position or scale "+key
		var x=r.at[0]*.01
		var y=r.at[1]*.01
		var z=r.at[2]*.01
		var a=palette[r.asset]
		var size=Vector3(a[0]*r.scale[0],a[1]*r.scale[1],a[2]*r.scale[2])*.01
		if int(r.turn)%2: size=Vector3(size.z,size.y,size.x)
		var box=AABB(Vector3(x-size.x/2,y,z-size.z/2),size)
		boxes[key]=box
		var footprint=str(box)
		if occupied.has(footprint): return "Duplicate volume "+key+" / "+occupied[footprint]
		occupied[footprint]=key
		if box.position.x<0 or box.end.x>base.size.x*24 or box.position.z<0 or box.end.z>base.size.y*24 or box.end.y>24 or size.x>23 or size.z>23: return "Outside grid "+key
		if r.asset in templates or r.asset in ["Door","Spawn"]:
			if y!=0 or round(x)!=x or round(z)!=z or r.scale!=[100,100,100]: return "Snap actor, service, door or spawn to whole metres at ground level, scale 1 / "+key
			var tile=Vector2i(x,z)
			if tile in taken: return "Occupied by "+taken[tile]+" / "+key
			taken[tile]=key
			if r.asset=="Spawn":
				if spawn!=null: return "Only one spawn is allowed"
				spawn=tile
			elif r.asset=="Door":
				if key.get_slice(":",0)!=pack.id or key in templates: return "Door identity conflict "+key
				pack.instances.append({"id":key,"definition":door,"x":x,"z":z,"yaw":r.turn*90})
				gates[key]=r.link
			else:
				if key!=r.asset: return "A named resident or service cannot be cloned / "+key
				var row=templates[key].duplicate(true)
				for field in ["use","post"]:
					if row.has(field): row[field]=[row[field][0]+x-row.x,row[field][1]+z-row.z]
				row.x=x
				row.z=z
				row.yaw=r.turn*90
				pack.instances.append(row)
		else:
			if key.get_slice(":",0)!=pack.id or key in templates: return "Placement namespace conflict "+key
			nav.geometry.append([x,z,size.x,size.z,size.y,y,a[3]])
	for id in templates:
		if not id in ids: return "Place the existing resident or service "+id
	if spawn==null: return "Place a Spawn marker"
	resolved=World.new()
	problem=resolved.open(story.world,{pack.id:pack})
	if problem: return problem
	sim=Sim.new()
	problem=sim.setup(pack)
	if problem: return problem
	if not sim.nav.walkable(spawn): return "Blocked player spawn"
	var graph=Story.new()
	problem=graph.prepare(sim,story)
	if problem: return problem
	for id in gates:
		var at=resolved.index.position_at(id)
		var cell=Vector2i(roundi(at.x),roundi(at.z))
		var axis=Vector2i.DOWN if int(resolved.index.lookup(id).yaw)%180==0 else Vector2i.RIGHT
		for k in range(-2,3):
			if cell*2+axis*k in sim.nav.fixed: return "Doorway obstructed "+id
		var action=gates[id]
		if action and (not action in graph.ids or not graph.rows()[graph.ids.find(action)].kind in [4,5]): return "Missing quest action "+action+" on "+id
		if action:
			if spawn in sim.nav.doors[id]: return "Spawn inside locked door "+id
			sim.state.gates[id]=false
	sim.nav.sync(sim.state.gates)
	var names=resolved.config.get("names",{}).duplicate()
	for row in doc.rows:
		if row.asset in templates or row.asset=="Door": names[row.id]=row.label
	resolved.config.names=names
	resolved.config.spawn=[spawn.x,spawn.y]
	resolved.config.title=story.title
	resolved.config.save+="_"+doc.id
	resolved.signature["location"]=JSON.stringify(doc,"",true).sha256_text()
	return ""

static func number(v,low,high):
	return (v is int or v is float) and v==floor(v) and v>=low and v<=high

func overlay():
	var lines=ImmediateMesh.new()
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo=true
	mat.no_depth_test=true
	lines.surface_begin(Mesh.PRIMITIVE_LINES,mat)
	var grid=sim.nav.grid
	for x in range(1,resolved.size.x*24):
		for z in range(1,resolved.size.y*24):
			var p=Vector2i(x,z)
			for dir in [Vector2i.RIGHT,Vector2i.DOWN]:
				var next=p+dir
				var clear=sim.nav.walkable(p) and sim.nav.walkable(next) and not grid.is_point_solid(p*2+dir)
				lines.surface_set_color(Color("3ec593") if clear else Color("ef5360"))
				lines.surface_add_vertex(Vector3(x,.05,z))
				lines.surface_add_vertex(Vector3(next.x,.05,next.y))
	for box in boxes.values():
		for i in 8:
			for j in [1,2,4]:
				if i&j: continue
				lines.surface_set_color(Color("ffc24d"))
				lines.surface_add_vertex(box.get_endpoint(i))
				lines.surface_add_vertex(box.get_endpoint(i+j))
	lines.surface_end()
	var view=MeshInstance3D.new()
	view.mesh=lines
	return view
