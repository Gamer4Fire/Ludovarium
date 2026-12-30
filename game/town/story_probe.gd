extends RefCounted
var h
var sim
var quest
var prefix
var who
var test
var tree
var frames=[]
var last=0

func key(code):
	h.input_test.key(code)
	h.input_test.key(code,false)

func verify(value,label):
	h.check(value,label)

func id(k): return prefix+":"+k

func say(k):
	var n=quest.rows()[quest.ids.find(id(k))]
	h.player.position=quest.point(n.who)
	h.conversation.close_panel()
	key(KEY_Q)
	var slot=quest.choices(n.who).find(n)
	verify(h.conversation.speaker==n.who and slot>=0,"speaker "+k)
	if slot>=0: key(KEY_1+slot)

func sample():
	var t=Time.get_ticks_usec()
	if last: frames.append([t-last,sim.state.tick,h.grid.spent_us,h.grid.live.size(),int(h.conversation.panel.visible),int(h.player.is_on_floor())])
	last=t

func photo(tag):
	if test!="capture-story" or DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	h.get_viewport().get_texture().get_image().save_png(OS.get_environment("LUDO_RECEIPTS")+"/"+prefix+"-"+tag+".png")

func pacing():
	tree.process_frame.connect(sample)
	h.input_test.key(KEY_W)
	for i in 90: await tree.physics_frame
	h.input_test.key(KEY_W,false)
	h.player.position=quest.point(who)+Vector3(0,.05,1.2)
	key(KEY_Q)
	verify(h.conversation.speaker==who,"proximity")
	key(KEY_1)
	verify(quest.stage().id==id("proof" if quest.draft.schema==1 else "active"),"intro")
	for i in 45: await tree.physics_frame
	await photo("talk")
	h.conversation.close_panel()
	key(KEY_J)
	for i in 120: await tree.physics_frame
	await photo("journal")
	key(KEY_J)
	h.input_test.key(KEY_W)
	for i in 120: await tree.physics_frame
	h.input_test.key(KEY_W,false)
	tree.process_frame.disconnect(sample)
	print("SESSION ",JSON.stringify(frames))
	finish()

func finish():
	print("ADVENTURE failures=",h.failures)
	tree.quit(h.failures)

func run(host):
	h=host
	tree=h.get_tree()
	sim=h.living.sim
	quest=h.story
	prefix=h.scenario
	test=h.args[-1]
	who=quest.rows()[quest.ids.find(id("discover" if quest.draft.schema==1 else "accept"))].who
	while h.loading: await tree.process_frame
	for i in 12: await tree.physics_frame
	if test in ["pace","capture-story"]:
		await pacing()
		return
	h.set_physics_process(false)
	if quest.draft.schema==2:
		await coordinated()
		return
	var slot=h.save_slot()
	say("discover")
	var intro=quest.snapshot()
	key(KEY_ESCAPE)
	verify(not h.conversation.panel.visible and quest.stage().id==id("proof"),"interruption")
	key(KEY_F5)
	verify(slot.latest()!=null,"bank intro")
	say("bargain")
	verify(quest.snapshot()==intro,"required objectives")
	say("false")
	verify(quest.snapshot()==intro,"unavailable topic")
	say("bell")
	verify(quest.done(id("bell")),"objective")
	key(KEY_F9)
	verify(quest.snapshot()==intro,"resume")
	while h.loading: await tree.process_frame
	say("bell")
	key(KEY_Q)
	var witness=quest.rows()[quest.ids.find(id("witness"))].who
	if sim.region:
		h.player.position=quest.point(witness)
		key(KEY_Q)
		h.advance_world(35.0)
		h.conversation.refresh(true)
		verify(not h.conversation.panel.visible and not quest.done(id("witness")),"travel interrupts")
		verify(quest.attempt(id("witness"),h.player.position)!="Ready","distant")
	say("witness")
	verify(quest.done(id("witness")),"optional")
	h.conversation.close_panel()
	h.player.position=quest.point(quest.rows()[quest.ids.find(id("survey"))].who)
	verify(quest.trigger(h.player.position)!=null and quest.trigger(h.player.position)==null,"visit once")
	say("bluff")
	verify(quest.stage().id==id("broken"),"failure")
	say("repair")
	verify(quest.stage().id==id("proof"),"recovery")
	var before=quest.snapshot()
	var money=sim.state.rpg.wallet
	var cash=sim.state.people[who].cash
	var action="keep" if test=="alternate" else "bargain"
	h.player.position=quest.point(who)
	key(KEY_F5)
	verify(slot.latest()!=null and slot.latest().generation==2,"pre transition")
	say(action)
	var after=quest.snapshot()
	verify(quest.stage().id==id("vow" if test=="alternate" else "pass"),"branch")
	var reward=0 if sim.region else (1 if test=="alternate" else 2)
	verify(sim.state.rpg.wallet==money+reward and sim.state.people[who].cash==cash-reward,"posting")
	if sim.region: verify(sim.state.gates[sim.region.roads[0]]==(test!="alternate"),"road effect")
	var hash_after=sim.digest()
	verify(quest.attempt(id(action),h.player.position,true)!="Ready" and sim.digest()==hash_after,"duplicate")
	key(KEY_F9)
	verify(quest.snapshot()==before and sim.state.rpg.wallet==money,"rewind")
	while h.loading: await tree.process_frame
	say(action)
	verify(quest.snapshot()==after and sim.digest()==hash_after,"repeat equivalence")
	key(KEY_F5)
	verify(slot.latest()!=null and slot.latest().generation==3,"publish outcome")
	h.conversation.close_panel()
	h.player.position=Vector3(87,.05,10)
	await h.settle(h.player.position)
	h.player.position=quest.point(who)
	await h.settle(h.player.position)
	key(KEY_F9)
	verify(quest.snapshot()==after and sim.digest()==hash_after and quest.attempt(id(action),h.player.position,true)!="Ready","reload and churn")
	print("OUTCOME ",JSON.stringify({"name":prefix,"mode":test,"snapshot":after,"balance":[money,sim.state.rpg.wallet,cash,sim.state.people[who].cash],"gates":sim.state.get("gates",{}),"evicted":h.grid.evicted,"hash":hash_after}))
	for suffix in [".a",".b"]:
		if FileAccess.file_exists(slot.path+suffix): DirAccess.remove_absolute(slot.path+suffix)
	finish()

func take(action):
	var n=quest.rows()[quest.ids.find(action)]
	h.player.position=quest.point(n.who)
	h.conversation.close_panel()
	key(KEY_Q)
	var i=quest.choices(n.who).find(n)
	verify(i>=0 and h.conversation.speaker==n.who,"missing "+action)
	if i>=0: key(KEY_1+i)

func coordinated():
	var side="ferry" if sim.region else "array"
	var free="verse" if sim.region else "tuning"
	var initial=sim.digest()
	take(id("gossip"))
	take(id("gossip"))
	verify(not quest.core.journal() and initial==sim.digest(),"repeatable conversation")
	take(free+":finish")
	verify(quest.stages()==[id("offer"),side+":offer",free+":end"],"optional independent quest")
	take(side+":accept")
	take(id("accept"))
	verify(quest.stages()==[id("active"),side+":active",free+":end"],"parallel activation")
	var slot=h.save_slot()
	key(KEY_F5)
	verify(slot.latest()!=null,"overlap bank")
	var previous=quest.snapshot()
	verify(quest.attempt(side+":finish",quest.point(who),true)!="Ready" and previous==quest.snapshot(),"dependency")
	if sim.region:
		var actor=quest.rows()[quest.ids.find(id("finish"))].who
		for i in 600:
			h.advance_world(0.5)
			if sim.state.region.queue[actor].moving: break
		verify(sim.state.region.queue[actor].moving,"travel")
		print("INTERCEPT ",actor," ",sim.state.tick," ",quest.point(actor))
		h.player.position=quest.point(actor)
		await h.settle(h.player.position)
		h.present_world(1.0/60)
		verify(actor in h.actors,"physical traveler")
	take(id("finish"))
	take(side+":finish")
	var complete=quest.snapshot()
	var hash_after=sim.digest()
	verify(complete.stage==[id("end"),side+":end",free+":end"],"both endings")
	verify(complete.log[3][1]==complete.log[4][1],"same tick")
	key(KEY_F5)
	h.conversation.close_panel()
	h.player.position=Vector3(87,.05,10)
	await h.settle(h.player.position)
	key(KEY_F9)
	verify(quest.snapshot()==complete and sim.digest()==hash_after,"recover")
	verify(quest.attempt(side+":finish",quest.point(who),true)!="Ready","reward duplicate")
	print("COORDINATED ",JSON.stringify({"story":complete,"world":hash_after,"wallet":sim.state.rpg.wallet,"payer":sim.state.people[who].cash,"evicted":h.grid.evicted,"gates":sim.state.get("gates",{})}))
	for suffix in [".a",".b"]:
		if FileAccess.file_exists(slot.path+suffix): DirAccess.remove_absolute(slot.path+suffix)
	finish()
