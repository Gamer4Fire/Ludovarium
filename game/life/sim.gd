@tool
extends RefCounted
# One authoritative clock for all residents. Views may disappear at any point.
const TYPES={"eat":"self","work":"mill","sleep":"bed","retrieve":"pantry","buy":"shop","request":"friend","escape":"safe"}
const Navigation=preload("res://life/navigation.gd")
const Sheets=preload("res://life/sheets.gd")
var melee
var exposure
var inventory=Sheets.new()
var nav
var readings={}
var publication=""
var placement
var society
var region
var stations={}
var planner=LifePlanner.new()
var rules
var ids=[]
var places=[]
var state={}
var traces={}
var commits=[]
var tracing=true
var counters={"decisions":0,"checks":0,"expanded":0,"frontier":0,"deferred":0,"max_age":0,"failed":0,"near":0,"far":0,"high_water":0}


static func valid_int(n,minimum=0,maximum=1000000):
	return (n is int or n is float) and n>=minimum and n<=maximum and floor(n)==n

static func pair(a):
	return a is Array and a.size()==2 and valid_int(a[0],0,86400) and valid_int(a[1],1,86400) and a[0]<a[1]

static func validate(pack):
	var r=pack.get("rules")
	if not r is Dictionary or r.get("schema")!=1 or not r.get("actions") is Dictionary or r.actions.size()!=TYPES.size(): return "Missing action catalog"
	if r.get("day")!=86400 or not r.get("needs") is Array or r.needs.size()!=2: return "Invalid clock"
	for n in r.needs:
		if not valid_int(n,1): return "Invalid need interval"
	for k in ["shift_bonus","work_score","commitment","travel_weight","relief"]:
		if not valid_int(r.get(k),0,1000): return "Invalid "+k
	for op in TYPES:
		var action=r.actions.get(op)
		if not action is Dictionary or action.get("target")!=TYPES[op] or not valid_int(action.get("cost"),1,1000) or not valid_int(action.get("duration"),1,3600): return "Invalid action "+op
		var units=-1 if op=="eat" else (1 if op in ["buy","request","retrieve"] else 0)
		if action.get("food")!=units or not valid_int(action.get("cash"),-100,100): return "Invalid effects "+op
		if (op=="buy" and action.cash>=0) or (op=="work" and action.cash<=0) or (op not in ["work","buy"] and action.cash!=0): return "Invalid exchange"
	var actors={}
	var sites={}
	for row in pack.instances:
		if actors.has(row.id) or sites.has(row.id): return "Duplicate owner "+row.id
		if row.has("mind") and row.has("site"): return "Conflicting ownership"
		if row.has("mind"):
			var m=row.mind
			if not m is Dictionary or not m.get("known") is Array or m.known.size()>16 or not m.get("trust") is Dictionary or not m.get("role") is String or not pair(m.get("shift")) or not m.get("essential") is bool: return "Invalid resident "+row.id
			if not m.get("goals") is Array or m.goals.size()>8: return "Invalid goals"
			for goal in m.goals:
				if goal not in ["eat","work","sleep"]: return "Unknown goal"
			for k in ["hunger","fatigue","thrift","social","food","cash","reserve"]:
				if not valid_int(m.get(k),0,100): return "Invalid "+k
			actors[row.id]=m
		elif row.has("site"):
			var s=row.site
			if not s is Dictionary or s.get("kind") not in ["shop","mill","pantry","safe","bed"] or not pair(s.get("hours")): return "Invalid facility"
			if not valid_int(s.get("stock")) or not valid_int(s.get("cash")) or not s.get("open") is bool or not s.get("protected") is bool: return "Invalid supplies"
			sites[row.id]=s
	if actors.is_empty() or actors.size()>64 or sites.size()>32: return "Invalid settlement size"
	for id in actors:
		var m=actors[id]
		for ref in m.known:
			if not actors.has(ref) and not sites.has(ref): return "Unknown contact "+str(ref)
		for ref in m.trust:
			if not actors.has(ref) or not valid_int(m.trust[ref],0,100): return "Invalid relationship"
		if sites.get(m.get("home"),{}).get("kind")!="bed" or (m.get("employer")!="" and sites.get(m.get("employer"),{}).get("kind")!="mill"): return "Invalid home or employer"
	for s in sites.values():
		for key in ["owner","staff"]:
			if s.get(key)!="" and not actors.has(s.get(key)): return "Missing "+key
	if r.has("navigation"):
		return Navigation.new().configure(pack)
	return ""

