extends RefCounted
# Camera and locomotion share one heading. The player body's transform stays upright.
var yaw=0.0
var pitch=-.41
var first=false
var held={}
var active=false
var settings
var reach=6.5
var sweep=PhysicsShapeQueryParameters3D.new()
var sensitivity=.0025
var walk_speed
var run_speed
var study=null
var synthetic=false
var inverted=false

func configure(profile,probe):
	settings=profile
	synthetic=probe
	var cfg=ConfigFile.new()
	cfg.load("user://controls.cfg")
	walk_speed=option(cfg,"walk",profile.speed,.5,8)
	run_speed=option(cfg,"run",profile.get("run_speed",5.3),walk_speed,12)
	sensitivity=option(cfg,"sensitivity",profile.get("sensitivity",.0025),.0001,.02)
	first=cfg.get_value("controls","first_person",false)==true and not synthetic
	inverted=not synthetic and cfg.get_value("controls","invert_y",false)==true
	if first: pitch=-.12
	sweep.shape=SphereShape3D.new()
	sweep.shape.radius=.56
	sweep.collision_mask=1

func option(cfg,key,value,lo,hi):
	var n=value if synthetic else cfg.get_value("controls",key,value)
	if not (n is float or n is int) or not is_finite(n): n=value
	return clampf(n,lo,hi)

func capture(on):
	active=on
	held.clear()
	if not synthetic: Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE

func handle(event):
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and not active:
		capture(true)
		return
	if not active: return
	if event is InputEventMouseMotion:
		yaw=wrapf(yaw-event.screen_relative.x*sensitivity,-PI,PI)
		pitch=clampf(pitch-event.screen_relative.y*sensitivity*(-1 if inverted else 1),-1.42,1.38)
	elif event is InputEventKey and not event.echo:
		var key=event.physical_keycode if event.physical_keycode else event.keycode
		if event.pressed:
			if key==KEY_V:
				first=not first
				pitch=clampf(pitch,-.15,.15) if first else minf(pitch,-.24)
				reach=0
			held[key]=true
		else: held.erase(key)

func direction():
	return Vector3(int(held.has(KEY_D))-int(held.has(KEY_A)),0,int(held.has(KEY_S))-int(held.has(KEY_W))).normalized().rotated(Vector3.UP,yaw)

var layered=false
func move(body,model,anim,live,dir,delta):
	var running=held.has(KEY_SHIFT)
	var speed=run_speed if running else walk_speed
	var dest=body.position+dir*(settings.radius+.1+delta*speed)
	if not live.has(Vector2i(floori(dest.x/24),floori(dest.z/24))): dir=Vector3.ZERO
	var falling=body.velocity.y
	body.velocity=dir*speed
	if not body.is_on_floor(): body.velocity.y=maxf(-25,minf(falling,0)-18*delta) if layered else -.5
	if study!=null:study.before(body,live,delta,dir)
	body.move_and_slide()
	if study!=null:study.after(body)
	var v=body.get_position_delta()
	v.y=0
	var moving=v.length()>.0001
	if moving: model.rotation.y=lerp_angle(model.rotation.y,atan2(v.x,v.z),1-exp(-26*delta))
	var clip=settings.idle
	if moving: clip=settings.get("run",settings.walk) if running else settings.walk
	anim.speed_scale=clampf(v.length()/delta/(5.3 if running else 2.2),.65,1.55) if moving else 1.0
	if anim.current_animation!=clip: anim.play(clip,.12)

func follow(body,model,camera,delta):
	camera.rotation=Vector3(pitch,yaw,0)
	var head=body.position+Vector3.UP*settings.height*(.91 if first else .745)
	var distance=0.0
	if not first:
		var space=body.get_world_3d().direct_space_state
		sweep.transform=Transform3D(Basis(),head)
		sweep.motion=camera.basis.z*6.5
		sweep.exclude=[body.get_rid()]
		distance=maxf(0,6.5*space.cast_motion(sweep)[0]-.08)
		# A sweep can ignore colliders already touching the starting sphere.
		var ray=PhysicsRayQueryParameters3D.create(head,head+sweep.motion,1,sweep.exclude)
		var hit=space.intersect_ray(ray)
		if hit: distance=minf(distance,maxf(0,head.distance_to(hit.position)-.18))
	reach=minf(distance,reach+delta*9)
	model.visible=reach>.82
	camera.position=head+camera.basis.z*reach
	camera.fov=73 if first else 59
