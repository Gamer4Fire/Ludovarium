@tool
extends RefCounted
const World=preload("res://town/records.gd")
const Story=preload("res://life/story.gd")
const Sim=preload("res://life/sim.gd")
# Dimensions in metres. The navigation compiler accepts upright orthogonal boxes.
const PARTS={
	"Ledger":[.86,.94,.58,"72432a"],"Terminal":[.86,.94,.58,"284257"],
	"Collider":[1,1,1,"00ffff00"],"Deck":[4,.2,4,"a48360"],"Ceiling":[4,.2,4,"8b9cae"],
	"Stairs":[2,3,6,"99683e"],"Ramp":[2,3,6,"648ea1"],
	"Plaster":[4,3,.25,"e8cd96"],"Timber":[.36,3.2,.36,"593428"],"Shingles":[5,.34,5,"973f2b"],
	"Stone":[2,.6,.5,"98897a"],"Window":[1.3,1,.15,"48999a"],"Beam":[4,.26,.36,"603a29"],
	"Alloy":[4,3,.25,"526480"],"Strut":[.26,3,.34,"1c2d43"],"Canopy":[4,.3,4,"273448"],
	"Light":[3,.12,.12,"62fbff"],"Console":[1.5,1,.75,"22324b"],"Cargo":[1,1,1,"b76336"],
	"Door":[2.4,2.6,.32,"764421"],"Spawn":[.5,.2,.5,"39ef77"]}
const Assets=preload("res://town/assets.gd")
var assets
var placed={}
var interactive={}
var warnings=[]
var cast={}
const Ids=preload("res://town/identities.gd")
var allocation=Ids.new()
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
var buildings={}
var boxes={}
var levels={}
var slopes=[]

func elevation(id): return levels.get(id,0)*3

static func path(id):
	if Engine.is_editor_hint() and "location-studio" in OS.get_cmdline_user_args():
		return OS.get_environment("LUDO_RECEIPTS")+"/"+id+"-studio.test"
	if Engine.is_editor_hint() and "id-studio" in OS.get_cmdline_user_args():
		return OS.get_environment("LUDO_RECEIPTS")+"/"+id+".test"
	return "res://locations/"+id+".json"

func library(world):
	if not assets:
		assets=Assets.new()
		var issue=assets.read()
		if issue: return issue
	for id in assets.entries:
		var dims=Assets.vec(assets.entries[id].mm)
		palette[id]=[.65,1.8,.65,"5cbeae"] if assets.entries[id].kind=="Resident" else [dims.x,dims.y,dims.z,"d4a35c"]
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

