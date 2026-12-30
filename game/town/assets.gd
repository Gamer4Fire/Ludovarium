@tool
extends RefCounted
const Story=preload("res://life/story.gd")
const PATH="res://library.json"
const TYPES=["Module","Prop","Scenery","Container","Resident"]
var entries={}
var previous={}
var saved={}
var bounds
var slots=[]
var count=0
var clips=[]
var source
var derived=[]
var candidate={}
var material_ids={}

func read():
	if not FileAccess.file_exists(PATH): return ""
	if not OS.has_feature("editor"):
		var seal_path="res://validated.catalog"
		if not FileAccess.file_exists(seal_path) or FileAccess.get_file_as_string(seal_path)!=FileAccess.get_sha256(PATH): return "Unverified library. Re-export through the Kit."
	var d=Story.read(PATH)
	if not Story.shape(d,["schema","assets","previous","materials"]) or d.schema!=1 or not d.assets is Dictionary or d.assets.size()>256 or not d.previous is Dictionary or not d.materials is Dictionary: return "Invalid library"
	entries=d.assets
	previous=d.previous
	material_ids=d.materials
	saved[PATH]=FileAccess.get_file_as_string(PATH)
	if previous.size()>entries.size() or material_ids.size()>16384: return "Invalid revision table"
	for name in material_ids:
		var mat=material_ids[name]
		if not name is String or not name.begins_with("material:") or not Story.shape(mat,["name","policy"]) or mat.policy!="imported" or not mat.name is String: return "Invalid material definition"
	for id in entries.keys()+previous.keys():
		if not id in entries: return "Unbound prior revision"
	for id in entries:
		var issue=check_row(id,entries[id])
		if issue: return issue
		if id in previous:
			issue=check_row(id,previous[id])
			if issue: return issue
			if entries[id].kind!=previous[id].kind or entries[id].slots!=previous[id].slots: return "Incompatible previous revision"
	return ""

func check_row(id,row):
	if row is Dictionary:
		if not Story.Sim.Sheets.key(id) or not id.begins_with("library:") or not Story.shape(row,["path","kind","hash","mm","offset","slots","triangles","rights","revision","unit","clips","settings"]) or not valid_path(row.path) or not row.kind in TYPES or not row.mm is Array or not row.offset is Array or row.mm.size()!=3 or row.offset.size()!=3 or not row.slots is Array or not row.slots or not row.hash is String or row.hash.length()!=64 or not row.rights is String or not row.rights.strip_edges(): return "Invalid definition "+str(id)
		for v in row.mm+row.offset+[row.unit,row.revision,row.triangles]:
			if not Story.Sim.valid_int(v,-1000000,1000000): return "Invalid dimensions "+id
		if not row.settings is String or not row.clips is Array or row.slots.size()>64 or not row.hash.is_valid_hex_number(false) or row.mm.min()<1 or row.mm.max()>24000 or row.unit<1 or row.revision<1 or row.triangles<1 or row.triangles>100000: return "Invalid bounds "+id
		for slot in row.slots:
			if not slot is String or not material_ids.has(slot): return "Unknown material "+id
		return ""
	return "Invalid asset record"

static func valid_path(p):
	return p is String and p.begins_with("res://") and not ".." in p and not "\\" in p and p.get_extension().to_lower() in ["glb","gltf","tscn","scn"] and ResourceLoader.exists(p,"PackedScene")

