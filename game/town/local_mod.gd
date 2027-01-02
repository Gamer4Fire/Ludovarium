extends RefCounted
const L=preload("res://town/location.gd")
const S=L.Story
const CATALOG="res://town/starters.json"
const SIZE=262144
const ACTOR="library:worker"
const TYPES=[ACTOR,"Ledger","Terminal"]
var folder="user://Workshop"
var catalog
var source
var original
var pin=""
var base_id=""
var error=""
var bundle
var compiled

func _init():
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("kit-proof="):
			var token=arg.trim_prefix("kit-proof=")
			if token.length()==32 and token.is_valid_hex_number():folder+="-"+token
	catalog=S.read(CATALOG)
	if L.Sim.discrete(catalog):catalog=L.Sim.integers(catalog)

func fail(message):
	error=message
	return false

func directory():
	return DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))==OK

func choose(id):
	if not id is String or not catalog is Dictionary or not id in catalog.games:return fail("Choose an installed game.")
	if id==base_id:return true
	var doc=S.read(L.path(id))
	var loc=L.new()
	if not doc or loc.compile_document(doc.design,doc.story):return fail("Base location is unavailable. Restore the original installation.")
	base_id=id
	source=doc
	original=loc
	pin=JSON.stringify([doc,loc.resolved.signature,catalog.games[id]],"",true).sha256_text()
	return true

func start(id,title):
	if not choose(id):return null
	return {"schema":2,"dependencies":[],"edits":[],"base":id,"requires":pin,"uid":Crypto.new().generate_random_bytes(16).hex_encode(),"title":title,"profiles":{},"rows":[],"allocation":{"high":0,"retired":{}}}

func profiles(pack):
	var list=catalog.games[pack.base].profiles.duplicate(true)
	list.merge(pack.profiles)
	return list

static func resolve(row,presets):
	var values=presets[row.profile].duplicate(true)
	values.merge(row.changes,true)
	return values

func validate_profile(p):
	if not p is Dictionary or not p.get("asset") in TYPES:return false
	var actor=p.asset==ACTOR
	if not S.shape(p,["asset","label","routine","hunger"] if actor else ["asset","label","text"]):return false
	if not p.label is String or not p.label.strip_edges() or p.label.length()>72:return false
	if actor:return p.routine is String and p.routine in original.routines() and p.hunger is int and p.hunger>=0 and p.hunger<=100
	return p.text is String and not p.text.strip_edges().is_empty() and p.text.length()<=2048

var order=[]
var owners={}
var allocators={}
var legacy={}
func base_options():
	var result={}
	for r in source.design.rows:
		if r.id in original.sim.ids or r.asset in ["Ledger","Terminal"]:result[r.id]=r.label
	return result

func header(data):
	if not data is Dictionary or not data.get("uid") is String or not data.get("base") is String:return fail("Invalid package.")
	var fields=["schema","base","requires","uid","title","profiles","rows","allocation"]
	if data.get("schema")==2:
		fields.append_array(["dependencies","edits"])
		if data.has("house"):fields.append("house")
	if not S.shape(data,fields) or not L.Sim.discrete(data):return fail("Invalid mod format. Choose a Kit package.")
	if data.schema not in [1,2] or data.uid.length()!=32 or not data.uid.is_valid_hex_number() or data.uid.to_lower()!=data.uid:return fail("Unsupported version or identity.")
	return true

func check(data):
	return preview(data)

func compose(list):
	error=""
	bundle=null
	compiled=null
	order=[]
	owners={}
	allocators={}
	legacy={}
	if not list is Array or not list or list.size()>8:return fail("Choose one to eight mods.")
	var pool={}
	for data in list:
		if not header(data):return false
		if data.uid in pool:return fail("Two versions of one mod cannot be active together.")
		if pool and pool.values()[0].base!=data.base:return fail("Mods must use the same game.")
		pool[data.uid]=data
	var ids=pool.keys()
	ids.sort()
	for uid in ids:
		var data=pool[uid]
		var needs=data.get("dependencies",[])
		if not needs is Array or needs.size()>7:return fail("Use up to seven requirements.")
		var seen={}
		for dep in needs:
			if not dep is String or dep.length()!=32 or not dep.is_valid_hex_number() or dep in seen:return fail("Invalid or repeated dependency.")
			seen[dep]=true
			if dep not in pool:return fail(str(data.get("title"))+" needs an enabled dependency: "+dep.left(8))
	while order.size()<ids.size():
		var next=""
		for uid in ids:
			if uid in order:continue
			if pool[uid].get("dependencies",[]).all(func(d):return d in order):
				next=uid
				break
		if not next:return fail("Circular dependency: "+", ".join(ids.filter(func(k):return k not in order).map(func(k):return str(pool[k].get("title")))))
		order.append(next)
	if not choose(pool[ids[0]].base):return false
	var candidate=source.duplicate(true)
	var groups={}
	for uid in order:
		var start_index=candidate.design.rows.size()
		if not expand(pool[uid],candidate):return false
		groups[uid]=candidate.design.rows.slice(start_index)
	# Prerequisites control validation, never the simulation index order.
	candidate.design.rows.resize(source.design.rows.size())
	for uid in ids:candidate.design.rows.append_array(groups[uid])
	if candidate.design.has("houses"):
		var sorted={}
		for key in ids:
			if key in candidate.design.houses:sorted[key]=candidate.design.houses[key]
		candidate.design.houses=sorted
	var taken={}
	for row in candidate.design.rows:
		if row.asset in original.templates or row.asset in TYPES or row.asset=="Spawn":
			var point=str(L.Sim.integers(row.at.duplicate()))
			if point in taken:return fail("Position conflict: "+taken[point]+" and "+row.label+". Move one to another square.")
			taken[point]=row.label
	var loc=L.new()
	var issue=loc.compile_document(candidate.design,candidate.story,legacy)
	if issue:return fail(issue)
	bundle=candidate
	compiled=loc
	return true