static func discrete(value):
	if value is int or value is float:
		return valid_int(value,-9007199254740991,9007199254740991)
	if value is Array or value is Dictionary:
		for child in (value.values() if value is Dictionary else value):
			if not discrete(child): return false
		return true
	return value is String or value is bool or value==null

static func integers(value):
	if value is float: return int(value)
	if value is Dictionary or value is Array:
		for key in (value.keys() if value is Dictionary else range(value.size())):
			value[key]=integers(value[key])
	return value

func setup(pack,catalog=false):
	# Validate and bind against a private candidate before replacing a live world.
	var candidate=get_script().new()
	var problem=candidate._build(pack,catalog)
	if problem: return problem
	for field in ["society","placement","state","inventory","region","nav","stations","rules","ids","places","traces","commits","counters"]:
		set(field,candidate.get(field))
	return ""

func _build(pack,catalog):
	var error=validate(pack)
	if error: return error
	var data=pack.duplicate(true)
	rules=data.rules
	if rules.has("navigation"):
		nav=Navigation.new()
		var problem=nav.configure(pack)
		if problem: return problem
		rules.erase("navigation")
	if not discrete(rules): return "Non-integral simulation rule"
	integers(rules)
	state={"schema":1,"tick":0,"people":{},"sites":{},"leases":{},"alarm":false,"serial":0,"eaten":0,"player_food":0,"produced":0}
	if nav:
		state.merge({"gates":{},"steps":{},"revision":0})
		for door in nav.doors: state.gates[door]=true
	for row in data.instances:
		if not discrete(row.get("mind")) or not discrete(row.get("site")): return "Non-integral resident data"
		var loc=[roundi(row.x*100),roundi(row.z*100)]
		if row.has("mind"):
			if nav and nav.layers: loc[1]+=nav.plane(row.id).y*100
			var a=integers(row.mind)
			a.merge({"pos":loc,"task":{},"wake":1,"cool":{},"observed":{},"goal":"","failures":0,"safe":false,"rev":0,"rest":0})
			state.people[row.id]=a
			traces[row.id]=[]
		if row.has("site"):
			var s=integers(row.site)
			if nav: loc=nav.footprint[row.id].duplicate()
			else: loc[1]+=200 if loc[1]<1200 else -200
			if s.staff!="": stations[s.staff]=nav.posts[s.staff] if nav else [loc[0]+100,loc[1]]
			s.merge({"pos":loc,"rev":0})
			state.sites[row.id]=s
	ids=state.people.keys()
	ids.sort()
	places=state.sites.keys()
	places.sort()
	var issue=inventory.configure(state,Sheets.read(pack.id) if catalog is bool else catalog)
	if issue: return issue
	if rules.has("network"):
		if not nav or rules.has("journey"): return "Expected one road system"
		region=preload("res://life/network.gd").new()
		return region.configure(self,rules.network,data.instances)
	if rules.has("journey"):
		region=preload("res://life/region.gd").new()
		return region.configure(self,rules.journey,data.instances)
	return ""

func valid_region(data,ticks):
	if region and not discrete(data): return false
	if not region: return data is Dictionary and not data.has("region")
	if not data is Dictionary or data.get("tick")!=ticks: return false
	return region.valid(integers(data.duplicate(true)))

func buy_meal(id,where):
	if not rules.has("network") or not region.daily or not where is Vector3 or not where.is_finite(): return false
	if absf(where.x)>200 or absf(where.z)>200: return false
	return region.purchase(state,id,roundi(where.x*100),roundi(where.z*100))

func road_command(key):
	if not region or not region.core.command(state,key): return false
	if key in state.gates: nav.sync(state.gates)
	return true

static func coord(p):
	return p is Array and p.size()==2 and valid_int(p[0]) and valid_int(p[1])

