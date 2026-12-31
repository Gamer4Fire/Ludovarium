@tool
extends RefCounted
const Sim=preload("res://life/sim.gd")
const LABELS=["Attribute","Skill","Resource pool","Derived term","Level curve","Level cap","Points per level","XP reward","Perk","Perk bonus","Requirement","Practice","Training","Resource cost","Stat cap","Learn perk","Derived value"]
const LOW=[0,0,1,-100,1,1,0,1,0,1,1,1,1,1,1,1,-100000]
const HIGH=[1000,1000,1000000,100,1000000,1000,1000,1000000,1000000,1000,1000,1000,1000000,1000000,1000,1,1000000]
const LEFT=[[],[],[],[2,7],[3],[3],[3],[5],[],[4],[4,5,6],[6],[6],[6],[0,1],[6],[]]
const RIGHT=[[],[],[],[0,1],[],[],[],[3],[],[0,1],[0,1,3,4],[1],[1],[7],[],[4],[]]
const DEFS={0:0,1:1,2:7,4:3,8:4,16:2}
var source
var keys=[]
var types=[]
var labels={}
var names={}
var initial={}
var rules=[]
var core=GrowthRules.new()
var subjects={}
var curve=""
var offset=0
var gear_bonus={}

func add(key,tag,label):
	keys.append(key)
	types.append(tag)
	labels[key]=label
	if tag in [0,1,2,7]: names[key]=key.get_slice(":",1)

func index(sim,nodes):
	var sheet=sim.inventory
	for key in sheet.seed.actors.player.stats:
		add("sheet:"+key,1 if key in sheet.schema.skills else 0,key)
		initial["sheet:"+key]=sheet.seed.actors.player.stats[key]
	for key in sheet.schema.derived:
		add("sheet:"+key,7 if key in sheet.schema.pools else 2,key)
	for n in nodes:
		if n.kind in [4,5,6]: add(n.id,6 if n.kind==6 else 5,n.title)