func claim(key,value,title):
	if key in owners:
		if owners[key][0]!=value:return fail("Conflict: "+owners[key][1]+" and "+title+" both change "+key+". Disable one or edit that field.")
	else:owners[key]=[value,title]
	return true

func expand(data,candidate):
	var pack=L.Sim.integers(data.duplicate(true))
	if not choose(pack.base):return false
	if pack.requires!=pin:return fail("This mod needs a different base revision. The active game is unchanged.")
	if not pack.title is String or not pack.title.strip_edges() or pack.title.length()>48:return fail("Name your mod using 1–48 characters.")
	if not pack.rows is Array or pack.rows.size()>32 or not pack.profiles is Dictionary or pack.profiles.size()>16:return fail("Use up to 32 additions and 16 personal profiles.")
	for name in pack.profiles:
		if not name is String or not name.strip_edges() or name.length()>36 or name in catalog.games[pack.base].profiles or not validate_profile(pack.profiles[name]):return fail("Choose a unique preset name and valid defaults.")
	var presets=profiles(pack)
	var design=candidate.design
	var a=pack.allocation
	var prior=original.allocation
	var owner=pack.title+" ["+pack.uid.left(6)+"]"
	if pack.schema==2:
		prior=L.Ids.new()
		prior.prefix=original.pack.id+":m"+pack.uid+"_"
		if not pack.edits is Array or pack.edits.size()>32:return fail("Use up to 32 base edits.")
		var edited={}
		for e in pack.edits:
			if not S.shape(e,["id","field","value"]) or not e.id is String or e.field not in ["label","at"]:return fail("Invalid field override.")
			var key=e.id+"."+e.field
			if key in edited:return fail("Duplicate field "+key)
			edited[key]=true
			if not e.id in base_options():return fail("Choose an existing resident or readable.")
			var targets=design.rows.filter(func(row):return row.id==e.id)
			if targets.size()!=1:return fail("Choose an existing resident or readable.")
			if e.field=="label":
				if not e.value is String or not e.value.strip_edges() or e.value.length()>32:return fail("Enter a name of 1-32 characters.")
			elif not e.value is Array or e.value.size()!=3 or e.value.any(func(n):return not n is int or n<0 or n>307200 or n%100) or e.value[1]!=0:return fail("Use a ground-level square.")
			if not claim(key,e.value,owner):return false
			targets[0][e.field]=e.value
	if not S.shape(a,["high","retired"]) or not a.high is int or a.high<prior.high or a.high>prior.high+1024 or not a.retired is Dictionary:return fail("Invalid placement history.")
	for key in prior.retired:
		if a.retired.get(key)!=prior.retired[key]:return fail("Retired identity changed.")
	if pack.schema==1:
		if "legacy" in owners:return fail("12A identities overlap. Only one legacy package can be enabled per game.")
		owners["legacy"]=[true,owner]
		legacy=S.read("res://town/labels12a.json").get(pack.uid,{})
		design.allocation.high=a.high
		design.allocation.retired=a.retired
	else:
		if not design.allocation.has("scopes"):design.allocation.scopes={}
		design.allocation.scopes[pack.uid]=a
	if pack.has("house"):
		if not design.has("houses"):design.houses={}
		design.houses[pack.uid]=pack.house
	var issued=prior.issued.duplicate()
	for row in pack.rows:
		if not S.shape(row,["id","profile","changes","at","event","link"]) or not row.id is String or prior.ordinal(row.id)<=prior.high or not row.profile is String or not row.profile in presets or not row.changes is Dictionary:return fail("Choose a valid profile and a fresh placement.")
		var seed=presets[row.profile]
		for k in row.changes:
			if k=="asset" or k not in seed:return fail("This property does not belong to the profile.")
		var p=resolve(row,presets)
		if not validate_profile(p):return fail("Check the name, page or starting hunger.")
		if not row.at is Array or row.at.size()!=3 or row.at.any(func(n):return not n is int or n<0 or n>307200 or n%100) or row.at[1]!=0:return fail("Place on a ground-level metre intersection.")
		var at=Vector3(row.at[0],0,row.at[2])*.01
		if not original.sim.placement.supported(at,{}) or at.distance_to(original.sim.placement.spawn)<1:return fail("Move away from the spawn, wall or furniture.")
		for other in design.rows:
			if other.at==row.at:return fail("Position conflict: "+other.label+" and "+p.label+". Click an empty square.")
		var record={"id":row.id,"asset":p.asset,"label":p.label,"at":row.at,"turn":0,"scale":[100,100,100],"link":row.link}
		if p.asset==ACTOR:
			if row.link!="" or row.event!="":return fail("Only a readable may trigger a Visit.")
			record.routine=p.routine
			record.hunger=p.hunger
			record.tint="ffffff"
		else:
			record.text=p.text
			record.event=row.event
			if row.event and not claim("Visit "+str(row.event),row.id,owner):return false
			# The selector explicitly offers transfer from an existing stand.
			# Preserve that stand's identity and contents as standalone lore.
			if row.event:
				for old in design.rows:
					if old.get("event")==row.event and old.id in original.allocation.issued:old.event=""
		design.rows.append(record)
		issued[row.id]=record.asset
	var alloc=L.Ids.new()
	alloc.prefix=prior.prefix
	alloc.issued=issued
	alloc.high=a.high
	alloc.retired=a.retired.duplicate()
	allocators[pack.uid]=alloc
	return true

