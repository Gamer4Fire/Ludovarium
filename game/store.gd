extends RefCounted
# Each slot has two independent generations. Never write over the newest
# valid generation, even when it is a staged file from an earlier crash.
var path: String
var restored_ticks=0
var restored_position=Vector3.ZERO
var has_position=false
var recovered_from=""
var fault="" # deterministic test checkpoints

var content={}
var simulation
var story
var reason="No readable save"

func _init(p:String,slot:int=1,signature={}):
	content=signature.duplicate(true)
	path=p if slot==1 else p+".slot"+str(slot)

func decode(p):
	if not FileAccess.file_exists(p): return null
	var file=FileAccess.open(p,FileAccess.READ)
	if not file or file.get_length()>8388608: return {"blocked":true}
	var j=JSON.new()
	if j.parse(file.get_as_text())!=OK: return null
	var pair=j.data
	if not pair is Array or pair.size()<2 or not pair[0] is String or pair[0].sha256_text()!=pair[1]: return null
	# A verified payload is evidence of an intentional write. An incompatible
	# or malformed envelope cannot be discarded as an interrupted file.
	if pair.size()!=2 or not LifePlanner.new().validate_source(pair[0],"save") or j.parse(pair[0])!=OK or not j.data is Dictionary: return {"blocked":true}
	var entry=envelope(j.data)
	return entry if entry!=null else {"blocked":true}

func envelope(d):
	var schema=d.get("schema")
	if not (schema is int or schema is float) or schema<0 or schema>4 or floor(schema)!=schema: return null
	var allowed=[["schema","opened"],["schema","flags"],["schema","flags","ticks","generation","position"]][mini(int(schema),2)].duplicate()
	if schema>=3: allowed.append("content")
	if schema==4:
		allowed.append("simulation")
		if story: allowed.append_array(["story","binding"])
	if d.size()!=allowed.size() or not d.has_all(allowed): return null
	if d.get("schema")==0 and d.get("opened") is Array:
		var migrated={}
		for key in d.opened:
			if not key is String or key.is_empty(): return null
			migrated[key]=true
		d={"schema":1,"flags":migrated}
	if not d.get("flags") is Dictionary or not WorldLedger.new().restore(d.flags): return null
	if d.get("schema")==1: return {"generation":0,"flags":d.flags,"ticks":0,"position":[]}
	if d.get("schema")!=2 and d.get("schema")!=3 and d.get("schema")!=4: return null
	for key in ["generation","ticks"]:
		var n=d.get(key)
		if not (n is float or n is int) or n<0 or n>9007199254740990 or floor(n)!=n:
			return null
	var a=d.get("position")
	if not a is Array or a.size() not in [0,3]: return null
	for n in a:
		if not (n is int or n is float) or not is_finite(n) or absf(n)>1000000: return null
	return d

const SUFFIXES=[".a",".b",".a.stage",".b.stage","",".tmp",".bak"]
const UNSAFE="Protected slot. F10 recovers a valid generation. Save to another slot."

func latest():
	var best=null
	for suffix in SUFFIXES:
		var entry=decode(path+suffix)
		if entry==null: continue
		if entry.has("blocked"): return entry
		if best!=null and entry.generation==best.generation:
			var other=best.duplicate()
			other.erase("source")
			if other!=entry: return {"blocked":true}
		if best==null or entry.generation>best.generation:
			best=entry
			best.source=suffix
	return best

func valid_position(a,data):
	if not simulation or not simulation.placement or a.is_empty(): return true
	if not data is Dictionary or not data.get("gates") is Dictionary: return false
	if not simulation.placement.allowed(Vector3(a[0],a[1],a[2]),data.gates):
		reason="Unsafe position. Shift+F10 rescues at spawn. Save to another slot."
		return false
	return true

func content_matches(saved):
	var expected=JSON.parse_string(JSON.stringify(content))
	if saved==expected: return true
	if simulation and simulation.inventory.prior_mod and expected.has("location"):
		expected.location=simulation.inventory.prior_mod
		if saved==expected:return true
	if not simulation or not simulation.inventory.old_location or not expected.has("location"): return false
	expected.location=simulation.inventory.old_location
	return saved==expected

