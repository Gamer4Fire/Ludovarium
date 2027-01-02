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
	return {"schema":1,"base":id,"requires":pin,"uid":Crypto.new().generate_random_bytes(16).hex_encode(),"title":title,"profiles":{},"rows":[],"allocation":L.Sim.integers(source.design.allocation.duplicate(true))}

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

func check(data):
	error=""
	bundle=null
	compiled=null
	if not S.shape(data,["schema","base","requires","uid","title","profiles","rows","allocation"]) or not L.Sim.discrete(data):return fail("Invalid mod format. Choose a Kit package.")
	var pack=L.Sim.integers(data.duplicate(true))
	if pack.schema!=1 or not pack.schema is int or not pack.uid is String or pack.uid.length()!=32 or not pack.uid.is_valid_hex_number():return fail("Unsupported package version or identity.")
	if not choose(pack.base):return false
	if pack.requires!=pin:return fail("This mod needs a different base revision. The active game is unchanged.")
	if not pack.title is String or not pack.title.strip_edges() or pack.title.length()>48:return fail("Name your mod using 1–48 characters.")
	if not pack.rows is Array or pack.rows.size()>32 or not pack.profiles is Dictionary or pack.profiles.size()>16:return fail("Use up to 32 additions and 16 personal profiles.")
	for name in pack.profiles:
		if not name is String or not name.strip_edges() or name.length()>36 or name in catalog.games[pack.base].profiles or not validate_profile(pack.profiles[name]):return fail("Choose a unique preset name and valid defaults.")
	var presets=profiles(pack)
	var candidate=source.duplicate(true)
	var design=candidate.design
	var a=pack.allocation
	var prior=original.allocation
	if not S.shape(a,["high","retired"]) or not a.high is int or a.high<prior.high or a.high>prior.high+1024 or not a.retired is Dictionary:return fail("Invalid placement history.")
	for key in prior.retired:
		if a.retired.get(key)!=prior.retired[key]:return fail("Retired object identity changed.")
	design.allocation=a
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
			if other.at==row.at:return fail("Already occupied. Click an empty square.")
		var record={"id":row.id,"asset":p.asset,"label":p.label,"at":row.at,"turn":0,"scale":[100,100,100],"link":row.link}
		if p.asset==ACTOR:
			if row.link!="" or row.event!="":return fail("Only a readable may trigger a Visit.")
			record.routine=p.routine
			record.hunger=p.hunger
			record.tint="ffffff"
		else:
			record.text=p.text
			record.event=row.event
			# The selector explicitly offers transfer from an existing stand.
			# Preserve that stand's identity and contents as standalone lore.
			if row.event:
				for old in design.rows:
					if old.get("event")==row.event and old.id in prior.issued:old.event=""
		design.rows.append(record)
	var loc=L.new()
	var issue=loc.compile_document(design,candidate.story)
	if issue:return fail(issue)
	bundle=candidate
	compiled=loc
	return true

# Local single-package overlay. No file names, resource paths or scripts from the payload.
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

func active():
	error=""
	var latest={"generation":0,"pack":{}}
	for i in 2:
		var path=folder+"/active"+str(i)
		if not FileAccess.file_exists(path):continue
		var doc=load_file(path)
		if not S.shape(doc,["generation","pack"]) or not doc.pack is Dictionary or not L.Sim.discrete(doc) or not L.number(doc.generation,1,1000000000) or int(doc.generation)%2!=i:
			fail("Damaged Workshop selection. Both copies preserved.")
			return null
		if doc.generation>latest.generation:latest=doc
	return latest

func enable(path):
	var pack={}
	if path:
		pack=load_file(path)
		if not check(pack):return false
	var last=active()
	if not last or last.generation>=1000000000:return fail("Cannot change the active selection. Previous copies retained.")
	var n=int(last.generation)+1
	return publish(folder+"/active"+str(n%2),{"generation":n,"pack":pack})
