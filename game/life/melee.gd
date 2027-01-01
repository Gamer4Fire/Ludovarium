@tool
extends RefCounted
const Sheets=preload("res://life/sheets.gd")
var actions={}
var role=[]
var foe=""
var health=""
var actors=[]
var player_at=null
var facing=Vector3.FORWARD
var core
var labels={}
var last_event=""
var event_tick=-100
var title=""
var chase=false

# Action: id, label, effect, reach cm, wind/active/recovery ticks, pool, cost, worn instance.
# Role: id, resident, relationship, sight cm, memory ticks, player action, resident action.
func setup(sim,rows,graph):
	var inv=sim.inventory
	var fx=inv.effects
	if not fx or not sim.nav or sim.region or not rows is Array or not rows or rows.size()>17:return "Choose local navigation, effects and up to 16 actions plus one role"
	core=fx.core
	var used={}
	for r in rows:
		if not r is Array or r.size()<2 or not r[0] is int or r[0] not in [0,1] or not Sheets.key(r[1]):return "Invalid encounter row"
		var id=r[1]
		if id in used or id in fx.names or id in graph.ids or id in inv.definitions or id in inv.bags:return "Duplicate encounter ID / "+id
		used[id]=true
		if r[0]==1:
			if role or r.size()!=8 or not r[2] in sim.ids or not Sheets.number(r[3],0,1) or not Sheets.number(r[4],10,3000) or not Sheets.number(r[5],1,3600):return "Choose one resident, relationship, sight and memory / "+id
			role=r
			continue
		if r.size()!=11 or not r[2] is String or not r[2].strip_edges() or r[2].length()>48 or r[3] not in fx.ids or not Sheets.number(r[4],10,500): return "Check name, effect and reach / "+id
		for n in r.slice(5,8):
			if not Sheets.number(n,1,3600):return "Each action phase needs 1–3600 ticks / "+id
		var i=fx.ids.find(r[3])
		var spec=fx.rules[i]
		if fx.sources[i]!=4 or spec[0] or spec[2]>=0 or spec[3]:return "Select an immediate negative automatic resource effect / "+id
		var field=fx.pools[spec[1]]
		if health and field!=health:return "All strikes must target the same defeat pool / "+id
		health=field
		if r[8] not in fx.pool_names or fx.pools[fx.pool_names.find(r[8])]==health or not Sheets.number(r[9],0,1000000):return "Choose a separate cost pool / "+id
		if r[10]!="" and (not r[10] in inv.seed.stacks or not inv.seed.stacks[r[10]].has("worn") or inv.item_reference(r[10])!=r[10]):return "Select a unique equipment instance / "+id
		actions[id]=r
	if not role:return ""
	foe=role[2]
	title=foe.get_slice(":",1).capitalize()
	if role[3] and (sim.state.people[foe].essential or foe in sim.nav.posts or graph.rows().any(func(n):return n.who==foe)):return "Protected essential, staff or story actor / "+foe
	if not role[6] in actions or not role[7] in actions:return "Select both melee actions / "+role[1]
	actors=["player",foe]
	sim.state.duel={"version":1,"aim":0,"last":[],"turns":[[-1,0,0,0],[-1,0,0,0]]}
	return ""

func rule(i):
	return actions[role[6+i]]

func timing(i):
	return rule(i).slice(5,8)+[role[5]]

func valid(data):
	var d=data.get("duel")
	if not d is Dictionary or d.size()!=4 or not Sheets.number(d.get("aim"),-18000,18000) or d.get("version")!=1 or not d.get("last") is Array or not d.get("turns") is Array or d.turns.size()!=2:return false
	if d.last and (d.last.size()!=2 or d.last.any(func(v):return not Sheets.number(v,0,1000000))):return false
	for i in 2:
		var t=d.turns[i]
		if not t is Array or t.size()!=4 or t.any(func(v):return not Sheets.number(v,-1,9007199254740000)):return false
		if not core.fight(timing(i),t.map(func(v):return int(v)),int(data.tick),[3,i,0,0,0,0]):return false
		if not role[3] and t!=[-1,0,0,0]:return false
		if t[3] and (d.last or d.turns[1-i]!=[-1,0,0,0]):return false
		if t[3] and data.get("rpg",{}).get("actors",{}).get(actors[i],{}).get("current",{}).get(health)!=0:return false
	return true

func ended(sim):
	var t=sim.state.duel.turns
	return t[0][3] or t[1][3]

func holds(sim,id):
	if id!=foe or not role[3]:return false
	var s=sim.state
	var t=s.duel.turns[1]
	return t[3] or (not ended(sim) and (t[1]>s.tick or t[0]>=0))

