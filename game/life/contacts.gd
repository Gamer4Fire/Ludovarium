@tool
extends RefCounted
# Interchange adapter for native target selection. Holds definitions, never a second actor state.
var response={}
var personal={}
var ids=[]
var roles={}
var core
var last_civic=-1
var affiliations={}
var ties={}

func setup(m,rows):
	ids=m.actors
	roles=m.roles
	core=m.core
	for r in rows:
		if r.size() not in [5,6] or not r[2] is String or r[2] not in roles or not roles[r[2]][3]:return "Choose an active resident / "+r[1]
		var who=r[2]
		if r[0]==3:
			if r.size()!=5 or not r[3] is String or r[3]==who or not r[3] in ids or (r[3]!="player" and not roles[r[3]][3]) or not r[4] is int or r[4] not in [1,2]:return "Choose a different active target and stance / "+r[1]
			if not who in personal:personal[who]={}
			if r[3] in personal[who]:return "Duplicate directed relationship / "+r[1]
			personal[who][r[3]]=r[4]
		else:
			if r.size()!=6 or who in response or not r.slice(3).all(func(v):return v is int and v in [0,1]):return "Use one response policy per actor / "+r[1]
			response[who]=r.slice(3)
	return ""

func active(id):
	return id=="player" or (id in roles and roles[id][3]!=0)

func init(d):
	d.version=3
	d.tracking={}
	d.threats={}

func valid(d,tick):
	if not d.has_all(["tracking","threats","pending","turns","last","slot","focus","aim","ids","version"]):return false
	if not d.get("tracking") is Dictionary or not d.get("threats") is Dictionary or d.tracking.size()>8 or d.threats.size()>8:return false
	for map in [d.tracking,d.threats]:
		for who in map:
			if not who in roles or not active(who) or d.turns[ids.find(who)][3]:return false
	for who in d.threats:
		var row=d.threats[who]
		if not row is Dictionary or not row or row.size()>8:return false
		var flags=response.get(who,[0,0,0])
		if not flags[0] and not flags[1]:return false
		for target in row:
			if not target is String or not active(target) or target==who or d.turns[ids.find(target)][3]:return false
			if not row[target] is int or row[target]<=tick or row[target]>mini(9007199254740000,tick+roles[who][5]):return false
	for who in roles:
		var turn=d.turns[ids.find(who)]
		if not who in d.tracking:
			if d.last[who] or turn[0]>=0 or turn[1]:return false
			continue
		var target=d.tracking[who]
		if not target is String or not active(target) or who==target or d.turns[ids.find(target)][3] or not d.last[who]:return false
		if turn[0]<0 and turn[1]<=tick:return false
	return true

func stance(sim,who,target):
	var explicit=personal.get(who,{}).get(target,1 if target=="player" and roles[who][3]==1 else 0)
	if explicit or not sim.society or not response.get(who,[0,0,0])[2]:return explicit
	var civic=sim.society
	# A civic bind replaces the validated view, including on restore.
	if not is_same(last_civic,civic.view):
		last_civic=civic.view
		affiliations.clear()
		ties.clear()
		for item in civic.view.members:
			var id=civic.keys[item[0]]
			if id not in ids:continue
			if not id in affiliations:affiliations[id]=[]
			affiliations[id].append(item[1])
		for pair in civic.view.relations:ties[Vector2i(pair[0],pair[1])]=pair[2]
	var high=0
	var low=0
	var same=false
	for a in affiliations.get(who,[]):
		for b in affiliations.get(target,[]):
			if a==b:same=true
			var score=ties.get(Vector2i(a,b),0)
			high=maxi(high,score)
			low=mini(low,score)
	return core.stance([0,int(same),high,low])

func point(sim,m,key):
	return m.player_at if key=="player" else sim.position(key)

func sees(sim,m,observer,key):
	var a=sim.position(observer)
	var b=point(sim,m,key)
	return b is Vector3 and a.distance_squared_to(b)<=pow(roles[observer][4]*.01,2) and sim.placement.supported(b,sim.state.gates) and sim.placement.sees(a,b,sim.state.gates)

func notice(sim,m,source,target):
	var s=sim.state
	if s.tick>=9007199254740000:return
	for who in response:
		if who==source or m.down(sim,who):continue
		var flags=response[who]
		var victim=who==target
		var ally=not victim and stance(sim,who,target)==2
		if core.respond([int(victim),int(ally),int(sees(sim,m,who,source)),int(victim or sees(sim,m,who,target)),flags[0],flags[1]]):
			if not who in s.duel.threats:s.duel.threats[who]={}
			sim.trace(who,{"event":"self defense" if victim else "witness","source":source,"target":target})
			s.duel.threats[who][source]=mini(s.tick+roles[who][5],9007199254740000)

func forget(sim,who):
	var d=sim.state.duel
	d.tracking.erase(who)
	d.last[who]=[]
	d.turns[ids.find(who)][1]=0

func choose(sim,m,i):
	var s=sim.state
	var d=s.duel
	var who=ids[i]
	var t=d.turns[i]
	var old=d.tracking.get(who,"")
	# At the recovery boundary a new charge requires a fresh eligibility check.
	if i and t[0]>=0:
		var rule=m.rule(i)
		if s.tick-t[0]>=rule[5]+rule[6]+rule[7]:
			var released=core.fight(m.timing(i),t,s.tick,[0,1,0,0,0,0])
			if not released or released[0]!=-1:return ""
			t=released.slice(0,4)
			d.turns[i]=t
			d.pending.erase(who)
	var locked=ids.find(d.pending[who][0]) if who in d.pending else -1
	var rows=[]
	for key in ids:
		var available=key!=who and active(key) and not m.down(sim,key)
		var visible=i>0 and available and sees(sim,m,who,key)
		var distance=mini(1000000,roundi(sim.position(who).distance_to(point(sim,m,key))*100)) if visible else 0
		rows.append([int(available),int(visible),int(key in d.threats.get(who,{})),stance(sim,who,key) if visible else 0,distance])
	var selected=core.pick_target(rows,i,locked,-1 if i else ids.find(m.foe))
	if not i:return ids[selected] if selected>=0 else ""
	if selected<0:
		if old and t[1]>s.tick and not rows[ids.find(old)][1]:return old
		forget(sim,who)
		return ""
	var target=ids[selected]
	if target!=old:
		forget(sim,who)
		d.tracking[who]=target
	return target

func expire(s):
	var d=s.duel
	for who in d.threats.keys():
		var row=d.threats[who]
		for target in row.keys():
			if row[target]<=s.tick:row.erase(target)
		if not row:d.threats.erase(who)

func reconcile(sim,m,id):
	var s=sim.state
	var d=s.duel
	d.threats.erase(id)
	for who in d.threats.keys():
		d.threats[who].erase(id)
		if not d.threats[who]:d.threats.erase(who)
	for who in ids:
		if who!=id and d.tracking.get(who)!=id and d.pending.get(who,[""])[0]!=id:continue
		m.detach(sim,who)
		d.pending.erase(who)
		d.turns[ids.find(who)]=[-1,0,0,int(s.rpg.actors[who].current[m.health]==0)]
		if who!="player":
			forget(sim,who)
			sim.interrupt(who,"encounter ended")
			s.steps.erase(who)
	if m.down(sim,id):
		for other in sim.ids:
			if s.people[other].task.get("target")==id:sim.interrupt(other,"resident down")
