extends SubViewportContainer
const Mods=preload("res://town/local_mod.gd")
const Reader=preload("res://town/reader.gd")
var view=SubViewport.new()
var camera=Camera3D.new()
var center=Vector3.ZERO
var world=Node3D.new()
var trace
var pointer
var editable=[]
var models
var assets
signal picked(at)
signal hovered(at)

func setup(loc,mini=""):
	assets=loc.assets
	stretch=true
	view.own_world_3d=true
	view.size=Vector2i(size)
	add_child(view)
	view.add_child(world)
	world.add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=2.35 if mini else 15
	camera.keep_aspect=Camera3D.KEEP_HEIGHT
	camera.environment=Environment.new()
	camera.environment.background_mode=Environment.BG_COLOR
	camera.environment.background_color=Color("273e46")
	camera.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color=Color("e4f3ff")
	camera.environment.ambient_light_energy=.72
	var sun=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-48,-32,0)
	world.add_child(sun)
	if mini:
		mouse_filter=Control.MOUSE_FILTER_IGNORE
		center=Vector3(0,.9,0)
		camera.position=center+Vector3(1,1.6,3)
		camera.look_at(center)
		add_model(world,mini,Vector3.ZERO)
		view.render_target_update_mode=SubViewport.UPDATE_ONCE
		return
	center=loc.sim.placement.spawn
	center.y=0
	refresh()
	var st=loc.resolved.size
	var ground=Color(loc.resolved.config.get("ground","607765"))
	Reader.block(world,Vector3(st.x*12,-.06,st.y*12),Vector3(st.x*24,.1,st.y*24),ground.to_html())
	for r in loc.boxes:
		var b=loc.boxes[r]
		if b.position.y>1 or b.size.y<.3:continue
		Reader.block(world,b.get_center(),b.size,"a28669" if b.size.y>2 else "667778")
	for i in range(0,mini(st.x*24,160)+1):
		Reader.block(world,Vector3(i,0,st.y*12),Vector3(.02,.005,st.y*24),"88a59b")
	for i in range(0,mini(st.y*24,160)+1):
		Reader.block(world,Vector3(st.x*12,0,i),Vector3(st.x*24,.005,.02),"88a59b")
	models=Node3D.new()
	world.add_child(models)
	mark(world,center,"Start","fff1ab")

	pointer=Node3D.new()
	world.add_child(pointer)
	Reader.block(pointer,Vector3.ZERO,Vector3(.88,.04,.88),"a2f5da")
	pointer.hide()

func refresh():
	camera.position=center+Vector3(0,22,13)
	camera.look_at(center)

func mark(parent,at,title,color):
	var label=Label3D.new()
	label.text=title
	label.pixel_size=.009
	label.font_size=40
	label.modulate=Color(color)
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.position=at+Vector3(0,2,0)
	label.no_depth_test=true
	parent.add_child(label)

func add_model(parent,asset,at):
	var node=Node3D.new()
	parent.add_child(node)
	node.position=at
	if asset==Mods.ACTOR:
		node.add_child(assets.view(asset))
	else:
		Reader.block(node,Vector3(0,.47,0),Vector3(.86,.94,.58),"72432a" if asset=="Ledger" else "284257")
		Reader.build(node,asset)

func paint(pack,presets,selected,loc):
	editable.clear()
	for child in models.get_children():child.free()
	for uid in loc.buildings:
		var house=loc.buildings[uid]
		for id in house.pieces:
			var piece=house.pieces[id]
			var shape=piece[0]
			if id==1 and selected=="House":continue
			var pos=shape.get_center()
			if id==0:pos.y=.01
			Reader.block(models,pos,shape.size,piece[1])
		mark(models,Vector3(house.entry.x,0,house.entry.y),"Entry","fff1ab")
	for r in loc.sim.readings.values():
		if r.id==selected:mark(models,Mods.S.origin(r),r.label,"ffb244")
	for id in loc.sim.ids:
		if id not in loc.templates and id!=selected:continue
		var p=loc.sim.position(id)
		if p.y>.2:continue
		Reader.block(models,p+Vector3.UP*.7,Vector3(.38,1.4,.38),"ffb244" if selected==id else "44596a")
		mark(models,p,loc.resolved.config.names.get(id,"Resident"),"b7ccdb")
	for row in pack.rows:
		var p=Mods.resolve(row,presets)
		var at=Vector3(row.at[0],0,row.at[2])*.01
		editable.append(at)
		add_model(models,p.asset,at)
		mark(models,at,p.label,"fff9d4")
		if selected==row.id:Reader.block(models,at+Vector3.UP*.025,Vector3(1,.04,1),"ffb244")

func _gui_input(event):
	if not pointer:return
	if event is InputEventMouseMotion and event.button_mask&MOUSE_BUTTON_MASK_RIGHT:
		center-=Vector3(event.relative.x,0,event.relative.y*1.16)*camera.size/size.y
		refresh()
	if event is InputEventMouseButton and event.pressed:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			camera.size=clampf(camera.size+(1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1),6,40)
			refresh()
	if event is InputEventMouse:
		var p=Plane(Vector3.UP,0).intersects_ray(camera.project_ray_origin(event.position),camera.project_ray_normal(event.position))
		if p==null:return
		pointer.position=p.round()
		pointer.show()
		hovered.emit(pointer.position)
		if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
			for at in editable:
				var delta=camera.unproject_position(at+Vector3.UP*2)-event.position
				if absf(delta.x)<27 and absf(delta.y)<9:
					picked.emit(at)
					return
			picked.emit(pointer.position)

func outline(a,b):
	if a==null:
		if trace:trace.hide()
		return
	if not trace:
		trace=Node3D.new()
		world.add_child(trace)
		for i in 4:Reader.block(trace,Vector3.ZERO,Vector3.ONE,"ffca60")
	trace.show()
	var span=(b-a).abs()
	trace.position=(a+b)*.5+Vector3.UP*.06
	for i in 4:
		var line=trace.get_child(i)
		var side=-.5 if i%2 else .5
		line.position=Vector3(0,0,side*span.z) if i<2 else Vector3(side*span.x,0,0)
		line.scale=Vector3(maxf(.06,span.x),.05,.06) if i<2 else Vector3(.06,.05,maxf(.06,span.z))
