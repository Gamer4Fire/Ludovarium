@tool
extends StaticBody3D
# The Kit viewport and play mode instantiate the same geometry as the grid.
@export var layout:String
@export var tile:Vector2i

func add_box(center,size,tint,solid=true):
	var mesh=BoxMesh.new()
	mesh.size=size
	var material=StandardMaterial3D.new()
	material.albedo_color=Color(tint)
	mesh.material=material
	var view=MeshInstance3D.new()
	view.mesh=mesh
	view.position=center
	view.visible=material.albedo_color.a>0
	add_child(view)
	if solid:
		var shape=CollisionShape3D.new()
		shape.shape=BoxShape3D.new()
		shape.shape.size=size
		shape.position=center
		add_child(shape)

func _ready():
	var data
	if Engine.is_editor_hint():
		data=JSON.parse_string(FileAccess.get_file_as_string(layout)).rules.navigation
	else:
		data=get_parent().living.pack.rules.navigation
	add_box(Vector3(12,-.2,12),Vector3(24,.4,24),data.get("ground","94a568"),not get_parent().has_node("StudyFloor"))
	for b in data.geometry:
		if b.size()==8: continue # Rendered by the imported placement adapter.
		if Vector2i(floori(b[0]/24),floori(b[1]/24))!=tile: continue
		add_box(Vector3(b[0]-tile.x*24,b[5]+b[4]*.5,b[1]-tile.y*24),Vector3(b[2],b[4],b[3]),b[6])
	for b in data.get("paint",[]):
		if Vector2i(floori(b[0]/24),floori(b[1]/24))!=tile: continue
		add_box(Vector3(b[0]-tile.x*24,.004,b[1]-tile.y*24),Vector3(b[2],.008,b[3]),b[4],false)
