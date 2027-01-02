@tool
extends RefCounted
const Sim=preload("res://life/sim.gd")
const Records=preload("res://town/records.gd")
const KINDS=["Start","Stage","Setback","Ending","Reply","Visit","Chat"]
const TESTS=["Always","Skill","Attribute","Knows","Trust","Carrying","Completed","Incapacitated"]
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
var exact_legacy=""
var note=""
var problems=[]
var scopes=[]
var possession={}

static func node(id,kind,x,y):
	return {"id":id,"kind":kind,"x":x,"y":y,"title":id.get_slice(":",1),"body":"","source":"","dest":"","who":"","test":0,"ref":"","threshold":0,"mark":0,"effect":0,"target":"","amount":0}

func catalog(source):
	sim=source
	keys=[]
	kinds=[]
	var inv=sim.inventory
	var groups=[sim.ids,sim.places,inv.schema.skills.keys(),inv.schema.attributes.keys(),inv.seed.stacks.keys(),sim.state.get("gates",{}).keys()]
	for id in inv.declared_items:
		if id not in groups[4]: groups[4].append(id)
	for name in inv.custom:
		var group=groups[2 if inv.custom[name][1]==1 else 3]
		if name not in group: group.append(name)
	for k in groups.size():
		for key in groups[k]:
			keys.append(key)
			kinds.append(k)

func options(types):
	if types==[4]:
		var inv=sim.inventory
		return inv.seed.stacks.keys().filter(func(uid):return inv.item_reference(uid)==uid)+inv.fungible()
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
	problems=next.problems
	if problem: return problem
	for field in ["sim","draft","keys","ids","kinds","matrix","core","signature","exact_legacy","scopes","possession"]:
		set(field,next.get(field))
	note=""
	return ""