func visit(n,t):
	if n.get_script() or n is CollisionObject3D or n is CollisionShape3D: return "Use visual-only scenes without scripts or physics"
	if n is Node3D:
		t=t*n.transform
		derived.append(t)
	if n is Skeleton3D:
		for i in n.get_bone_count(): derived.append([n.get_bone_name(i),n.get_bone_parent(i),n.get_bone_rest(i)])
	if n is Camera3D or n is Light3D or n is AudioStreamPlayer3D or n is SubViewport or n is GPUParticles3D or n is CPUParticles3D: return "Use mesh-only content"
	if n is AnimationPlayer:
		for clip in n.get_animation_list():
			clips.append(clip)
			var a=n.get_animation(clip)
			derived.append([clip,a.length,a.loop_mode,a.step])
			for i in a.get_track_count():
				derived.append([a.track_get_path(i),a.track_get_type(i),a.track_get_interpolation_type(i),a.track_is_enabled(i)])
				for k in a.track_get_key_count(i): derived.append([a.track_get_key_time(i,k),a.track_get_key_value(i,k),a.track_get_key_transition(i,k)])
	if n is MeshInstance3D and n.mesh:
		var box=t*n.get_aabb()
		if not box.is_finite(): return "Non-finite bounds"
		bounds=box if bounds==null else bounds.merge(box)
		for i in n.mesh.get_surface_count():
			var mat=n.get_active_material(i)
			if not mat: return "Missing surface material"
			var arrays=n.mesh.surface_get_arrays(i)
			if arrays.is_empty() or not arrays[Mesh.ARRAY_NORMAL]: return "Missing vertex normals"
			derived.append([i,arrays,mat.resource_name,mat.get_class()])
			if mat is BaseMaterial3D:
				derived.append([mat.albedo_color,mat.roughness,mat.metallic])
				for channel in BaseMaterial3D.TEXTURE_MAX:
					var texture=mat.get_texture(channel)
					if texture: derived.append([channel,texture.resource_path.get_slice("::",0),texture.get_size()])
			count+=int((arrays[Mesh.ARRAY_INDEX].size() if arrays[Mesh.ARRAY_INDEX]!=null else arrays[0].size())/3)
			var name=mat.resource_name.to_snake_case().validate_node_name().replace(" ","_")
			slots.append("material:"+(name if name.is_valid_identifier() else "surface_"+str(i)))
	for child in n.get_children():
		var error=visit(child,t)
		if error: return error
	return ""

func inspect_scene(path,unit):
	bounds=null
	slots=[]
	clips=[]
	count=0
	candidate={}
	if not valid_path(path) or not Story.Sim.valid_int(unit,1,1000000): return "Choose an imported project scene and scale"
	derived=[]
	source=ResourceLoader.load(path,"PackedScene",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
	if not source or not source.can_instantiate(): return "Unreadable import"
	var model=source.instantiate()
	if not model is Node3D:
		model.free()
		return "Expected 3D root"
	var problem=visit(model,Transform3D.IDENTITY)
	model.free()
	if problem: return problem
	if bounds==null or count<1 or count>100000 or slots.size()>64: return "Expected 1 to 100000 triangles and up to 64 surfaces"
	bounds=AABB(bounds.position*unit*.001,bounds.size*unit*.001)
	if bounds.size[bounds.size.max_axis_index()]>24 or bounds.size[bounds.size.min_axis_index()]<.001 or bounds.position.abs().length()>100: return "Adjust scale. Expected 1 mm to 24 m"
	return ""

static func triple(v): return [roundi(v.x*1000),roundi(v.y*1000),roundi(v.z*1000)]
static func vec(t): return Vector3(t[0],t[1],t[2])*.001

func stage(id,path,kind,unit,rights):
	var error=inspect_scene(path,unit)
	if error: return error
	if not Story.Sim.Sheets.key(id) or not id.begins_with("library:") or not kind in TYPES or not rights is String or not rights.strip_edges() or rights.length()>160: return "Use library:name and record license and provenance"
	if kind=="Resident" and (unit!=1000 or not clips.has("Walk") or not clips.has("Idle")): return "Residents need Idle and Walk clips at native scale"
	if kind!="Resident" and clips: return "Static pieces cannot have animation"
	var center=bounds.get_center()
	center.y=bounds.position.y
	var prior=entries.get(id)
	var hash=fingerprint(path)
	if hash.length()!=64: return "Missing source"
	var settings=seal(path)
	if not settings: return "Invalid import configuration or dependency"
	candidate={"path":path,"hash":hash,"settings":settings,"kind":kind,"unit":unit,"rights":rights,"mm":triple(bounds.size),"offset":triple(-center),"slots":slots,"triangles":count,"clips":clips,"revision":1}
	if prior:
		candidate.revision=int(prior.revision)
		if prior.kind!=kind or prior.slots!=slots or prior.clips!=clips:
			candidate={}
			return "Incompatible category, material slots or animation"
		for i in 3:
			if not (prior.hash==hash and prior.unit!=unit) and absf(prior.mm[i]-candidate.mm[i])>maxf(2,prior.mm[i]*.1):
				candidate={}
				return "Incompatible dimensions"
		if (prior.hash!=hash or prior.settings!=settings) and prior.path==path:
			candidate={}
			return "Stage revisions under a new source filename"
		if prior.hash!=hash or prior.settings!=settings or prior.unit!=unit: candidate.revision+=1
	return ""

func view(id,tint=""):
	var row=entries[id]
	var holder=Node3D.new()
	var item=load(row.path).instantiate()
	holder.add_child(item)
	item.transform=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*row.unit*.001),vec(row.offset))*item.transform
	if tint: apply_tint(item,Color(tint))
	return holder