func restore(data,validate_only=false):
	if region and not discrete(data): return false
	if not data is Dictionary or data.get("schema")!=1 or not valid_int(data.get("tick"),0,9007199254740000): return false
	if exposure and not exposure.valid(data): return false
	if data.keys().any(func(k): return k not in state): return false
	if data.has("rpg") and (not data.rpg is Dictionary or data.rpg.keys().any(func(k): return k not in inventory.seed)): return false
	for k in ["people","sites","leases"]:
		if not data.get(k) is Dictionary: return false
	for k in ["people","sites"]:
		if data[k].size()!=state[k].size(): return false
		for id in state[k]:
			if not data[k].get(id) is Dictionary or not data[k][id].has_all(state[k][id].keys()): return false
			var row=data[k][id]
			if not valid_int(row.cash) or not valid_int(row.rev) or not coord(row.pos): return false
			if k=="sites":
				if row.kind!=state.sites[id].kind or not valid_int(row.stock) or not row.open is bool or not pair(row.hours): return false
				for key in ["protected","owner","staff","pos"]:
					if integers({key:row[key]}.duplicate(true))[key]!=state.sites[id][key]: return false
				if row.protected and row.stock!=state.sites[id].stock: return false
			if k=="people":
				if not row.cool is Dictionary or not row.observed is Dictionary or not row.trust is Dictionary or not row.known is Array or row.known.size()>16: return false
				if not pair(row.shift) or not row.goals is Array or row.goals.size()>8 or not row.safe is bool or not row.goal is String: return false
				for field in ["thrift","social","hunger","fatigue","food","reserve","wake","failures"]:
					if not valid_int(row[field],0,1000000 if field=="food" else 9007199254740000): return false
				for ref in row.known:
					if not (ref in ids or ref in places): return false
				for n in row.cool.values()+row.trust.values():
					if not valid_int(n,0,9007199254740000): return false
				var t=data.people[id].task
				if not t is Dictionary or (not t.is_empty() and ((not TYPES.has(t.get("op")) and t.get("op")!="staff") or not (t.get("target") in ids or t.get("target") in places))): return false
				if not t.is_empty():
					if not coord(t.get("dest")): return false
					for key in ["start","arrive","end","rev"]:
						if not valid_int(t.get(key),0,9007199254740000): return false
					if t.op=="eat" and t.target!=id: return false
					if t.op=="request" and (t.target not in ids or t.target==id): return false
					if t.op=="staff" and (not stations.has(id) or t.target!=id): return false
					if t.op not in ["eat","request","staff"] and data.sites.get(t.target,{}).get("kind")!=TYPES[t.op]: return false
					if t.start>data.tick or t.arrive<t.start or (t.end and (t.end<=data.tick or t.end<t.arrive)): return false
	for target in data.leases:
		var lock=data.leases[target]
		if not lock is Dictionary or not data.people.has(lock.get("owner")) or not valid_int(lock.get("until"),0,9007199254740000): return false
		var task=data.people[lock.owner].task
		if task.get("target")!=target or task.end+1!=lock.until: return false
	if not data.get("alarm") is bool: return false
	for k in ["serial","eaten","player_food","produced"]:
		if not valid_int(data.get(k),0,9007199254740000): return false
	if not valid_region(data,data.tick): return false
	if nav and not region and not nav.valid_state(data): return false
	if data.player_food>1000000: return false
	if (inventory.growth or inventory.equipment) and not data.has("rpg"): return false
	var fresh={}
	if data.has("rpg") and not inventory.valid(data.rpg,fresh,false,data.tick): return false
	if melee and (not data.has("rpg") or not melee.valid(data)):return false
	var replay={}
	if society:
		replay=society.review(data.get("civic"),data.tick)
		if not replay: return false
	if validate_only: return true
	if rules.has("network") and not region.recover(integers(data.duplicate(true))): return false
	state=integers(data.duplicate(true))
	if exposure and not state.has("trails"):
		state.trails={}
		for actor in exposure.people: state.trails[actor]=[]
	if not state.has("rpg"): state.rpg=inventory.seed.duplicate(true)
	inventory.state=state
	if melee:melee.bind(state.duel)
	if inventory.equipment: inventory.equipment.bind(fresh)
	if society: society.bind(state,replay)
	if nav: nav.sync(state.gates)
	for id in ids: traces[id].clear()
	commits.clear()
	return true