func compile_document(doc,story,legacy_labels=null):
	var fields=["schema","id","ground","rows"]
	if doc is Dictionary and doc.has("original_labels"):
		fields.append("original_labels")
		if not doc.has("growth") or not doc.original_labels is Dictionary or doc.original_labels.size()>128: return "Invalid historical profile"
		for key in doc.original_labels:
			var label=doc.original_labels[key]
			if not Sim.Sheets.key(key) or not label is String or not label.strip_edges() or label.length()>48: return "Invalid historical label"
	if doc is Dictionary and doc.has("houses"):fields.append("houses")
	if doc is Dictionary and doc.has("melee"): fields.append("melee")
	if doc is Dictionary and doc.has("volumes"): fields.append("volumes")
	if doc is Dictionary and doc.has("effects"): fields.append("effects")
	if doc is Dictionary and doc.has("equipment"): fields.append("equipment")
	if doc is Dictionary and doc.has("growth"): fields.append("growth")
	if doc is Dictionary and doc.has("society"): fields.append("society")
	if doc is Dictionary and doc.get("schema")==2: fields.append("allocation")
	if not Story.shape(doc,fields) or (doc.schema!=1 and doc.schema!=2) or not doc.id is String or not doc.id.is_valid_identifier() or doc.id.length()>32 or not doc.rows is Array or doc.rows.size()>256 or not Sim.discrete(doc): return "Invalid location header or too many objects"
	doc=Sim.integers(doc.duplicate(true))
	if not doc.ground is String or not Color.html_is_valid(doc.ground): return "Invalid ground colour"
	if not story is Dictionary or not story.get("world") is String or not story.get("nodes") is Array: return "Select an adventure"
	if not assets and not doc.rows.any(func(row): return row is Dictionary and row.get("asset") is String and row.asset.begins_with("library:")): assets=Assets.new()
	var problem=library(story.world)
	if problem: return problem
	problem=allocation.read(doc,pack.id,templates)
	if problem: return problem
	if story.get("nodes") is Array:
		for node in story.nodes:
			if node is Dictionary:
				for field in ["ref","who","target"]:
					if node.get(field) is String and node[field] in allocation.retired: return "Retired placement "+node[field]+" referenced by "+str(node.get("id"))
	var nav=pack.rules.navigation
	nav.geometry=[]
	var decks=[]
	var layered=doc.rows.any(func(r):return r is Dictionary and r.get("asset") in ["Deck","Ramp","Stairs"])
	if layered: nav.layers={"floors":levels,"decks":decks,"links":slopes}
	nav.paint=[]
	nav.ground=doc.ground
	pack.instances=[]
	var ids={}
	var occupied={}
	var taken={}
	var checked_sources={}
	for r in doc.rows:
		var imported=r is Dictionary and r.get("asset") is String and r.asset in assets.entries
		var keys=["id","asset","label","at","scale","turn","link"]
		var readable=r is Dictionary and r.get("asset") in ["Ledger","Terminal"]
		if readable:keys.append_array(["text","event"])
		if imported:
			if assets.entries[r.asset].kind=="Resident":
				if r.has("routine"):keys.append("routine")
				if r.has("hunger"):keys.append("hunger")
			keys.append("tint")
			if OS.has_feature("editor") and not r.asset in checked_sources:
				var source=assets.entries[r.asset]
				var stale=Assets.verify(source)
				if stale: return r.asset+" / "+stale
				checked_sources[r.asset]=true
		if not Story.shape(r,keys) or not r.asset is String or not r.asset in palette or not r.id is String or not Sim.Sheets.key(r.id) or ids.has(r.id): return "Unknown asset or duplicate placement "+str(r)
		var key=r.id
		if r.link is String and r.link in allocation.retired: return "Retired placement "+r.link+" referenced by "+key
		ids[key]=true
		if not r.label is String or not r.label.strip_edges() or r.label.length()>72 or not r.link is String or (r.link!="" and not readable and r.asset!="Door" and not (imported and assets.entries[r.asset].kind=="Container")): return "Check label or link on "+key
		if not r.at is Array or r.at.size()!=3 or not r.scale is Array or r.scale.size()!=3 or not number(r.turn,0,35999 if imported else 3): return "Unsupported transform on "+key+" / keep upright, no shear. Imported modules use 0.01 degree yaw, basic pieces use quarter turns."
		for i in 3:
			if not number(r.at[i],0,307200) or not number(r.scale[i],5,1200): return "Bad position or scale "+key
		var x=r.at[0]*.01
		var y=r.at[1]*.01
		var z=r.at[2]*.01
		var a=palette[r.asset]
		if r.asset in ["Deck","Ceiling"]: y-=.2
		if r.asset in ["Ramp","Stairs","Deck","Ceiling"]:
			if r.at[1]%300 or r.at[1]>1200 or r.scale[1]!=100: return "Use a 3 m storey and original thickness / "+key
			if r.asset in ["Deck","Ceiling"] and y<0: return "Select an upper level for the deck or ceiling / "+key
			if r.asset in ["Ramp","Stairs"]:
				if r.at[0]%100 or r.at[2]%100 or r.scale!=[100,100,100] or r.at[1]>=1200: return "Snap link centre to metres / fixed 3 m rise and 6 m run / "+key
				slopes.append([int(x),int(z),int(y/3),r.turn,key])
		var size=Vector3(a[0]*r.scale[0],a[1]*r.scale[1],a[2]*r.scale[2])*.01
		var local=size
		if imported:
			if not r.tint is String or r.tint.length()!=6 or not Color.html_is_valid(r.tint): return "Invalid tint "+key
			if local.x>23 or local.z>23: return "Module too large "+key
			var rotation=Basis(Vector3.UP,deg_to_rad(r.turn*.01))
			size=(Transform3D(rotation,Vector3.ZERO)*AABB(Vector3.ZERO,local)).size
		elif int(r.turn)%2: size=Vector3(size.z,size.y,size.x)
		var box=AABB(Vector3(x-size.x/2,y,z-size.z/2),size)
		boxes[key]=box
		var footprint=str(box)
		if occupied.has(footprint): return "Duplicate volume "+key+" / "+occupied[footprint]
		occupied[footprint]=key
		if box.position.x<0 or box.end.x>base.size.x*24 or box.position.z<0 or box.end.z>base.size.y*24 or box.end.y>24 or size.x>23 or size.z>23: return "Outside grid "+key
		if r.asset=="Deck": decks.append([r.at[0],r.at[2],roundi(size.x*100),roundi(size.z*100),int(r.at[1]/300)])
		if r.asset in ["Ramp","Stairs"]: continue
		if r.asset in templates or r.asset=="Door" or (imported and assets.entries[r.asset].kind in ["Resident","Container"]):
			if r.at[1]%300 or r.at[1]>1200 or (y and not layered): return "Choose a supported floor / "+key
			levels[key]=int(r.at[1]/300)
		if imported:
			var issue=add_import(r,local,x,y,z,nav)
			if issue: return issue
			continue
		if r.asset in templates or r.asset in ["Door","Spawn"]:
			if (r.asset=="Spawn" and y!=0) or round(x)!=x or round(z)!=z or r.scale!=[100,100,100]: return "Snap actor, service, door or spawn to whole metres at ground level, scale 1 / "+key
			var tile=Vector2i(x,z)+preload("res://life/levels.gd").offset(levels.get(key,0))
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
	if doc.has("houses"):
		if not doc.houses is Dictionary or doc.houses.size()>8:return "Use up to eight houses."
		for uid in doc.houses:
			if not uid is String or uid.length()!=32 or not uid.is_valid_hex_number() or not doc.get("allocation",{}).get("scopes",{}).has(uid):return "Invalid building owner"
			var plan=preload("res://town/construction.gd").new()
			var issue=plan.bake(doc.houses[uid],nav,boxes)
			if issue:return issue
			for other in buildings.values():
				if other.bounds.intersects(plan.bounds):return "Separate the buildings."
			buildings[uid]=plan
	if spawn==null: return "Place a Spawn marker"
	resolved=World.new()
	problem=resolved.open(story.world,{pack.id:pack})
	if problem: return problem
	for house in buildings.values():
		house.decorate(nav)
		house.decorate(resolved.find_pack(pack.id).rules.navigation)
	sim=Sim.new()
	sim.publication=doc.id
	problem=sim.setup(pack)
	if problem: return problem
	if not sim.nav.walkable(spawn) or (sim.nav.layers and spawn in sim.nav.layers.heights): return "Blocked player spawn"
	if sim.nav.layers:
		for row in pack.instances:
			var tile=Vector2i(row.x,row.z)+sim.nav.plane(row.id)
			if not sim.nav.layers.grounded(tile*2) or tile in sim.nav.layers.heights: return "No flat support for "+row.id
		for key in placed:
			var r=placed[key]
			if r.at[1]>0 and r.at[1]%300==0:
				var plane=sim.nav.layers.offset(int(r.at[1]/300))
				if not sim.nav.layers.grounded(Vector2i(roundi(r.at[0]/50.0),roundi(r.at[2]/50.0))+plane*2): warnings.append("Check unsupported placement "+key)
	# Declare typed stat symbols before linking graph edges. The growth compiler
	# still validates each definition and binds its actual starting value.
	if doc.has("growth") and doc.growth is Dictionary and doc.growth.get("rows") is Array and doc.growth.rows.size()<=128:
		for r in doc.growth.rows:
			if r is Array and r.size()==4 and r[0] in [0,1] and Sim.Sheets.key(r[1]):
				sim.inventory.custom[r[1].get_slice(":",1)]=[r[1],r[0]]
	if doc.has("equipment"):
		var eq=doc.equipment
		if not Story.shape(eq,["version","rows"]) or eq.version!=1 or not eq.rows is Array or eq.rows.size()>192: return "Malformed equipment declarations"
		for row in eq.rows:
			if not row is Array or row.size()<3: return "Malformed equipment declaration"
			if row[0]==2 and row.size()==8 and Sim.Sheets.key(row[1]) and Sim.Sheets.number(row[5],2):
				sim.inventory.declared_items.append(row[1])
			if row[0]!=5: continue
			if row.size()!=7 or not Sim.Sheets.key(row[1]) or row[1] in sim.inventory.declared_items or row[1] in sim.inventory.seed.stacks or row[1] in sim.inventory.definitions: return "Invalid equipment identity / "+str(row)
			sim.inventory.declared_items.append(row[1])
	for r in doc.rows:
		if r.asset not in ["Ledger","Terminal"]:continue
		if not r.text is String or not r.text.strip_edges() or r.text.length()>2048 or not r.event is String or (r.event and (r.event in sim.readings or r.event==r.link)):return "Supply 1–2048 characters and use a separate Visit for each linked book / "+r.id
		if r.scale!=[100,100,100] or r.at[1]%300:return "Place readable at floor height with original scale / "+r.id
		sim.readings[r.event if r.event else "@"+r.id]=r
	var graph=Story.new()
	problem=graph.prepare(sim,story)
	if problem: return problem
	for event in sim.readings:
		var book=sim.readings[event]
		if book.event and (event not in graph.ids or graph.rows()[graph.ids.find(event)].kind!=5):return "Missing Visit / "+event
		if book.link and (book.link not in graph.ids or graph.rows()[graph.ids.find(book.link)].kind not in [4,5]):return "Invalid access event / "+book.id
	for key in interactive:
		var link=interactive[key].link
		if link and (not link in graph.ids or not graph.rows()[graph.ids.find(link)].kind in [4,5]): return "Unknown interaction prerequisite "+key
	for id in gates:
		var at=resolved.index.position_at(id)
		var cell=Vector2i(roundi(at.x),roundi(at.z))+sim.nav.plane(id)
		if sim.nav.layers and not cell in sim.nav.layers.points: return "Unsupported door "+id
		var axis=Vector2i.DOWN if int(resolved.index.lookup(id).yaw)%180==0 else Vector2i.RIGHT
		for k in range(-2,3):
			if cell*2+axis*k in sim.nav.fixed: return "Doorway obstructed "+id
		var action=gates[id]
		if action and (not action in graph.ids or not graph.rows()[graph.ids.find(action)].kind in [4,5]): return "Missing quest action "+action+" on "+id
		if action:
			if spawn in sim.nav.doors[id]: return "Spawn inside locked door "+id
			sim.state.gates[id]=false
	sim.nav.sync(sim.state.gates)
	for plan in buildings.values():
		var inside=plan.entry+Vector2i.UP
		var outside=plan.entry+Vector2i.DOWN
		if not sim.nav.edge(outside,plan.entry,sim.state.gates) or not sim.nav.edge(plan.entry,inside,sim.state.gates) or not sim.nav.route([spawn.x*100,spawn.y*100],[inside.x*100,inside.y*100]):return "Clear a path to the south entrance."
	check_paths(story)
	var names=resolved.config.get("names",{}).duplicate()
	for row in doc.rows:
		if row.asset in templates or row.asset=="Door" or row.asset in assets.entries: names[row.id]=row.label
	resolved.config.names=names
	resolved.config.spawn=[spawn.x,spawn.y]
	resolved.config.title=story.title
	sim.placement=preload("res://town/position_policy.gd").new()
	sim.placement.configure(self)
	for item in sim.readings.values():
		var anchor=Story.origin(item)
		if anchor.y>0 and not sim.placement.slabs.any(func(slab):return slab[1]*3==anchor.y and slab[0].has_point(Vector2(anchor.x,anchor.z))):
			return "Readable requires a floor at its base / "+item.id
	if doc.has("society"):
		sim.society=preload("res://life/society.gd").new()
		var issue=sim.society.setup(sim,graph.rows(),doc.society)
		sim.inventory.policy=sim.society
		if issue: return issue
	if doc.has("growth"):
		sim.inventory.growth=preload("res://life/growth.gd").new()
		problem=sim.inventory.growth.setup(sim,graph.rows(),doc.growth)
		if problem: return problem
	if doc.has("equipment"):
		sim.inventory.equipment=preload("res://life/equipment.gd").new()
		problem=sim.inventory.equipment.setup(sim,resolved,doc.equipment)
		if problem: return problem
		sim.inventory.declared_items.clear()
		problem=graph.prepare(sim,story)
		if problem: return problem
		if sim.inventory.growth: sim.inventory.growth.gear_bonus=sim.inventory.equipment.max_bonus
	if doc.has("effects"):
		var inv=sim.inventory
		if not inv.equipment:
			inv.equipment=preload("res://life/equipment.gd").new()
			inv.equipment.collect(sim,resolved)
		inv.effects=preload("res://life/effects.gd").new()
		inv.effects.spatial=weakref(sim)
		problem=inv.effects.setup(inv,doc.effects)
		if problem: return problem
		for id in inv.effects.ids+inv.effects.categories:
			if id in graph.ids: return "Effect identity shadows story / "+id
	if not doc.has("melee") and graph.rows().any(func(n):return n.test==7):return "Assign hostile residents before using Incapacitated"
	if doc.has("melee"):
		var fights=preload("res://life/melee.gd").new()
		problem=fights.setup(sim,doc.melee,graph)
		if problem:return problem
		if fights.role:sim.melee=fights
	if doc.has("volumes"):
		sim.exposure=preload("res://life/exposure.gd").new()
		problem=sim.exposure.setup(sim,doc.volumes,graph)
		if problem: return problem
	if sim.society or sim.inventory.growth or sim.readings:
		problem=preload("res://life/dependencies.gd").new().validate(graph,sim)
		if problem: return problem
	resolved.config.save+="_"+doc.id
	var content=doc.duplicate(true)
	content.erase("allocation")
	for house in content.get("houses",{}).values():house.erase("colors")
	content.erase("original_labels")
	if sim.society:
		for r in content.society.rows:
			if r[0]==0: r[2]=r[1]
	if sim.inventory.effects:
		for r in content.effects.rows:
			if r[0]!=1: r[2]=r[1]
	if content.has("equipment"):
		for r in content.equipment.rows:
			if r[0] in [0,2]: r[2]=r[1]
			if r[0]==2: r[6]=0; r[7]=""
	content.schema=1
	for row in content.rows:
		if row.asset in ["Ledger","Terminal"]:
			row.erase("text")
			row.erase("label")
		if row.asset in assets.entries: row["revision_hash"]=assets.entries[row.asset].hash
	if sim.inventory.growth:
		var previous=content.duplicate(true)
		var labels=Story.read("res://town/growth09b.json")
		for i in content.growth.rows.size():
			var rule=content.growth.rows[i]
			if rule[0] in sim.inventory.growth.DEFS:
				var original=doc.get("original_labels",labels.get(doc.id,{}) if labels else {})
				previous.growth.rows[i][2]=original.get(rule[1],rule[2])
				rule[2]=rule[1]
		sim.inventory.old_location=JSON.stringify(previous,"",true).sha256_text()
	if legacy_labels!=null:
		# Reconstruct only cosmetic fields of the previous revision. Every
		# non-label field comes from the candidate being verified.
		var historical=content.duplicate(true)
		for row in historical.rows:
			if row.id in legacy_labels and row.has("label"):row.label=legacy_labels[row.id]
		sim.inventory.prior_mod=JSON.stringify(historical,"",true).sha256_text()
		for row in content.rows:row.erase("label")
	resolved.signature["location"]=JSON.stringify(content,"",true).sha256_text()
	return ""

