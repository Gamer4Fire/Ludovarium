extends Node3D
const Store=preload("res://store.gd")
const Stream=preload("res://town/stream.gd")
const Records=preload("res://town/records.gd")
@export var world_id="alder"
var world=Records.new()
var objects={}
var living
var story
var conversation
var story_probe
var preview
var location
var guide
const Location=preload("res://town/location.gd")

var startup={"physics":[],"stream":[],"assets":[],"frames":[]}
var startup_last=0
func location_probe():
	if "contacts-input" in args:
		story_probe=preload("res://town/contacts_probe.gd").new()
		story_probe.run.call_deferred(self)
		return
	if "quest-input" in args:
		story_probe=preload("res://town/quest_probe.gd").new()
		story_probe.run.call_deferred(self)
		return
	if living.sim.melee:
		story_probe=preload("res://town/melee_probe.gd").new()
		story_probe.run.call_deferred(self)
		return
	if living.sim.exposure:
		story_probe=preload("res://town/encounter_probe.gd").new()
		story_probe.run.call_deferred(self)
		return
	if living.sim.inventory.effects:
		story_probe=preload("res://town/effect_probe.gd").new()
		story_probe.run.call_deferred(self)
		return
	if living.sim.inventory.equipment:
		story_probe=preload("res://town/gear_probe.gd").new()
		story_probe.run.call_deferred(self)
		return
	if living.sim.inventory.growth:
		story_probe=preload("res://town/growth_probe.gd").new()
		story_probe.run.call_deferred(self)
		return
	if living.sim.society:
		story_probe=preload("res://town/civic_probe.gd").new()
		story_probe.run.call_deferred(self)
		return
	if living.sim.nav.layers:
		story_probe=preload("res://town/floor_probe.gd").new()
		story_probe.run.call_deferred(self)
		return
	story_probe=preload("res://town/location_probe.gd").new()
	story_probe.run.call_deferred(self)

func show_grid():
	if not guide:
		guide=location.overlay()
		add_child(guide)
	else: guide.visible=not guide.visible

var scenario=""
var local_pack={}
var testing_mod=false
var overlay=null

func workshop_selection():
	overlay=preload("res://town/local_mod.gd").new()
	testing_mod="mod-draft" in args
	if testing_mod:
		local_pack=overlay.load_file(overlay.folder+"/preview")
		if not overlay.preview(local_pack):return false
	else:
		var current=overlay.active()
		if not current:return false
		local_pack=current.pack
		if not overlay.resolve_game(current):return false
	args.append("location="+overlay.base_id)
	return true
var loading=true
var playable=false
var veil=ColorRect.new()
var hero
const Start=Vector3(60,.06,62)
var db:WorldIndex
var ledger=WorldLedger.new()
var grid
var actors={}
var relics={}
var player=CharacterBody3D.new()
var avatar
var animation
var camera=Camera3D.new()
var hud=Label.new()
var prompt=Label.new()
var slot=1
var notice=""
var until=0
var args=OS.get_cmdline_user_args()
var walk_test="cpu-walk" in args
var stress="stress" in args or walk_test
var compact="near-shadows" in args or "cpu" in args
var cpu_mode="cpu" in args
var stats=[]
var street_lod=preload("res://town/cpu_surface.gd").new()
var short_run="quick" in args
var warmup=45 if walk_test else (20 if short_run else 120)
var measure=360 if walk_test else (120 if short_run else 2400)
var suite=preload("res://town/accept.gd").new()
var verify="m03-test" in args
var auto_test="town-test" in args or verify
var capture="town-capture" in args
var frame=0
var elapsed=0.0
var world_rate=1
var timed=preload("res://town/timed_route.gd").new()
var rate_probe="rate-probe" in args
var failures=0
var folder=OS.get_executable_path().get_base_dir()+"/"
var previous=0
var samples=[]
var controls=preload("res://town/controller.gd").new()
var input_test=preload("res://town/input_test.gd").new()
var road_slot="road-probe-"+str(OS.get_process_id())+"-"+str(Time.get_ticks_usec())
var probe="location-test" in args or "story-test" in args or "daily-walk" in args or "road-probe" in args or rate_probe or "sheet-probe" in args or "nav-probe" in args or "input-probe" in args or "life-probe" in args
var crosshair=Label.new()
var low="low" in args
var efficient=not low and "full" not in args
var motions={}


func check(cond,what):
	if not cond:
		printerr("FAIL ",what)
		failures+=1

func body_shape(parent,size,offset):
	var shape=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=size
	shape.position=offset
	parent.add_child(shape)

func human(parent,clip,resource):
	var model=resource.instantiate()
	parent.add_child(model)
	var ap=model.find_child("AnimationPlayer",true,false)
	for anim in ap.get_animation_list():
		ap.get_animation(anim).loop_mode=Animation.LOOP_LINEAR
	ap.play(clip)
	return model