func build(source,data):
	catalog(source)
	if data is Dictionary and (not data.get("nodes") is Array or data.nodes.size()>128): return "Use 1 to 128 nodes"
	if not data is Dictionary or (data.get("schema")!=1 and data.get("schema")!=2): return "Unknown story version"
	var fields=["schema","world","id","title","nodes"]
	if data.schema==2: fields.append("quests")
	if not shape(data,fields) or not Sim.discrete(data): return "Invalid adventure schema or integer"
	if not Sim.Sheets.key(data.id) or not data.world is String or not data.world.is_valid_identifier() or not data.title is String or not data.title.strip_edges() or data.title.length()>64: return "Check quest ID, world and title"
	if not data.nodes is Array or not data.nodes or data.nodes.size()>128: return "Use 1 to 128 nodes"
	var d=Sim.integers(data.duplicate(true))
	ids=[]
	matrix=[]
	var topics=[]
	scopes=[d.id.get_slice(":",0)]
	if d.schema==2:
		if not d.quests is Array or not d.quests or d.quests.size()>7: return "Choose 1 to 7 additional quests"
		for quest in d.quests:
			if not shape(quest,["id","title"]) or not Sim.Sheets.key(quest.id) or not quest.id.ends_with(":quest") or not quest.title is String or not quest.title.strip_edges() or quest.title.length()>64: return "Invalid quest record"
			var prefix=quest.id.get_slice(":",0)
			if prefix in scopes: return "Duplicate quest "+quest.id
			scopes.append(prefix)
	for n in d.nodes:
		if not shape(n,node("a:b",0,0,0).keys()) or not Sim.Sheets.key(n.id) or n.id in ids or n.id==d.id or n.id in keys or n.id.get_slice(":",0) not in scopes or n.id.ends_with(":quest"): return "Duplicate or invalid node ID"
		ids.append(n.id)
		for k in ["title","body","source","dest","who","ref","target"]:
			if not n[k] is String or n[k].length()>(320 if k=="body" else 96): return "Check "+k+" at "+n.id
		if not n.title.strip_edges(): return "Name "+n.id
		for k in ["kind","test","mark","effect","amount","threshold","x","y"]:
			if not n[k] is int or n[k]<0 or n[k]>16000: return "Invalid "+k+" at "+n.id
		if n.kind>=KINDS.size() or n.test>=TESTS.size() or n.mark>=MARKS.size() or n.effect>=EFFECTS.size(): return "Invalid enum at "+n.id
	for n in d.nodes:
		if sim.rules.has("journey") and n.effect!=0: return "This legacy road supports progress only"
		if n.test in [1,2] and n.ref.contains(":"):
			var name=sim.inventory.stat_name(n.ref)
			if not name: return "Missing ref at "+n.id
			n.ref=name
		if n.test==5: possession[n.id]=sim.inventory.item_reference(n.ref)
		if n.test==5 and n.ref not in keys and n.ref in sim.inventory.fungible():
			keys.append(n.ref)
			kinds.append(4)
		var check=ids if n.test==6 else keys
		for k in ["source","dest","who","ref","target"]:
			var pool=check if k=="ref" else (ids if k in ["source","dest"] else keys)
			if n[k] and n[k] not in pool: return "Missing "+k+" at "+n.id
		var topic=n.title.strip_edges().to_lower()
		if topic not in topics: topics.append(topic)
		if n.id in sim.readings and n.kind!=5:return "Bind a Visit objective / "+n.id
		matrix.append([7 if n.id in sim.readings else n.kind,ids.find(n.source),ids.find(n.dest),keys.find(n.who),n.test,check.find(n.ref),n.threshold,n.mark,n.effect,keys.find(n.target),n.amount,topics.find(topic) if n.kind>=4 else -1,scopes.find(n.id.get_slice(":",0))])
	var error=core.compile_graph(kinds,matrix,sim.rules.has("network"))
	problems=core.issues().map(func(i): return ids[i])
	if not error and core.stages().size()!=scopes.size(): return "Each quest needs a Start"
	if error in [-4,-6]:
		var links=[]
		for n in d.nodes:
			if n.id in problems and n.test==6:
				links.append(n.id+" needs "+n.ref)
				var other=d.nodes[ids.find(n.ref)]
				if n.mark==1 and n.source==other.source and other.mark==0: links.append(n.ref+" requires "+n.id)
		if error==-6:
			for n in d.nodes:
				if n.id in problems and n.test==6 and not n.ref in problems: problems.append(n.ref)
			return "Trapped history / "+", ".join(problems)+" / "+" / ".join(links)
		return "Blocked path / "+(" / ".join(links) if links else ", ".join(problems))
	if error==-3: return "Conflicting branches / "+", ".join(problems)
	if error>0: problems=[ids[error-1]]
	if error>0: return "Check ports, condition and effect at "+ids[error-1]
	if error: return ["","Invalid graph bounds","Need one start and an ending","Conflicting topic or visit","Unreachable node or no path to ending","Validation budget exceeded. Split independent branches."][-error]
	draft=d
	var logical=d.duplicate(true)
	for item in logical.nodes:
		item.erase("x")
		item.erase("y")
	exact_legacy=JSON.stringify([logical,keys]).sha256_text()
	var rules=preload("res://life/graph_identity.gd").digest(d,keys)
	# Keep the original wire ID for verified equivalent publications only.
	signature=preload("res://life/compat11c.gd").GRAPHS.get(sim.publication+"/"+rules,rules)
	return ""

func rows():
	return draft.nodes

func stage():
	return rows()[core.stage()]

func stages():
	return core.stages().map(func(i): return rows()[i].id)

func active(n):
	return n.kind==6 or n.source in stages()

func done(id):
	return core.journal().any(func(e): return ids[e[0]]==id)

func point(key):
	return sim.point(key)

func value(n):
	match n.test:
		1,2: return sim.inventory.effective("player")[n.ref]
		3: return int(sim.knows(n.who,n.ref))
		4: return sim.state.people[n.who].trust.get(n.ref,0)
		7:return int(sim.melee!=null and sim.melee.down(sim,n.ref))
		5:
			return sim.inventory.quantity("player",possession[n.id])
	return 0

func post(effect,target,amount):
	match effect:
		0: return true
		1: return sim.inventory.reward(keys[target],amount)
		2: return sim.state.gates[keys[target]] or sim.road_command(keys[target])
	return false

static func origin(record):
	return Vector3(record.at[0],record.at[1],record.at[2])*.01

func nearest(where):
	var found=null
	var distance=2.20001
	for item in sim.readings.values():
		var d=where.distance_to(origin(item))
		if d<distance and sim.placement.reaches(where,origin(item),sim.state.gates):
			found=item
			distance=d
	return found

func access(item,where):
	if sim.melee and sim.melee.down(sim,"player"):return "Incapacitated"
	if where.distance_to(origin(item))>2.2 or not sim.placement.reaches(where,origin(item),sim.state.gates):return "Move closer with a clear view"
	if item.link and not done(item.link):return "Locked / "+rows()[ids.find(item.link)].title
	return ""

