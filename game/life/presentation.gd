extends RefCounted
var sim=preload("res://life/sim.gd").new()
var labels={}
var panel=Label.new()
var selected=""
var sheet=false
var next_refresh=0
var names={}
var pack

func setup(host,data):
	names=host.world.config.get("names",{})
	pack=data
	var issue=sim.setup(data)
	if issue: return issue
	host.add_child(panel)
	panel.position=Vector2(28,70)
	panel.add_theme_font_size_override("font_size",16)
	panel.add_theme_constant_override("outline_size",5)
	panel.visible=false
	return ""

func badge(node,id,height):
	var label=Label3D.new()
	label.position.y=height
	label.font_size=34
	label.outline_size=8
	label.pixel_size=.003 if sim.region else .005
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.visibility_range_end=18
	node.add_child(label)
	labels[id]=label

func site(host,id):
	if id in sim.places and not sim.region: badge(host.objects[id],id,host.db.lookup(id).size[1]+.36)

func description(id):
	var name=names.get(id,id.get_slice(":",1).capitalize())
	if id in sim.ids:
		var a=sim.state.people[id]
		if sim.region:
			var c=sim.state.region.queue[id]
			var activity="paused" if c.get("resume",0)>sim.state.tick else c.activity
			var cargo=false
			for uid in sim.region.spec.get("cargo_ids",[sim.region.spec.cargo]):
				if sim.state.rpg.stacks[uid].bag==id: cargo=true
			return "%s   %s   /   %s     %d coins%s"%[name,names.get(c.place,c.place.get_slice(":",1).capitalize()),activity,a.cash,"   + cargo" if cargo else ""]
		var verb="waiting" if a.task.is_empty() else a.task.op+" / "+a.task.target.get_slice(":",1)
		return "%s   %s   ·   %s   H %d   F %d   Meals %d   Coins %d"%[name,a.role,verb,a.hunger,a.fatigue,a.food,a.cash]
	var s=sim.state.sites[id]
	if s.protected: return name+"   /   protected"
	match s.kind:
		"shop": return name+"   /   "+(("Open" if sim.staffed(id) else "Unstaffed") if s.open and sim.inside(s.hours) else "Closed")+"   /   "+str(s.stock)+" meals"
		"mill": return name+"   /   "+str(s.cash)+" coins"
		"bed": return name+"   /   "+("Reserved" if not s.open else ("Busy" if sim.state.leases.has(id) else "Free"))
		"safe": return "Alarm   /   "+("Clear" if sim.state.alarm else "Ring")
	return name+"   /   "+str(s.stock)+" meals"

func action(id):
	if sim.society:
		if id in sim.society.properties: return "G  Request property    T  Take without permission    /    "+description(id)
		if id in sim.society.recipients: return "R  Send witness report    /    "+description(id)
		if not sim.society.allowed(id): return "Service restricted    /    "+description(id)
	if sim.region:
		if id in sim.ids: return "E  Inspect    "+("G  Meal 1 coin    " if sim.rules.has("network") and sim.region.daily else "")+("T  Ask to wait    " if not sim.rules.has("network") and id==sim.region.spec.traveler else "")+description(id)
		return "E  Inspect    "+description(id)
	if id in sim.ids: return "E  Inspect     G  Give meal     T  Tell about shops     /     "+description(id)
	var kind=sim.state.sites[id].kind
	var hint={"shop":"E  Toggle shop     G  Take meal","safe":"E  Toggle alarm","bed":"E  Reserve / release","mill":"E  Inspect","pantry":"E  Inspect"}
	return hint[kind]+"     /     "+description(id)

