extends Node3D
const Keeper=preload("res://art/keeper.glb")
const Chest=preload("res://art/coffer.glb")
const Store=preload("res://store.gd")
const names=["Cedar gate","Wildflower ford","Amber hill","North watch","Wind's end"]
var ledger=WorldLedger.new()
var store=Store.new(ProjectSettings.globalize_path("user://road.json"))
var cells={}
var records={}
var player=Node3D.new()
var avatar: Node3D
var limbs=[]
var stride=0.0

func setup_player():
	avatar=actor(player,Vector3.ZERO)
	player.rotation.y=PI
	avatar.find_child("AnimationPlayer",true,false).stop()
	# The fixture has rigid, separate boots, legs and sleeves.
	for part in avatar.find_children("*","MeshInstance3D",true,false):
		var pos=part.position
		if pos.y<.5 or (absf(pos.x)>.34 and pos.y<1.31):
			if pos.y>.5: pos.y=1.03
			limbs.append([part,pos])
	animate_step(Vector3.ZERO)

func animate_step(travel: Vector3):
	var moving=travel.length_squared()>0.000001
	if moving:
		player.rotation.y=atan2(travel.x,travel.z)
		stride=fmod(stride+travel.length()*TAU/1.8,TAU)
	else: stride=0
	var swing=sin(stride)*.62
	avatar.position.y=.045*absf(sin(stride))
	for pair in limbs:
		var part=pair[0]
		var rest: Vector3=pair[1]
		var arm=rest.y>.5
		var pivot=Vector3(rest.x,1.29 if arm else .64,0)
		var angle=swing*signf(rest.x)*(-.8 if arm else 1.0)
		part.rotation=Vector3(angle,0,0)
		part.position=pivot+(rest-pivot).rotated(Vector3.RIGHT,angle)
var cam=Camera3D.new()
var label=Label.new()
var hint=Label.new()
var inside=false
var outside=Vector3.ZERO
var near
var notice=""
var until=0
var args=OS.get_cmdline_user_args()
var bench="bench" in args
var tick=0
var previous=0
var samples=[]
var load_us=0
var folder=OS.get_executable_path().get_base_dir()+"/"
var mats={}
var failures=0

func block(parent,pos,size,color,shape=0):
	var m=MeshInstance3D.new()
	if shape:
		m.mesh=CylinderMesh.new()
		m.mesh.radial_segments=shape
		m.mesh.top_radius=0
		m.mesh.bottom_radius=0.5
		m.mesh.height=1
	else: m.mesh=BoxMesh.new()
	if not mats.has(color):
		var mat=StandardMaterial3D.new()
		mat.albedo_color=Color(color)
		mats[color]=mat
	m.material_override=mats[color]
	m.position=pos
	m.scale=size
	parent.add_child(m)
	return m

func actor(parent,pos):
	var a=Keeper.instantiate()
	parent.add_child(a)
	a.position=pos
	var anim=a.find_child("AnimationPlayer",true,false) as AnimationPlayer
	if anim and anim.get_animation_list().size():
		var clip=anim.get_animation_list()[0]
		anim.get_animation(clip).loop_mode=Animation.LOOP_LINEAR
		anim.play(clip)
	return a

func cell_id(x):
	return clampi(floori((x+10)/20),0,4)

func build_cell(i):
	var c=Node3D.new()
	add_child(c)
	cells[i]=c
	if i<0:
		block(c,Vector3(0,-.15,0),Vector3(16,.3,12),"92583f")
		for j in range(-5,6):
			block(c,Vector3(0,0,j),Vector3(16,.015,.045),"482f31")
		block(c,Vector3(0,2,-5),Vector3(16,4,.4),"d29762")
		for x in [-7,-3,3,7]:
			block(c,Vector3(x,2,-4.6),Vector3(.4,4,.5),"542e28")
			block(c,Vector3(x,1,-4.2),Vector3(.24,.45,.24),"ffbe42")
		block(c,Vector3(0,4,-4.5),Vector3(16,.4,.5),"502933")
	else:
		c.position.x=i*20
		var rng=RandomNumberGenerator.new()
		rng.seed=543+i
		block(c,Vector3(-1 if i==0 else (1 if i==4 else 0),-.22,0),Vector3(22 if i==0 or i==4 else 20,.4,48),"869955")
		block(c,Vector3.ZERO,Vector3(20,.02,4),"d3ac72")
		for j in 9:
			var x=rng.randf_range(-10,10)
			var z=rng.randf_range(-16,-7)
			var h=rng.randf_range(3,7)
			block(c,Vector3(x,h*.25,z),Vector3(.36,h*.5,.36),"644031")
			for k in 3:
				block(c,Vector3(x,h*(.45+k*.21),z),Vector3(h*.65-k*.55,h*.57,h*.65-k*.55),["204843","286150","428461"][k],7)
			block(c,Vector3(x,1,-22),Vector3(13,rng.randf_range(11,25),12),"64828a",6)
		for j in 50:
			var p=Vector3(rng.randf_range(-10,10),0,rng.randf_range(2.3,5.6)*(-1 if j%2 else 1))
			block(c,p,Vector3(.32,.46,.28),["f1c24e","b4bd53","537740","f5e7b7"][j%4],5)
	for m in records.values():
		if ( -1 if m.inside else cell_id(m.position.x))!=i: continue
		var p=m.position-c.position
		match m.kind:
			0:
				var obj=Chest.instantiate()
				c.add_child(obj)
				obj.position=p
				var relic=block(c,p+Vector3.UP*.97,Vector3(.37,.42,.37),"ffcc45",6)
				relic.visible=ledger.opened(m.key)
				m.set_meta("relic",relic)
			1: actor(c,p)
			2:
				if i>=0:
					block(c,p+Vector3(0,1.55,-1.8),Vector3(6,3.1,3),"ddad72")
					block(c,p+Vector3(0,4,-1.8),Vector3(9.6,2.6,6.2),"9e4033",4).rotation.y=PI/4
					for x in [-2.65,-1,1,2.65]:
						block(c,p+Vector3(x,1.55,-.25),Vector3(.22,3.1,.28),"52332a")
					for x in [-1.8,1.8]:
						block(c,p+Vector3(x,1.6,-.22),Vector3(.88,.98,.18),"ffc65a")
				block(c,p+Vector3.UP*1.15,Vector3(1.65,2.3,.24),"48302a")
				block(c,p+Vector3(.5,1,.15),Vector3(.18,.18,.18),"ffc141")