func trace(id,event):
	if not tracing: return
	event.tick=state.tick
	var list=traces[id]
	list.append(event)
	if list.size()>32: list.pop_front()

func stamp(id):
	return state.people[id] if state.people.has(id) else state.sites[id]

func inside(span):
	return planner.on_shift(state.tick,span[0],span[1])

func location(id):
	if nav: return nav.interpolate(state,id)
	var a=state.people[id]
	if a.task.is_empty() or state.tick>=a.task.arrive: return a.pos if a.task.is_empty() else a.task.dest
	var t=a.task
	var distance=(state.tick-t.start)*4
	var p=a.pos.duplicate()
	# Walk through the central public lane, then approach the interaction point.
	for stage in [[1,1200],[0,t.dest[0]],[1,t.dest[1]]]:
		var axis=stage[0]
		var gap=stage[1]-p[axis]
		var travel=mini(distance,absi(gap))
		p[axis]+=signi(gap)*travel
		distance-=travel
	return p

func point(id):
	if id in ids: return position(id)
	if id not in state.sites: return Vector3.INF
	var pair=state.sites[id].pos
	if nav and nav.layers: return nav.layers.physical(nav.tile(pair))
	return Vector3(pair[0]*.01,0,pair[1]*.01)

func access(source,site,player_at):
	if not placement or site not in state.sites or (source!="player" and source not in ids): return false
	var at=player_at if source=="player" else position(source)
	return at is Vector3 and placement.reaches(at,point(site),state.gates)

func position(id):
	if nav and nav.layers:
		var p=nav.layers.physical(nav.tile(state.people[id].pos))
		if id in state.steps:
			var q=nav.layers.physical(nav.tile(state.steps[id]))
			return p.lerp(q,float(state.tick%nav.STEP)/nav.STEP)
		return p
	var p=location(id)
	return Vector3(p[0]*.01,0,p[1]*.01)

func near(p,q,limit):
	return Vector2(p[0]-q[0],p[1]-q[1]).length_squared()<=limit*limit

func staffed(target):
	var s=state.sites[target]
	if s.staff=="" or not stations.has(s.staff): return false
	var worker=state.people[s.staff]
	return not worker.safe and worker.task.get("op") not in ["sleep","escape","staff"] and inside(worker.shift) and near(location(s.staff),stations[s.staff],65)

func distance(from,to):
	if nav:
		var path=nav.route(from,to)
		return (path.size()-1)*100 if path else 100000
	return 0 if from==to else absi(from[1]-1200)+absi(from[0]-to[0])+absi(to[1]-1200)

func reason(id,op,target,actual=false):
	if melee and (melee.down(self,id) or melee.down(self,target)):return "incapacitated"
	var a=state.people[id]
	var s=stamp(target)
	if state.alarm and op!="escape": return "emergency"
	if not actual and a.cool.get(op+"@"+target,0)>state.tick: return "cooldown"
	if op=="eat": return "no food" if actual and a.food<1 else ""
	if op=="request":
		if a.trust.get(target,0)<50: return "low trust"
		if s.food<=s.reserve or s.hunger>=70 or s.safe or s.task.get("op") in ["sleep","escape"]: return "donor refused"
		if actual and distance(a.pos,location(target))>150: return "donor moved"
		return ""
	if s.protected: return "protected"
	if s.owner!="" and s.owner!=id: return "private"
	if not s.open and (actual or a.observed.get(target,true)==false): return "closed"
	if not inside(s.hours): return "outside hours"
	if op=="buy":
		if not staffed(target): return "unstaffed"
		if actual and a.cash+rules.actions.buy.cash<0: return "funds"
	if op in ["retrieve","buy"] and s.stock<1: return "empty"
	if op=="work":
		if a.employer!=target or not inside(a.shift): return "off shift"
		if s.cash<rules.actions.work.cash: return "wage pool empty"
	if state.leases.has(target) and state.leases[target].owner!=id: return "busy"
	return ""

