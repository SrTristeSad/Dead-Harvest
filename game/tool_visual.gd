extends RefCounted
## Stylized extruded profiles; head, shaft and grip stay independent.
## Pure visual geometry, never changes combat, item tiers or tool wear.
static func profile(axe: bool,tier: int) -> PackedVector2Array:
	if axe:
		if tier==0:
			return PackedVector2Array([Vector2(-0.07,0.33),Vector2(0.08,0.30),Vector2(0.25,0.25),Vector2(0.29,0.46),Vector2(0.09,0.47),Vector2(-0.07,0.43)])
		if tier==1:
			return PackedVector2Array([Vector2(-0.07,0.35),Vector2(0.07,0.28),Vector2(0.21,0.25),Vector2(0.29,0.35),Vector2(0.25,0.48),Vector2(0.11,0.50),Vector2(-0.07,0.44)])
		return PackedVector2Array([Vector2(-0.09,0.34),Vector2(0.07,0.34),Vector2(0.23,0.24),Vector2(0.29,0.30),Vector2(0.30,0.45),Vector2(0.24,0.51),Vector2(0.07,0.44),Vector2(-0.09,0.44)])
	if tier==1:
		return PackedVector2Array([Vector2(-0.32,0.29),Vector2(-0.18,0.33),Vector2(-0.07,0.37),Vector2(0.09,0.37),Vector2(0.24,0.30),Vector2(0.32,0.25),Vector2(0.24,0.40),Vector2(0.12,0.47),Vector2(-0.14,0.46),Vector2(-0.25,0.39)])
	return PackedVector2Array([Vector2(-0.33,0.27),Vector2(-0.19,0.34),Vector2(-0.05,0.38),Vector2(0.05,0.38),Vector2(0.19,0.34),Vector2(0.33,0.27),Vector2(0.25,0.40),Vector2(0.11,0.47),Vector2(-0.11,0.47),Vector2(-0.25,0.40)])

static func vertex_at(p: Vector2,z: float) -> Vector3:
	return Vector3(p.x,p.y,z)

static func head_mesh(axe: bool,tier: int) -> ArrayMesh:
	var points: PackedVector2Array=profile(axe,tier)
	var indices: PackedInt32Array=Geometry2D.triangulate_polygon(points)
	var half_depth: float=0.055 if tier<=1 else 0.036
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	for i in range(0,indices.size(),3):
		for index in [indices[i+2],indices[i+1],indices[i]]:
			surface.add_vertex(vertex_at(points[index],half_depth))
		for index in [indices[i],indices[i+1],indices[i+2]]:
			surface.add_vertex(vertex_at(points[index],-half_depth))
	for i in range(points.size()):
		var j: int=(i+1)%points.size()
		var a: Vector3=vertex_at(points[i],half_depth)
		var b: Vector3=vertex_at(points[j],half_depth)
		var c: Vector3=vertex_at(points[j],-half_depth)
		var d: Vector3=vertex_at(points[i],-half_depth)
		for p in [a,b,c,a,c,d]: surface.add_vertex(p)
	surface.generate_normals()
	return surface.commit()