static func number(v,low,high):
	return (v is int or v is float) and v==floor(v) and v>=low and v<=high

func overlay(route=[]):
	var lines=ImmediateMesh.new()
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo=true
	mat.no_depth_test=true
	lines.surface_begin(Mesh.PRIMITIVE_LINES,mat)
	var layers=sim.nav.layers
	if layers:
		for p in layers.edges:
			for q in layers.edges[p]:
				if p>q or (not p in layers.heights and not q in layers.heights and p.y<128): continue
				lines.surface_set_color(Color("38caf7") if sim.nav.edge(p,q,sim.state.gates) else Color("ff4343"))
				for v in [p,q]: lines.surface_add_vertex(layers.physical(v)+Vector3.UP*.07)
	for i in range(1,route.size()):
		lines.surface_set_color(Color.YELLOW)
		for v in [route[i-1],route[i]]:
			lines.surface_add_vertex((layers.physical(v) if layers else Vector3(v.x,0,v.y))+Vector3.UP*.25)
	for x in range(1,resolved.size.x*24):
		for z in range(1,resolved.size.y*24):
			var p=Vector2i(x,z)
			for dir in [Vector2i.RIGHT,Vector2i.DOWN]:
				var next=p+dir
				var clear=sim.nav.walkable(p) and sim.nav.walkable(next) and sim.nav.edge(p,next,sim.state.gates)
				lines.surface_set_color(Color("3ec593") if clear else Color("ef5360"))
				lines.surface_add_vertex(Vector3(x,.05,z))
				lines.surface_add_vertex(Vector3(next.x,.05,next.y))
	for key in boxes:
		var box=boxes[key]
		var pose=Transform3D.IDENTITY
		if key in placed:
			var r=placed[key]
			var a=assets.entries[r.asset]
			if a.kind=="Scenery": continue
			var ext=Assets.vec(a.mm)*Vector3(r.scale[0],r.scale[1],r.scale[2])*.01
			pose=Transform3D(Basis(Vector3.UP,deg_to_rad(r.turn*.01)),Vector3(r.at[0],r.at[1],r.at[2])*.01)
			box=AABB(Vector3(-ext.x*.5,0,-ext.z*.5),ext)
		for i in 8:
			for j in [1,2,4]:
				if i&j: continue
				lines.surface_set_color(Color("ffc24d"))
				lines.surface_add_vertex(pose*box.get_endpoint(i))
				lines.surface_add_vertex(pose*box.get_endpoint(i+j))
	lines.surface_end()
	var view=MeshInstance3D.new()
	view.mesh=lines
	return view

