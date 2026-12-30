extends SceneTree
# Bake shared scenery into indexed vertex-coloured meshes, one surface per prefab.
var prefab:StaticBody3D
var surface:SurfaceTool
var cube=BoxMesh.new()
var cone=CylinderMesh.new()
func begin():
	prefab=StaticBody3D.new()
	surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
func shape(p,s,color,angle=0.0,round_shape=false):
	var mesh=cone if round_shape else cube
	var arrays=mesh.get_mesh_arrays()
	var basis=Basis(Vector3.FORWARD,angle)
	for i in arrays[Mesh.ARRAY_INDEX]:
		surface.set_color(Color(color).srgb_to_linear())
		surface.set_normal(basis*arrays[Mesh.ARRAY_NORMAL][i])
		surface.add_vertex(p+basis*(arrays[Mesh.ARRAY_VERTEX][i]*s))
func solid(p,s):
	var body=CollisionShape3D.new()
	body.shape=BoxShape3D.new()
	body.shape.size=s
	body.position=p
	prefab.add_child(body)
	body.owner=prefab
func finish(id):
	surface.index()
	var view=MeshInstance3D.new()
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.roughness=.86
	view.mesh=surface.commit()
	view.material_override=mat
	prefab.add_child(view)
	view.owner=prefab
	prefab.name=id
	var scene=PackedScene.new()
	scene.pack(prefab)
	if ResourceSaver.save(scene,"res://town/"+id+".scn")!=OK: quit(1)
	prefab.free()

func house(id,wall,roof,levels):
	begin()
	var h=levels*2.8
	var beam="503534"
	solid(Vector3(0,h/2,0),Vector3(6,h,5))
	shape(Vector3(0,h/2,0),Vector3(6,h,5),wall)
	for side in [-1,1]:
		for i in range(-2,3):
			shape(Vector3(i*1.44,h/2,side*2.52),Vector3(.16,h,.16),beam)
		for j in levels:
			for x in [-2.15,2.15]:
				var p=Vector3(x,j*2.8+1.55,side*2.55)
				shape(p,Vector3(1.06,1.36,.14),beam)
				shape(p,Vector3(.85,1.16,.16),"ffca76")
				shape(p,Vector3(.06,1.16,.19),beam)
				shape(p,Vector3(.86,.065,.19),beam)
				shape(p-Vector3.UP*.7,Vector3(1.26,.12,.43),"724339")
			for z in [-1.3,1.3]:
				var p=Vector3(side*3.02,j*2.8+1.5,z)
				shape(p,Vector3(.15,1.4,1.1),beam)
				shape(p,Vector3(.18,1.18,.84),"f3ba66")
				shape(p,Vector3(.2,1.18,.085),beam)
		shape(Vector3(side*1.71,h+.87,0),Vector3(3.94,.25,5.96),roof,side*.49)
		for j in 8:
			shape(Vector3(side*(.24+j*.45),h+1.79-j*.24,0),Vector3(.52,.09,6.0),roof,side*.49)
		shape(Vector3(0,1.08,side*2.53),Vector3(1.23,2.16,.2),"744333")
		shape(Vector3(.39,1.1,side*2.66),Vector3(.11,.13,.12),"ffca66")
		for j in 12:
			shape(Vector3(0,h+.075+j*.15,0),Vector3(6-j*.49,.16,5),wall)
		shape(Vector3(0,h+.8,side*2.53),Vector3(.16,1.6,.18),beam)
	for j in levels+1:
		shape(Vector3(0,.1+j*2.8,0),Vector3(6.22,.22,5.3),beam)
	shape(Vector3(-1.8,h+1,-1),Vector3(.7,3.3,.78),"926456")
	shape(Vector3(-1.8,h+2.65,-1),Vector3(.88,.22,.96),"714438")
	finish(id)

func _initialize():
	cube.size=Vector3.ONE
	cone.height=1
	cone.radial_segments=9
	cone.top_radius=.19
	cone.bottom_radius=.5
	house("Bakery","edc891","a34731",1)
	house("Lodge","f2d6a4","436174",2)
	house("Weaver","dd956d","793c39",2)
	begin()
	solid(Vector3(0,.48,0),Vector3(3,1,1.55))
	shape(Vector3(0,.48,0),Vector3(3,1,1.5),"946037")
	for x in [-1.36,1.36]:
		shape(Vector3(x,1.34,0),Vector3(.12,2.68,.12),"5c3830")
	for j in 9:
		var x=(j-4)*.39
		shape(Vector3(x,2.48,0),Vector3(.4,.16,2.46),"cc4f35" if j%2 else "fff1c4")
		shape(Vector3(x,2.27,1.16),Vector3(.4,.36,.12),"cc4f35" if j%2 else "fff1c4")
		for k in 4:
			shape(Vector3(x*.8,1.11,k*.31-.45),Vector3(.27,.24,.28),["e6ad36","96ab3e","bc3832"][j/3],0,true)
	finish("Market")
	begin()
	solid(Vector3(0,1.5,0),Vector3(.64,3,.64))
	shape(Vector3(0,1.55,0),Vector3(.48,3.1,.48),"624334")
	for j in 3:
		shape(Vector3(0,2.6+j*.88,0),Vector3(3.7-j*.76,2.16,3.7-j*.76),["285e50","3b805b","67954b"][j],0,true)
	finish("Elm")
	begin()
	solid(Vector3(0,.45,0),Vector3(3,.9,3))
	for j in 3:
		shape(Vector3(0,.15+j*.27,0),Vector3(3.6-j*.24,.3,3.6-j*.24),"95897a")
	shape(Vector3(0,.85,0),Vector3(2.87,.1,2.87),"468e9c")
	shape(Vector3(0,1.44,0),Vector3(.63,1.6,.63),"d7c6a1")
	shape(Vector3(0,2.15,0),Vector3(1.45,.3,1.45),"bba985")
	shape(Vector3(0,2.62,0),Vector3(.65,.75,.65),"d9a743",0,true)
	finish("Well")
	begin()
	solid(Vector3(0,-.25,0),Vector3(24,.5,24))
	shape(Vector3(0,-.28,0),Vector3(24,.52,24),"8d9b59")
	shape(Vector3(0,-.045,0),Vector3(24,.09,6),"b6a38c")
	shape(Vector3(0,-.05,0),Vector3(6,.095,24),"b6a38c")
	for j in range(-12,12):
		for k in [-1,1]:
			if absf(j+.5)<3: continue
			shape(Vector3(j+.5,.025,k*3),Vector3(.96,.08,.28),"dec6a0")
			shape(Vector3(k*3,.025,j+.5),Vector3(.28,.08,.96),"dec6a0")
	var rng=RandomNumberGenerator.new()
	rng.seed=831
	for j in 220:
		var p=Vector3(rng.randf_range(-12,12),.005,rng.randf_range(-2.7,2.7))
		if j%2: p=Vector3(p.z,p.y,p.x)
		shape(p,Vector3(.52,.008,.28),["a79482","c4b197","b39e82"][j%3])
	finish("Street")
	quit()
