extends "res://town/location_probe.gd"
# Black-box input replay. No teleport, quest mutation, or simulation stepping.
var path=[]
var states=[]
var tree
var sim
var file
func sample(label):
	var inv=sim.inventory
	states.append([label,sim.state.tick,h.story.snapshot(),inv.balance("player","cash"),sim.state.people["harbor:gia"].cash,sim.state.rpg.actors.player.current.Vitality,inv.quantity("player",inv.effects.origins[0]),str(sim.position("harbor:bea")),str(sim.position("harbor:gia"))])
	print(label," ",states[-1])

func walk(code,z):
	h.input_test.key(KEY_SHIFT)
	h.input_test.key(code)
	for j in 380:
		await tree.physics_frame
		var p=h.player.position
		path.append([sim.state.tick,p.x,p.y,p.z])
		if (code==KEY_W and p.z<=z) or (code==KEY_S and p.z>=z):break
	h.input_test.key(code,false)
	h.input_test.key(KEY_SHIFT,false)
	check(abs(h.player.position.z-z)<.35,"walk "+str(h.player.position))

func capture(label):
	if file and DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		h.get_viewport().get_texture().get_image().save_png(file+"-"+label+".png")

func examine(event,slot):
	check(not h.story.done(event),"no proximity credit")
	if slot:
		key(KEY_F5)
		key(KEY_F9)
		check(not h.story.done(event),"before reading")
	await capture("stand")
	key(KEY_X)
	check(h.conversation.reading and h.conversation.label.text.begins_with(sim.readings[event].text) and h.story.done(event),"read")
	await capture("reading")
	key(KEY_X)
	var before=h.story.snapshot()
	key(KEY_X)
	check(h.conversation.reading and before==h.story.snapshot(),"repeat")
	key(KEY_X)
	print("DELIBERATE ",event," ",h.story.snapshot())

func run(host):
	h=host
	tree=h.get_tree()
	while h.loading:await tree.process_frame
	var folder=OS.get_environment("LUDO_RECEIPTS")
	var slot=h.save_slot()
	if slot and slot.latest()!=null:tree.quit(1);return
	var suffix="draft" if h.preview else "published"
	var delayed="delayed" in OS.get_cmdline_user_args()
	if delayed:suffix="delayed"
	file=folder+"/"+h.scenario+"-"+suffix if folder else ""
	sim=h.living.sim
	h.controls.yaw=0
	h.controls.pitch=-.17
	if h.preview:key(KEY_P)
	await tree.physics_frame
	if h.scenario=="lifepod":
		key(KEY_Q)
		key(KEY_1)
		key(KEY_Q)
		check(h.story.done("relay:pass"),"clearance")
		await walk(KEY_W,10.4)
		key(KEY_E)
		await walk(KEY_W,5.5)
		await examine("relay:entry",null)
		var receipt=FileAccess.open(file+"-trip.json",FileAccess.WRITE)
		receipt.store_string(JSON.stringify({"pid":OS.get_process_id(),"errors":errors,"journal":h.story.snapshot()}))
		receipt.close()
		print("TRIP failures=",errors.size())
		tree.quit(int(not errors.is_empty()))
		return
	key(KEY_J)
	await capture("journal")
	key(KEY_J)
	sample("start")
	var gate=h.location.gates.keys()[0]
	if slot:
		key(KEY_F5)
		await walk(KEY_W,10.4)
		key(KEY_E)
		check(not h.is_open(gate),"locked before accepting")
		sample("locked")
		key(KEY_F9)
		check(h.player.position.z>18 and not h.story.done("kettle:pass"),"before offer")
	key(KEY_Q)
	check(h.conversation.speaker=="harbor:gia","giver")
	key(KEY_1)
	key(KEY_Q)
	check(h.story.done("kettle:pass"),"accepted")
	sample("accept")
	if slot:
		key(KEY_Q)
		key(KEY_1)
		check(sim.inventory.balance("player","cash")==2,"single advance")
		sample("repeat offer")
	await walk(KEY_W,10.4)
	key(KEY_E)
	check(h.is_open(gate),"gate")
	await walk(KEY_W,5.5)
	if sim.readings:await examine("kettle:entry",slot)
	check(h.story.done("kettle:entry"),"entry")
	sample("book")
	if slot:
		key(KEY_F5)
		check(slot.latest()!=null,"upstairs save")
	await walk(KEY_S,11)
	key(KEY_I)
	key(KEY_ENTER)
	key(KEY_I)
	sample("use")
	if slot:
		key(KEY_F9)
		check(h.player.position.z<6 and h.player.position.y>2.9,"upstairs restore")
		sample("restore")
		await walk(KEY_S,11)
		key(KEY_I)
		key(KEY_ENTER)
		key(KEY_I)
	await walk(KEY_S,18.7)
	sample("outside")
	if delayed:
		for i in 2400:
			await tree.physics_frame
			if sim.state.tick>=2500:break
		check(sim.position("harbor:gia").y>2.9,"scheduled upstairs")
		await walk(KEY_W,6.5)
		sample("follow")
	if slot:key(KEY_F5)
	for j in (2 if slot else 1):
		if j:key(KEY_F9)
		check(not h.story.done("kettle:tell"),"pending")
		key(KEY_Q)
		key(KEY_1)
		check(h.story.done("kettle:tell"),"report")
		sample("reward")
		await capture("report")
		key(KEY_Q)
		key(KEY_Q)
		key(KEY_1)
		sample("repeat")
	if slot:
		key(KEY_F5)
		key(KEY_F9)
		check(h.story.done("kettle:tell"),"saved journal")
		sample("end")
		for ext in [".a",".b"]:
			if FileAccess.file_exists(slot.path+ext):DirAccess.remove_absolute(slot.path+ext)
	if file:
		var out=FileAccess.open(file+"-trip.json",FileAccess.WRITE)
		out.store_string(JSON.stringify({"pid":OS.get_process_id(),"states":states,"path":path,"errors":errors},"  "))
		out.close()
	print("TRIP failures=",errors.size())
	tree.quit(int(not errors.is_empty()))