func attach(c,node):
	if location:
		var start=Time.get_ticks_usec()
		location.attach(c,node)
		if probe and startup.assets.size()<12: startup.assets.append([start,Time.get_ticks_usec()-start])
	if cpu_mode and "original-road" not in args: street_lod.prepare(node)
	for id in db.at_cell(c):
		if living and id in living.sim.ids: continue
		var rec=db.lookup(id)
		var scene=world.scenes[rec.definition]
		if rec.kind=="npc":
			var npc=human(node,db.activity(id).clip,scene)
			npc.global_position=db.position_at(id)
			npc.rotation_degrees.y=rec.yaw
			actors[id]=npc
			var ap=npc.find_child("AnimationPlayer",true,false)
			ap.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
			motions[id]=[ap,0.0]
		else:
			var box=StaticBody3D.new()
			node.add_child(box)
			box.global_position=rec.origin
			if location: box.global_position.y=location.elevation(id)
			box.rotation_degrees.y=rec.yaw
			var size=Vector3(rec.size[0],rec.size[1],rec.size[2])
			body_shape(box,size,Vector3.UP*size.y*.5)
			if location and id in location.interactive:
				var row=location.interactive[id]
				box.add_child(location.assets.view(row.asset,row.tint))
			else: box.add_child(scene.instantiate())
			objects[id]=box
			if living: living.site(self,id)
			if rec.kind=="door":
				update_object(id)
				continue
			if rec.kind=="prop": continue
			var jewel=MeshInstance3D.new()
			jewel.mesh=PrismMesh.new()
			jewel.scale=Vector3(.38,.46,.38)
			var mat=StandardMaterial3D.new()
			mat.albedo_color=Color("ffd24b")
			mat.emission_enabled=true
			mat.emission=Color("ffad16")
			jewel.material_override=mat
			box.add_child(jewel)
			jewel.position.y=size.y+.3
			jewel.visible=ledger.opened(id)
			relics[id]=jewel

	if "diffuse" in args: street_lod.simplify(node)

func detach(c,node):
	for id in db.at_cell(c):
		if living and id in living.sim.ids: continue
		objects.erase(id)
		actors.erase(id)
		motions.erase(id)
		relics.erase(id)
	node.free()

func is_open(id):
	if living and living.sim.nav and id in living.sim.nav.doors: return living.sim.state.gates[id]
	return ledger.opened(id)

func update_object(id):
	if relics.has(id):
		relics[id].visible=ledger.opened(id)
	elif objects.has(id) and db.lookup(id).kind=="door":
		var gate=objects[id]
		gate.visible=not is_open(id)
		gate.position.y=location.elevation(id) if location else (-3 if is_open(id) else 0)
		gate.collision_layer=0 if is_open(id) else 1

func toggle(id):
	if location and id in location.interactive and location.interactive[id].link and not story.done(location.interactive[id].link):
		say("Locked / "+location.interactive[id].link)
		return
	if location and location.gates.get(id,"") and not story.done(location.gates[id]):
		say("Locked / "+location.gates[id])
		return
	var record=db.lookup(id)
	if record.kind=="npc":
		say(record.label+"   /   "+db.activity(id).line)
		return
	if record.kind=="door" and is_open(id):
		var local=objects[id].to_local(player.position)
		if absf(local.x)<record.size[0]*.5+.36 and absf(local.z)<record.size[2]*.5+.36:
			say("Step clear to close")
			return
	if record.kind=="door" and living and living.sim.nav:
		var changed=living.sim.road_command(id) if living.sim.region else living.sim.nav.door(living.sim,id,not is_open(id))
		if not changed:
			say("Passage in use")
			return
		update_object(id)
		return
	if record.kind in ["door","container"]:
		ledger.toggle(id)
		update_object(id)

func nearest():
	var best=""
	var distance=INF
	for id in objects.keys()+actors.keys():
		if living and living.sim.melee and (living.sim.melee.down(living.sim,id) or living.sim.melee.down(living.sim,"player")):continue
		if db.lookup(id).kind=="prop" and (not living or id not in living.sim.places): continue
		var offset=(actors[id].global_position if actors.has(id) else (objects[id].global_position if location else db.position_at(id)))-player.position
		if offset.length()>2.7: continue
		if living and living.sim.nav:
			var eye=player.position+Vector3.UP*1.2
			var ray=PhysicsRayQueryParameters3D.create(eye,eye+offset,1,[player.get_rid()])
			var hit=get_world_3d().direct_space_state.intersect_ray(ray)
			if hit and hit.collider!=objects.get(id): continue
		var d=offset.length()+camera.basis.z.dot(offset.normalized())*1.35
		if living and id in living.sim.places: d-=.55
		if d<distance:
			distance=d
			best=id
	return best

func mark_draw():
	startup.presented_us.append(Time.get_ticks_usec())
	if startup.presented_us.size()>=48: RenderingServer.frame_post_draw.disconnect(mark_draw)