func stream():
	var start=Time.get_ticks_usec()
	var wanted=ledger.resident(-1 if inside else cell_id(player.position.x),5)
	var changed=false
	for i in cells.keys():
		if not wanted.has(i):
			cells[i].free()
			cells.erase(i)
			changed=true
	for i in wanted:
		if not cells.has(i):
			build_cell(i)
			changed=true
	if changed: load_us+=Time.get_ticks_usec()-start

func message(t):
	notice=t
	until=Time.get_ticks_msec()+1700

func interact(m):
	match m.kind:
		0: message("Relic revealed" if ledger.toggle(m.key) else "Relic hidden")
		1: message(m.key+"   /   Follow the road east to Wind's End.")
		2:
			if not inside: outside=player.position
			inside=!inside
			player.position=Vector3.ZERO if inside else outside
	if m.kind==0: m.get_meta("relic").visible=ledger.opened(m.key)
	if m.kind==2: stream()

func check(ok,what):
	if not ok:
		failures+=1
		printerr("FAIL ",what)

func tests():
	var f=Store.new(ProjectSettings.globalize_path("res://../results/test.json"))
	var a=Chest.instantiate()
	var textured=false
	for mesh in a.find_children("*","MeshInstance3D",true,false):
		var mat=mesh.get_active_material(0)
		if mat and mat.albedo_texture: textured=true
	check(textured,"texture")
	a.free()
	var ap=cells[0].find_child("AnimationPlayer",true,false)
	check(ap and ap.is_playing(),"animation")
	check(limbs.size()==6,"player limb count")
	for dir in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK,Vector3(1,0,-1).normalized()]:
		animate_step(dir*.25)
		check(avatar.global_basis.z.normalized().dot(dir)>.999,"facing")
	check(absf(limbs[0][0].rotation.x)>.01,"stride")
	animate_step(Vector3.ZERO)
	check(limbs[0][0].position.is_equal_approx(limbs[0][1]),"idle")
	var before=cells[0].get_instance_id()
	interact(records.cedar)
	check(cells[0].get_instance_id()==before and records.cedar.get_meta("relic").visible,"targeted update")
	check(f.save_state(ledger),"write")
	for j in 25:
		player.position.x=80
		stream()
		check(not cells.has(0) and cells.size()==2,"eviction")
		player.position.x=0
		stream()
		check(ledger.opened("cedar"),"retention")
	interact(records.inn)
	check(cells.keys()==[-1],"interior")
	interact(records["return"])
	check(cells.has(0),"return")
	ledger=WorldLedger.new()
	check(f.read_state(ledger) and ledger.opened("cedar"),"reload")
	var other=Store.new(f.path,2)
	ledger.toggle("cedar")
	check(other.save_state(ledger),"second slot")
	f.fault="before_publish"
	check(not f.save_state(ledger,77,Vector3.ONE),"interrupted publish")
	for i in 4:
		var retry=Store.new(f.path)
		check(retry.read_state(ledger) and not ledger.opened("cedar") and retry.restored_ticks==77 and retry.restored_position==Vector3.ONE,"repeated recovery")
		ledger.toggle("cedar")
		retry.fault="partial"
		check(not retry.save_state(ledger),"short write")
	f.fault=""
	check(f.save_state(ledger),"publish after recovery")
	check(other.read_state(ledger) and not ledger.opened("cedar"),"slot isolation")
	FileAccess.open(f.path+f.latest().source,FileAccess.WRITE).store_string("{")
	check(f.read_state(ledger) and not ledger.opened("cedar"),"corrupt newest")
	check(not Store.new(f.path+"/missing/slot").save_state(ledger),"open failure")
	check(not ledger.restore({"x":2}),"invalid flag")
	var legacy=Store.new(f.path+".legacy")
	var old=JSON.stringify({"schema":0,"opened":["loft"]})
	FileAccess.open(legacy.path+".tmp",FileAccess.WRITE).store_string(JSON.stringify([old,old.sha256_text()]))
	check(legacy.read_state(ledger) and ledger.opened("loft"),"schema zero migration")
	legacy.fault="partial"
	check(not legacy.save_state(ledger) and legacy.read_state(ledger) and ledger.opened("loft"),"legacy temporary survives")
	print("REGRESSION failures=",failures)
	get_tree().quit(failures)