func apply_tint(node,color):
	if node is MeshInstance3D and node.mesh:
		for i in node.mesh.get_surface_count():
			var mat=node.get_active_material(i)
			if mat is BaseMaterial3D:
				var m=mat.duplicate()
				m.albedo_color*=color
				node.set_surface_override_material(i,m)
	for child in node.get_children(): apply_tint(child,color)

# Pin the source bytes. Text glTF and packed scenes can also reference
# adjacent resources. Only follow bounded, project-local dependencies.
static func fingerprint(path,configs=null):
	if not valid_path(path): return ""
	var main=FileAccess.get_sha256(path)
	if main.length()!=64: return ""
	var pending=[path]
	var hashes={}
	while pending:
		var f=pending.pop_back()
		if f in hashes: continue
		if not f.begins_with("res://") or ".." in f or not FileAccess.file_exists(f) or hashes.size()>=128: return ""
		hashes[f]=FileAccess.get_sha256(f)
		if hashes[f].length()!=64: return ""
		if configs!=null:
			var cfg=ConfigFile.new()
			if FileAccess.file_exists(f+".import"):
				if cfg.load(f+".import")!=OK or not cfg.has_section("params"): return ""
				var config=[cfg.get_value("remap","importer",""),cfg.get_value("remap","importer_version",0)]
				var keys=cfg.get_section_keys("params")
				keys.sort()
				for key in keys:
					var value=cfg.get_value("params",key,null)
					config.append([key,var_to_str(value)])
				configs[f]=config
			elif f.get_extension().to_lower() in ["glb","gltf","png","jpg","jpeg"]: return ""
		if f.get_extension().to_lower() in ["glb","gltf"]:
			var file=FileAccess.open(f,FileAccess.READ)
			if not file: return ""
			var n=file.get_length()
			if f.get_extension().to_lower()=="glb":
				if n<20 or file.get_32()!=0x46546c67 or file.get_32()!=2 or file.get_32()!=n: return ""
				n=file.get_32()
				if file.get_32()!=0x4e4f534a or n>file.get_length()-20: return ""
			if n<2 or n>16777216: return ""
			var data=JSON.parse_string(file.get_buffer(n).get_string_from_utf8())
			if not data is Dictionary or not data.get("buffers") is Array or not data.get("images",[]) is Array or data.buffers.size()+data.get("images",[]).size()>128: return ""
			for node in data.get("images",[])+data.get("buffers",[]):
				if not node is Dictionary or not node.get("uri","") is String: return ""
				var uri=node.get("uri","")
				if uri and not uri.begins_with("data:"):
					if uri.uri_decode().is_absolute_path() or ":" in uri.uri_decode() or "\\" in uri.uri_decode(): return ""
					pending.append(f.get_base_dir().path_join(uri.uri_decode()).simplify_path())
		elif f.get_extension().to_lower() in ["tscn","scn","res","tres"]:
			for dep in ResourceLoader.get_dependencies(f): pending.append(dep.split("::")[-1])
	if hashes.size()==1 and path.get_extension().to_lower()=="glb": return main
	return JSON.stringify(hashes,"",true).sha256_text()

func seal(path):
	var config={}
	if not fingerprint(path,config): return ""
	var digest=HashingContext.new()
	digest.start(HashingContext.HASH_SHA256)
	digest.update(JSON.stringify(config,"",true).to_utf8_buffer())
	digest.update(var_to_bytes(derived))
	return "v2-"+digest.finish().hex_encode()

static func verify(row,upgrade=false):
	if fingerprint(row.path)!=row.hash: return "Source or dependency changed / restore original and stage a new filename"
	var scan=load("res://town/assets.gd").new()
	var issue=scan.inspect_scene(row.path,row.unit)
	if issue: return issue
	var center=scan.bounds.get_center()
	center.y=scan.bounds.position.y
	if vec(triple(scan.bounds.size))!=vec(row.mm) or vec(triple(-center))!=vec(row.offset) or scan.count!=row.triangles or scan.slots!=row.slots or scan.clips!=row.clips:
		return "Stale bounds, surfaces or clips / measured "+str(triple(scan.bounds.size))+" mm"
	var signature=scan.seal(row.path)
	if not signature: return "Incomplete import"
	if signature==row.settings: return ""
	if upgrade and row.settings==(FileAccess.get_sha256(row.path+".import") if FileAccess.file_exists(row.path+".import") else "scene"):
		row.settings=signature
		return ""
	return "Import configuration or derived scene changed / restore and reimport before staging a separate revision"

func audit(upgrade=false):
	for table in [entries,previous]:
		for id in table:
			var issue=verify(table[id],upgrade)
			if issue: return id+" / "+issue
	return ""