func setup(sim,nodes,data):
	if not data is Dictionary or data.size()!=2 or data.get("version")!=1 or not data.get("rows") is Array or not data.rows or data.rows.size()>128 or not Sim.discrete(data): return "Expected 1–128 progression rules v1"
	source=Sim.integers(data.duplicate(true))
	index(sim,nodes)
	var inv=sim.inventory
	var sheet=inv.schema
	for key in initial:
		var i=keys.find(key)
		rules.append([types[i],i,i,initial[key]])
	for name in sheet.derived:
		var i=keys.find("sheet:"+name)
		var formula=sheet.derived[name]
		rules.append([2 if types[i]==7 else 16,i,i,int(formula.base)])
		for stat in formula.terms: rules.append([3,i,keys.find("sheet:"+stat),int(formula.terms[stat])])
	offset=rules.size()
	for r in source.rows:
		if not r is Array or r.size()!=4 or not r[0] is int or r[0]<0 or r[0]>=LABELS.size() or not r[1] is String or not r[2] is String or not r[3] is int: return "Malformed advancement row "+str(r)
		var k=r[0]
		if r[3]<LOW[k] or r[3]>HIGH[k]: return LABELS[k]+" out of range / "+r[1]
		if k in DEFS:
			if not Sim.Sheets.key(r[1]) or r[1] in keys or r[1].begins_with("sheet:") or not r[2].strip_edges() or r[2].length()>48: return "Invalid or duplicate permanent ID / "+r[1]
			if r[1] in inv.bags or r[1] in inv.definitions or r[1] in inv.seed.stacks or (sim.society and r[1] in sim.society.keys) or nodes.any(func(n):return n.id==r[1]): return "Progression ID already in use / "+r[1]
			if k in [0,1,2,16] and r[1].get_slice(":",1) in names.values(): return "Duplicate sheet name / "+r[1]
			add(r[1],DEFS[k],r[2])
			if k==4: curve=r[1]
			if k<2: initial[r[1]]=r[3]
	for r in source.rows:
		var k=r[0]
		var a=keys.find(r[1])
		var b=a if k in DEFS or k in [5,6,14] else keys.find(r[2])
		if a<0 or b<0 or (k in [5,6,14] and r[1]!=r[2]) or (k not in DEFS and not types[a] in LEFT[k]): return LABELS[k]+" invalid reference / "+str(r)
		if types[a] in [5,6]:
			var n=nodes.filter(func(x):return x.id==r[1])[0]
			if k==7 and (n.effect!=0 or (sim.society and n.id in sim.society.subjects)): return "Use a dedicated progress reply for XP / "+n.id
			subjects[n.id]=[n.who,n.kind]
		rules.append([k,a,b,r[3]])
	var issue=core.setup(types,rules)
	if issue>offset: return "Invalid or unreachable "+str(source.rows[issue-offset-1])+" / check duplicate, cap, prerequisite or cycle"
	if issue: return str({-2:"Starting value exceeds stat cap",-3:"Choose one cost for a practice, lesson or perk topic",-4:"Perk costs more than all level points",-6:"Derived pool can leave 1–1000000"}.get(issue,"Invalid advancement definitions / "+str(issue)))
	var zero=[]
	zero.resize(rules.size())
	zero.fill(0)
	var v=core.evaluate(zero,-1)
	if not v: return "Invalid initial progression"
	for r in source.rows:
		if r[0] in [2,16]:
			sheet.derived[names[r[1]]]={"base":r[3],"terms":{}}
			if r[0]==2: sheet.pools.append(names[r[1]])
	for r in source.rows:
		if r[0]==3: sheet.derived[names[r[1]]].terms[names[r[2]]]=r[3]
		if r[0] in [0,1]:
			sheet["attributes" if r[0]==0 else "skills"][names[r[1]]]=r[3]
			for actor in inv.seed.actors.values(): actor.stats[names[r[1]]]=r[3]
	for actor in inv.seed.actors.values():
		var derived=inv.derive(actor.stats)
		for name in sheet.pools:
			if derived[name]<1 or derived[name]>1000000: return "Invalid pool for resident / "+name
			actor.current[name]=derived[name]
	inv.seed.progress={"version":1,"counts":zero}
	inv.state.rpg=inv.seed.duplicate(true)
	return ""

func evaluate(r):
	var p=r.get("progress")
	if not p is Dictionary or p.size()!=2 or p.get("version")!=1 or not p.get("counts") is Array or p.counts.size()!=rules.size() or p.counts.any(func(n):return not Sim.valid_int(n,0,1000000)): return {}
	var v=core.evaluate(Sim.integers(p.counts.duplicate()),-1)
	if not v: return {}
	for key in initial:
		if r.actors.player.stats[names[key]]!=v.values[keys.find(key)]: return {}
	return v

func consistent(r,log):
	for i in rules.size():
		if rules[i][0]==7 and r.progress.counts[i]!=int(log.any(func(e):return e[0]==keys[rules[i][1]])): return false
	return true

func _perform(inv,n,apply):
	var r=inv.state.rpg
	if not n.id in subjects or subjects[n.id]!=[n.who,n.kind] or not n.who in inv.bags: return false
	var observed=[]
	if inv.equipment:
		for key in keys: observed.append(inv.effective("player").get(names.get(key,""),0))
	var v=core.evaluate(r.progress.counts,keys.find(n.id),observed)
	if not v: return false
	var actor=r.actors.player
	var pool=names[keys[v.pool]] if v.pool>=0 else ""
	if pool and actor.current[pool]<v.drain: return false
	if v.fee>r.wallet or (v.fee and inv.balance(n.who,"cash")>1000000-v.fee): return false
	var view={}
	if inv.equipment:
		var candidate=r.duplicate(true)
		for key in initial: candidate.actors.player.stats[names[key]]=v.values[keys.find(key)]
		var previous=inv.equipment.views.player
		view=inv.equipment.project(candidate,"player",previous.get("temporary",[]))
		if view and inv.effects:
			view.temporary=previous.temporary
			view.due=previous.due
		if not view: return false
	if not apply: return true
	if v.fee and not inv._exchange([["player",n.who,"cash",v.fee]]): return false
	if pool: actor.current[pool]-=v.drain
	for key in initial: actor.stats[names[key]]=v.values[keys.find(key)]
	for key in names:
		if names[key] in actor.current: actor.current[names[key]]=mini(actor.current[names[key]],view.maxima[names[key]] if view else v.values[keys.find(key)])
	if view: inv.equipment.views.player=view
	r.progress.counts=v.counts
	return true

