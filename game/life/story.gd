@tool
extends RefCounted
const Sim=preload("res://life/sim.gd")
const Records=preload("res://town/records.gd")
const KINDS=["Start","Stage","Setback","Ending","Reply","Visit"]
const TESTS=["Always","Skill","Attribute","Knows","Trust","Carrying","Completed"]
const MARKS=["Advance","Required","Optional"]
const EFFECTS=["Progress","Pay coins","Open road"]
const WHY=["Ready","Invalid input","Another stage","Already resolved","Out of reach","Condition unmet","Finish required objectives","Speaker lacks funds","World refused action"]
var sim
var draft
var ids=[]
var keys=[]
var kinds=[]
var matrix=[]
var core=StoryGraph.new()
var signature=""
var note=""

static func node(id,kind,x,y):
	return {"id":id,"kind":kind,"x":x,"y":y,"title":id.get_slice(":",1),"body":"","source":"","dest":"","who":"","test":0,"ref":"","threshold":0,"mark":0,"effect":0,"target":"","amount":0}

func catalog(source):
	sim=source
	keys=[]
	kinds=[]
	var inv=sim.inventory
	var groups=[sim.ids,sim.places,inv.schema.skills.keys(),inv.schema.attributes.keys(),inv.seed.stacks.keys(),sim.state.get("gates",{}).keys()]
	for k in groups.size():
		for key in groups[k]:
			keys.append(key)
			kinds.append(k)

func options(types):
	var values=[]
	for i in keys.size():
		if kinds[i] in types: values.append(keys[i])
	return values

static func shape(data,fields):
	return data is Dictionary and data.size()==fields.size() and data.has_all(fields)

static func read(path):
	if not FileAccess.file_exists(path): return null
	return Records.parse_source(FileAccess.get_file_as_string(path),"save")

func prepare(source,data):
	var next=get_script().new()
	var problem=next.build(source,data)
	if problem: return problem
	for field in ["sim","draft","keys","ids","kinds","matrix","core","signature"]:
		set(field,next.get(field))
	note=""
	return ""

func build(source,data):
	catalog(source)
	if data is Dictionary and (not data.get("nodes") is Array or data.nodes.size()>128): return "Use 1 to 128 nodes"
	if not shape(data,["schema","world","id","title","nodes"]) or data.schema!=1 or not Sim.discrete(data): return "Invalid adventure schema or integer"
	if not Sim.Sheets.key(data.id) or not data.world is String or not data.world.is_valid_identifier() or not data.title is String or not data.title.strip_edges() or data.title.length()>64: return "Check quest ID, world and title"
	if not data.nodes is Array or not data.nodes or data.nodes.size()>128: return "Use 1 to 128 nodes"
	var d=Sim.integers(data.duplicate(true))
	ids=[]
	matrix=[]
	var topics=[]
	for n in d.nodes:
		if not shape(n,node("a:b",0,0,0).keys()) or not Sim.Sheets.key(n.id) or n.id in ids or n.id==d.id or n.id in keys or n.id.get_slice(":",0)!=d.id.get_slice(":",0): return "Duplicate or invalid node ID"
		ids.append(n.id)
		for k in ["title","body","source","dest","who","ref","target"]:
			if not n[k] is String or n[k].length()>(320 if k=="body" else 96): return "Check "+k+" at "+n.id
		if not n.title.strip_edges(): return "Name "+n.id
		for k in ["kind","test","mark","effect","amount","threshold","x","y"]:
			if not n[k] is int or n[k]<0 or n[k]>16000: return "Invalid "+k+" at "+n.id
		if n.kind>=KINDS.size() or n.test>=TESTS.size() or n.mark>=MARKS.size() or n.effect>=EFFECTS.size(): return "Invalid enum at "+n.id
	for n in d.nodes:
		if sim.rules.has("journey") and n.effect!=0: return "This legacy road supports progress only"
		var check=ids if n.test==6 else keys
		for k in ["source","dest","who","ref","target"]:
			var pool=check if k=="ref" else (ids if k in ["source","dest"] else keys)
			if n[k] and n[k] not in pool: return "Missing "+k+" at "+n.id
		var topic=n.title.strip_edges().to_lower()
		if topic not in topics: topics.append(topic)
		matrix.append([n.kind,ids.find(n.source),ids.find(n.dest),keys.find(n.who),n.test,check.find(n.ref),n.threshold,n.mark,n.effect,keys.find(n.target),n.amount,topics.find(topic) if n.kind>=4 else -1])
	var error=core.compile_graph(kinds,matrix,sim.rules.has("network"))
	if error>0: return "Check ports, condition and effect at "+ids[error-1]
	if error: return ["","Invalid graph bounds","Need one start and an ending","Conflicting topic or visit","Unreachable node or no path to ending"][-error]
	draft=d
	var logical=d.duplicate(true)
	for item in logical.nodes:
		item.erase("x")
		item.erase("y")
	signature=JSON.stringify([logical,keys]).sha256_text()
	return ""