func _ready():
	startup.ready_us=Time.get_ticks_usec()
	if "location-test" in args:
		startup.presented_us=[]
		if DisplayServer.get_name()!="headless": RenderingServer.frame_post_draw.connect(mark_draw)
	if not get_tree().has_meta('world_started'):
		get_tree().set_meta('world_started',true)
		if (args.is_empty() and OS.has_feature("alderwick")) or "mod-play" in args or "mod-draft" in args:
			if not workshop_selection():
				set_process(false)
				set_physics_process(false)
				printerr("Workshop: ",overlay.error)
				if not DisplayServer.get_name()=="headless":OS.alert(overlay.error+" Open the Kit to disable the mod.","Workshop")
				get_tree().quit(1)
				return
		for arg in args:
			if arg.begins_with("story="): scenario=arg.trim_prefix("story=")
			if arg.begins_with("world="): world_id=arg.trim_prefix("world=")
			elif arg in Records.names(): world_id=arg
	var adventure
	var design
	for arg in args:
		if arg.begins_with("location="):
			var slug=arg.trim_prefix("location=")
			if not OS.has_feature("editor") and not FileAccess.file_exists("res://validated.catalog"):
				printerr("PACK ERROR validation receipt missing")
				get_tree().quit(1)
				return
			var bundle=Location.Story.read(Location.path(slug)) if slug.is_valid_identifier() else null
			if local_pack and slug==local_pack.base:bundle=overlay.bundle
			if not Location.Story.shape(bundle,["design","story"]) or not bundle.design is Dictionary or bundle.design.get("id")!=slug:
				printerr("PACK ERROR invalid location")
				get_tree().quit(1)
				return
			design=bundle.design
			adventure=bundle.story
			scenario=slug
	for arg in args:
		if arg.begins_with("kit-preview="):
			preview=preload("res://town/draft_play.gd").new()
			adventure=preview.parse_payload(arg.trim_prefix("kit-preview="))
			if not adventure or not adventure.get("world") is String or not adventure.world.is_valid_identifier():
				get_tree().quit(1)
				return
			world_id=adventure.world
			scenario=adventure.id.get_slice(":",0)
			design=preview.data.get("design")
			if design is Dictionary and design.get("id") is String: scenario=design.id
	if scenario and not preview and design==null:
		if scenario.is_valid_identifier(): adventure=preload("res://life/story.gd").read("res://stories/"+scenario+".json")
		if not adventure is Dictionary or adventure.get("id")!=scenario+":quest" or not adventure.get("world") is String or not adventure.world.is_valid_identifier():
			printerr("PACK ERROR unknown adventure")
			get_tree().quit(1)
			return
		world_id=adventure.world
	var overrides={}
	if OS.has_feature("editor") and "ninth-check" in args:
		overrides["vale"]=Records.read_json((((((("res://../results/m12c/ninth.json" if OS.get_environment("LUDO_M12C")=="1" else "res://../results/m12b/ninth.json" if OS.get_environment("LUDO_M12B")=="1" else "res://../results/m12a/ninth.json" if OS.get_environment("LUDO_M12A")=="1" else "res://../results/m11e/ninth.json" if OS.get_environment("LUDO_M11E")=="1" else "res://../results/m11d/ninth.json" if OS.get_environment("LUDO_M11D")=="1" else "res://../results/m11c/ninth.json" if OS.get_environment("LUDO_M11C")=="1" else "res://../results/m11b/ninth.json" if OS.get_environment("LUDO_M11B")=="1" else "res://../results/m11a/ninth.json" if OS.get_environment("LUDO_M11A")=="1" else "res://../results/m10c/ninth.json" if OS.get_environment("LUDO_M10C")=="1" else "res://../results/m10b/ninth.json" if OS.get_environment("LUDO_M10B")=="1" else "res://../results/m10a/ninth.json" if OS.get_environment("LUDO_M10A")=="1" else "res://../results/m09b/ninth.json" if OS.get_environment("LUDO_M09B")=="1" else "res://../results/m09a/ninth.json" if OS.get_environment("LUDO_M09A")=="1" else "res://../results/m08e/ninth.json" if OS.get_environment("LUDO_M08E")=="1" else "res://../results/m08d/ninth.json" if OS.get_environment("LUDO_M08D")=="1" else "res://../results/m08c/ninth.json" if OS.get_environment("LUDO_M08C")=="1" else "res://../results/m08b/ninth.json" if OS.get_environment("LUDO_M08B")=="1" else "res://../results/m08a/ninth.json" if OS.get_environment("LUDO_M08A")=="1" else "res://../results/m07d/ninth.json" if OS.get_environment("LUDO_M07D")=="1" else "res://../results/m07c/ninth.json" if OS.get_environment("LUDO_M07C")=="1" else "res://../results/m07b/ninth.json") if OS.get_environment("LUDO_M07B")=="1" else "res://../results/m07a/ninth.json") if OS.get_environment("LUDO_M07A")=="1" else "res://../results/m07/ninth.json") if OS.get_environment("LUDO_M07")=="1" else "res://../results/m06/ninth.json") if OS.get_environment("LUDO_M06")=="1" else "res://../results/m05/ninth.json") if OS.get_environment("LUDO_M05")=="1" else "res://../results/m04/ninth.json"))
	var error=""
	if design!=null:
		location=Location.new()
		startup.compile_start=Time.get_ticks_usec()
		if local_pack and design==overlay.bundle.design:location=overlay.compiled
		else:error=location.compile_document(design,adventure)
		startup.compiled=Time.get_ticks_usec()
		if not error: startup.definition_scene_us=[location.base.scene_us,location.resolved.scene_us]
		if not error:
			world=location.resolved
			world_id=adventure.world
	else: error=world.open(world_id,overrides)
	if error:
		printerr("PACK ERROR ",error)
		get_tree().quit(1)
		return
	hero=world.config.player
	world_rate=int(world.config.get("world_rate",1))
	for arg in args:
		if arg.begins_with("world-rate="):
			var n=arg.trim_prefix("world-rate=")
			if n.is_valid_int() and int(n) in range(1,17): world_rate=int(n)
	if short_run: timed.duration=timed.CYCLE
	controls.configure(hero,"location-test" in args or probe or stress or auto_test or capture)
	if not stress and not auto_test and not capture: controls.capture(true)
	db=world.index
	grid=Stream.new(self,db)
	if "location-test" in args and "contact-study" in args:
		controls.study=preload("res://town/contact_study.gd").new()
		if "continuous-ground" in args:
			var ground=StaticBody3D.new()
			ground.name="StudyFloor"
			var hull=CollisionShape3D.new()
			hull.shape=BoxShape3D.new()
			hull.shape.size=Vector3(world.size.x*24,.4,world.size.y*24)
			hull.position=Vector3(world.size.x*12,-.2,world.size.y*12)
			ground.add_child(hull)
			add_child(ground)
		grid.study=1 if "ascending" in args else (-1 if "descending" in args else 0)
	if world.config.has("simulation"):
		living=preload("res://life/presentation.gd").new()
		error=living.setup(self,world.find_pack(world.config.simulation))
		if error:
			printerr("PACK ERROR ",error)
			get_tree().quit(1)
			return
	if location:
		living.sim=location.sim
		if living.sim.inventory.equipment:
			var back=StyleBoxFlat.new()
			back.bg_color=Color("111e28ef")
			back.set_content_margin_all(16)
			living.panel.position.y=118
			living.panel.add_theme_stylebox_override("normal",back)
	if living and living.sim.region:
		controls.yaw=-1.24 if living.sim.rules.get("journey",{}).get("origin",0)==0 else 1.24
		controls.pitch=-.27
	if scenario:
		story=preload("res://life/story.gd").new()
		error=story.prepare(living.sim,adventure) if living else "Missing simulation"
		if error:
			printerr("PACK ERROR ",error)
			get_tree().quit(1)
			return
	if location and not preview:print("Published location ",scenario," / ",story.draft.title)
	add_child(player)
	player.position=Vector3(world.config.spawn[0],.06,world.config.spawn[1])
	player.floor_snap_length=.28
	controls.layered=location!=null and living.sim.nav.layers!=null
	var capsule=CollisionShape3D.new()
	capsule.shape=CapsuleShape3D.new()
	capsule.shape.height=hero.height
	capsule.shape.radius=hero.radius
	capsule.position.y=hero.height*.5+.01
	player.add_child(capsule)
	avatar=human(player,hero.idle,world.player_scene)
	if "diffuse" in args: street_lod.simplify(avatar)
	animation=avatar.find_child("AnimationPlayer",true,false)
	avatar.rotation.y=PI
	if stress:
		animation.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		animation.play(hero.walk)
	add_child(camera)
	camera.near=.035
	camera.current=true
	var sky=Environment.new()
	sky.background_mode=Environment.BG_COLOR
	sky.background_color=Color(world.config.sky)
	sky.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color=Color(world.config.ambient)
	sky.ambient_light_energy=.43
	sky.fog_enabled=true
	sky.fog_light_color=Color(world.config.fog)
	sky.fog_density=.014
	camera.environment=sky
	var light=DirectionalLight3D.new()
	light.rotation_degrees=Vector3(-52,-38,0)
	light.light_energy=.53
	if living and living.sim.region:
		sky.ambient_light_energy=.28
		light.light_energy=.32
	light.shadow_enabled=not low
	if low:
		get_viewport().scaling_3d_scale=.75
		sky.fog_density=.026
	light.directional_shadow_max_distance=40
	if efficient:
		RenderingServer.directional_shadow_atlas_set_size(1024,true)
		light.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
		light.directional_shadow_max_distance=19
		light.directional_shadow_fade_start=.78
	if compact:
		RenderingServer.directional_shadow_atlas_set_size(512,true)
		RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_HARD)
		light.directional_shadow_max_distance=15
		light.directional_shadow_fade_start=.82
	if cpu_mode:
		# Spend vertex work near the camera and avoid drawing beyond the loaded neighbourhood.
		get_viewport().mesh_lod_threshold=3.0
		camera.far=34
		sky.fog_density=.022
	if "upscale" in args:
		get_viewport().scaling_3d_scale=.75
	if not stress and not auto_test and not capture and not rate_probe:
		Engine.max_fps=30 if low else 60
	add_child(light)
	for label in [hud,prompt]:
		add_child(label)
		label.add_theme_font_size_override("font_size",19)
		label.add_theme_constant_override("outline_size",6)
		label.add_theme_color_override("font_outline_color",Color("16252a"))
	hud.position=Vector2(28,24)
	prompt.position=Vector2(28,660)
	veil.color=Color(world.config.sky)
	veil.size=Vector2(1280,720)
	veil.mouse_filter=Control.MOUSE_FILTER_IGNORE
	crosshair.text="+"
	crosshair.position=Vector2(634,347)
	crosshair.add_theme_constant_override("outline_size",3)
	crosshair.visible=false
	add_child(crosshair)
	add_child(veil)
	loading=not auto_test and not stress
	veil.visible=loading
	playable=true
	if story:
		conversation=preload("res://town/conversation.gd").new()
		add_child(conversation)
		conversation.setup(self)
		if preview:
			if not preview.bind(self):
				printerr("PACK ERROR disposable character")
				get_tree().quit(1)
			if location and "location-test" in args: location_probe()
			return
	if location and "location-test" in args:
		location_probe()
		return
	if "story-test" in args and story:
		story_probe=preload("res://town/story_probe.gd").new()
		story_probe.run.call_deferred(self)
	elif "road-probe" in args:
		set_process(false)
		set_physics_process(false)
		loading=false
		veil.visible=false
		input_test.road.call_deferred(self)
	elif "daily-walk" in args: input_test.daily_walk.call_deferred(self)
	elif rate_probe: input_test.rates.call_deferred(self)
	elif "sheet-probe" in args: input_test.sheets.call_deferred(self)
	elif "nav-probe" in args: input_test.navigation.call_deferred(self)
	elif "life-probe" in args: input_test.settlement.call_deferred(self)
	elif probe: input_test.run.call_deferred(self)
	elif verify: suite.run.call_deferred(self)
	elif auto_test: tests.call_deferred()

