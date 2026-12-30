@tool
extends RefCounted

static func assemble(parent,stairs,collision):
	var material=StandardMaterial3D.new()
	material.albedo_color=Color("a87340" if stairs else "648ea1")
	var angle=atan(.5)
	var rise=Vector3(0,1.5,-.0)
	var pose=Transform3D(Basis(Vector3.RIGHT,angle),rise)
	var size=Vector3(2,.12,sqrt(45.0))
	pose.origin-=pose.basis.y*.06
	for i in (18 if stairs else 1):
		var view=MeshInstance3D.new()
		view.mesh=BoxMesh.new()
		view.mesh.material=material
		view.mesh.size=Vector3(2,.19,1.0/3) if stairs else size
		parent.add_child(view)
		if stairs: view.position=Vector3(0,(i+.5)/6.0-.095,3-(i+.5)/3.0)
		else: view.transform=pose
	if not collision: return
	var floor_shape=CollisionShape3D.new()
	floor_shape.shape=BoxShape3D.new()
	floor_shape.shape.size=size
	parent.add_child(floor_shape)
	floor_shape.transform=pose
	for side in [-1,1]:
		var rail=CollisionShape3D.new()
		rail.shape=BoxShape3D.new()
		rail.shape.size=Vector3(.1,4,6)
		rail.position=Vector3(.96*side,2,0)
		parent.add_child(rail)
		var panel=MeshInstance3D.new()
		panel.mesh=BoxMesh.new()
		panel.mesh.material=material
		panel.mesh.size=rail.shape.size
		panel.position=rail.position
		parent.add_child(panel)