func interact(id,key,where=null):
	if sim.society and id in sim.society.properties:
		if key in [KEY_G,KEY_T]:
			return "Collected" if sim.society.take(sim,id,where,key==KEY_T) else "Unavailable or wrong access"
		return description(id)
	if sim.society and not sim.society.allowed(id): return "Faction access refused"
	if sim.region:
		if key==KEY_G and sim.rules.has("network") and sim.region.daily and id in sim.ids:
			return "Bought a meal for 1 coin" if sim.buy_meal(id,where) else "No spare meal, too far away or out of coins"
		if not sim.rules.has("network") and id==sim.region.spec.traveler and key==KEY_T: return "Waiting 150 ticks" if sim.road_command("pause") else "Not traveling"
		panel.visible=true
		sheet=false
		next_refresh=0
		return description(id)
	if id in sim.ids:
		selected=id
		if key==KEY_G: return "Shared a meal" if sim.intervene("gift",id) else "Take a meal at an open shop first"
		if key==KEY_T:
			for target in sim.places:
				if sim.state.sites[target].kind=="shop": sim.intervene("tell",id,target)
			return "Shared market news"
		sheet=false
		panel.visible=true
		return description(id)
	if id not in sim.places: return ""
	var s=sim.state.sites[id]
	if key==KEY_G: return "Meal collected" if sim.intervene("take",id) else "Unavailable"
	if key==KEY_E:
		if s.kind in ["shop","bed"]: sim.intervene("open",id,not s.open)
		if s.kind=="safe": sim.intervene("alarm","",not sim.state.alarm)
	return description(id)

func dump():
	var file=FileAccess.open("user://millwater-trace.json",FileAccess.WRITE)
	if not file: return "Cannot write trace"
	file.store_string(JSON.stringify({"tick":sim.state.tick,"traces":sim.traces,"state":sim.state,"pack":pack.id}))
	file.close()
	return "Decision snapshot saved   /   Open Live trace in Construction Kit"

func update(host):
	if sim.inventory.equipment:
		preload("res://town/outfit_view.gd").sync(host.avatar,"player",sim.inventory)
	for id in sim.ids:
		var pos=sim.position(id)
		var visible=host.grid.live.has(Vector2i(floori(pos.x/24),floori(pos.z/24)))
		if not visible and host.actors.has(id):
			host.actors[id].free()
			host.actors.erase(id)
			host.motions.erase(id)
			labels.erase(id)
		elif visible and not host.actors.has(id):
			var npc=host.human(host,"Idle",host.world.scenes[host.db.lookup(id).definition])
			npc.global_position=pos
			host.actors[id]=npc
			npc.set_meta("persistent_actor",id)
			var ap=npc.find_child("AnimationPlayer",true,false)
			ap.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
			host.motions[id]=[ap,0.0]
			badge(npc,id,2.13)
		if visible and sim.inventory.equipment: preload("res://town/outfit_view.gd").sync(host.actors[id],id,sim.inventory)
	if sim.state.tick<next_refresh: return
	next_refresh=sim.state.tick+10
	for id in labels.keys():
		if not is_instance_valid(labels[id]):
			labels.erase(id)
			continue
		if id in sim.ids:
			var t=sim.state.people[id].task
			var activity="waiting" if t.is_empty() else t.op
			if sim.region:
				var c=sim.state.region.queue[id]
				activity="paused" if c.get("resume",0)>sim.state.tick else c.activity
			if sim.melee and id in sim.melee.roles and sim.melee.roles[id][3]:
				activity=sim.melee.phase(sim,sim.melee.actors.find(id))
				labels[id].modulate=Color("ffad73") if activity=="Wind-up" else Color.WHITE
				labels[id].visible=activity!="Down"
			labels[id].text=names.get(id,id.get_slice(":",1).capitalize())+"  /  "+activity
		else: labels[id].text=description(id)
	if panel.visible and sheet:
		panel.text=summary()
	elif panel.visible:
		var lines=[host.world.config.title+"     /     tick %d      Meals carried %d      Tab  Hide     F8  Export decisions"%[sim.state.tick,sim.state.player_food]]
		for id in sim.ids: lines.append(description(id))
		if sim.region:
			var r=sim.state.region
			var c=r.queue[sim.region.spec.traveler]
			if sim.rules.has("network") and sim.region.daily: lines.append("Day %d   /   Your coins %d    /    Meals eaten %d"%[1+sim.state.tick/86400,sim.state.rpg.wallet,sim.state.eaten])
			elif sim.rules.has("network"): lines.append("Deliveries   %d / %d     Meals eaten   %d"%[r.sales,sim.region.spec.cargo_ids.size(),sim.state.eaten])
			else: lines.append("Gate ETA   "+("blocked" if c.waiting else str(r.eta))+"     /     "+("Delivery complete" if r.sold else "In progress"))
			for e in r.history.slice(maxi(0,r.history.size()-4)): lines.append("%d    %s    %s"%[e.tick,names.get(e.actor,e.actor),e.event])
		if selected and sim.traces[selected].size():
			var entry=sim.traces[selected].back()
			lines.append("Last event   /   "+selected+"   "+JSON.stringify(entry).left(116))
		panel.text="\n".join(lines)


func locker():
	for id in sim.inventory.schema.containers:
		if sim.inventory.bags[id].owner=="player": return id
	return ""

func exchange():
	var bag=locker()
	var inv=sim.inventory
	if not bag: return false
	var src="player"
	var dst=bag
	for row in sim.state.rpg.stacks.values():
		if row.bag==bag and inv.definitions[row.item].limit==1:
			src=bag
			dst="player"
			break
	for uid in sim.state.rpg.stacks:
		var row=sim.state.rpg.stacks[uid]
		if row.bag==src and inv.definitions[row.item].limit==1:
			var ok=inv.transfer("player",src,dst,uid,1)
			next_refresh=0
			return ok
	return false

func summary():
	var inv=sim.inventory
	var actor=inv.inspect("player")
	if inv.equipment: return gear_summary(inv,actor)
	var lines=[inv.schema.title+"     /     I   Close",""]
	for group in ["attributes","skills","derived"]:
		var fields=[]
		for name in inv.schema[group]:
			var v=actor.derived[name] if group=="derived" else actor.stats[name]
			var prefix=str(actor.current[name])+"/" if name in actor.current else ""
			fields.append(inv.display(name)+"  "+prefix+str(v))
		lines.append(group.capitalize()+"     "+ "     ".join(fields))
	if inv.growth: lines.append(inv.growth.describe(sim.state.rpg,true))
	for bag in ["player",locker()]:
		if not bag: continue
		lines.append("")
		lines.append(bag.capitalize())
		var contents=inv.inspect(bag)
		for row in contents.balances.values():
			lines.append("    "+inv.definitions[row.definition].name+"  x"+str(row.count))
		for uid in contents.instances:
			var row=contents.instances[uid]
			lines.append("    "+inv.definitions[row.item].name+"  x"+str(row.count)+"     "+uid)
	if sim.rules.has("network") and sim.region.continuous:
		lines.append("K   Store meal     L   Store coin     Shift + K / L   Withdraw")
	elif locker(): lines.append("R   Move unique item between pack and locker")
	return "\n".join(lines)

var chosen=""
var result_text=""

func selection():
	var rows=[]
	var inv=sim.inventory
	for uid in sim.state.rpg.stacks:
		var row=sim.state.rpg.stacks[uid]
		if row.item in inv.equipment.items and row.bag in ["player",locker(),inv.equipment.GROUND]: rows.append(uid)
	rows.sort()
	if not chosen in rows: chosen=rows[0] if rows else ""
	return rows

var selected_effect=0

func inventory_input(host,code):
	var service=sim.inventory.effects
	if service and service.selectable and code in [KEY_BRACKETLEFT,KEY_BRACKETRIGHT,KEY_ENTER,KEY_BACKSPACE]:
		var r=sim.state.rpg
		if code in [KEY_BRACKETLEFT,KEY_BRACKETRIGHT]:
			selected_effect=posmod(selected_effect+(1 if code==KEY_BRACKETRIGHT else -1),service.selectable.size())
			result_text=""
		else:
			var cancel=code==KEY_BACKSPACE
			var serial=r.fx.sequence+1
			if cancel:
				serial=-1
				for e in r.fx.entries:
					if e[1]==service.selectable[selected_effect] and service.people[e[2]]=="player" and service.people[e[3]]=="player": serial=e[0]
			var applied=service.request(sim.inventory,service.ids[service.selectable[selected_effect]],"player","player",serial,cancel,host.player.position)
			result_text=("Cancelled" if cancel else "Applied") if applied else "Check range, supply, cost, immunity or stack limit"
		next_refresh=0
		panel.text=summary()
		return true
	if code not in [KEY_UP,KEY_DOWN,KEY_E,KEY_R,KEY_G,KEY_X]: return false
	var rows=selection()
	if not rows: return true
	var inv=sim.inventory
	var row=inv.state.rpg.stacks[chosen]
	var ok=false
	match code:
		KEY_UP,KEY_DOWN:
			chosen=rows[posmod(rows.find(chosen)+(1 if code==KEY_DOWN else -1),rows.size())]
			ok=true
		KEY_E: ok=inv.wear("player",chosen,not row.worn)
		KEY_R:
			if row.bag in ["player",locker()]: ok=inv.transfer("player",row.bag,locker() if row.bag=="player" else "player",chosen,row.count)
		KEY_G:
			if row.bag==inv.equipment.GROUND: ok=inv.transfer("player",row.bag,"player",chosen,row.count)
			elif row.bag=="player": ok=inv.dispose(chosen,"drop")
		KEY_X: ok=inv.dispose(chosen,"sell",host.nearest())
	result_text="" if ok else "Unavailable. Check owner, slot, funds, condition and requirements."
	next_refresh=0
	panel.text=summary()
	return true

func gear_summary(inv,actor):
	var gear=inv.equipment
	var rows=selection()
	var fields=[]
	for name in actor.stats:
		var v=actor.stats[name]
		fields.append("%s  %d"%[inv.display(name),v]+(" (%d earned)"%actor.earned[name] if v!=actor.earned[name] else ""))
	var pools=[]
	for name in actor.current: pools.append("%s  %d / %d"%[inv.display(name),actor.current[name],actor.derived[name]])
	var text=PackedStringArray(["INVENTORY      Equipment weight %d g     Coins %d     Food %d"%[actor.grams,sim.state.rpg.wallet,sim.state.player_food],"     ".join(fields),"     ".join(pools),""])
	var start=maxi(0,rows.find(chosen)-4)
	for uid in rows.slice(start,start+9):
		var r=sim.state.rpg.stacks[uid]
		var d=gear.items[r.item]
		var location="WORN" if r.worn else ("Pack" if r.bag=="player" else ("Dropped" if r.bag==gear.GROUND else "Locker"))
		text.append("%s %s   %s  ×%d    %d g each   %d coins    %.2f%%"%[">" if uid==chosen else " ",location,d.name,r.count,d.grams,d.price,r.condition*.01])
	if chosen:
		var row=sim.state.rpg.stacks[chosen]
		var d=gear.items[row.item]
		text.append("\n"+chosen+"     "+gear.summary(row.item))
		text.append("Slots    "+", ".join(d.slots))
	for uid in actor.instances:
		var r=actor.instances[uid]
		if not r.item in gear.items: text.append(inv.definitions[r.item].name+" ×"+str(r.count))
	if inv.growth: text.append(inv.growth.describe(sim.state.rpg,true))
	text.append("\n↑ ↓  Select    E  Wear / remove    R  Locker    G  Drop / recover    X  Sell to nearby resident    I  Close")
	if inv.effects and inv.effects.selectable:
		var fx=inv.effects
		var i=fx.selectable[selected_effect]
		var rule=fx.rules[i]
		var target=fx.names[(fx.stat_names if rule[0] else fx.pool_names)[rule[1]]]
		var cost="   cost %d %s"%[rule[8],fx.names[fx.pool_names[rule[7]]]] if rule[8] else ""
		var origin=fx.bound_origins[i]
		var hint=[""," • carry "," • within 3 m of "," • use %d × "%fx.costs[i]][fx.sources[i]]+fx.names.get(origin,names.get(origin,origin))
		text.append("[ ]  Select    Enter  Use    Backspace  Cancel    "+fx.names[fx.ids[i]]+"   %+d %s"%[rule[2],target]+cost+hint)
		text.append("Active   "+", ".join(fx.describe(sim.state.rpg,sim.state.tick).slice(0,3)))
	text.append(result_text)
	return "\n".join(text)