func save_slot():
	if preview or testing_mod: return null
	var prefix=world.config.save
	if local_pack:prefix+="-mod-"+local_pack.uid
	if probe: prefix=road_slot if "road-probe" in args else "m04-probe-"+str(OS.get_process_id())
	if story: prefix+="-story-"+scenario
	var file=Store.new(ProjectSettings.globalize_path("user://"+prefix),slot,world.signature)
	if living: file.simulation=living.sim
	if story: file.story=story
	return file

func say(text):
	notice=text
	until=Time.get_ticks_msec()+1800

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and playable and not controls.synthetic:
		controls.capture(false)

func _input(event):
	if playable and not stress and not capture and not auto_test: controls.handle(event)

func _unhandled_key_input(event):
	if not event.pressed or event.echo or stress or auto_test or not playable: return
	if (loading or not controls.active) and event.keycode!=KEY_ESCAPE and not auto_test: return
	if testing_mod:
		if event.keycode==KEY_F6:get_tree().quit();return
		if event.keycode in [KEY_F5,KEY_F8,KEY_F9,KEY_F10]:
			say("Draft only. Your saves are safe.")
			return
	if conversation and conversation.reading:
		if event.keycode in [KEY_ESCAPE,KEY_X]:conversation.close_panel()
		elif event.keycode in [KEY_UP,KEY_DOWN]:conversation.handle(event.keycode)
		return
	if living and living.sim.melee:
		var sim=living.sim
		if sim.state.duel.turns[0][3] and event.keycode not in [KEY_ESCAPE,KEY_F9] and not preview:return
		if sim.state.duel.turns[0][3] and preview and event.keycode not in [KEY_ESCAPE,KEY_F4,KEY_F6,KEY_P,KEY_PERIOD]:return
		if sim.melee.extended and event.keycode in [KEY_N,KEY_B] and not living.panel.visible:
			if preview and preview.frozen:return
			if not sim.melee.select(sim,event.keycode==KEY_B):say(sim.melee.feedback)
			return
		if event.keycode in [KEY_F,KEY_C] and not living.panel.visible:
			if sim.melee.ended(sim):
				say("No active opponent")
				return
			if preview and preview.frozen:return
			sim.melee.player_at=player.position
			sim.melee.facing=Vector3.FORWARD.rotated(Vector3.UP,controls.yaw)
			if not sim.melee.action(sim,0,1 if event.keycode==KEY_F else 2):say(sim.melee.feedback if sim.melee.feedback else "Cannot strike here")
			return
	if location and event.keycode==KEY_F3:
		show_grid()
		return
	if preview and preview.handle(event.keycode): return
	if living and living.panel.visible and living.sheet and living.sim.inventory.equipment and living.inventory_input(self,event.keycode): return
	if story and conversation.handle(event.keycode): return
	if story and event.keycode==KEY_X and story.sim.readings and not living.panel.visible:
		conversation.examine()
		return
	match event.keycode:
		KEY_ESCAPE:
			if controls.active: controls.capture(false)
			else: get_tree().quit()
		KEY_1,KEY_2,KEY_3: slot=event.keycode-KEY_1+1
		KEY_F6:
			var ids=Records.names()
			var next=Records.new()
			var issue=next.open(ids[(ids.find(world_id)+1)%ids.size()])
			if issue: say(issue)
			else: get_tree().change_scene_to_file(next.config.entry)
		KEY_TAB,KEY_I:
			if living:
				var show_sheet=event.keycode==KEY_I
				living.panel.visible=not living.panel.visible or show_sheet!=living.sheet
				living.sheet=show_sheet
				living.next_refresh=0
		KEY_R:
			if living and living.sim.society and not (living.panel.visible and living.sheet):
				say("Report delivered" if living.sim.society.report(nearest()) else "No new evidence")
				return
			if living and living.panel.visible and living.sheet:
				say("Transferred" if living.exchange() else "No eligible transfer")
		KEY_F8:
			if living: say(living.dump())
		KEY_K,KEY_L:
			if living and living.sim.rules.has("network") and living.sim.region.continuous:
				var inv=living.sim.inventory
				var box=living.sim.region.locker
				var role="food" if event.keycode==KEY_K else "cash"
				var src=box if event.shift_pressed else "player"
				var dst="player" if event.shift_pressed else box
				var moved=inv.transfer_balance("player",src,dst,role,1)
				say(("Moved one " if moved else "Cannot move ")+role+"   /   Locker "+str(inv.balance(box,role))+"   /   Carried "+str(inv.balance("player",role)))
		KEY_E,KEY_G,KEY_T:
			var id=nearest()
			if living and (id in living.sim.ids or id in living.sim.places): say(living.interact(id,event.keycode,player.position))
			elif id and event.keycode==KEY_E: toggle(id)
		KEY_F5:
			var target=save_slot()
			say("Saved" if target.save_state(ledger,db.clock_ticks(),player.position) else target.reason)
		KEY_F10:
			var file=save_slot()
			say("Recovered "+file.recovered_from+"   /   Save to a different slot" if restore(file,true,event.shift_pressed) else file.reason)
		KEY_F9:
			var file=save_slot()
			say("Restored" if restore(file) else file.reason)

