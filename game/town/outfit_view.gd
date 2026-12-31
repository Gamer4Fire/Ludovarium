extends RefCounted
# Bone children are disposable. No item state is ever read back from a mesh.
static func part(parent,form,size,at,tint,metal=false):
	var node=MeshInstance3D.new()
	var mesh
	if form==0:
		mesh=BoxMesh.new()
		mesh.size=size
	elif form==1:
		mesh=SphereMesh.new()
		mesh.radius=.5
		mesh.height=1
		mesh.radial_segments=16
		mesh.rings=8
		node.scale=size
	else:
		mesh=CylinderMesh.new()
		mesh.top_radius=.45
		mesh.bottom_radius=.55
		mesh.height=1
		mesh.radial_segments=16
		node.scale=size
	var material=StandardMaterial3D.new()
	material.albedo_color=tint
	material.metallic=.45 if metal else .0
	material.roughness=.4 if metal else .9
	node.mesh=mesh
	node.material_override=material
	node.position=at
	parent.add_child(node)

static func dress(root,style,color):
	var trim=color.lightened(.42)
	var dark=color.darkened(.56)
	match style:
		1:
			part(root,2,Vector3(.49,.54,.36),Vector3(0,.015,0),color)
			part(root,2,Vector3(.54,.055,.39),Vector3(0,-.2,0),trim)
			part(root,2,Vector3(.33,.11,.3),Vector3(0,.25,0),dark)
		2:
			part(root,1,Vector3(.61,.5,.48),Vector3(0,.11,0),color,true)
			for side in [-1,1]:
				part(root,1,Vector3(.225,.17,.34),Vector3(.255*side,.21,0),trim,true)
				part(root,0,Vector3(.064,.24,.038),Vector3(0,.11,side*.23),trim,true)
		3:
			part(root,1,Vector3(.33,.36,.365),Vector3(0,.08,0),color)
			part(root,2,Vector3(.34,.045,.37),Vector3(0,.07,0),trim)
		4:
			part(root,0,Vector3(.39,.47,.2),Vector3(0,.045,-.205),dark,true)
			for side in [-1,1]:
				part(root,2,Vector3(.125,.41,.13),Vector3(.11*side,.05,-.325),color,true)
				part(root,0,Vector3(.12,.035,.04),Vector3(.11*side,.13,-.38),trim)
		5:
			part(root,1,Vector3(.36,.33,.39),Vector3(0,.06,0),color,true)
			part(root,2,Vector3(.36,.09,.41),Vector3(0,.075,0),dark,true)
		6:
			part(root,2,Vector3(.56,.11,.412),Vector3.ZERO,color)
			for side in [-1,1]: part(root,0,Vector3(.14,.13,.065),Vector3(0,0,side*.207),trim,true)

static func sync(model,id,inv):
	var gear=inv.equipment
	if model.get_meta("dress_version",-1)==gear.serial: return
	model.set_meta("dress_version",gear.serial)
	var skeletons=model.find_children("*","Skeleton3D",true,false)
	if not skeletons: return
	var rig=skeletons[0]
	for child in rig.get_children():
		if child.has_meta("gear_uid"):
			rig.remove_child(child)
			child.queue_free()
	for uid in inv.state.rpg.stacks:
		var row=inv.state.rpg.stacks[uid]
		if row.bag!=id or not row.get("worn",0): continue
		var d=gear.items[row.item]
		if not d.shape: continue
		var bone=gear.slots[d.slots[0]][6]
		var index=rig.find_bone(bone)
		if index<0: continue
		var point=BoneAttachment3D.new()
		point.set_meta("gear_uid",uid)
		rig.add_child(point)
		point.bone_name=bone
		var root=Node3D.new()
		point.add_child(root)
		var pose=rig.global_transform*rig.get_bone_global_rest(index)
		root.scale=Vector3.ONE/pose.basis.get_scale().abs()
		dress(root,d.shape,Color(d.color))
