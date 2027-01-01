extends Node3D
# A short arc shows the active interval. This visual never queries or applies hits.
var arcs=[]
func _ready():
	for i in get_parent().living.sim.melee.actors.size():
		var color=Color("ff944d") if i else Color("79e5ff")
		var arc=MeshInstance3D.new()
		var mesh=ImmediateMesh.new()
		var mat=StandardMaterial3D.new()
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		mat.albedo_color=color
		mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP,mat)
		for j in 21:
			var d=Vector3.FORWARD.rotated(Vector3.UP,(j-10)*.052)
			mesh.surface_add_vertex(d)
			mesh.surface_add_vertex(d*(1.0-.095*sin(j*PI/20)))
		mesh.surface_end()
		arc.mesh=mesh
		arc.visible=false
		add_child(arc)
		arcs.append(arc)

func update(host):
	var s=host.living.sim
	var duel=s.melee
	for i in duel.actors.size():
		var node=host.actors.get(duel.actors[i]) if i else host.avatar
		var arc=arcs[i]
		arc.visible=false
		if not is_instance_valid(node):continue
		var t=s.state.duel.turns[i]
		var a=duel.rule(i)
		var age=s.state.tick-t[0]
		var swing=clampf(float(age-a[5])/a[6],0,1)
		var pose=0.0
		if t[0]>=0:
			pose=lerpf(-.12,.18,swing)*minf(1.0,float(age)/a[5])*clampf(float(a[5]+a[6]+a[7]-age)/a[7],0,1)
		node.rotation.x=pose
		var face=host.player.position-node.global_position if i else Vector3.FORWARD.rotated(Vector3.UP,deg_to_rad(s.state.duel.aim*.01))
		if i and duel.contacts and duel.actors[i] in s.state.duel.tracking:
			var victim=s.state.duel.tracking[duel.actors[i]]
			if victim!="player":face=s.position(victim)-node.global_position
		if i and duel.holds(s,duel.actors[i]) and not t[3]:node.rotation.y=atan2(face.x,face.z)
		if t[0]<0 or age<a[5] or age>=a[5]+a[6]:continue
		arc.visible=true
		arc.global_position=node.global_position+Vector3.UP*1.03
		arc.rotation=Vector3(0,atan2(-face.x,-face.z)+lerpf(-.65,.65,swing),.18)
		arc.scale=Vector3.ONE*a[4]*.01