func routines():
	var choices=PackedStringArray()
	for key in templates:
		var row=templates[key]
		if row.has("mind") and not row.mind.essential and row.mind.role!="staff": choices.append(key)
	return choices

func add_import(r,size,x,y,z,nav):
	var asset=assets.entries[r.asset]
	if r.id in templates or r.id.get_slice(":",0)!=pack.id: return "Identity conflict "+r.id
	if asset.kind in ["Resident","Container"]:
		if (r.asset=="Spawn" and y!=0) or round(x)!=x or round(z)!=z or r.scale!=[100,100,100] or r.turn%9000 or (asset.kind=="Resident" and (r.turn!=0 or r.tint!="ffffff")): return "Interaction and actor records use whole metres, unit scale and quarter turns. Actors use native appearance and facing / "+r.id
		var def=pack.id+":model_"+r.asset.get_slice(":",1)
		var inst={"id":r.id,"definition":def,"x":x,"z":z,"yaw":int(r.turn/100)}
		var spec={"id":def,"scene":asset.path,"label":r.asset.get_slice(":",1).capitalize()}
		if asset.kind=="Resident":
			var models=routines()
			if not models: return "Need a nonessential resident template"
			var profile=r.get("routine",models[0])
			if not profile is String or not profile in models: return "Unknown resident routine "+r.id
			inst.mind=templates[profile].mind.duplicate(true)
			if r.has("hunger"):
				if not r.hunger is int or r.hunger<0 or r.hunger>100:return "Choose starting hunger from 0 to 100 / "+r.id
				inst.mind.hunger=r.hunger
			inst.mind.cash=0
			inst.mind.food=0
			inst.mind.trust={}
			spec.merge({"kind":"npc","action":"Speak","schedule":[{"ticks":60,"x":0,"clip":"Idle","line":"At home."}]})
			cast[r.id]=r
		else:
			spec.merge({"kind":"container","size":[size.x,size.y,size.z],"action":"Inspect","close":"Close"})
			interactive[r.id]=r
		if not pack.definitions.any(func(d):return d.id==def): pack.definitions.append(spec)
		pack.instances.append(inst)
	else:
		placed[r.id]=r
		if asset.kind!="Scenery":
			nav.geometry.append([x,z,size.x,size.z,size.y,y,"ffffff",r.turn])
	return ""