func offers(id,rejected):
	var a=state.people[id]
	var result={}
	var counts={}
	var known=a.known.duplicate()
	known.sort()
	known.push_front(id)
	for target in known:
		var s=stamp(target)
		var kind="self" if target==id else ("friend" if state.people.has(target) else s.kind)
		for op in TYPES:
			if rules.actions[op].target!=kind: continue
			var key=op+"@"+target
			var error=reason(id,op,target)
			if error:
				rejected[key]=error
				continue
			if counts.get(op,0)>=3: continue
			counts[op]=counts.get(op,0)+1
			var rule=rules.actions[op]
			var cost=rule.cost
			if op=="buy": cost+=a.thrift*absi(rule.cash)
			if op=="request": cost-=a.social
			if op=="sleep" and target!=a.home: cost+=4
			var anchor=nav.approach(self,id,op,target) if nav else s.pos
			if not anchor or (nav and nav.route(a.pos,anchor).is_empty()):
				rejected[key]="unreachable"
				continue
			var travel=distance(a.pos,anchor)
			cost+=int(travel/1200)*rules.travel_weight
			result[key]={"key":key,"op":op,"target":target,"effect":op,"food":rule.food,"cash":rule.cash,"cost":clampi(cost,1,100000)}
	return result

func scores(id):
	var a=state.people[id]
	if state.alarm: return {} if a.safe else {"escape":1000}
	var values={}
	for goal in a.goals:
		var v=0
		match goal:
			"eat":
				v=planner.score_need(a.hunger,false)
			"sleep":
				v=planner.score_need(a.fatigue,true)
			"work":
				if a.employer!="" and inside(a.shift): v=rules.work_score+rules.shift_bonus
		if v>0: values[goal]=mini(1000,v+(rules.commitment if goal==a.goal else 0))
	return values

func start_action(id,op,target,dest):
	var a=state.people[id]
	var travel=ceili(distance(a.pos,dest)/4.0)
	if nav: travel=Navigation.STEP-state.tick%Navigation.STEP if a.pos!=dest else 1
	a.task={"op":op,"target":target,"start":state.tick,"dest":dest.duplicate(),"arrive":state.tick+travel,"end":0,"rev":stamp(target).rev,"wait":0}

func decide(id):
	var a=state.people[id]
	var values=scores(id)
	var goals=values.keys()
	goals.sort_custom(func(x,y): return values[x]>values[y] or (values[x]==values[y] and x<y))
	var rejected={}
	var options=offers(id,rejected)
	if a.food==0: rejected["eat now"]="no carried food"
	if a.cash+rules.actions.buy.cash<0: rejected["buy now"]="insufficient funds"
	var record={"event":"decision","scores":values,"rejected":rejected,"options":{},"choice":"wait","expanded":0,"limited":false}
	for key in options: record.options[key]=options[key].cost
	counters.decisions+=1
	for goal in goals.slice(0,2):
		var answer=planner.plan(goal,options.values(),a.food,a.cash,24-record.expanded)
		record.expanded+=answer.expanded
		record.limited=record.limited or answer.limited
		counters.checks+=answer.checks
		counters.frontier=maxi(counters.frontier,answer.peak)
		counters.expanded=maxi(counters.expanded,record.expanded)
		if answer.path.is_empty(): continue
		var selected=options[answer.path[0]]
		record.choice=selected.key
		record.plan=answer.path
		record.cost=answer.cost
		a.goal=goal
		var target=selected.target
		var dest=location(target) if state.people.has(target) else state.sites[target].pos
		if nav: dest=nav.approach(self,id,selected.op,target)
		start_action(id,selected.op,target,dest)
		record.expected=a.task.rev
		trace(id,record)
		return
	if stations.has(id) and not state.alarm and inside(a.shift) and not near(a.pos,stations[id],20) and a.cool.get("staff@"+id,0)<=state.tick:
		a.goal="staff"
		start_action(id,"staff",id,stations[id])
		record.choice="staff"
		trace(id,record)
		return
	a.goal=""
	a.wake=state.tick+300
	record.retry=a.wake
	trace(id,record)

func release(id):
	var a=state.people[id]
	if a.task.is_empty(): return
	var key=a.task.target
	if state.leases.get(key,{}).get("owner")==id: state.leases.erase(key)
	if not nav: a.pos=location(id).duplicate()
	a.task={}

func interrupt(id,why):
	var a=state.people[id]
	if not a.task.is_empty():
		trace(id,{"event":"interrupt","reason":why,"action":a.task.op})
		release(id)
	a.wake=state.tick+1

