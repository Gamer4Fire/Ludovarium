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
	var lines=[inv.schema.title+"     /     I   Close",""]
	for group in ["attributes","skills","derived"]:
		var fields=[]
		for name in inv.schema[group]:
			var v=actor.derived[name] if group=="derived" else actor.stats[name]
			var prefix=str(actor.current[name])+"/" if name in actor.current else ""
			fields.append(name+"  "+prefix+str(v))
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
