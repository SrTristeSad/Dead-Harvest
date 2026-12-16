extends RefCounted
## Cosmetic box geometry only. The authoritative collision remains in BuildLayout.
## Each descriptor is [local center, dimensions, material index].
const BUILD = preload("res://game/build_layout.gd")
const WOOD := 0
const LIGHT := 1
const DARK := 2
const TRIM := 3
const CACHE_LIMIT := 256
static var geometry_cache: Dictionary={}


static func boards(kind: int, center: Vector3, size: Vector3, material: int=0) -> Array:
	if kind in [BUILD.POST,BUILD.BEAM]: return framing(kind,size,material)
	if kind==BUILD.PITCHED_ROOF: return roof_boards(size,material)
	if kind==BUILD.STAIRS:
		# Inclined stringers share the smooth walkable collision plane.
		return [[Vector3(-0.96,0,0),Vector3(0.14,0.16,size.z),TRIM],[Vector3(0.96,0,0),Vector3(0.14,0.16,size.z),TRIM]]
	if material==1: return masonry(kind,size)
	if material==2: return metal_panels(kind,size)
	var result: Array=[]
	if kind in [2,3,4]: return timber_deck(kind,size)
	if BUILD.is_wall(kind) or kind in [BUILD.DIAGONAL,BUILD.HALF_WALL]: return timber_siding(size)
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

# Horizontal siding, recessed joints and real perimeter framing.
# Every entry stays inside the box of its structural part; no opening is filled.
static func timber_siding(size: Vector3) -> Array:
	var result: Array=[]
	var frame_width: float=minf(0.13,size.x*0.13)
	var frame_height: float=minf(0.13,size.y*0.22)
	var inner_x: float=size.x-2.0*frame_width
	var inner_y: float=size.y-2.0*frame_height
	result.append([Vector3.ZERO,Vector3(size.x,size.y,size.z*0.48),TRIM])
	var rows: int=maxi(1,roundi(inner_y/0.27))
	var height: float=inner_y/float(rows)
	for row in range(rows):
		var y: float=-inner_y*0.5+(float(row)+0.5)*height
		var lengths: Array[float]=[inner_x]
		if inner_x>1.8:
			var split: float=inner_x*(0.38 if row%2==0 else 0.62)
			lengths=[split,inner_x-split]
		var cursor: float=-inner_x*0.5
		for col in range(lengths.size()):
			var length: float=lengths[col]
			result.append([Vector3(cursor+length*0.5,y,0),Vector3(length-0.009,height-0.008,size.z*0.82),(row+col)%3])
			cursor+=length
	for side in [-1.0,1.0]:
		result.append([Vector3(side*(size.x-frame_width)*0.5,0,0),Vector3(frame_width,size.y,size.z),TRIM])
		result.append([Vector3(0,side*(size.y-frame_height)*0.5,0),Vector3(inner_x,frame_height,size.z),TRIM])
	return result

# Framed decking with staggered joins, a closed underlay and distinct ramp cleats.
static func timber_deck(kind: int,size: Vector3) -> Array:
	var result: Array=[]
	var border: float=0.12
	var inner_x: float=size.x-2.0*border
	var inner_z: float=size.z-2.0*border
	var tread: float=0.024 if kind==4 else 0.0
	var top: float=size.y*0.5-tread
	var bottom: float=-size.y*0.5+0.044
	# Recess backing behind the boards. The previous underside was coplanar.
	result.append([Vector3(0,bottom+0.018,0),Vector3(inner_x,0.018,inner_z),TRIM])
	var rows: int=maxi(1,roundi(inner_z/0.38))
	var width: float=inner_z/float(rows)
	for row in range(rows):
		var z: float=-inner_z*0.5+(float(row)+0.5)*width
		var split: float=inner_x*(0.35 if row%2==0 else 0.65)
		var left: float=split-0.008
		var right: float=inner_x-split-0.008
		result.append([Vector3(-inner_x*0.5+left*0.5,(top+bottom)*0.5,z),Vector3(left,top-bottom,width-0.008),row%3])
		result.append([Vector3(inner_x*0.5-right*0.5,(top+bottom)*0.5,z),Vector3(right,top-bottom,width-0.008),(row+1)%3])
	for side in [-1.0,1.0]:
		result.append([Vector3(side*(size.x-border)*0.5,0,0),Vector3(border,size.y,size.z),TRIM])
		result.append([Vector3(0,0,side*(size.z-border)*0.5),Vector3(inner_x,size.y,border),TRIM])
	for x in [-1.0,0.0,1.0]:
		result.append([Vector3(x*(inner_x*0.5-0.09),-size.y*0.5+0.022,0),Vector3(0.18,0.044,inner_z),TRIM])
	if kind==4:
		var count: int=maxi(2,roundi(inner_z/0.55))
		for i in range(count):
			var z: float=-inner_z*0.5+(float(i)+0.5)*inner_z/float(count)
			result.append([Vector3(0,size.y*0.5-tread*0.5,z),Vector3(inner_x,tread,0.07),TRIM])
	return result

