extends RefCounted
## Deterministic height grid shared by graphics, physics and spawn placement.
## Broad hills use compact support: large exact-flat clearings remain buildable.
const STEP := 2.0
const EDGE := 122.0
const SIDE := 123
var heights := PackedFloat32Array()
var bridge: Dictionary = {}
const BRIDGE = preload("res://game/rural_bridge.gd")
var hills: Array[Vector4] = []
const WATER_Y := -0.12
const SWIM_DEPTH := 1.05
const SWIM_CENTER := WATER_Y+0.23
var river_side := 1.0
var river_phase := 0.0
var lake_center := Vector2.ZERO
var lake_radius := Vector2(16,22)

func river_x(z: float) -> float:
	return river_side*58.0 + sin(z*0.034+river_phase)*11.0 + sin(z*0.071+river_phase)*3.0

func water_profile(point: Vector2, hill_height: float) -> float:
	# Original bank shape. Interior depths are refined after the height grid is built.
	var river_distance := absf(point.x-river_x(point.y))
	var river_width := 4.5+1.1*sin(point.y*0.046+river_phase)
	var lake_distance := ((point-lake_center)/lake_radius).length()
	var river_bed := lerpf(-0.92,0.0,smoothstep(0.0,river_width+3.0,river_distance))
	var lake_bed := lerpf(-0.98,0.0,smoothstep(0.0,1.0,lake_distance))
	var river_bank := smoothstep(river_width+3.0,river_width+30.0,river_distance)
	var lake_bank := smoothstep(1.0,2.6,lake_distance)
	return hill_height*minf(river_bank,lake_bank)+minf(river_bed,lake_bed)

func water_depth(x: float,z: float) -> float:
	return maxf(0.0,WATER_Y-height_at(x,z))

func dry_area(point: Vector2, radius: float) -> bool:
	if water_depth(point.x,point.y)>0.0: return false
	for i in range(8):
		var sample := point+Vector2.from_angle(TAU*i/8.0)*radius
		if water_depth(sample.x,sample.y)>0.0: return false
	return true

func movement_factor(position: Vector3, foot_offset: float, vehicle: bool=false) -> float:
	# Platforms and airborne characters above water are unaffected.
	var depth := minf(water_depth(position.x,position.z),WATER_Y-(position.y-foot_offset))
	if depth<=0.04: return 1.0
	return lerpf(1.0,0.32 if vehicle else 0.56,smoothstep(0.04,0.65,depth))


func generate(seed_value: int, town: bool=false, deep_water: bool=true) -> void:
	bridge.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed=seed_value ^ 751971
	hills.clear()
	var water_rng := RandomNumberGenerator.new()
	water_rng.seed=seed_value ^ 928371
	river_side=1.0 if water_rng.randf()<0.5 else -1.0
	river_phase=water_rng.randf_range(0,TAU)
	lake_center=Vector2(-river_side*water_rng.randf_range(55,68),water_rng.randf_range(-52,52))
	lake_radius=Vector2(water_rng.randf_range(14,20),water_rng.randf_range(17,24))
	# Separate hill centers, with a protected flat starting clearing.
	for attempt in range(160):
		if hills.size()>=12: break
		var center := Vector2(rng.randf_range(-96,96),rng.randf_range(-96,96))
		var radius := rng.randf_range(21,32)
		if center.length()<radius+(34.0 if town else 15.0): continue
		var clear := true
		for hill in hills:
			if center.distance_to(Vector2(hill.x,hill.y))<26: clear=false
		if clear: hills.append(Vector4(center.x,center.y,radius,radius*rng.randf_range(0.23,0.36)))
	heights.resize(SIDE*SIDE)
	for z in range(SIDE):
		for x in range(SIDE):
			var point := Vector2(x*STEP-EDGE,z*STEP-EDGE)
			var value := 0.0
			for hill in hills:
				var d := point.distance_to(Vector2(hill.x,hill.y))/hill.z
				if d<1.0: value=maxf(value,hill.w*(1.0-d*d)*(1.0-d*d))
			heights[z*SIDE+x]=water_profile(point,value)
	if deep_water: deepen_basins()

# Only deepen vertices whose entire surrounding triangle neighbourhood
# was underwater. Every triangle containing dry ground is left identical,
# preserving shorelines, land height, site locations and bridge approaches.
func deepen_basins() -> void:
	var original: PackedFloat32Array=heights.duplicate()
	for z in range(SIDE):
		for x in range(SIDE):
			var index: int=z*SIDE+x
			var depth: float=WATER_Y-original[index]
			if depth<=0.0: continue
			var shallowest: float=depth
			for dz in range(-1,2):
				for dx in range(-1,2):
					var nx: int=clampi(x+dx,0,SIDE-1)
					var nz: int=clampi(z+dz,0,SIDE-1)
					shallowest=minf(shallowest,WATER_Y-original[nz*SIDE+nx])
			if shallowest<=0.0: continue
			var point := Vector2(x*STEP-EDGE,z*STEP-EDGE)
			var in_lake: bool=((point-lake_center)/lake_radius).length()<1.0
			var blend: float=smoothstep(0.0,0.42,shallowest)
			heights[index]=original[index]-depth*(4.0 if in_lake else 2.8)*blend

func swimming(position: Vector3,foot_offset: float=0.9) -> bool:
	return water_depth(position.x,position.z)>SWIM_DEPTH and position.y-foot_offset<WATER_Y-0.10

