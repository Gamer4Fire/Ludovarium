@tool
extends RefCounted
# All consumers use the same validator, including editor previews.
var config={}
var player_scene
var signature={}
var scene_us=0

static func names():
	var ids=[]
	for file in DirAccess.get_files_at("res://worlds"):
		if file.ends_with(".json"): ids.append(file.get_basename())
	ids.sort()
	return ids

var packs=[]
var index=WorldIndex.new()
var scenes={}
var size=Vector2i.ZERO

static func read_json(path):
	if not FileAccess.file_exists(path): return null
	return parse_source(FileAccess.get_file_as_string(path))

static func parse_source(text,kind="content"):
	if not LifePlanner.new().validate_source(text,kind): return null
	var parser=JSON.new()
	if parser.parse(text)!=OK: return null
	return parser.data

static func fields(d,allowed):
	if not d is Dictionary: return false
	var keys=allowed.split(" ")
	for k in d:
		if not (k is String or k is StringName) or str(k) not in keys: return false
	return true

static func pack_fields(pack):
	if not fields(pack,"schema id version requires instances definitions rules network_design road_design"): return false
	if not pack.get("instances") is Array or not pack.get("definitions") is Array: return false
	for row in pack.instances:
		if not fields(row,"definition id mind phase post site use x yaw z"): return false
		if not fields(row.get("mind",{}),"cash employer essential fatigue food goals home hunger known reserve role shift social thrift trust"): return false
		if not fields(row.get("site",{}),"cash hours kind open owner protected staff stock"): return false
	for row in pack.definitions:
		if not fields(row,"action close id kind label override scene schedule size") or not row.get("schedule",[]) is Array: return false
		for step in row.get("schedule",[]):
			if not fields(step,"line ticks x clip"): return false
	var rules=pack.get("rules",{})
	if not fields(rules,"actions commitment day journey navigation needs network relief schema shift_bonus travel_weight work_score"): return false
	if not fields(rules.get("navigation",{}),"extent geometry ground paint layers") or not rules.get("actions",{}) is Dictionary: return false
	for action in rules.get("actions",{}).values():
		if not fields(action,"target cost duration food cash"): return false
	if not fields(rules.get("journey",{}),"barrier cargo origin price road schema service start towns traveler"): return false
	return true

static func pair(value):
	return value is Array and value.size()==2 and (value[0] is float or value[0] is int) and (value[1] is float or value[1] is int)

func open(name:String,changes={}):
	if not name.is_valid_identifier(): return "Invalid world name"
	var data=read_json("res://worlds/"+name+".json")
	if not data is Dictionary or data.get("schema")!=1 or data.get("id")!=name:
		return "Missing or invalid world "+name
	if data.keys().any(func(k): return k not in ["schema","id","title","span","extent","labels","spawn","player","sky","ambient","fog","cells","entry","simulation","edit","save","packs","names","world_rate"]): return "Unexpected world field"
	if data.has("names"):
		if not data.names is Dictionary: return "Expected display names keyed by permanent ID"
		for key in data.names:
			if not key is String or not key.begins_with(name+":") or not data.names[key] is String or data.names[key].strip_edges()=="" or data.names[key].length()>32: return "Invalid display name"
	if not fields(data.get("player"),"height idle radius run run_speed scene sensitivity speed walk"): return "Unknown player field"
	var rate=data.get("world_rate",1)
	if not (rate is int or rate is float) or rate!=floor(rate) or rate<1 or rate>16: return "Expected integer world_rate in 1..16"
	for k in ["title","cells","save","sky","ambient","fog","edit"]:
		if not data.get(k) is String or data[k].is_empty(): return "Missing "+k
	if not data.save.is_valid_identifier() or not data.cells.begins_with("res://") or ".." in data.cells: return "Invalid path"
	for k in ["sky","ambient","fog"]:
		if not Color.html_is_valid(data[k]): return "Invalid colour "+k
	if not pair(data.get("extent")) or not pair(data.get("spawn")) or data.get("span")!=24: return "Invalid grid"
	var bounds=Vector2i(data.extent[0],data.extent[1])
	if bounds.x<1 or bounds.y<1 or bounds.x>128 or bounds.y>128 or not data.extent[0]==bounds.x or not data.extent[1]==bounds.y: return "Invalid dimensions"
	if not data.get("labels") is Array or data.labels.size()!=bounds.y: return "Invalid label rows"
	for z in bounds.y:
		if not data.labels[z] is Array or data.labels[z].size()!=bounds.x: return "Invalid label columns"
		for x in bounds.x:
			var path=data.cells+"/%d_%d.tscn"%[x,z]
			if not data.labels[z][x] is String or not ResourceLoader.exists(path,"PackedScene"): return "Missing cell "+path
	if not Rect2(Vector2(.4,.4),Vector2(bounds)*24-Vector2(.8,.8)).has_point(Vector2(data.spawn[0],data.spawn[1])): return "Spawn outside world"
	if not data.get("packs") is Array or not data.edit in data.packs: return "Invalid pack selection"
	var batch=[]
	for key in data.packs:
		if not key is String or not key.is_valid_identifier(): return "Bad pack name"
		var pack=changes[key] if changes.has(key) else read_json("res://packs/"+key+".json")
		if not pack is Dictionary or pack.get("id")!=key: return "Missing or invalid pack "+key
		if not pack_fields(pack): return "Unexpected or malformed pack field"
		if not changes.has(key) and pack.get("rules",{}).get("navigation",{}).has("layers"): return "Layer charts must be compiled by Locations"
		var version=pack.get("version")
		if not (version is int or version is float) or version<1 or version!=floor(version) or version>2147483647: return "Invalid pack version "+key
		batch.append(pack)
	var candidate=WorldIndex.new()
	var error=candidate.load_packs(batch,24,bounds)
	if error: return error
	if data.has("simulation"):
		var life={}
		for pack in batch:
			if pack.id==data.simulation: life=pack
		var problem=preload("res://life/sim.gd").new().setup(life)
		if problem: return problem
		if life.rules.has("navigation"):
			var nav=preload("res://life/navigation.gd").new()
			var issue=nav.configure(life)
			if issue: return issue
			if life.rules.navigation.extent!=data.extent: return "Grid extent mismatch"
			if not nav.walkable(Vector2i(roundi(data.spawn[0]),roundi(data.spawn[1]))): return "Blocked spawn"
		for row in life.instances:
			var kind=candidate.lookup(row.id).kind
			if (row.has("mind") and kind!="npc") or (row.has("site") and kind!="prop"): return "Invalid simulation kind "+row.id
	var scene_start=Time.get_ticks_usec()
	var resources={}
	for def in candidate.catalog().values():
		if not ResourceLoader.exists(def.scene,"PackedScene"): return "Missing scene for "+def.id
		var scene=load(def.scene)
		if not scene is PackedScene: return "Invalid scene "+def.scene
		var node=scene.instantiate()
		if not node is Node3D: error="Expected Node3D for "+def.id
		elif def.kind=="npc":
			var ap=node.find_child("AnimationPlayer",true,false)
			for step in def.schedule:
				if not ap or not ap.has_animation(step.clip): error=def.id+" missing clip "+step.clip
		else:
			if not def.get("size") is Array or def.size.size()!=3: error=def.id+" needs three dimensions"
			else:
				for n in def.size:
					if not (n is float or n is int) or n<=0 or n>24: error="Invalid size for "+def.id
			if def.kind!="prop" and (not def.get("close") is String or def.close.is_empty()): error=def.id+" needs close action"
		node.free()
		if error: return error
		resources[def.id]=scene
	if not data.get("entry") is String or not ResourceLoader.exists(data.entry,"PackedScene"): return "Invalid launch scene"
	var hero=data.get("player")
	if not hero is Dictionary: return "Missing player"
	for k in ["speed","height","radius"]:
		if not (hero.get(k) is float or hero.get(k) is int) or hero[k]<=0 or hero[k]>10: return "Invalid player "+k
	if hero.height<2*hero.radius: return "Invalid capsule"
	for k in ["scene","walk","idle"]:
		if not hero.get(k) is String or hero[k].is_empty(): return "Invalid player "+k
	if not ResourceLoader.exists(hero.scene,"PackedScene"): return "Missing player scene"
	var model=load(hero.scene)
	var preview=model.instantiate()
	var animator=preview.find_child("AnimationPlayer",true,false)
	var valid=preview is Node3D and animator and animator.has_animation(hero.idle) and animator.has_animation(hero.walk)
	if hero.has("run"):
		valid=valid and hero.run is String and animator.has_animation(hero.run)
	for key in ["run_speed","sensitivity"]:
		if hero.has(key) and (not (hero[key] is int or hero[key] is float) or hero[key]<=0): valid=false
	preview.free()
	if not valid: return "Invalid player rig or clips"
	scene_us=Time.get_ticks_usec()-scene_start
	player_scene=model
	config=data
	size=bounds
	index=candidate
	scenes=resources
	packs=batch
	signature={"world":name,"packs":[]}
	for key in index.pack_order():
		var pack=find_pack(key)
		signature.packs.append({"id":key,"version":int(pack.version),"digest":JSON.stringify(pack,"",true,true).sha256_text()})
	return ""

func find_pack(id):
	for pack in packs:
		if pack.id==id: return pack
	return {}
