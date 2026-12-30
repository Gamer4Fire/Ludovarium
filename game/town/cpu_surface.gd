extends RefCounted

# Keep the authored street's top faces and raised kerbs. The underside and
# 8 mm paver sides cannot be seen from the walking camera. Share one mesh.
var street_mesh:ArrayMesh
func prepare(block:Node3D):
	var street=block.get_node_or_null("Street0")
	if not street: return
	var view:MeshInstance3D=street.find_children("*","MeshInstance3D",true,false)[0]
	if street_mesh==null:
		var arrays=view.mesh.surface_get_arrays(0)
		var vertices=arrays[Mesh.ARRAY_VERTEX]
		var normals=arrays[Mesh.ARRAY_NORMAL]
		var colors=arrays[Mesh.ARRAY_COLOR]
		var surface=SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		var indices=arrays[Mesh.ARRAY_INDEX]
		for face in range(0,indices.size(),3):
			var first=indices[face]
			var highest=maxf(vertices[first].y,maxf(vertices[indices[face+1]].y,vertices[indices[face+2]].y))
			if normals[first].y<.9 and highest<.02: continue
			for offset in 3:
				var i=indices[face+offset]
				surface.set_normal(normals[i])
				surface.set_color(colors[i])
				surface.add_vertex(vertices[i])
		surface.index()
		street_mesh=surface.commit()
	view.mesh=street_mesh
	view.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
const Diffuse=preload("res://town/cpu_diffuse.gdshader")
var materials={}
func simplify(parent):
	for view in parent.find_children("*","MeshInstance3D",true,false):
		if not view.mesh: continue
		for surface in view.mesh.get_surface_count():
			var original=view.get_active_material(surface)
			if not original is StandardMaterial3D or original.emission_enabled or original.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED: continue
			if not materials.has(original):
				var mat=ShaderMaterial.new()
				mat.shader=Diffuse
				mat.set_shader_parameter("vertex_paint",original.vertex_color_use_as_albedo)
				mat.set_shader_parameter("tint",original.albedo_color)
				if original.albedo_texture: mat.set_shader_parameter("albedo_map",original.albedo_texture)
				materials[original]=mat
			if view.material_override: view.material_override=materials[original]
			else: view.set_surface_override_material(surface,materials[original])