# Identical modular pieces share immutable render meshes, but not materials
# or collision bodies. The finite cache also serves the placement preview.
static func meshes_for(kind: int,center: Vector3,size: Vector3,material: int) -> Array:
	var key: String="%d:%s:%s:%d" % [kind,str(center),str(size),material]
	if geometry_cache.has(key): return geometry_cache[key]
	var entries: Array=boards(kind,center,size,material)
	var meshes: Array=[]
	for index in range(4): meshes.append(mesh_for(entries,index))
	if geometry_cache.size()>=CACHE_LIMIT: geometry_cache.clear()
	geometry_cache[key]=meshes
	return meshes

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
	# Seams and stamped fasteners give metal panels their own construction language.
	var rail: float=minf(0.075,width*0.25)
	for i in range(1,count):
		var x: float=-size.x*0.5+float(i)*width
		if slab:
			result.append([Vector3(x,size.y*0.44,0),Vector3(rail,size.y*0.12,size.z),TRIM])
		else:
			for side in [-1.0,1.0]:
				result.append([Vector3(x,0,side*size.z*0.44),Vector3(rail,size.y,size.z*0.12),TRIM])
				for y in [-0.38,0.38]:
					result.append([Vector3(x,y*size.y,side*size.z*0.485),Vector3(rail*0.64,minf(0.038,size.y*0.10),size.z*0.03),LIGHT])
	return result

# Roofs have their own shingle/slate pattern or corrugated metal sheets.
# Backing ensures solid coverage underneath staggered visible seams.
static func roof_boards(size: Vector3,material: int) -> Array:
	var result: Array=[]
	result.append([Vector3.ZERO,Vector3(size.x,size.y*0.56,size.z),TRIM])
	# Fascia follows the roof slope and hides the edges of the backing.
	var edge: float=minf(0.09,size.x*0.05)
	for side in [-1.0,1.0]:
		result.append([Vector3(side*(size.x-edge)*0.5,0,0),Vector3(edge,size.y,size.z),TRIM])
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

# Inset timber core, masonry courses or steel web with paired flanges.
# Keep the caps and collars inside the physical dimensions of the piece.
static func framing(kind: int,size: Vector3,material: int) -> Array:
	var entries: Array=[]
	var upright:=kind==BUILD.POST
	var length:=size.y if upright else size.x
	var cross_section:=size.x if upright else size.y
	var axis:=Vector3.UP if upright else Vector3.RIGHT
	var transverse:=Vector3.RIGHT if upright else Vector3.UP
	var cap:=0.095
	var inner:=length-2*cap
	var depth:=Vector3.BACK*size.z
	for sign in [-1,1]:
		entries.append([axis*sign*(length-cap)*0.5,axis*cap+transverse*cross_section+depth,TRIM])
	if material==2:
		entries.append([Vector3.ZERO,axis*inner+transverse*(cross_section-0.06)+depth*0.24,1])
		for sign in [-1,1]:
			entries.append([transverse*sign*(cross_section-0.03)*0.5,axis*inner+transverse*0.03+depth*0.94,0])
		return entries
	var count:=maxi(1,roundi(inner/0.38)) if material==1 else 1
	var stride:=inner/count
	for i in count:
		var offset:=axis*(stride*(i+0.5)-inner/2)
		entries.append([offset,axis*(stride-0.004)+transverse*(cross_section-0.038)+depth*0.86,i%3])
	for sign in [-1,1]:
		entries.append([axis*sign*(inner*0.5-0.14),axis*0.052+transverse*(cross_section-0.014)+depth*0.95,TRIM])
	return entries
