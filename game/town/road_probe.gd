extends RefCounted
# Exported acceptance harness. Observation only moves the observer and pumps
# real streamed cells. Simulation receives no visibility hints from the probe.
var h
var s
var who
var samples=[]
var tree
var views=[]
var mode
var started
var elapsed_us=0

func step(t):
	var delta=t-s.state.tick
	var begin=Time.get_ticks_usec()
	s.advance(delta,false)
	elapsed_us+=Time.get_ticks_usec()-begin
	h.db.advance(delta)
	h.present_world(1.0/60)

func watch(x,z=14):
	h.player.position=Vector3(x,.04,z)
	await h.settle(h.player.position)
	h.present_world(1.0/60)
	h.follow()
	await tree.physics_frame
	await tree.physics_frame

func record():
	var actors={}
	var handles={}
	var cells=[]
	for key in h.grid.live: cells.append([key.x,key.y] if s.rules.has("network") else key.x)
	for child in h.get_children():
		if child.has_meta("persistent_actor"):
			var id=child.get_meta("persistent_actor")
			h.check(not actors.has(id) and h.actors.get(id)==child,"duplicate or stale view")
			actors[id]=[roundi(child.position.x*100),roundi(child.position.z*100)]
			handles[id]=str(child.get_instance_id())
	h.check(actors.size()==h.actors.size(),"unbound view")
	var state=s.state
	var positions={}
	var coins={}
	for id in s.ids:
		positions[id]=state.people[id].pos
		coins[id]=state.people[id].cash
	var cursor=state.region.queue[who]
	var snapshot={"tick":state.tick,"cells":cells,"views":actors,"handles":handles,"poses":positions,
		"coins":coins,"owner":state.rpg.stacks[s.region.spec.cargo].bag if s.region.spec.cargo else "","place":cursor.place,
		"eta":state.region.get("eta",0),"count":state.region.history.size(),"hash":s.digest()}
	samples.append(snapshot)

func key(code):
	h.input_test.key(code)
	h.input_test.key(code,false)

func run(host):
	h=host
	tree=h.get_tree()
	s=h.living.sim
	who=s.region.spec.traveler
	mode=h.args[-1]
	h.input_test.host=h
	if s.rules.has("network"):
		if s.region.continuous: await season()
		elif s.region.daily: await obligations()
		else: await network()
		return
	var gate=s.rules.journey.barrier
	var before=s.state.duplicate(true)
	if mode=="destination": await watch(160)
	elif mode!="late": await watch(29)
	record()
	for t in [120,195,240,315,1025,1175,1199,1200,1201,2100,2107,2675,2700,2825,4175,4199,4200,4201,4350,4375,4434,4435,4436,4560,4800]:
		step(t)
		if mode=="intercept" and t==2100:
			await watch(72)
			h.check(h.nearest()==who,"courier contact")
			key(KEY_E)
			h.check(h.living.panel.visible,"inspect input")
		if mode=="intercept" and t==2107:
			var hash1=s.digest()
			key(KEY_F5)
			var slot=h.save_slot()
			h.check(slot.latest()!=null,"save on road")
			step(3500)
			key(KEY_F9)
			h.check(s.digest()==hash1 and s.state.tick==2107,"restore exact journey")
			for suffix in [".a",".b"]:
				if FileAccess.file_exists(slot.path+suffix): DirAccess.remove_absolute(slot.path+suffix)
			for i in 100:
				await watch(127)
				record()
				await watch(72)
				record()
		if mode=="blocked" and t==2100:
			await watch(97,12)
			h.check(h.nearest()==gate,"road gate proximity")
			key(KEY_E)
			h.check(not s.state.gates[gate] and h.objects[gate].collision_layer==1,"closed gate")
		if mode=="blocked" and t==2825:
			h.check(s.state.people[who].pos==[9500,1200],"stopped before gate")
			await tree.physics_frame
			await tree.physics_frame
			h.check(h.player.test_move(h.player.global_transform,Vector3.LEFT*1.5),"blocked player")
			key(KEY_E)
			h.check(s.state.gates[gate],"open gate")
		if mode=="pause" and t==2100:
			await watch(72)
			key(KEY_T)
			h.check(s.state.region.eta==4350,"explicit delay")
		if t==4175 and mode not in ["destination","late"]: await watch(160)
		if t==4800 and mode=="late":
			h.check(h.grid.live.is_empty() and h.actors.is_empty(),"first visit had no resident views")
			record()
			await watch(160)
		record()
	print("JOURNEY ",JSON.stringify({"mode":mode,"samples":samples,"state":s.state,"elapsed_us":elapsed_us,"loaded":h.grid.inserted,"evicted":h.grid.evicted}))
	print("ROAD failures=",h.failures)
	tree.quit(h.failures)

func network():
	var net=s.region
	var end=net.positions[1]
	var start=net.positions[0]
	var barrier=net.roads[0]
	if mode=="destination": await watch(end.x,end.y+2)
	if mode=="intercept": await watch(start.x,start.y+2)
	if mode=="open":
		var mid=(start+end)/2
		await watch(mid.x+1,mid.y+1)
		h.check(h.nearest()==barrier and not s.state.gates[barrier],"reach closed barrier")
		key(KEY_E)
		h.check(s.state.gates[barrier],"open alternative")
	record()
	for t in [180,300,425,450,600,1000,1625,1873,2410,2825,3440,4025,4870,5100,5370,6600,7770,8200]:
		step(t)
		if mode in ["intercept","open"] and t==1000:
			var p=s.position(who)
			await watch(p.x+1,p.z+1)
			h.check(h.actors.has(who),"intercept")
			var prior=s.digest()
			h.check(not s.road_command(s.state.region.queue[who].place) and s.digest()==prior,"reject occupied closure")
			key(KEY_F5)
			var slot=h.save_slot()
			h.check(slot.latest()!=null,"mid-journey bank")
			step(8100)
			key(KEY_F9)
			h.check(s.digest()==prior,"exact recovery")
			for suffix in [".a",".b"]:
				if FileAccess.file_exists(slot.path+suffix): DirAccess.remove_absolute(slot.path+suffix)
			for repeat in 6:
				await watch(end.x,end.y+2)
				record()
				await watch(p.x+1,p.z+1)
				record()
		if t==8200 and mode=="late":
			h.check(h.grid.live.is_empty() and h.actors.is_empty(),"no scenes until first visit")
			record()
			await watch(end.x,end.y+2)
		record()
	h.check(s.state.region.sales==net.spec.cargo_ids.size(),"all deliveries")
	print("NETWORK ",JSON.stringify({"mode":mode,"samples":samples,"state":s.state,"elapsed_us":elapsed_us,"loaded":h.grid.inserted,"evicted":h.grid.evicted}))
	print("ROAD failures=",h.failures)
	tree.quit(h.failures)

func obligations():
	var net=s.region
	var origin=net.positions[0]
	var dest=net.positions[1]
	var before=OS.get_static_memory_usage()
	var original=s.digest()
	if mode=="station": await watch(dest.x,dest.y+2)
	if mode=="interrupt":
		var seller=net.cargo.keys()[0] if net.cargo else who
		var p=s.position(seller)
		await watch(p.x-.8,p.z)
		h.check(h.nearest()==seller,"reach seller")
		var coins=s.state.rpg.wallet
		var stock=s.state.people[seller].food
		key(KEY_G)
		h.check(s.state.player_food==1 and s.state.rpg.wallet==coins-1 and s.state.people[seller].food==stock-1,"paid meal")
		if net.cargo:
			var uid=net.cargo[seller]
			h.check(s.state.rpg.stacks[uid].bag==seller and not s.inventory.transfer(seller,seller,"player",uid,1),"reserved parcel")
		h.check(s.road_command(net.roads[1]),"bar last exit")
	record()
	step(1000)
	if mode=="interrupt":
		h.check(s.state.region.queue[who].activity=="no route","interrupted worker")
		h.check(s.road_command(net.roads[0]),"open direct road")
	step(2100)
	if mode=="interrupt":
		while s.state.tick<5000 and not s.state.region.queue[who].moving: step(s.state.tick+100)
	if mode in ["intercept","interrupt"]:
		var p=s.position(who)
		await watch(p.x+1,p.z+1)
		h.check(h.actors.has(who) and s.state.region.queue[who].moving,"intercept moving worker")
		var saved=s.digest()
		key(KEY_F5)
		var slot=h.save_slot()
		h.check(slot.latest()!=null,"publish travel bank")
		step(76000)
		key(KEY_F9)
		h.check(s.digest()==saved,"restore exact work journey")
		for suffix in [".a",".b"]:
			if FileAccess.file_exists(slot.path+suffix): DirAccess.remove_absolute(slot.path+suffix)
		for i in 4:
			await watch(dest.x,dest.y+2)
			await watch(origin.x,origin.y+2)
	record()
	for day in 7:
		for offset in [6000,16000,42000,86400]:
			step(day*86400+offset)
			record()
	if mode=="late":
		h.check(h.grid.live.is_empty() and h.actors.is_empty(),"no observers")
		await watch(origin.x,origin.y+2)
		record()
	var digest=s.digest()
	var slot=h.save_slot()
	h.check(slot.save_state(h.ledger,s.state.tick,h.player.position),"seven day bank")
	step(604900)
	h.check(h.restore(slot) and digest==s.digest(),"seven day recovery")
	var bytes=FileAccess.get_file_as_bytes(slot.path+".a").size()
	for suffix in [".a",".b"]:
		if FileAccess.file_exists(slot.path+suffix): DirAccess.remove_absolute(slot.path+suffix)
	print("DAILY ",JSON.stringify({"world":h.world_id,"mode":mode,"initial":original,"hash":digest,"samples":samples,"state":s.state,"elapsed_us":elapsed_us,"bank_bytes":bytes,"static_before":before,"static_after":OS.get_static_memory_usage(),"peak_bytes":OS.get_static_memory_peak_usage(),"evicted":h.grid.evicted}))
	print("DAILY failures=",h.failures)
	tree.quit(h.failures)