func restore(file,recover=false,rescue=false):
	if not (file.recover(ledger,rescue) if recover else file.read_state(ledger)): return false
	if story: conversation.close_panel()
	db.set_ticks(file.restored_ticks)
	elapsed=0.0
	if living: living.next_refresh=0
	if living and living.sim.melee: living.sim.melee.last_event=""
	if world_id=="alder":
		var flags=ledger.snapshot()
		for key in flags.keys():
			if key.begins_with("goods.") and not flags.has("alder:"+key):
				flags["alder:"+key]=flags[key]
				flags.erase(key)
		ledger.restore(flags)
	if file.has_position:
		var p=file.restored_position
		player.position=Vector3(clampf(p.x,.5,world.size.x*24-.5),p.y if location else .15,clampf(p.z,.5,world.size.y*24-.5))
		player.velocity=Vector3.ZERO
		grid.request(player.position)
		loading=not grid.settled()
		veil.visible=loading
	for id in objects: update_object(id)
	return true

func _physics_process(delta):
	if conversation and conversation.reading:return
	var first_us=Time.get_ticks_usec() if probe and startup.physics.size()<16 else 0
	if auto_test or stress or loading: return
	if preview and preview.frozen and not preview.stepping: return
	if preview: preview.stepping=false
	# One authoritative update per fixed physics step even between draws.
	advance_world(delta)
	if not grid.live.has(grid.center): return
	if living and living.sim.melee and living.sim.state.duel.turns[0][3]:return
	move_player(controls.direction(),delta)
	if story:
		var triggered=story.trigger(player.position)
		if triggered: say(triggered.body)
		conversation.refresh()
	if first_us: startup.physics.append([first_us,Time.get_ticks_usec()-first_us])

func move_player(dir,delta):
	controls.move(player,avatar,animation,grid.live,dir,delta)

func follow():
	controls.follow(player,avatar,camera,get_process_delta_time())
	crosshair.visible=controls.first

func _process(delta):
	if probe and startup.frames.size()<40:
		var now=Time.get_ticks_usec()
		startup.frames.append([now,now-startup_last if startup_last else 0])
		startup_last=now
	if auto_test: return
	var now=Time.get_ticks_usec()
	if stress and not walk_test:
		if not timed.begin(self,now,folder+"town.csv"): return
	elif walk_test:
		# Frozen software-renderer animation workload.
		if frame>warmup:
			stats.append([get_viewport().get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),get_viewport().get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),animation.current_animation_position,actors.size(),int(grid.settled())])
		if frame>warmup: samples.append([now-previous,grid.spent_us,grid.attached_us,grid.unloaded_us,grid.live.size(),grid.pending.size(),int(grid.live.has(grid.center)),grid.inserted,grid.discarded])
		previous=now
		if frame==warmup+measure:
			var f=FileAccess.open(folder+"town.csv",FileAccess.WRITE)
			var columns="frame_us,stream_us,attach_us,detach_us,live,pending,center_ready,insertions,stale"
			if walk_test:
				columns+=",visible_primitives,shadow_primitives,walk_seconds,npcs,settled"
				for i in samples.size(): samples[i].append_array(stats[i])
			f.store_line(columns)
			for row in samples: f.store_csv_line(PackedStringArray(row))
			f.close()
			get_tree().quit(1 if grid.errors or grid.peak>9 else 0)
			return
		if walk_test:
			# Keep the view on a populated street. Cross two seams without teleports.
			var i=maxi(0,frame-warmup)
			player.position=Vector3(60,.05,77-i*.1)
			controls.yaw=.24*sin(i*.022)
		delta=1.0/30
	var mark=Time.get_ticks_usec() if probe and startup.stream.size()<40 else 0
	grid.pump(player.position)
	if mark: startup.stream.append([mark,Time.get_ticks_usec()-mark,grid.attached_us,grid.live.size()])
	if grid.errors:
		printerr("Cell load failed ",grid.failed)
		get_tree().quit(1)
		return
	if loading:
		if not grid.settled(): return
		if probe and not startup.has("settled"): startup.settled=Time.get_ticks_usec()
		loading=false
		veil.visible=false
		if overlay:
			if local_pack and overlay.folder!="user://Workshop" and "house-walk" in args:
				load("res://town/house_proof.gd").traverse(self)
			if local_pack and overlay.folder!="user://Workshop" and "kit-interaction-test" in args:
				load("res://town/workshop_proof.gd").read_page(self)
			print("WORKSHOP LIVE ",local_pack.get("title","Original")," draft=",testing_mod," actors=",living.sim.ids.size()," pages=",living.sim.readings.size()," slot=",save_slot().path if not testing_mod else "isolated")
	if stress:
		# Run one identical kinematic query on every route sample.
		player.test_move(player.global_transform,Vector3.DOWN*.4)
		animation.advance(delta)
		if not walk_test: timed.record(self)
		advance_world(delta)
	present_world(delta)
	follow()
	var key=nearest()
	hud.text=world.config.title.to_upper()+"    /    "+world.config.labels[grid.center.y][grid.center.x].capitalize()+"    ·    Slot "+str(slot)+"    ·    "+str(grid.live.size())+" cells"
	prompt.text="WASD  Move     Shift  Run     V  View     1–3  Slot     F5  Save     F9  Load     F6  World"
	if key:
		var rec=db.lookup(key)
		var action=rec.close if is_open(key) and rec.has("close") else rec.action
		prompt.text="E    "+action+"   /   "+world.config.get("names",{}).get(key,rec.label)+"     /     F6   World"
	if living:
		hud.text+="    /    I   Character     Tab   Residents     F8   Trace     Meals   "+str(living.sim.state.player_food)
		if key in living.sim.ids or key in living.sim.places: prompt.text=living.action(key)
	if Time.get_ticks_msec()<until: prompt.text=notice
	if story:
		hud.text+="\n"+story.draft.title+"    /    J   Journal    /    Q   Talk"
		if not conversation.panel.visible and Time.get_ticks_msec()>=until:
			var lead=conversation.approach()
			if lead: prompt.text="Q   Speak to "+world.config.get("names",{}).get(lead,lead.get_slice(":",1).capitalize())+"     /     "+story.stage().title
	if living and living.sim.melee:
		living.sim.melee.names=living.names
		living.sim.melee.title=living.names.get(living.sim.melee.foe,living.sim.melee.title)
		hud.text+="\n"+living.sim.melee.hud(living.sim)
	if local_pack:hud.text+="\n"+("DRAFT    F6 Return to Kit    " if testing_mod else "MOD    ")+local_pack.title
	if preview: hud.text+="\nDRAFT   "+("Paused" if preview.frozen else "Live")+"   /   Tick "+str(living.sim.state.tick)+"    P   pause    .   step    F4   reset    F6   exit"
	if story and story.sim.readings and not conversation.panel.visible:
		var near=story.nearest(player.position)
		if near:prompt.text="X   Read "+near.label
	if not controls.active and not controls.synthetic: prompt.text="Click to resume     Esc to exit"
	if capture and frame==100:
		get_viewport().get_texture().get_image().save_png(folder+"market.png")
		controls.yaw=PI
	if capture and frame==150:
		get_viewport().get_texture().get_image().save_png(folder+"walker.png")
		get_tree().quit()
	frame+=1

