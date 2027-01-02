@tool
extends RefCounted

static func block(parent,at,size,color):
	var part=MeshInstance3D.new()
	part.mesh=BoxMesh.new()
	part.mesh.size=size
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color(color)
	part.mesh.material=mat
	part.position=at
	parent.add_child(part)

static func build(parent,asset):
	var desk=Node3D.new()
	parent.add_child(desk)
	desk.position.y=.96
	desk.rotation.x=.35
	if asset=="Ledger":
		block(desk,Vector3.ZERO,Vector3(.84,.05,.56),"64212a")
		for side in [-1,1]:
			block(desk,Vector3(.195*side,.055,0),Vector3(.376,.076,.49),"fff0bd")
			for line in 6:
				block(desk,Vector3(.195*side,.095,-.15+.055*line),Vector3(.27,.004,.013),"674637")
		block(desk,Vector3(0,.1,.05),Vector3(.031,.01,.56),"cb2528")
	else:
		desk.position.y=1.13
		desk.rotation.x=1.05
		block(desk,Vector3.ZERO,Vector3(.8,.07,.53),"151e33")
		block(desk,Vector3(0,.04,0),Vector3(.74,.02,.46),"12758c")
		for line in 4:
			block(desk,Vector3(-.06,.06,-.14+.08*line),Vector3(.49,.01,.03),"97ffff")