func attempt(id,where,apply=false,object_id=""):
	var i=ids.find(id)
	if i<0 or not where is Vector3 or not where.is_finite(): return WHY[1]
	var n=rows()[i]
	if n.kind<4: return WHY[1]
	var item=sim.readings.get(id)
	if item:
		if item.id!=object_id:return "Read "+item.label
		var issue=access(item,where)
		if issue:return issue
	elif object_id:return WHY[1]
	if sim.society and not sim.society.allowed(n.id): return "Faction requirement"
	var inv=sim.inventory
	var use=inv.growth and id in inv.growth.subjects
	if use and not inv.growth._perform(inv,n,false): return "Advancement requirement or cost"
	var observed=value(n)
	var distance=ceili(minf(999999,where.distance_to(origin(item) if item else point(n.who))*100))
	var funds=sim.state.people[n.who].cash if n.kind==4 else 0
	var handler=post
	if sim.society and id in sim.society.subjects:
		handler=func(_effect,_target,_amount):return sim.society.reply(id)
	if use and n.kind!=6 and n.effect==0 and not (sim.society and id in sim.society.subjects):
		handler=func(_effect,_target,_amount):return inv.growth._perform(inv,n,true)
	var result=core.attempt([i,observed,distance,funds,1]+([1] if item else []),sim.state.tick,handler if apply else Callable())
	if result==5:
		return TESTS[n.test]+" "+inv.display(n.ref)+"   "+str(observed)+" / "+str(n.threshold)
	if result==0 and apply:
		if use and n.kind==6 and not inv.growth._perform(inv,n,true): return WHY[8]
		note=n.body
	return WHY[result]

func trigger(where):
	for n in rows():
		if n.kind==5 and not n.id in sim.readings and active(n) and not done(n.id) and attempt(n.id,where,true)=="Ready": return n
	return null

func choices(speaker):
	return rows().filter(func(n): return n.kind in [4,6] and active(n) and n.who==speaker and not done(n.id) and (not sim.society or sim.society.allowed(n.id)) and (draft.schema==1 and not sim.inventory.growth or attempt(n.id,point(speaker))=="Ready"))

func journal(display=Callable()):
	var text=""
	for i in scopes.size():
		var current=rows()[core.stages()[i]]
		if current.kind==0 and draft.schema==2: continue
		var title=draft.title if i==0 else draft.quests[i-1].title
		text+=("\n\n" if text else "")+title+"   /   "+KINDS[current.kind]+"\n"+current.title+"\n"+current.body
		for n in rows():
			if n.source==current.id and n.mark:
				text+=("\n[+] " if done(n.id) else "\n[ ] ")+MARKS[n.mark]+"   "+n.title+"   /   "+(display.call(n.who) if display.is_valid() else n.who)
	if not text: text="No leads yet. Approach a resident and press Q."
	text+="\n\nHistory"
	for e in core.journal():
		var n=rows()[e[0]]
		text+="\n"+(display.call(n.who) if display.is_valid() else n.who)+"   /   "+n.title+"\n"+n.body
	if sim.inventory.growth: text+="\n\n"+sim.inventory.growth.describe(sim.state.rpg)
	return text+(sim.society.describe() if sim.society else "")

func snapshot():
	var log=[]
	for e in core.journal(): log.append([ids[e[0]],e[1],e[2]])
	return {"version":draft.schema,"graph":signature,"log":log,"stage":stage().id if draft.schema==1 else stages()}

func candidate(data,tick):
	if not shape(data,["version","graph","log","stage"]) or data.version!=draft.schema or data.graph not in [signature,exact_legacy] or not data.log is Array or data.log.size()>128 or not Sim.discrete(data): return null
	var entries=[]
	for row in data.log:
		if not row is Array or row.size()!=3 or not row[0] in ids: return null
		entries.append([ids.find(row[0]),row[1],row[2]])
	var machine=StoryGraph.new()
	if machine.compile_graph(kinds,matrix,sim.rules.has("network")) or not machine.resume(Sim.integers(entries),int(tick)): return null
	var expected=ids[machine.stage()] if draft.schema==1 else machine.stages().map(func(i): return ids[i])
	return machine if expected==data.stage else null