func _exit_tree():
	if controls.active: controls.capture(false)
	if grid: grid.drain()

func settle(pos):
	for i in 1500:
		grid.pump(pos)
		if grid.settled(): return
		if i%8==7: OS.delay_msec(1)
		await get_tree().process_frame
	check(false,"settle timeout")

func tests():
	check(not db.insert_record("alder:goods.guild","chest",Vector3.ZERO),"duplicate")
	check(db.at_cell(Vector2i(2,2)).size()==3,"spatial query")
	check(db.around(Vector3(-.1,0,-.1),0)[0]==Vector2i(-1,-1),"negative index")
	var sources=JSON.parse_string(FileAccess.get_file_as_string("res://../results/props.json"))
	for name in sources.metrics:
		var asset=load("res://private/"+name+".glb").instantiate()
		var view=asset.find_children("*","MeshInstance3D",true,false)[0]
		var metric=sources.metrics[name]
		var size=metric.size
		check(view.mesh.get_faces().size()==int(metric.triangles)*3,"source geometry "+name)
		check(view.mesh.get_aabb().size.distance_to(Vector3(size[0],size[2],size[1]))<.001,"source axes "+name)
		check(view.get_active_material(0).albedo_texture!=null,"atlas "+name)
		asset.free()
	var mesh=avatar.find_children("*","MeshInstance3D",true,false)[0]
	var skeleton=avatar.find_children("*","Skeleton3D",true,false)[0]
	var material=mesh.mesh.surface_get_material(0)
	if "diffuse" in args:
		var active=mesh.get_active_material(0)
		check(active is ShaderMaterial and active.get_shader_parameter("albedo_map")==material.albedo_texture,"CPU character texture")
	var data=mesh.mesh.surface_get_arrays(0)
	print("IMPORT ",animation.get_animation_list()," bones=",skeleton.get_bone_count()," triangles=",mesh.mesh.get_faces().size()/3," normals=",data[Mesh.ARRAY_NORMAL].size()," aabb=",mesh.mesh.get_aabb()," roughness=",material.roughness)
	check(mesh.mesh.get_faces().size()==10644*3,"triangles")
	check(data[Mesh.ARRAY_NORMAL].size()==data[Mesh.ARRAY_VERTEX].size(),"normals")
	check(material.albedo_texture and absf(material.roughness-.864)<.01 and material.metallic==0,"PBR")
	print("root=",skeleton.get_bone_name(0)," first=",skeleton.get_bone_name(1))
	check(skeleton.get_bone_count()==57 and animation.has_animation("Walk") and animation.has_animation("Idle"),"rig")
	var bounds=mesh.mesh.get_aabb().size
	check(bounds.distance_to(Vector3(1.822682,1.817906,.3614092))<.001,"Unity bounds")
	check(material.albedo_texture.get_size()==Vector2(128,128),"palette")
	for normal in data[Mesh.ARRAY_NORMAL]:
		if absf(normal.length()-1)>.01:
			check(false,"unit normal")
			break
	check(absf(animation.get_animation("Walk").length-.8)<.001,"Unity clip time")
	var bone=skeleton.find_bone("B-hips")
	animation.play("Walk")
	animation.advance(0)
	var a=skeleton.get_bone_global_pose(bone)
	print("hip ",a.origin," world ",skeleton.global_transform*a.origin)
	animation.advance(.2)
	check(not skeleton.get_bone_global_pose(bone).is_equal_approx(a),"pose")
	var reference=JSON.parse_string(FileAccess.get_file_as_string("res://../results/motion.json"))
	var worst=0.0
	for i in 3:
		animation.seek(i*5.0/25.0,true)
		animation.advance(0)
		var pose=reference.poses[i]
		for name in pose:
			var v=pose[name]
			var idx=skeleton.find_bone(name)
			check(idx>=0,"landmark "+name)
			var point=avatar.to_local(skeleton.global_transform*skeleton.get_bone_global_pose(idx).origin)
			print(i," ",name," ",point," vs ",Vector3(v[0],v[2],-v[1]))
			worst=maxf(worst,point.distance_to(Vector3(v[0],v[2],-v[1])))
	print("landmark maximum error (m) ",worst)
	check(worst<.015,"orientation and walk samples")
	await settle(Start)
	await get_tree().physics_frame
	await get_tree().physics_frame
	check(player.test_move(player.global_transform,Vector3.DOWN),"ground")
	check(player.test_move(player.global_transform,Vector3.LEFT*3),"chest collision")
	var same=grid.live[grid.center]
	toggle("alder:goods.guild")
	check(grid.live[grid.center]==same and relics["alder:goods.guild"].visible,"target")
	for i in 10:
		await settle(Vector3(1,0,1))
		check(not relics.has("alder:goods.guild"),"evict")
		db.advance(45)
		await settle(Start)
		check(relics["alder:goods.guild"].visible,"persistent")
	for i in 30:
		grid.pump(Vector3(1,0,1) if i%2 else Vector3(116,0,116))
		await get_tree().process_frame
	await settle(Start)
	check(grid.live.size()==9 and grid.errors==0 and grid.peak<=9 and actors.size()==9 and relics.size()==9,"bounds")
	print("TOWN failures=",failures," inserted=",grid.inserted," removed=",grid.evicted," discarded=",grid.discarded)
	get_tree().quit(failures)