func fail(id,why):
	var a=state.people[id]
	var t=a.task
	a.failures+=1
	counters.failed+=1
	var until=state.tick+(300 if a.failures>=3 else 120)
	a.cool[t.op+"@"+t.target]=until
	if why=="closed": a.observed[t.target]=false
	trace(id,{"event":"failed","reason":why,"action":t.op,"target":t.target,"retry":until})
	release(id)
	a.wake=state.tick+(300 if a.failures>=3 else 1)
	if a.failures>=3: a.failures=0

func execute(id):
	var a=state.people[id]
	var t=a.task
	if t.is_empty() or state.tick<t.arrive: return
	if t.end>state.tick: return
	if nav and a.pos!=t.dest:
		t.arrive=state.tick+Navigation.STEP
		return
	if not nav: a.pos=t.dest.duplicate()
	if t.op=="staff":
		trace(id,{"event":"on duty"})
		release(id)
		a.wake=state.tick+1
		return
	if nav and t.op not in ["request","eat"] and a.pos!=nav.footprint[t.target]:
		return fail(id,"not at facility")
	var s=stamp(t.target)
	var why=reason(id,t.op,t.target,true)
	if why: return fail(id,why)
	var rule=rules.actions[t.op]
	var exclusive=t.op not in ["eat","escape"]
	if t.end==0:
		var deadline=planner.claim(state.tick,rule.duration,why=="",exclusive and state.leases.has(t.target))
		if deadline<0: return fail(id,"contested")
		t.end=deadline
		t.rev=s.rev
		if exclusive:
			state.leases[t.target]={"owner":id,"until":t.end+1}
		return
	if exclusive and not planner.commit_action(why=="",state.leases.get(t.target,{}).get("owner")==id,t.rev==s.rev): return fail(id,"stale reservation")
	# Commit only after verifying current resources, versions and exclusive access.
	if not inventory.settle(id,t.target,rule.food,rule.cash): return fail(id,"transfer refused")
	match t.op:
		"request":
			a.trust[t.target]=maxi(0,a.trust[t.target]-3)
		"eat":
			state.eaten+=1
			a.hunger=maxi(0,a.hunger-rules.relief)
		"work":
			a.fatigue=mini(100,a.fatigue+6)
		"sleep": a.fatigue=maxi(0,a.fatigue-rules.relief)
		"escape": a.safe=true
	if not rule.food and not rule.cash: inventory.touch(id,t.target)
	state.serial+=1
	var entry={"pos":a.pos.duplicate(),"event":"commit","id":id,"serial":state.serial,"tick":state.tick,"action":t.op,"target":t.target,"food":a.food,"cash":a.cash}
	trace(id,entry)
	commits.append(entry)
	if commits.size()>256: commits.pop_front()
	a.failures=0
	if t.op==a.goal: a.goal=""
	release(id)
	a.wake=state.tick+1

func intervene(op,target="",value=true):
	if melee and melee.down(self,target):return false
	if region: return false
	if op=="alarm":
		state.alarm=value
		for id in ids:
			state.people[id].safe=false
			interrupt(id,"alarm changed")
		return true
	if target in ids:
		var a=state.people[target]
		if op=="displace":
			if a.essential: return false
			if nav:
				if not coord(value) or not nav.walkable(nav.tile(value)) or nav.cm(nav.tile(value))!=value or value in state.steps.values(): return false
				for actor in ids:
					if state.people[actor].pos==value: return false
				state.steps.erase(target)
			interrupt(target,"displaced")
			a.pos=value.duplicate()
		elif op=="gift" and state.player_food>0:
			if not inventory.transfer_balance("player","player",target,"food",1): return false
			interrupt(target,"received meal")
		elif op=="tell" and value in places:
			if value not in a.known and a.known.size()<16: a.known.append(value)
			a.observed[value]=state.sites[value].open
			interrupt(target,"news")
		else: return false
		return true
	if not target in places: return false
	var s=state.sites[target]
	if s.protected or s.owner!="": return false
	match op:
		"take":
			if society and (target in society.properties or not society.allowed(target)): return false
			if s.stock<=0 or not s.open or (s.kind=="shop" and (not staffed(target) or not inside(s.hours))): return false
			if not inventory.settle("player",target,1,0): return false
		"open","silent": s.open=value
		_: return false
	if op!="take": s.rev+=1
	if op!="silent":
		for id in ids:
			var a=state.people[id]
			if target not in a.known: continue
			a.observed[target]=s.open
			a.cool.clear()
			if a.task.is_empty() or a.task.target==target: interrupt(id,"facility changed")
	return true

