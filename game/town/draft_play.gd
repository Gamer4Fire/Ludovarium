extends RefCounted
# Editor-launched child process. The payload lives only in memory.
var data={}
var frozen=true
var stepping=false
var host
var start
var proof={}

func parse_payload(arg):
	if not OS.has_feature("editor") or arg.length()>27000: return null
	var bytes=Marshalls.base64_to_raw(arg).decompress_dynamic(2097152,FileAccess.COMPRESSION_GZIP)
	var payload=preload("res://town/records.gd").parse_source(bytes.get_string_from_utf8(),"save")
	var sim=preload("res://life/sim.gd")
	if not payload is Dictionary or not payload.has_all(["draft","state","position","seeds","log"]) or not sim.discrete(payload): return null
	data=sim.integers(payload)
	if not data.draft is Dictionary or not data.draft.get("id") is String: return null
	if not data.position is Array or data.position.size()!=2 or not sim.coord(data.position): return null
	if not data.seeds is Array or data.seeds.size()>8 or not data.log is Dictionary: return null
	return data.draft

func bind(h):
	host=h
	var story=h.story
	var sim=story.sim
	start=Vector3(data.position[0]*.01,.06,data.position[1]*.01)
	if start.x<0 or start.z<0 or start.x>=h.world.size.x*24 or start.z>=h.world.size.y*24: return false
	if not sim.restore(data.state): return false
	if data.seeds:
		for id in data.seeds:
			if not story.core.preview(story.ids.find(id)): return false
		if not data.log.get("log") is Array or data.log.log.size()>128: return false
		# Posted effects are already in the validated disposable snapshot.
		for e in data.log.log:
			if not e is Array or e.size()!=3 or not e[1] is int or e[1]>sim.state.tick: return false
			var ignored=func(_op,_target,_amount): return true
			if story.core.attempt([story.ids.find(e[0]),e[2],0,1000000,1],e[1],ignored)!=0: return false
		if story.snapshot()!=data.log: return false
	else:
		var candidate=story.candidate(data.log,sim.state.tick)
		if not candidate: return false
		story.core=candidate
	h.db.set_ticks(sim.state.tick)
	h.player.position=start
	if "kit-walk-test" in h.args: test.call_deferred()
	return true

func handle(code):
	match code:
		KEY_F4:
			host.get_tree().reload_current_scene()
		KEY_F6:
			host.get_tree().quit()
		KEY_F5,KEY_F8,KEY_F9,KEY_F10:
			host.say("Disposable preview. Saves and exports are disabled.")
		KEY_P: frozen=not frozen
		KEY_PERIOD: stepping=true
		_: return false
	return true

func key(code):
	host.input_test.key(code)
	host.input_test.key(code,false)

func test():
	var tree=host.get_tree()
	while host.loading: await tree.process_frame
	var story=host.story
	var sim=story.sim
	var baseline=sim.digest()
	var id=story.draft.id.get_slice(":",0)
	var folder=OS.get_environment("LUDO_RECEIPTS")
	if not folder: return
	if tree.has_meta("walk_proof"):
		proof=tree.get_meta("walk_proof")
		proof.reset=baseline==proof.original and story.snapshot()==data.log and host.player.position==start
		proof.isolated=host.save_slot()==null
		var output=FileAccess.open(folder+"/"+id+"-walk.json",FileAccess.WRITE)
		output.store_string(JSON.stringify(proof,"  "))
		output.close()
		tree.quit()
		return
	proof={"pid":OS.get_process_id(),"original":baseline,"stages":story.stages(),"stats":sim.state.rpg.actors.player.stats.duplicate(),"items":sim.state.rpg.stacks.duplicate(true),"spawn":data.position}
	key(KEY_F5)
	key(KEY_F9)
	key(KEY_Q)
	proof.opened=host.conversation.panel.visible
	key(KEY_1)
	proof.reply=story.note
	await RenderingServer.frame_post_draw
	host.get_viewport().get_texture().get_image().save_png(folder+"/"+id+"-draft.png")
	key(KEY_Q)
	key(KEY_J)
	proof.journal=host.conversation.book
	key(KEY_J)
	var t=sim.state.tick
	for i in 4: await tree.physics_frame
	proof.paused=sim.state.tick==t
	key(KEY_PERIOD)
	for i in 3: await tree.physics_frame
	proof.stepped=sim.state.tick==t+1
	key(KEY_P)
	host.input_test.key(KEY_W)
	for i in 40: await tree.physics_frame
	host.input_test.key(KEY_W,false)
	proof.metres=Vector2(start.x,start.z).distance_to(Vector2(host.player.position.x,host.player.position.z))
	proof.ticks=sim.state.tick-t
	tree.set_meta("walk_proof",proof)
	key(KEY_F4)
