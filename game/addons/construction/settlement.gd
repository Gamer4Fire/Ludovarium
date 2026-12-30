@tool
extends RefCounted
# A settlement recipe contains a world, a pack, and a list of single-storey rooms.
static func compile_recipe(recipe):
	var w=recipe.world.duplicate(true)
	var pack=recipe.pack.duplicate(true)
	var name=w.id
	var nav=pack.rules.navigation
	var geo=nav.geometry
	w.cells="res://districts/"+name
	w.entry="res://"+name+".tscn"
	w.simulation=name
	w.edit=name
	w.save=name
	w.packs=["core",name]
	nav.extent=w.extent
	for room in recipe.rooms:
		var x=room.left
		var z=room.back
		var width=room.width
		var depth=room.depth
		var mid=x+width*.5
		var center=z+depth*.5
		var front=z+depth
		var tint=room.tint
		geo.append([mid,z,width,.4,3.6,0,tint])
		for wall in [x,x+width]:
			geo.append([wall,center,.4,depth+.4,3.6,0,tint])
		var cursor=x
		for door in room.entrances:
			var end=door.x-1.5
			if end<=cursor or door.x+1.5>=x+width: return {}
			geo.append([(end+cursor)/2.0,front,end-cursor,.4,3.6,0,tint])
			geo.append([door.x,front,3,.5,1,2.6,room.trim])
			pack.instances.append({"id":name+":"+door.id,"definition":room.door,"x":door.x,"z":front})
			cursor=door.x+1.5
		geo.append([(cursor+x+width)/2.0,front,x+width-cursor,.4,3.6,0,tint])
		geo.append([mid,center,width+1,depth+1,.38,3.6,room.trim])
		geo.append([mid,front, width+.7,.58,.18,3.32,room.trim])
		nav.paint.append([mid,center,width,depth,room.floor])
		for at in [x+.3,x+width-.3]:
			geo.append([at,front,.52,.6,3.65,0,room.trim])
	var files={}
	files["res://packs/"+name+".json"]=JSON.stringify(pack,"  ",false)+"\n"
	files[w.entry]='[gd_scene format=3]\n[ext_resource type="Script" path="res://town/main.gd" id="1"]\n[node name="Settlement" type="Node3D"]\nscript=ExtResource("1")\nworld_id="'+name+'"\n'
	for z in int(w.extent[1]):
		for x in int(w.extent[0]):
			files[w.cells+"/%d_%d.tscn"%[x,z]]='[gd_scene format=3]\n[ext_resource type="Script" path="res://life/room.gd" id="1"]\n[node name="District" type="StaticBody3D"]\nscript=ExtResource("1")\nlayout="res://packs/'+name+'.json"\ntile=Vector2i(%d,%d)\n'%[x,z]
	files["res://worlds/"+name+".json"]=JSON.stringify(w,"  ",false)+"\n"
	return files

static func create(path):
	var recipe=preload("res://town/records.gd").read_json(path)
	if not recipe is Dictionary or not recipe.get("world") is Dictionary or not recipe.get("pack") is Dictionary or not recipe.get("rooms") is Array: return "Expected world, pack and rooms"
	var name=recipe.world.get("id","")
	if not name is String or not name.is_valid_identifier() or name!=recipe.pack.get("id") or name!=name.to_lower(): return "Invalid namespace"
	var size=recipe.world.extent
	if not preload("res://life/navigation.gd").point(size) or size[0]<1 or size[1]<1 or size[0]*size[1]>28: return "Expected 1 to 28 cells"
	var files=compile_recipe(recipe)
	if files.is_empty(): return "Invalid doorway spacing"
	var pack=JSON.parse_string(files["res://packs/"+name+".json"])
	var issue=preload("res://life/sim.gd").validate(pack)
	if issue: return issue
	var core=preload("res://town/records.gd").read_json("res://packs/core.json")
	issue=WorldIndex.new().load_packs([core,pack],24,Vector2i(size[0],size[1]))
	if issue: return issue
	for target in files:
		if FileAccess.file_exists(target) and FileAccess.get_file_as_string(target)!=files[target]: return "Existing edits protected: "+target
	for target in files:
		if FileAccess.file_exists(target): continue
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(target.get_base_dir()))
		var f=FileAccess.open(target+".pending",FileAccess.WRITE)
		if not f: return "Could not stage "+target
		f.store_string(files[target])
		f.close()
		if FileAccess.get_file_as_string(target+".pending")!=files[target] or not SaveCommit.new().publish(ProjectSettings.globalize_path(target+".pending"),ProjectSettings.globalize_path(target)): return "Write failed "+target
	return ""
