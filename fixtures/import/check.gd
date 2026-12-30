extends SceneTree
func _initialize():
	var mesh=load("res://probe.obj") as Mesh
	if mesh and mesh.get_faces().size()==12 and mesh.get_aabb().is_equal_approx(AABB(Vector3(0,0,-1),Vector3.ONE)):
		print("PASS Unity OBJ: 4 triangles, bounds (0,0,-1) to (1,1,0)")
		quit()
	else:
		printerr("Unexpected mesh geometry")
		quit(1)