func compatible(entry):
	if story and entry!=null and entry.get("schema")!=4: return false
	if entry!=null and entry.has("blocked"):
		reason=UNSAFE
		return false
	if entry==null or entry.get("schema",1)<3: return true
	if (entry.schema==4 and not simulation) or content.is_empty() or not content_matches(entry.get("content")):
		reason="Content changed - restore original packs or use another slot"
		return false
	if entry.schema==4:
		if story:
			if not story.candidate(entry.get("story"),entry.ticks) or not preload("res://life/sim.gd").discrete(entry.simulation) or entry.binding!=binding(entry):
				reason=UNSAFE
				return false
		var saved=entry.get("simulation")
		if not valid_position(entry.position,saved): return false
		if simulation.inventory.growth and (not story or not saved is Dictionary or not saved.get("rpg") is Dictionary or not simulation.valid_int(saved.get("tick"),0,9007199254740000) or not simulation.inventory.valid(saved.rpg,{},false,saved.tick) or not simulation.inventory.growth.consistent(saved.rpg,entry.story.log)):
			reason=UNSAFE
			return false
		if not saved is Dictionary or (simulation.region and saved.get("tick")!=entry.ticks) or not simulation.restore(saved,true) or (simulation.society and (not story or not simulation.society.consistent(saved.civic,entry.story.log))):
			reason=UNSAFE
			return false
	return true

func binding(entry):
	var sim=preload("res://life/sim.gd")
	return JSON.stringify(sim.integers([entry.story,entry.simulation,entry.ticks,entry.generation].duplicate(true))).sha256_text()

func save_state(ledger,ticks=0,position=null):
	reason="Write failed"
	var current=latest()
	if not compatible(current) or (current and current.generation>=9007199254740990) or not (ticks is int and ticks>=0 and ticks<=9007199254740990): return false
	var gen=1 if current==null else int(current.generation)+1
	var bank=".b" if current!=null and current.source.begins_with(".a") else ".a"
	var target=path+bank
	var stage=target+".stage"
	if position!=null and not position is Vector3: return false
	var pos=[] if position==null else [position.x,position.y,position.z]
	for n in pos:
		if not is_finite(n) or absf(n)>1000000: return false
	if simulation and not valid_position(pos,simulation.state): return false
	var data={"schema":2,"generation":gen,"flags":ledger.snapshot(),"ticks":ticks,"position":pos}
	if not content.is_empty():
		data.schema=3
		data.content=content
	if simulation:
		if (simulation.region and simulation.state.tick!=ticks) or not simulation.restore(simulation.state,true): return false
		data.schema=4
		data.simulation=simulation.state
		if story:
			data.story=story.snapshot()
			data.binding=binding(data)
	var payload=JSON.stringify(data,"",true,true)
	if not LifePlanner.new().validate_source(payload,"save"): return false
	var encoded=JSON.stringify([payload,payload.sha256_text()])
	if encoded.to_utf8_buffer().size()>8388608: return false
	var file=FileAccess.open(stage,FileAccess.WRITE)
	if not file: return false
	if fault=="partial":
		file.store_string("[")
		file.close()
		return false
	file.store_string(encoded)
	file.flush()
	var ok=file.get_error()==OK
	file.close()
	var check=decode(stage)
	if not ok or check==null or check.has("blocked") or not compatible(check) or check.generation!=gen or fault=="before_publish": return false
	if not SaveCommit.new().publish(stage,target):return false
	reason=""
	return true

func recover(ledger,rescue=false):
	# Explicit read-only salvage. Never rename, truncate or republish a bank.
	var candidates=[]
	for suffix in SUFFIXES:
		var entry=decode(path+suffix)
		if entry!=null and not entry.has("blocked"):
			entry.source=suffix
			candidates.append(entry)
	candidates.sort_custom(func(a,b): return a.generation>b.generation)
	for candidate in candidates:
		if rescue and simulation and simulation.placement:
			var p=simulation.placement.spawn
			candidate.position=[p.x,p.y,p.z]
		if activate(ledger,candidate): return true
	reason="No compatible generation"
	return false

func read_state(ledger):
	return activate(ledger,latest())

func activate(ledger,entry):
	if entry==null or not compatible(entry): return false
	if entry.get("schema")==4 and not simulation.restore(entry.get("simulation")):
		reason="Invalid settlement state"
		return false
	if not ledger.restore(entry.flags): return false
	if story:
		story.core=story.candidate(entry.story,entry.ticks)
		story.note=""
	restored_ticks=int(entry.ticks)
	has_position=entry.position.size()==3
	if has_position: restored_position=Vector3(entry.position[0],entry.position[1],entry.position[2])
	recovered_from=entry.source
	return true