func check_paths(story):
	var nav=sim.nav
	var reachable={}
	var pending=[spawn]
	reachable[spawn]=true
	while pending.size():
		var here=pending.pop_back()
		var adjacent=nav.layers.edges.get(here,[]) if nav.layers else [here+Vector2i.RIGHT,here+Vector2i.LEFT,here+Vector2i.UP,here+Vector2i.DOWN]
		for next in adjacent:
			if next in reachable or not nav.walkable(next) or not nav.edge(here,next,sim.state.gates): continue
			reachable[next]=true
			pending.append(next)
	if nav.layers:
		for level in range(1,nav.Levels.LIMIT):
			if nav.layers.slabs.any(func(s):return s[1]==level) and not reachable.keys().any(func(v):return nav.Levels.level(v)==level):
				warnings.append("No route to floor "+str(level)+" / check landings and locked doors")
	for key in nav.footprint:
		if not nav.tile(nav.footprint[key]) in reachable: warnings.append("Isolated service "+key)
	for n in story.nodes:
		if n.who in sim.ids and not nav.tile(sim.state.people[n.who].pos) in reachable:
			warnings.append("Isolated quest speaker "+n.who+" / "+n.id)
	for key in interactive:
		var pos=resolved.index.position_at(key)
		var tile=Vector2i(roundi(pos.x),roundi(pos.z))+nav.plane(key)
		if not [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT].any(func(v):return tile+v in reachable or tile+2*v in reachable):
			warnings.append("Check interaction access "+key)