func season():
	var net=s.region
	var seller=net.cargo.keys()[0] if net.cargo else who
	var point=s.position(seller)
	if mode=="late":
		h.check(s.buy_meal(seller,point),"meal")
		for role in ["food","cash"]:
			h.check(s.inventory.transfer_balance("player","player",net.locker,role,1),"deposit")
	else:
		await watch(point.x,point.z)
		h.check(h.nearest()==seller,"seller")
		key(KEY_G)
		key(KEY_K)
		key(KEY_L)
	h.check(s.state.rpg.supplies[net.locker]=={"food":1,"cash":1},"personal locker")
	var hashes=[]
	for day in 90:
		var base=day*86400
		if day in [4,30,64]:
			step(base+1)
			h.check(s.road_command(net.roads[1]),"block")
			step(base+3000)
			h.check(s.state.region.history.any(func(e): return e.actor==who and e.event=="blocked"),"blocked")
			h.check(s.road_command(net.roads[1]),"reopen")
		if mode!="late" and day in [2,31,65]:
			step(base+2100)
			var pos=s.position(who)
			await watch(pos.x+.8,pos.z)
			record()
			h.check(h.actors.has(who) and s.state.region.queue[who].moving,"moving")
			var saved=s.digest()
			key(KEY_F5)
			step(base+5500)
			key(KEY_F9)
			h.check(s.digest()==saved,"checkpoint travel restore")
			var slot=h.save_slot()
			for suffix in [".a",".b"]:
				if FileAccess.file_exists(slot.path+suffix): DirAccess.remove_absolute(slot.path+suffix)
		step(base+86400)
		hashes.append(s.digest())
	if mode=="late":
		h.check(h.grid.live.is_empty() and h.actors.is_empty(),"offscreen")
		await watch(point.x,point.z)
	record()
	h.check(s.state.tick==7776000 and s.restore(s.state,true),"90 days")
	if mode!="late":
		for code in [KEY_K,KEY_L]:
			var e=InputEventKey.new()
			e.keycode=code
			e.physical_keycode=code
			e.shift_pressed=true
			e.pressed=true
			Input.parse_input_event(e)
			Input.flush_buffered_events()
			h.input_test.key(code,false)
		h.check(s.state.rpg.supplies[net.locker]=={"food":0,"cash":0} and s.state.player_food==1 and s.state.rpg.wallet==s.rules.network.pocket-1,"withdraw after 90 days")
		h.check(s.restore(s.state,true),"withdrawal replay")
	print("SEASON ",JSON.stringify({"hashes":hashes,"samples":samples,"elapsed_us":elapsed_us,"world":h.world_id,"mode":mode}))
	print("SEASON failures=",h.failures)
	tree.quit(h.failures)