func action(sim,i,command=0):
	if not i is int or i not in [0,1] or not command is int or command not in [0,1,2] or (i==1 and command!=0) or not role[3] or ended(sim): return false
	var s=sim.state
	var inv=sim.inventory
	var fx=inv.effects
	var d=s.duel
	var me=actors[i]
	var other=actors[1-i]
	var a=rule(i)
	var pos=sim.position(foe)
	var t=d.turns[i]
	var visible=false
	var reach=false
	if player_at is Vector3 and sim.placement.supported(player_at,s.gates) and sim.placement.sees(player_at,pos,s.gates):
		var delta=pos-player_at
		visible=delta.length_squared()<=pow(role[4]*.01,2)
		delta.y=0
		reach=pos.distance_squared_to(player_at)<=pow(a[4]*.01,2) and (i==1 or delta.length()<.2 or Vector3.FORWARD.rotated(Vector3.UP,deg_to_rad(d.aim*.01)).dot(delta.normalized())>=.35)
	var bag=s.rpg.stacks.get(a[10],{})
	var ready=a[10]=="" or (bag.get("bag")==me and bag.get("worn")==1)
	var pool=fx.pools[fx.pool_names.find(a[8])]
	var current=s.rpg.actors[me].current
	if command==1 and (not facing.is_finite() or not player_at is Vector3 or not sim.placement.supported(player_at,s.gates)):return false
	if t[2] or (t[0]>=0 and s.tick-t[0]>=a[5]+a[6]):ready=true
	if command==2 and (t[0]<0 or s.tick-t[0]>=a[5]+a[6] or t[2]):return false
	if (t[0]<0 or s.tick-t[0]>=a[5]+a[6]+a[7]) and current[pool]<a[9]: ready=false
	var result=core.fight(timing(i),t,s.tick,[command,i,int(visible),int(reach),int(ready),int(current[health]==0)])
	if not result:return false
	var event=result[4]
	if command==1 and event!=1:return false
	if event==1 and a[9] and not inv.change(me,pool,-a[9]):return false
	if not i and event==1:d.aim=roundi(rad_to_deg(atan2(-facing.x,-facing.z))*100)
	if event==2:
		var ok=fx.transact(inv,s.tick,[1,fx.ids.find(a[3]),fx.people.find(me),fx.people.find(other),s.rpg.fx.sequence+1])
		last_event=a[2]+(" hit" if ok else " resisted")
		event_tick=s.tick
		if s.rpg.actors[other].current[health]==0:
			d.turns[i]=[-1,0,0,0]
			d.turns[1-i]=[-1,0,0,1]
			d.last=[]
			sim.interrupt(foe,"encounter ended")
			return true
	if i:
		chase=event==3
		if visible:
			var tile=Vector2i(roundi(player_at.x),roundi(player_at.z))
			if sim.nav.layers:
				var closest=INF
				for level in sim.nav.layers.LIMIT:
					var cell=Vector2i(roundi(player_at.x),roundi(player_at.z))+sim.nav.layers.offset(level)
					if cell in sim.nav.layers.points:
						var dist=sim.nav.layers.physical(cell).distance_squared_to(player_at)
						if dist<closest:
							closest=dist
							tile=cell
			d.last=sim.nav.cm(tile)
	d.turns[i]=result.slice(0,4)
	return event==1 or command==2

func tick(sim,boundary):
	if not role[3] or ended(sim):return
	chase=false
	for i in 2:
		if sim.state.rpg.actors[actors[i]].current[health]==0:
			sim.state.duel.turns[i]=[-1,0,0,1]
			sim.state.duel.turns[1-i]=[-1,0,0,0]
			sim.state.duel.last=[]
			sim.interrupt(foe,"encounter ended")
			return
	action(sim,0)
	action(sim,1)
	if holds(sim,foe):
		sim.interrupt(foe,"engaged")
		if boundary and chase: pursue(sim)

func pursue(sim):
	var s=sim.state
	if not s.duel.last:return
	var occupied={}
	for id in sim.ids:
		if id!=foe:occupied[sim.nav.tile(s.people[id].pos)]=id
	var path=sim.nav.route(s.people[foe].pos,s.duel.last,occupied)
	if path.size()>1 and not path[1] in occupied:s.steps[foe]=sim.nav.cm(path[1])

func phase(sim,i):
	var t=sim.state.duel.turns[i]
	if t[3]:return "Down"
	if t[0]<0:return "Pursuing" if holds(sim,actors[i]) else "Ready"
	var age=sim.state.tick-t[0]
	var a=rule(i)
	return "Wind-up" if age<a[5] else ("Strike" if age<a[5]+a[6] else "Recovery")

func hud(sim):
	var s=sim.state
	if not role[3]:return "Neutral / "+foe
	if ended(sim):return "Incapacitated   •   F9 restore" if s.duel.turns[0][3] else "Objective complete   •   "+title+" subdued"
	var a=rule(0)
	return "Subdue %s   %.1f m   %s %d / %s     You %d / %s    F  %s    C  interrupt"%[title,sim.position(foe).distance_to(player_at) if player_at!=null else 0.0,health,s.rpg.actors[foe].current[health],phase(sim,1),s.rpg.actors.player.current[health],phase(sim,0),a[2]]+("\n"+last_event if s.tick-event_tick in range(0,36) else "")