# Explicit stepping for the isolated legacy walking harness.
func simulate(delta):
	advance_world(delta)
	present_world(delta)

func advance_world(delta):
	elapsed+=delta*60*world_rate
	db.advance(int(elapsed))
	if living:
		if living.sim.melee:
			living.sim.melee.player_at=player.position
			living.sim.melee.facing=Vector3.FORWARD.rotated(Vector3.UP,controls.yaw)
		if living.sim.exposure: living.sim.exposure.player_at=player.position
		living.sim.advance(int(elapsed),not actors.is_empty())
		if OS.has_feature("editor") and "ninth-check" in args and living.sim.state.tick==300:
			var hash_value=living.sim.digest()
			var ok=hash_value==FileAccess.get_file_as_string((((((("res://../results/m12c/editor.txt" if OS.get_environment("LUDO_M12C")=="1" else "res://../results/m12b/editor.txt" if OS.get_environment("LUDO_M12B")=="1" else "res://../results/m12a/editor.txt" if OS.get_environment("LUDO_M12A")=="1" else "res://../results/m11e/editor.txt" if OS.get_environment("LUDO_M11E")=="1" else "res://../results/m11d/editor.txt" if OS.get_environment("LUDO_M11D")=="1" else "res://../results/m11c/editor.txt" if OS.get_environment("LUDO_M11C")=="1" else "res://../results/m11b/editor.txt" if OS.get_environment("LUDO_M11B")=="1" else "res://../results/m11a/editor.txt" if OS.get_environment("LUDO_M11A")=="1" else "res://../results/m10c/editor.txt" if OS.get_environment("LUDO_M10C")=="1" else "res://../results/m10b/editor.txt" if OS.get_environment("LUDO_M10B")=="1" else "res://../results/m10a/editor.txt" if OS.get_environment("LUDO_M10A")=="1" else "res://../results/m09b/editor.txt" if OS.get_environment("LUDO_M09B")=="1" else "res://../results/m09a/editor.txt" if OS.get_environment("LUDO_M09A")=="1" else "res://../results/m08e/editor.txt" if OS.get_environment("LUDO_M08E")=="1" else "res://../results/m08d/editor.txt" if OS.get_environment("LUDO_M08D")=="1" else "res://../results/m08c/editor.txt" if OS.get_environment("LUDO_M08C")=="1" else "res://../results/m08b/editor.txt" if OS.get_environment("LUDO_M08B")=="1" else "res://../results/m08a/editor.txt" if OS.get_environment("LUDO_M08A")=="1" else "res://../results/m07d/editor.txt" if OS.get_environment("LUDO_M07D")=="1" else "res://../results/m07c/editor.txt" if OS.get_environment("LUDO_M07C")=="1" else "res://../results/m07b/editor.txt") if OS.get_environment("LUDO_M07B")=="1" else "res://../results/m07a/editor.txt") if OS.get_environment("LUDO_M07A")=="1" else "res://../results/m07/editor.txt") if OS.get_environment("LUDO_M07")=="1" else "res://../results/m06/editor.txt") if OS.get_environment("LUDO_M06")=="1" else "res://../results/m05/editor.txt") if OS.get_environment("LUDO_M05")=="1" else "res://../results/m04/editor.txt")).strip_edges() and living.sim.ids.size()==9
			print("NINTH hash=",hash_value," match=",ok)
			get_tree().quit(0 if ok else 1)
	elapsed-=int(elapsed)

var strike_view
func present_world(delta):
	if living: living.update(self)
	for id in actors:
		var npc=actors[id]
		var autonomous=living and id in living.sim.ids
		var pos=living.sim.position(id) if autonomous else db.position_at(id)
		var motion=pos-npc.global_position
		if motion.length_squared()>.000001: npc.rotation.y=atan2(motion.x,motion.z)
		npc.global_position=pos
		if autonomous and living.sim.melee and id in living.sim.melee.roles:
			npc.rotation.z=PI*.5 if living.sim.melee.down(living.sim,id) else 0.0
		var dist2=pos.distance_squared_to(player.position)
		var state=motions[id]
		var clip=db.activity(id).clip
		if autonomous:
			var task=living.sim.state.people[id].task
			if living.sim.region:
				var current=living.sim.state.region.queue[id]
				clip="Walk" if current.moving and current.get("resume",0)<=living.sim.state.tick else "Idle"
			elif living.sim.nav: clip="Walk" if living.sim.state.steps.has(id) else "Idle"
			else: clip="Walk" if not task.is_empty() and task.arrive>living.sim.state.tick else "Idle"
		if state[0].current_animation!=clip: state[0].play(clip,.15)
		state[1]+=delta
		var period=0.0
		if efficient or low:
			if dist2>24*24: period=1.0/10
			elif dist2>12*12: period=1.0/20
			else: period=1.0/60
			# Keep movement and the persistent clock running at all distances.
			if not camera.is_position_in_frustum(pos+Vector3.UP): period=.25
		if state[1]>=period:
			state[0].advance(state[1])
			state[1]=0.0
	if living and living.sim.melee:
		if not strike_view:
			strike_view=preload("res://town/strike_view.gd").new()
			add_child(strike_view)
		strike_view.update(self)