func describe(r,brief=false):
	var v=evaluate(r)
	if not v: return "Invalid advancement"
	var text=""
	if curve: text+="Level %d   XP %d   Points %d  "%[v.values[keys.find(curve)],v.xp,v.points]
	for i in keys.size():
		var k=keys[i]
		if types[i]==4 and v.values[i]: text+=labels[k]+"  "
		if not brief and types[i] in [0,1,2,7]: text+=labels[k]+" "+(str(r.actors.player.current[names[k]])+"/" if types[i]==7 else "")+str(v.values[i])+"  "
	return text

# Optimistic upper bounds for this specific quest history. Treat funds and encounter timing as unknown.
func constraints(nodes,done,reasons):
	var top=initial.duplicate()
	var caps={}
	var xp=0
	var step=1
	var limit=10
	var points=1
	var needs={}
	for r in source.rows:
		match r[0]:
			4: step=r[3]
			5: limit=r[3]
			6: points=r[3]
			7:
				if r[1] in done: xp+=r[3]
			10:
				if not r[1] in needs: needs[r[1]]=[]
				needs[r[1]].append(r)
			14: caps[r[1]]=r[3]
	for key in gear_bonus: top[key]=mini(caps.get(key,1000),top[key]+gear_bonus[key])
	var earned=mini(limit-1,int(xp/step)) if curve else 0
	if curve: top[curve]=earned+1
	var costs={}
	for r in source.rows:
		if r[0]==8: costs[r[1]]=r[3]
	# Count shared prerequisites once, even in a diamond. Ignore possible future spending.
	var required={}
	for k in needs.keys()+costs.keys():
		var closure={}
		var pending=[k]
		while pending:
			var next=pending.pop_back()
			if next in closure: continue
			closure[next]=true
			for r in needs.get(next,[]):
				if r[2] in costs: pending.append(r[2])
		var total=0
		for perk in closure: total+=costs.get(perk,0)
		required[k]=total
	var ready=func(key):return needs.get(key,[]).all(func(r):return top.get(r[2],0)>=r[3])
	for i in source.rows.size():
		var changed=false
		for r in source.rows:
			if r[0] not in [11,12,15] or r[1] in reasons or not ready.call(r[1]): continue
			if r[0]==15:
				if r[2] in top or not ready.call(r[2]) or required[r[2]]>earned*points: continue
				top[r[2]]=1
				changed=true
				for m in source.rows:
					if m[0]==9 and m[1]==r[2]: top[m[2]]=mini(caps.get(m[2],1000),top[m[2]]+m[3])
			elif top[r[2]]<caps.get(r[2],1000):
				top[r[2]]=caps.get(r[2],1000)
				changed=true
		if not changed: break
	for r in source.rows:
		if r[0]==15 and required[r[2]]>earned*points:
			reasons[r[1]]=r[2]+" needs "+str(required[r[2]])+" advancement points including prerequisites"
	for key in needs:
		if required[key]>earned*points: reasons[key]="needs "+str(required[key])+" advancement points including prerequisites"
		for r in needs[key]:
			if top.get(r[2],0)<r[3]: reasons[key]=reasons.get(key,"")+" needs "+r[2]+" ≥ "+str(r[3])+" before advancement"
	for n in nodes:
		if n.test in [1,2] and top.get(names.find_key(n.ref),1000)<n.threshold: reasons[n.id]="unreachable "+n.ref+" ≥ "+str(n.threshold)