# Permanent contact keys and numbered incidents share the resident identity.
# Evidence is derived from the event journal, never copied to contact memory.
func knows(person,fact):
	if person not in state.people: return false
	if fact is String: return fact in state.people[person].known
	if not society or not fact is int or fact<1: return false
	return [society.keys.find(person),fact] in society.view.known

func reassess(id):
	var a=state.people[id]
	if state.alarm or a.goal in ["eat","sleep"] and a.task.get("op")==a.goal: return
	var values=scores(id)
	var current=values.get(a.goal,0)
	for need in ["eat","sleep"]:
		if values.get(need,0)<=current or need==a.goal: continue
		if a.task.is_empty():
			if (need=="eat" and a.hunger==35) or (need=="sleep" and a.fatigue==40): a.wake=mini(a.wake,state.tick)
			return
		var choices=offers(id,{})
		if not planner.plan(need,choices.values(),a.food,a.cash,24).path.is_empty():
			interrupt(id,"priority changed to "+need)
			return

func tick(step=1):
	if inventory.effects and inventory.equipment.views.player.due==state.tick+step:
		if not inventory.effects.transact(inventory,state.tick+step,[3,0,0,0,0]):
			push_error("Invalid effect deadline")
			return
	state.tick+=step
	var now=state.tick
	var boundary=nav and now%Navigation.STEP==0
	if boundary: nav.arrive(self)
	if melee: melee.tick(self,boundary)
	for target in state.leases.keys():
		if state.leases[target].until<=now: fail(state.leases[target].owner,"expired")
	var queue=[]
	for id in ids:
		var a=state.people[id]
		if melee and melee.holds(self,id): continue
		if now%rules.needs[0]==0: a.hunger=planner.accrue(a.hunger,now,rules.needs[0])
		if now%rules.needs[1]==0: a.fatigue=planner.accrue(a.fatigue,now,rules.needs[1])
		if (now%rules.needs[0]==0 or now%rules.needs[1]==0) and (a.hunger>=35 or a.fatigue>=40): reassess(id)
		if not a.task.is_empty(): execute(id)
		if nav and state.steps.has(id): continue
		if a.task.is_empty() and a.wake<=now: queue.append(id)
	if queue.size()>4:
		queue.sort_custom(func(x,y): return state.people[x].wake<state.people[y].wake or (state.people[x].wake==state.people[y].wake and x<y))
		counters.deferred+=queue.size()-4
	counters.high_water=maxi(counters.high_water,queue.size())
	for i in mini(4,queue.size()):
		var id=queue[i]
		counters.max_age=maxi(counters.max_age,now-state.people[id].wake)
		decide(id)
	if boundary: nav.dispatch(self)
	if exposure: exposure.track(self)

# Skip only spans without arrivals, completions, need thresholds or queued decisions.
# No presentation callbacks are needed in an unloaded cell.
func advance(n,resident=true):
	if not valid_int(n,0,9007199254740000-state.tick): return
	if region:
		region.core.advance(state,state.tick+n)
		return
	while n>0:
		var period=30 if resident else 300
		var step=period-state.tick%period
		if exposure or melee: step=1
		if inventory.effects: step=mini(step,inventory.equipment.views.player.due-state.tick)
		if nav: step=mini(step,Navigation.STEP-state.tick%Navigation.STEP)
		for interval in rules.needs: step=mini(step,interval-state.tick%interval)
		for id in ids:
			var a=state.people[id]
			var due=a.wake if a.task.is_empty() else (a.task.end if a.task.end else a.task.arrive)
			step=mini(step,maxi(1,due-state.tick))
		for lease in state.leases.values(): step=mini(step,maxi(1,lease.until-state.tick))
		if step>n:
			state.tick+=n
			return
		tick(step)
		n-=step
		counters["near" if resident else "far"]+=1

func digest():
	return JSON.stringify(state,"",true).sha256_text()