func swim_vertical_speed(position: Vector3,previous: float,dt: float) -> float:
	# Buoyancy brings the character to the surface without teleporting.
	var target: float=clampf((SWIM_CENTER-position.y)*5.0,-1.8,3.2)
	return move_toward(previous,target,dt*18.0)

# Match the natural terrain triangles and carry signed depth in UV.x.
# UV.y distinguishes the river from the lake; it is cosmetic only.
func river_influence(point: Vector2) -> float:
	return 1.0-smoothstep(7.0,10.0,absf(point.x-river_x(point.y)))

# Dry terrain still occludes the water, and the shore keeps its original shape.
func make_water_mesh() -> ArrayMesh:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uv := PackedVector2Array()
	var indices := PackedInt32Array()
	for z in range(SIDE):
		for x in range(SIDE):
			var i: int=z*SIDE+x
			vertices.append(Vector3(x*STEP-EDGE,0,z*STEP-EDGE))
			normals.append(Vector3.UP)
			uv.append(Vector2(WATER_Y-heights[i],river_influence(Vector2(x*STEP-EDGE,z*STEP-EDGE))))
	for z in range(SIDE-1):
		for x in range(SIDE-1):
			var i: int=z*SIDE+x
			# Skip fully dry cells. All remaining vertices have the same diagonal
			# as the ground, so interpolated signed depth matches collision.
			if maxf(maxf(uv[i].x,uv[i+1].x),maxf(uv[i+SIDE].x,uv[i+SIDE+1].x))<=0.0: continue
			indices.append_array(PackedInt32Array([i,i+1,i+SIDE,i+1,i+SIDE+1,i+SIDE]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_INDEX]=indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

func height_at(x: float, z: float) -> float:
	if heights.is_empty(): return 0.0
	var gx := clampf((x+EDGE)/STEP,0,SIDE-1)
	var gz := clampf((z+EDGE)/STEP,0,SIDE-1)
	var ix := mini(floori(gx),SIDE-2)
	var iz := mini(floori(gz),SIDE-2)
	var u := gx-ix
	var v := gz-iz
	var i := iz*SIDE+ix
	var a := heights[i]
	var b := heights[i+1]
	var c := heights[i+SIDE]
	var d := heights[i+SIDE+1]
	# Same diagonal and planar interpolation as collision triangles.
	if u+v<=1.0: return a+(b-a)*u+(c-a)*v
	return d+(c-d)*(1.0-u)+(b-d)*(1.0-v)

# Only vehicle contact and surface loot use the deck; terrain generation,
# water depth and site placement retain the natural height grid.
func surface_height_at(x: float,z: float) -> float:
	var h := height_at(x,z)
	if not bridge.is_empty() and BRIDGE.bounds(bridge).has_point(Vector2(x,z)):
		return maxf(h,BRIDGE.height(bridge,x))
	return h

func grounded(p: Vector3) -> Vector3:
	return Vector3(p.x,height_at(p.x,p.z),p.z)

func flat_area(area: Rect2, tolerance: float=0.04) -> bool:
	# Check all lattice vertices of triangles touching the footprint. Conservative near slopes.
	if heights.is_empty(): return true
	var x0 := clampi(floori((area.position.x+EDGE)/STEP),0,SIDE-1)
	var z0 := clampi(floori((area.position.y+EDGE)/STEP),0,SIDE-1)
	var x1 := clampi(ceili((area.end.x+EDGE)/STEP),0,SIDE-1)
	var z1 := clampi(ceili((area.end.y+EDGE)/STEP),0,SIDE-1)
	for z in range(z0,z1+1):
		for x in range(x0,x1+1):
			if absf(heights[z*SIDE+x])>tolerance: return false
	return true

# Shared tileable microtexture, with mipmaps to prevent distant grain from
# breaking into pixels. This is purely cosmetic; height and collision stay intact.
static var surface_grain: ImageTexture

static func ground_grain() -> ImageTexture:
	if surface_grain!=null: return surface_grain
	var noise := FastNoiseLite.new()
	noise.seed=48193
	noise.frequency=0.075
	noise.fractal_octaves=4
	var image: Image=noise.get_seamless_image(256,256)
	image.convert(Image.FORMAT_RGBA8)
	image.generate_mipmaps()
	surface_grain=ImageTexture.create_from_image(image)
	return surface_grain

func make_mesh() -> ArrayMesh:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	vertices.resize(SIDE*SIDE)
	normals.resize(SIDE*SIDE)
	for z in range(SIDE):
		for x in range(SIDE):
			var i := z*SIDE+x
			var px := x*STEP-EDGE
			var pz := z*STEP-EDGE
			vertices[i]=Vector3(px,height_at(px,pz),pz)
			var dx := height_at(px+STEP,pz)-height_at(px-STEP,pz)
			var dz := height_at(px,pz+STEP)-height_at(px,pz-STEP)
			normals[i]=Vector3(-dx,STEP*2.0,-dz).normalized()
	for z in range(SIDE-1):
		for x in range(SIDE-1):
			var i := z*SIDE+x
			# Godot clockwise front face viewed from above.
			indices.append_array(PackedInt32Array([i,i+1,i+SIDE,i+1,i+SIDE+1,i+SIDE]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_INDEX]=indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh
