extends RefCounted
## Presentation only. Existing box bodies, collision shapes and navigation remain unchanged.
const SHADER = preload("res://game/site_finish.gdshader")
const PLASTER := 0
const WOOD := 1
const ROOF := 2
const CONCRETE := 3
static var materials: Dictionary={}

static func material_for(tint: Color, finish: int) -> ShaderMaterial:
	var key: String="%s:%d" % [tint.to_html(),finish]
	if materials.has(key): return materials[key]
	var mat := ShaderMaterial.new()
	mat.shader=SHADER
	mat.set_shader_parameter("tint",tint)
	mat.set_shader_parameter("finish",finish)
	materials[key]=mat
	return mat

static func box(world, parent: Node3D, at: Vector3, size: Vector3, tint: Color, finish: int, collision: bool=false) -> Node3D:
	var node: Node3D=world.box(parent,at,size,tint,collision)
	if collision: node.set_meta("step_surface","wood" if finish==WOOD else ("metal" if finish==ROOF else "stone"))
	for child in node.get_children():
		if child is MeshInstance3D:
			child.material_override=material_for(tint,finish)
	return node

static func gable(parent: Node3D, z: float, tint: Color) -> void:
	# The old stepped visual filler had no collision. Replace it with a continuous face.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a := Vector3(-4.15,2.8,z)
	var b := Vector3(4.15,2.8,z)
	var c := Vector3(0,4.15,z)
	for normal in [Vector3.FORWARD,Vector3.BACK]:
		var points: Array[Vector3]=[a,b,c]
		if normal==Vector3.BACK: points=[b,a,c]
		for point in points:
			st.set_normal(normal)
			st.add_vertex(point)
	var mesh := MeshInstance3D.new()
	mesh.mesh=st.commit()
	mesh.material_override=material_for(tint,PLASTER)
	parent.add_child(mesh)
