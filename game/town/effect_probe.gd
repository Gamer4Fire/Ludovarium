extends "res://town/civic_probe.gd"
var sim
var fx
var log=[]
var hz=60
var timings=[]
var who
var exam

func record(label):
	h.present_world(0)
	var r=sim.state.rpg
	var sheet=sim.inventory.inspect("player")
	log.append([label,sim.state.tick,r.fx.duplicate(true),sheet.stats,sheet.current,sheet.derived,h.story.choices(who).any(func(n):return n.id==exam)])

func until(t):
	var start=Time.get_ticks_usec()
	var frames=0
	while sim.state.tick<t:
		await h.get_tree().process_frame
		h.advance_world(1.0/hz)
		frames+=1
	timings.append([t,frames,Time.get_ticks_usec()-start])

func run(host):
	h=host
	h.set_physics_process(false)
	var tree=h.get_tree()
	while h.loading: await tree.process_frame
	sim=h.living.sim
	fx=sim.inventory.effects
	var draft=h.preview!=null
	var folder=OS.get_environment("LUDO_RECEIPTS")
	var slot=h.save_slot()
	if slot and slot.latest()!=null: printerr("FAIL occupied probe slot"); tree.quit(1); return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("hz="): hz=int(arg.substr(3))
	if not hz in [30,60,120]: tree.quit(1); return
	Engine.max_fps=hz
	var prefix=folder+"/"+h.scenario+("-draft" if draft else "-"+str(hz))
	var node=h.story.rows().filter(func(n):return n.kind==4)[0]
	who=node.who
	exam=node.id
	record("initial")
	var p=sim.state.sites[fx.origins[2]].pos
	stand(Vector3(p[0]*.01+1.5,0,p[1]*.01+1.5))
	key(KEY_I)
	key(KEY_E)
	record("gear")
	key(KEY_BRACKETRIGHT)
	key(KEY_ENTER)
	record("boost")
	key(KEY_BRACKETRIGHT)
	key(KEY_ENTER)
	record("expose")
	check(log[-1][2].entries.size()==2,"two active effects")
	await until(60)
	record("harm")
	key(KEY_BRACKETRIGHT)
	key(KEY_ENTER)
	record("heal")
	if folder and DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		h.get_viewport().get_texture().get_image().save_png(prefix+"-sheet.png")
	key(KEY_E)
	record("remove")
	key(KEY_I)
	var before=sim.digest()
	if slot:
		key(KEY_F5)
		check(slot.latest()!=null,"save at "+str(h.player.position))
		fx.request(sim.inventory,fx.ids[0],"player","player",4)
		key(KEY_F9)
		check(sim.digest()==before,"restore")
	else: check(draft,"isolated")
	record("restore")
	var origin=h.player.position
	h.player.position=Vector3(68 if origin.x<24 else 3,.04,10)
	await h.settle(h.player.position)
	h.present_world(0)
	check(not h.actors.has(who),"stream out")
	await until(180)
	record("last pulse")
	await until(300)
	record("expired")
	h.player.position=origin
	await h.settle(origin)
	h.present_world(0)
	check(sim.state.rpg.fx.entries.is_empty(),"expiry")
	if folder and DisplayServer.get_name()!="headless":
		var file=FileAccess.open(prefix+"-fx.json",FileAccess.WRITE)
		file.store_string(JSON.stringify({"pid":OS.get_process_id(),"timings":timings,"cap":Engine.max_fps,"steps":log,"end":sim.digest(),"errors":errors},"  "))
		file.close()
	if slot:
		for ext in [".a",".b"]:
			if FileAccess.file_exists(slot.path+ext): DirAccess.remove_absolute(slot.path+ext)
	print("EFFECTS ",h.scenario," failures=",errors.size()," ",sim.digest())
	tree.quit(int(not errors.is_empty()))
