@tool
extends RefCounted
const Sim=preload("res://life/sim.gd")
const LABELS=["Faction / ranks","Membership","Relation","Local standing","Wider reputation","Access rank","Witness radius (m)","Report penalty","Reply requires rank","Reply requires local","Reply requires wider","Reply knows theft","Quest grants rank","Quest reputation","Service minimum local"]
const LOW=[1,1,-100,-100,-100,1,1,-100,1,-100,-100,0,1,-100,-100]
const HIGH=[12,12,100,100,100,12,30,-1,12,100,100,1,12,100,100]
const LEFT=[[6],[0,1],[6],[6],[6],[2,3],[2],[1],[4,5],[4,5],[4,5],[4,5],[4],[4],[3]]
const RIGHT=[[6],[6],[6],[6],[6],[6],[1],[1],[6],[6],[6],[1],[6],[6],[6]]
var keys=["player"]
var types=[0]
var rules=[]
var subjects={}
var observers={}
var recipients={}
var properties={}
var labels={}
var core=CivicRules.new()
var view={}
var state
var source

func index(sim,nodes):
	labels.player="Player"
	for k in sim.ids:
		keys.append(k)
		types.append(1)
	for k in sim.places:
		var s=sim.state.sites[k]
		if s.protected or s.kind not in ["pantry","shop"]: continue
		keys.append(k)
		types.append(2 if s.kind=="pantry" else 3)
	for n in nodes:
		if n.kind not in [4,6]: continue
		keys.append(n.id)
		types.append(4 if n.kind==4 else 5)
		labels[n.id]=n.title

func setup(sim,nodes,data):
	if not data is Dictionary or data.size()!=2 or data.get("version")!=1 or not data.get("rows") is Array or data.rows.size()>256 or not Sim.discrete(data): return "Expected faction rules v1, maximum 256 rows"
	index(sim,nodes)
	source=Sim.integers(data.duplicate(true))
	for r in source.rows:
		if not r is Array or r.size()!=4 or not r[0] is int or r[0]<0 or r[0]>=LABELS.size() or not r[1] is String or not r[2] is String or not r[3] is int: return "Check faction rule types"
		if r[0]==0:
			if r[1] in keys or not Sim.Sheets.key(r[1]) or r[1].length()>64 or not r[2].strip_edges() or r[2].length()>48: return "Invalid faction name or duplicate ID "+r[1]
			keys.append(r[1])
			types.append(6)
			labels[r[1]]=r[2]
	for r in source.rows:
		var a=keys.find(r[1])
		var b=a if r[0]==0 else keys.find(r[2])
		if a<0 or b<0 or r[3]<LOW[r[0]] or r[3]>HIGH[r[0]]: return LABELS[r[0]]+" / invalid value or reference "+r[1]+" → "+r[2]
		if r[0] in [8,9,10,11,12,13]:
			var n=nodes.filter(func(v):return v.id==r[1])
			if not n or n[0].effect!=0: return "Choose a progress reply or chat / "+r[1]
			subjects[r[1]]=true
		if r[0]==5 and types[a]==2:
			if not sim.state.sites[r[1]].owner: return "Taking requires owned property"
			properties[r[1]]=true
		if r[0]==11 and nodes.filter(func(n):return n.id==r[1])[0].who!=r[2]: return "Evidence predicates must use the speaker's own knowledge"
		if r[0]==6: observers[r[1]]=r
		if r[0]==7: recipients[r[1]]=r[2]
		rules.append([r[0],a,b,r[3]])
	view=core.evaluate(types,rules,[],0)
	if view.error>0: return "Conflict or invalid rank / row %d %s"%[view.error,str(source.rows[view.error-1])]
	if view.error: return str({-2:"Witness needs a property access rule",-3:"Conflicting membership in hostile factions"}.get(view.error,"Invalid or missing faction definition"))
	state=sim.state
	state.civic=[]
	return ""

func allowed(key):
	return not key in keys or view.access[keys.find(key)]

func review(log,tick):
	if not log is Array or log.size()>256 or not Sim.discrete(log): return {}
	var result=core.evaluate(types,rules,Sim.integers(log.duplicate(true)),int(tick))
	return result if result.error==0 else {}

func bind(data,result):
	state=data
	view=result

func consistent(log,journal):
	var choices=[]
	for e in log:
		if e[0]==3: choices.append([keys[int(e[1])],int(e[3])])
	var expected=[]
	for row in journal:
		if row[0] in subjects: expected.append([row[0],int(row[1])])
	return choices==expected

func _post(action,a,b,transfer=Callable()):
	if state.civic.size()>=256: return false
	var log=state.civic.duplicate()
	log.append([action,a,b,state.tick])
	var result=review(log,state.tick)
	if not result or (not transfer.is_null() and not transfer.call()): return false
	state.civic=log
	view=result
	return true

func reply(key):
	return _post(3,keys.find(key),0)

func take(sim,key,where,illegal):
	if not key in properties or not where is Vector3 or not where.is_finite(): return false
	var site=state.sites[key]
	var anchor=sim.nav.layers.physical(sim.nav.tile(site.pos)) if sim.nav.layers else Vector3(site.pos[0]*.01,0,site.pos[1]*.01)
	if not site.open or site.protected or key in state.leases or where.distance_to(anchor)>1.6 or not sim.placement.sees(where,anchor,state.gates): return false
	var observer=0
	if illegal and key in observers:
		var rule=observers[key]
		var p=sim.position(rule[2])
		if p.distance_to(where)<=rule[3] and sim.placement.sees(p,where,state.gates): observer=keys.find(rule[2])
	return _post(1 if illegal else 0,keys.find(key),observer,func():return sim.inventory._exchange([[key,"player","food",1]]))

func report(who):
	if not who in recipients: return false
	for i in state.civic.size():
		var event=state.civic[i]
		if event[0]==1 and event[2]==keys.find(who) and _post(2,i+1,keys.find(recipients[who])): return true
	return false

func describe():
	var result="\n\nAffiliations"
	for r in view.standings:
		result+="\n%s   Rank %d   Local %d   Wider %d"%[labels[keys[r[0]]],r[1],r[2],r[3]]
	for e in view.known: result+="\n%s knows incident %d"%[keys[e[0]],e[1]]
	return result