func attach(cell,parent):
	for book in sim.readings.values():
		var point=Story.origin(book)
		if Vector2i(floori(point.x/24),floori(point.z/24))!=cell:continue
		var stand=Node3D.new()
		parent.add_child(stand)
		stand.global_position=point
		stand.rotation.y=book.turn*PI/2
		preload("res://town/reader.gd").build(stand,book.asset)
	for s in slopes:
		if Vector2i(int(s[0]/24),int(s[1]/24))!=cell: continue
		var stair=StaticBody3D.new()
		parent.add_child(stair)
		stair.global_position=Vector3(s[0],s[2]*3,s[1])
		stair.rotation.y=s[3]*PI/2
		preload("res://life/incline.gd").assemble(stair,allocation.issued[s[4]]=="Stairs",true)
	for id in placed:
		var r=placed[id]
		if Vector2i(floori(r.at[0]/2400.0),floori(r.at[2]/2400.0))!=cell: continue
		var entry=assets.entries[r.asset]
		var body=StaticBody3D.new() if entry.kind!="Scenery" else Node3D.new()
		parent.add_child(body)
		body.set_meta("placement",id)
		body.global_position=Vector3(r.at[0],r.at[1],r.at[2])*.01
		body.rotation.y=deg_to_rad(r.turn*.01)
		var visual=assets.view(r.asset,r.tint)
		body.add_child(visual)
		visual.scale=Vector3(r.scale[0],r.scale[1],r.scale[2])*.01
		if body is StaticBody3D:
			var shape=CollisionShape3D.new()
			shape.shape=BoxShape3D.new()
			shape.shape.size=Assets.vec(entry.mm)*visual.scale
			shape.position.y=shape.shape.size.y*.5
			body.add_child(shape)