func _ready():
	if "kit" in OS.get_cmdline_user_args():
		for unused in [player,cam,label,hint]:unused.free()
		set_process(false)
		get_tree().change_scene_to_file.call_deferred("res://town/workshop.tscn")
		return
	if OS.has_feature("alderwick"):
		# The export redirects before these legacy nodes enter the tree.
		for unused in [player,cam,label,hint]: unused.free()
		set_process(false)
		get_tree().change_scene_to_file.call_deferred("res://town.tscn")
		return
	for m in get_children():
		if m is Marker3D:
			check(m.key!="" and not records.has(m.key),"unique key")
			records[m.key]=m
	if failures:
		get_tree().quit(1)
		return
	add_child(player)
	setup_player()
	player.position=Vector3(0,0,2)
	add_child(cam)
	cam.current=true
	cam.fov=52
	cam.rotation.x=-.39
	var sun=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-48,-33,0)
	sun.shadow_enabled=true
	sun.light_energy=.39
	add_child(sun)
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("b1dce4")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("ffefd9")
	env.ambient_light_energy=.33
	cam.environment=env
	for l in [label,hint]:
		add_child(l)
		l.add_theme_font_size_override("font_size",20)
		l.add_theme_constant_override("outline_size",6)
		l.add_theme_color_override("font_outline_color",Color("15232b"))
	label.position=Vector2(30,24)
	hint.position=Vector2(30,652)
	stream()
	if "test" in args: tests()
	previous=Time.get_ticks_usec()

func _unhandled_key_input(e):
	if not e.pressed or e.echo or bench: return
	match e.keycode:
		KEY_E:
			if near: interact(near)
		KEY_F5: message("Saved" if store.save_state(ledger) else "Save failed")
		KEY_F9:
			if store.read_state(ledger):
				for m in records.values():
					if m.has_meta("relic") and is_instance_valid(m.get_meta("relic")):
						m.get_meta("relic").visible=ledger.opened(m.key)
				message("Restored")
			else: message("No valid save")
		KEY_ESCAPE: get_tree().quit()

func _process(delta):
	var now=Time.get_ticks_usec()
	if bench:
		if tick>=121: samples.append([now-previous,load_us,OS.get_static_memory_usage(),cells.size()])
		load_us=0
		previous=now
		if tick==1320:
			var file=FileAccess.open(folder+"route.csv",FileAccess.WRITE)
			file.store_line("frame_us,stream_us,static_bytes,cells")
			for row in samples: file.store_csv_line(PackedStringArray(row))
			file.close()
			get_tree().quit()
			return
		var t=maxi(tick-120,0)%400
		player.position.x=80.0*(1-absf(t-200)/200)
		inside=t>=380
		if inside: player.position.x=0
		tick+=1
	else:
		var d=Vector3(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),0,int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
		var p=player.position
		if d.length()>0:
			p+=d.normalized()*minf(delta,.06)*4
			p.x=clampf(p.x,-7,7 if inside else 87)
			p.z=clampf(p.z,-3.5 if inside or absf(p.x-4)<3.5 else -5,5)
		animate_step(p-player.position)
		player.position=p
	stream()
	cam.position=player.position+Vector3(0,4.85,8.2)
	near=null
	var distance=2.8
	for m in records.values():
		var r=m.position.distance_to(player.position)
		if m.inside==inside and r<distance:
			near=m
			distance=r
	label.text="EMBER ROAD    /    "+("Hearth Inn" if inside else names[cell_id(player.position.x)])+"     ·     "+str(cells.size())+" cells"
	hint.text="WASD   Move      F5   Save      F9   Restore"
	if near: hint.text="E    "+[("Hide" if ledger.opened(near.key) else "Reveal")+" relic", "Talk to "+near.key, "Leave inn" if inside else "Enter inn"][near.kind]
	if Time.get_ticks_msec()<until: hint.text=notice
	if "capture" in args:
		if tick==12 or tick==25:
			get_viewport().get_texture().get_image().save_png(folder+("road.png" if tick==12 else "inn.png"))
			if tick==12: interact(records.inn)
			else: get_tree().quit()
		tick+=1