func rows():
	return draft.nodes

func stage():
	return rows()[core.stage()]

func done(id):
	return core.journal().any(func(e): return ids[e[0]]==id)

func point(key):
	if key in sim.ids: return sim.position(key)
	var p=sim.state.sites[key].pos
	return Vector3(p[0]*.01,0,p[1]*.01)

func value(n):
	match n.test:
		1,2: return sim.state.rpg.actors.player.stats[n.ref]
		3: return int(n.ref in sim.state.people[n.who].known)
		4: return sim.state.people[n.who].trust.get(n.ref,0)
		5:
			var stack=sim.state.rpg.stacks.get(n.ref,{})
			return stack.count if stack.get("bag")=="player" else 0
	return 0

func post(effect,target,amount):
	match effect:
		0: return true
		1: return sim.inventory.reward(keys[target],amount)
		2: return sim.state.gates[keys[target]] or sim.road_command(keys[target])
	return false

func attempt(id,where,apply=false):
	var i=ids.find(id)
	if i<0 or not where is Vector3 or not where.is_finite(): return WHY[1]
	var n=rows()[i]
	if n.kind<4: return WHY[1]
	var observed=value(n)
	var distance=ceili(minf(999999,where.distance_to(point(n.who))*100))
	var funds=sim.state.people[n.who].cash if n.kind==4 else 0
	var result=core.attempt([i,observed,distance,funds,1],sim.state.tick,post if apply else Callable())
	if result==5:
		return TESTS[n.test]+" "+n.ref+"   "+str(observed)+" / "+str(n.threshold)
	if result==0 and apply: note=n.body
	return WHY[result]

func trigger(where):
	for n in rows():
		if n.kind==5 and n.source==stage().id and not done(n.id) and attempt(n.id,where,true)=="Ready": return n
	return null

func choices(speaker):
	return rows().filter(func(n): return n.kind==4 and n.source==stage().id and n.who==speaker and not done(n.id))

func journal(display=Callable()):
	var text=draft.title+"   /   "+KINDS[stage().kind]+"\n"+stage().title+"\n"+stage().body+"\n"
	for n in rows():
		if n.source==stage().id and n.mark:
			text+=("\n[+] " if done(n.id) else "\n[ ] ")+MARKS[n.mark]+"   "+n.title+"   /   "+(display.call(n.who) if display.is_valid() else n.who)
	text+="\n\nHistory"
	for e in core.journal():
		var n=rows()[e[0]]
		text+="\n"+(display.call(n.who) if display.is_valid() else n.who)+"   /   "+n.title+"\n"+n.body
	return text

func snapshot():
	var log=[]
	for e in core.journal(): log.append([ids[e[0]],e[1],e[2]])
	return {"version":1,"graph":signature,"log":log,"stage":stage().id}

func candidate(data,tick):
	if not shape(data,["version","graph","log","stage"]) or data.version!=1 or data.graph!=signature or not data.log is Array or data.log.size()>128 or not Sim.discrete(data): return null
	var entries=[]
	for row in data.log:
		if not row is Array or row.size()!=3 or not row[0] in ids: return null
		entries.append([ids.find(row[0]),row[1],row[2]])
	var machine=StoryGraph.new()
	if machine.compile_graph(kinds,matrix,sim.rules.has("network")) or not machine.resume(Sim.integers(entries),int(tick)): return null
	return machine if ids[machine.stage()]==data.stage else null
