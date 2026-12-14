extends RefCounted
## Cosmetic box geometry only. The authoritative collision remains in BuildLayout.
## Each descriptor is [local center, dimensions, material index].
const BUILD = preload("res://game/build_layout.gd")
const WOOD := 0
const LIGHT := 1
const DARK := 2
const TRIM := 3

static func boards(kind: int, center: Vector3, size: Vector3, material: int=0) -> Array:
	if kind==BUILD.PITCHED_ROOF: return roof_boards(size,material)
	if material==1: return masonry(kind,size)
	if material==2: return metal_panels(kind,size)
	var result: Array=[]
	if kind in [2,3,4]:
		# Stagger end joints across the deck. Leave narrow seams rather than holes.
		var rows := maxi(1,roundi(size.z/0.38))
		var width := size.z/rows
		for row in range(rows):
			var z := -size.z*0.5+(row+0.5)*width
			var cut := size.x*(0.35 if row%2==0 else 0.65)
			var left := cut-0.008
			var right := size.x-cut-0.008
			result.append([Vector3(-size.x*0.5+left*0.5,0.022,z),Vector3(left,size.y-0.044,width-0.008),row%3])
			result.append([Vector3(size.x*0.5-right*0.5,0.022,z),Vector3(right,size.y-0.044,width-0.008),(row+1)%3])
		for x in [-1.0,0.0,1.0]:
			result.append([Vector3(x*(size.x*0.5-0.09),-size.y*0.5+0.022,0),Vector3(0.18,0.044,size.z),TRIM])
		return result
	if kind==6 and not is_zero_approx(center.x):
		# Gate posts are continuous columns, not floating horizontal boards.
		return [[Vector3.ZERO,size,TRIM]]
	var slats := maxi(1,roundi(size.x/0.30))
	var step := size.x/slats
	var depth := size.z*0.76
	for i in range(slats):
		result.append([Vector3(-size.x*0.5+(i+0.5)*step,0,0),Vector3(step-0.007,size.y,depth),i%3])
	# Cross rails on both faces, entirely within the collision envelope.
	var rail_height := minf(0.16,size.y*0.23)
	var rail_depth := (size.z-depth)*0.5
	var rail_levels := [-0.36,0.36]
	if kind in [6,7,8]: rail_levels=[-0.38,0.0,0.38]
	for y in rail_levels:
		for side in [-1.0,1.0]:
			result.append([Vector3(0,y*size.y,side*(depth*0.5+rail_depth*0.5)),Vector3(size.x,rail_height,rail_depth),TRIM])
	# Full-height framing gives walls and entrances visible structural posts.
	# Every post stays inside the existing physical envelope, including jambs.
	if kind in [0,1,5,6,7,8,9,10,11] and size.y>0.65:
		for side in [-1.0,1.0]:
			result.append([Vector3(side*(size.x*0.5-0.07),0,0),Vector3(0.14,size.y,size.z),TRIM])
	return result

# Use physical dimensions instead of BoxMesh's atlas. Grain follows the longest
# axis of each plank/rail, and repeating UVs maintain density on large pieces.
static func textured_box(size: Vector3) -> ArrayMesh:
	var box := BoxMesh.new()
	box.size=size
	var arrays := box.get_mesh_arrays()
	var vertices: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
	var uv := PackedVector2Array()
	uv.resize(vertices.size())
	for i in range(vertices.size()):
		var normal_axis := normals[i].abs().max_axis_index()
		var v_axis := -1
		for axis in range(3):
			if axis==normal_axis: continue
			if v_axis==-1 or size[axis]>size[v_axis]: v_axis=axis
		var u_axis := 3-normal_axis-v_axis
		var point := vertices[i]
		uv[i]=Vector2((point[u_axis]+size[u_axis]*0.5)/0.48,(point[v_axis]+size[v_axis]*0.5)/1.8)
	arrays[Mesh.ARRAY_TEX_UV]=uv
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return result

static func mesh_for(entries: Array, material_index: int) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var added := false
	for item in entries:
		if int(item[2])!=material_index: continue
		var shape := textured_box(item[1])
		surface.append_from(shape,0,Transform3D(Basis.IDENTITY,item[0]))
		added=true
	return surface.commit() if added else null

