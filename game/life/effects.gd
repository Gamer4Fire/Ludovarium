@tool
extends RefCounted
const Sim=preload("res://life/sim.gd")
const Sheets=preload("res://life/sheets.gd")
const POLICIES=["Stack","Refresh per source","Exclusive"]
const TRIGGERS=["Action","Carried item","Exposure at site"]
const KINDS=["Category","Resistance","Resource","Stat"]
var core=EffectRules.new()
var people=[]
var stats=[]
var pools=[]
var categories=[]
var ids=[]
var rules=[]
var guards=[]
var names={}
var labels={}
var origins=[]
var sources=[]
var pool_names=[]
var stat_names=[]
var sites=[]
var items=[]

func collect(inv):
	people=inv.seed.actors.keys()
	people.sort()
	stats=inv.equipment.fields.duplicate() if inv.equipment else inv.seed.actors.player.stats.keys()
	pools=inv.schema.pools.duplicate()
	for pair in [[stats,stat_names],[pools,pool_names]]:
		for key in pair[0]:
			var id=inv.growth.names.find_key(key) if inv.growth else null
			if not id: id="sheet:"+key
			pair[1].append(id)
			names[id]=inv.display(key)
	for key in inv.state.sites: sites.append(key)
	for uid in inv.seed.stacks:
		items.append(uid)
		names[uid]=inv.display(uid)

func setup(inv,data):
	if not data is Dictionary or data.size()!=2 or data.get("version")!=1 or not data.get("rows") is Array or not data.rows or data.rows.size()>160 or not Sim.discrete(data): return "Effects v1 expects 1–160 records"
	collect(inv)
	var keys={}
	for r in data.rows:
		if not r is Array or r.size()<3 or not r[0] is int or r[0]<0 or r[0]>3 or r.size()!=[3,4,14,14][r[0]] or not Sheets.key(r[1]) or not r[2] is String: return "Invalid effect record "+str(r)
		if r[0]==1: continue
		var id=r[1]
		if id in keys or id in names or id in inv.definitions or id in inv.bags or (inv.growth and id in inv.growth.keys) or not r[2].strip_edges() or r[2].length()>48: return "Duplicate ID or invalid title / "+id
		names[id]=r[2]
		keys[id]=true
		if r[0]==0: categories.append(id)
	if categories.size()>32: return "At most 32 damage categories"
	for actor in people:
		var row=[]
		row.resize(categories.size())
		row.fill(0)
		guards.append(row)
	var seen={}
	for r in data.rows:
		if r[0]==0: continue
		var id=r[1]
		if r[0]==1:
			var key=id+"/"+r[2]
			if key in seen or not id in categories or not r[2] in people or not Sheets.number(r[3],0,10000): return "Resistance needs one category, actor and 0–10000 basis points / "+key
			guards[people.find(r[2])][categories.find(id)]=r[3]
			seen[key]=true
			continue
		var stat=r[0]==3
		var field=(stat_names if stat else pool_names).find(r[3])
		if field<0 or r[9] not in pool_names+[""] or r[11] not in categories+[""] or not Sheets.number(r[12],0,2) or not r[13] in [[""],items,sites][r[12]]: return "Missing field, cost, category or origin / "+id
		for i in [4,5,6,7,8,10]:
			if not r[i] is int: return "Whole units required / "+id
		if r[12]==2 and (r[4]>=0 or r[10]!=0 or not r[5]): return "Site hazards require timed harm and no cost / "+id
		if stat:
			for pool in pools:
				var formula=inv.schema.derived[pool]
				if stats[field] in formula.terms and (formula.base<1 or formula.terms.values().any(func(v):return v<0) or formula.base+formula.terms.values().reduce(func(s,v):return s+1000*v,0)>1000000): return "Unsafe pool when modifiers expire / "+pool
		ids.append(id)
		rules.append([int(stat),field,r[4],r[5],r[6],r[7],r[8],pool_names.find(r[9]),r[10],categories.find(r[11])])
		sources.append(r[12])
		origins.append(r[13])
		if ids.size()>64: return "At most 64 effects"
		if stat and inv.growth and r[4]>0:
			var bonus=inv.growth.gear_bonus
			bonus[r[3]]=bonus.get(r[3],0)+r[4]*128
	inv.seed.fx={"version":1,"sequence":0,"entries":[],"actors":people.duplicate(),"rules":ids.duplicate()}
	inv.state.rpg=inv.seed.duplicate(true)
	var fresh={}
	if not inv.valid(inv.seed,fresh): return "Invalid effects. Check nonzero amount, duration, pulse interval, stack limit, category and cost."
	inv.equipment.bind(fresh)
	return ""

func evaluate(r,t,until,cmd,views={}):
	var fx=r.get("fx")
	if not fx is Dictionary or fx.size()!=5 or fx.get("actors")!=people or fx.get("rules")!=ids or fx.get("version")!=1 or not Sim.valid_int(fx.get("sequence"),0,9007199254740000) or not fx.get("entries") is Array or fx.entries.size()>128 or not Sim.discrete(fx.entries): return {}
	var actors=[]
	for i in people.size():
		var id=people[i]
		var a=r.actors[id]
		var current=[]
		var maxima=[]
		for key in pools:
			current.append(int(a.current[key]))
			maxima.append(views[id].maxima[key] if views else 1000000)
		actors.append([current,maxima,guards[i]])
	return core.evaluate([int(t),int(until),int(fx.sequence),stats.size(),pools.size(),categories.size()],rules,actors,Sim.integers(fx.entries.duplicate(true)),cmd)

func request(inv,id,source,target,serial,cancel=false,position=null):
	if not serial is int or not cancel is bool or not id is String or not source is String or not target is String or id not in ids or source not in people or target not in people: return false
	var i=ids.find(id)
	if not cancel:
		if sources[i]==1 and inv.state.rpg.stacks.get(origins[i],{}).get("bag")!=source: return false
		if sources[i]==2:
			var pos=inv.state.sites[origins[i]].pos
			if source!="player":
				var actual=inv.state.people[source].pos
				position=Vector3(actual[0]*.01,0,actual[1]*.01)
			if source!=target or not position is Vector3 or not position.is_finite() or position.distance_to(Vector3(pos[0]*.01,0,pos[1]*.01))>3: return false
	return transact(inv,inv.state.tick,[2 if cancel else 1,i,people.find(source),people.find(target),serial])

func transact(inv,until,cmd):
	var r=inv.state.rpg.duplicate(true)
	var v=evaluate(r,inv.state.tick,until,cmd,inv.equipment.views)
	if not v: return false
	r.fx.entries=v.entries
	r.fx.sequence=v.sequence
	for a in people.size():
		for i in pools.size(): r.actors[people[a]].current[pools[i]]=v.current[a][i]
	var fresh={}
	if not inv.valid(r,fresh,true,until): return false
	inv.state.rpg=r
	inv.equipment.bind(fresh)
	return true

func describe(r,t):
	var lines=[]
	for e in r.fx.entries:
		var duration=rules[e[1]][3]
		lines.append("%s • %s → %s • %s"%[names[ids[e[1]]],people[e[2]],people[e[3]],str(e[4]+duration-t)+" ticks" if duration else "until cancelled"])
	return lines