func load_file(path):
	var f=FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length()>SIZE:return null
	var raw=f.get_as_text()
	var envelope=L.World.parse_source(raw,"save")
	if not S.shape(envelope,["digest","payload"]) or not envelope.payload is String or envelope.payload.sha256_text()!=envelope.digest:return null
	var result=L.World.parse_source(envelope.payload,"save")
	return L.Sim.integers(result) if L.Sim.discrete(result) else result

func publish(path,value):
	if not directory():return fail("Cannot open the Workshop folder.")
	var payload=JSON.stringify(value,"",true)
	var raw=JSON.stringify({"digest":payload.sha256_text(),"payload":payload})
	var temp=path+".stage"
	if raw.to_utf8_buffer().size()>SIZE:return fail("Package too large. Shorten the pages.")
	var f=FileAccess.open(temp,FileAccess.WRITE)
	if not f:return fail("Cannot stage package. Check disk access.")
	f.store_string(raw)
	f.flush()
	var ok=f.get_error()==OK
	f.close()
	if not ok or JSON.stringify(load_file(temp),"",true)!=payload:return fail("Staged copy differs. Previous version retained.")
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(temp),ProjectSettings.globalize_path(path))!=OK:return fail("Cannot publish. Check folder permissions.")
	return true

func package(data):
	if not check(data):return ""
	var path=folder+"/"+data.uid+"-"+JSON.stringify(data,"",true).sha256_text().left(16)+".ludomod"
	if FileAccess.file_exists(path):
		if JSON.stringify(load_file(path),"",true)!=JSON.stringify(data,"",true):
			fail("Existing package is damaged. Move it aside first.")
			return ""
	elif not publish(path,data):return ""
	return path

func empty_game():
	return {"installed":{},"enabled":[]}

func active():
	error=""
	var latest={"generation":0,"base":catalog.games.keys()[0],"games":{}}
	for i in 2:
		var path=folder+"/active"+str(i)
		if not FileAccess.file_exists(path):continue
		var doc=load_file(path)
		if not doc is Dictionary or not L.Sim.discrete(doc) or not L.number(doc.get("generation"),1,1000000000) or int(doc.generation)%2!=i:
			fail("Damaged Workshop selection. Both copies preserved.")
			return null
		if S.shape(doc,["generation","pack"]) and doc.pack is Dictionary:
			var old=doc.pack
			doc={"generation":doc.generation,"base":catalog.games.keys()[0],"games":{}}
			if old:
				if not old.get("uid") is String or not old.get("base") in catalog.games:
					fail("Invalid legacy selection.")
					return null
				doc.base=old.base
				doc.games[old.base]=empty_game()
				doc.games[old.base].installed[old.uid]=old
				doc.games[old.base].enabled.append(old.uid)
		if not S.shape(doc,["generation","base","games"]) or not doc.base in catalog.games or not doc.games is Dictionary:
			fail("Invalid game profile. Selection unchanged.")
			return null
		for game in doc.games:
			if not game in catalog.games or not valid_game(doc.games[game],game):
				fail("Invalid mod list. Selection unchanged.")
				return null
		if doc.generation>latest.generation:latest=doc
	var g=latest.games.get(latest.base,empty_game())
	latest.pack=summary(g)
	return latest