# Staggered blocks and horizontal mortar joints, batched by tone.
static func masonry(kind: int,size: Vector3) -> Array:
	var result: Array=[]
	var slab: bool=kind in [2,3,4]
	var rows: int=maxi(1,roundi((size.z if slab else size.y)/0.42))
	var step: float=(size.z if slab else size.y)/rows
	for row in range(rows):
		var count: int=maxi(1,ceili(size.x/0.72))
		var width: float=size.x/count
		var cursor: float=-size.x/2.0
		for col in range(count+1):
			var length: float=minf(size.x/2.0-cursor,width*0.5 if row%2==1 and col==0 else width)
			if length<=0.015: break
			var axis: float=-rows*step/2.0+(row+0.5)*step
			var at: Vector3=Vector3(cursor+length*0.5,0,axis) if slab else Vector3(cursor+length*0.5,axis,0)
			var extent: Vector3=Vector3(length-0.012,size.y,step-0.012) if slab else Vector3(length-0.012,step-0.012,size.z)
			result.append([at,extent,(row+col)%3])
			cursor+=length
	# Recessed continuous mortar backing keeps the wall visually closed.
	var backing: Vector3=Vector3(size.x,size.y*0.64,size.z) if slab else Vector3(size.x,size.y,size.z*0.66)
	result.append([Vector3.ZERO,backing,TRIM])
	return result

static func metal_panels(kind: int,size: Vector3) -> Array:
	var result: Array=[]
	var slab: bool=kind in [2,3,4]
	var count: int=maxi(1,roundi(size.x/0.32))
	var width: float=size.x/count
	for i in range(count):
		var center: float=-size.x/2.0+(i+0.5)*width
		var extent: Vector3=Vector3(width-0.012,size.y*(0.90 if i%2==0 else 0.70),size.z) if slab else Vector3(width-0.012,size.y,size.z*(0.90 if i%2==0 else 0.70))
		result.append([Vector3(center,0,0),extent,i%3])
	var backing: Vector3=Vector3(size.x,size.y*0.5,size.z) if slab else Vector3(size.x,size.y,size.z*0.5)
	result.append([Vector3.ZERO,backing,TRIM])
	return result

# Roofs have their own shingle/slate pattern or corrugated metal sheets.
# Backing ensures solid coverage underneath staggered visible seams.
static func roof_boards(size: Vector3,material: int) -> Array:
	var result: Array=[]
	result.append([Vector3.ZERO,Vector3(size.x,size.y*0.56,size.z),TRIM])
	if material==2:
		var count: int=maxi(1,roundi(size.x/0.28))
		var width: float=size.x/count
		for i in range(count):
			var thickness: float=size.y*(0.34 if i%2==0 else 0.22)
			result.append([Vector3(-size.x/2.0+(i+0.5)*width,(size.y-thickness)/2.0,0),Vector3(width-0.006,thickness,size.z),i%3])
		return result
	var rows: int=maxi(1,roundi(size.z/0.36))
	var step: float=size.z/rows
	for row in range(rows):
		var count: int=maxi(1,roundi(size.x/0.52))
		var width: float=size.x/count
		var cursor: float=-size.x/2.0
		for col in range(count+1):
			var length: float=minf(size.x/2.0-cursor,width*0.5 if row%2==1 and col==0 else width)
			if length<=0.015: break
			var z: float=-size.z/2.0+(row+0.5)*step
			result.append([Vector3(cursor+length/2.0,size.y*0.27,z),Vector3(length-0.009,size.y*0.46,step-0.009),(row+col)%3])
			cursor+=length
	return result

static func gable_mesh(points: PackedVector3Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Godot uses clockwise front-face winding. Two triangles and three quads.
	var triangles: Array=[0,2,1,3,4,5,0,1,4,0,4,3,1,2,5,1,5,4,2,0,3,2,3,5]
	for index in triangles:
		var p: Vector3=points[index]
		st.set_uv(Vector2((p.z+2.0)/0.45,(p.y-BUILD.HEIGHT)/0.65))
		st.add_vertex(p)
	st.generate_normals()
	return st.commit()