func valid_game(g,id):
	if not S.shape(g,["installed","enabled"]) or not g.installed is Dictionary or g.installed.size()>8 or not g.enabled is Array or g.enabled.size()>8:return false
	for uid in g.installed:
		var p=g.installed[uid]
		if not p is Dictionary or p.get("uid")!=uid or p.get("base")!=id or not p.get("title") is String or not p.get("rows") is Array or not p.get("dependencies",[]) is Array:return false
	for uid in g.enabled:
		if not uid in g.installed or g.enabled.count(uid)!=1:return false
	return true

func summary(g):
	if not g.enabled:return {}
	if g.enabled.size()==1:return g.installed[g.enabled[0]]
	var canonical=g.enabled.duplicate()
	canonical.sort()
	var first=g.installed[canonical[0]]
	var names=g.enabled.map(func(id):return g.installed[id].title)
	return {"uid":JSON.stringify(canonical).sha256_text().left(32),"base":first.base,"title":" + ".join(names)}

func resolve_game(profile):
	var g=profile.games.get(profile.base,empty_game())
	if not g.enabled:return choose(profile.base)
	return compose(g.enabled.map(func(uid):return g.installed[uid]))

func compatible_update(old,p):
	if old.schema!=p.schema or old.allocation.high>p.allocation.high:return fail("Older or incompatible identity history. Keep the installed revision.")
	for id in old.allocation.retired:
		if old.allocation.retired[id]!=p.allocation.retired.get(id):return fail("Retired identity cannot be restored by an update.")
	var revised=profiles(p)
	var assets={}
	for row in p.rows:assets[row.id]=revised[row.profile].asset
	for row in old.rows:
		if assets.get(row.id,p.allocation.retired.get(row.id))!=profiles(old)[row.profile].asset:return fail("An update cannot replace a placement with another type.")
	return true

func activate(id,enabled,pack={}):
	var last=active()
	if not last or last.generation>=1000000000:return fail("Cannot change the active selection. Previous copies retained.")
	if id not in catalog.games:return fail("Select a game.")
	var g=last.games.get(id,empty_game())
	if pack:
		if not check(pack) or pack.base!=id:return false
		if pack.uid in g.installed:
			var old=g.installed[pack.uid]
			if not check(old) or not compatible_update(old,pack):return false
		g.installed[pack.uid]=pack
	g.enabled=enabled.duplicate()
	if not valid_game(g,id):return fail("Choose up to eight installed packages for this game.")
	last.games[id]=g
	last.base=id
	# Check requirements and cycles even for a new disabled installation.
	if pack:
		var all=g.installed
		var visited={}
		for key in all:
			for dep in all[key].get("dependencies",[]):
				if dep not in all:return fail(all[key].title+" needs missing package "+dep.left(8))
		for step in all.size():
			for key in all:
				if all[key].get("dependencies",[]).all(func(dep):return dep in visited):visited[key]=true
		if visited.size()!=all.size():return fail("Circular dependencies among "+", ".join(all.keys().filter(func(k):return k not in visited).map(func(k):return all[k].title)))
	if not resolve_game(last):return false
	if g.enabled:g.enabled=order.duplicate()
	last.erase("pack")
	last.generation+=1
	return publish(folder+"/active"+str(int(last.generation)%2),last)

func enable(path):
	var current=active()
	if not current:return false
	if not path:return activate(current.base,[])
	var data=load_file(path)
	if not check(data):return false
	var g=current.games.get(data.base,empty_game())
	var ids=g.enabled.duplicate()
	if data.uid not in ids:ids.append(data.uid)
	return activate(data.base,ids,data)

func preview(data):
	if not header(data):return false
	var current=active()
	if not current:return false
	var g=current.games.get(data.base,empty_game())
	var pool=g.installed.duplicate()
	pool[data.uid]=data
	var ids=[data.uid]
	for i in 8:
		for uid in ids.duplicate():
			var needs=pool[uid].get("dependencies",[])
			if not needs is Array or needs.size()>7:return fail("Invalid requirements.")
			for dep in needs:
				if not dep is String:return fail("Invalid dependency.")
				if dep not in pool:return fail("Missing dependency "+dep.left(8))
				if dep not in ids:ids.append(dep)
	return compose(ids.map(func(uid):return pool[uid]))
