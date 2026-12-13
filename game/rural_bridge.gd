extends RefCounted
## One deterministic east-west crossing of the river. The riverbed is unchanged.
const PATHS = preload("res://game/rural_paths.gd")
const HALF_WIDTH := 2.5
const DECK_Y := 0.36
const RAMP := 4.0

static func bounds(bridge: Dictionary) -> Rect2:
	if bridge.is_empty(): return Rect2()
	return Rect2(Vector2(float(bridge.left),float(bridge.z)-HALF_WIDTH),Vector2(float(bridge.right)-float(bridge.left),HALF_WIDTH*2.0))

static func height(bridge: Dictionary, x: float) -> float:
	var blend := clampf(minf(x-float(bridge.left),float(bridge.right)-x)/RAMP,0.0,1.0)
	return lerpf(-0.04,DECK_Y,blend)

static func choose(terrain, sites: Array) -> Dictionary:
	# Prefer a short crossing close to the center of the map. Both banks must
	# be wide, dry, nearly flat, and connect to the original dry path grid.
	var best: Dictionary={}
	var score := INF
	for zi in range(-45,46):
		var z: float=zi*PATHS.STEP
		var center := roundi(terrain.river_x(z)/PATHS.STEP)
		var ends: Array[float]=[]
		for side in [-1,1]:
			for step in range(3,9):
				var x: float=(center+step*side)*PATHS.STEP
				var p := Vector2(x,z)
				if absf(x)>112.0 or not PATHS.passable(terrain,p,sites): continue
				if not terrain.flat_area(Rect2(p-Vector2(1.0,HALF_WIDTH),Vector2(2.0,HALF_WIDTH*2.0)),0.06): continue
				ends.append(x)
				break
		if ends.size()!=2 or ends[1]-ends[0]>32.0 or ends[1]-ends[0]<12.0: continue
		if terrain.water_depth(terrain.river_x(z),z)<0.4: continue
		var candidate := {"left":ends[0],"right":ends[1],"z":z}
		var area := bounds(candidate)
		var clear := true
		for site in sites:
			if area.grow(0.6).intersects(site.area): clear=false
		# Sample every lattice vertex inside the deck and reject high banks.
		for x in range(roundi(ends[0]),roundi(ends[1])+1):
			for offset in [-2.5,-2.0,0.0,2.0,2.5]:
				if terrain.height_at(x,z+offset)>height(candidate,x)+0.065: clear=false
		if not clear: continue
		var cost: float=absf(z)*0.35+ends[1]-ends[0]
		if cost<score:
			best=candidate
			score=cost
	return best

static func deck_mesh(bridge: Dictionary) -> ArrayMesh:
	# Four cross-sections form two ramps and a flat center. The collision
	# uses these same triangles, not a flat approximation of the ramp.
	var a: float=bridge.left
	var b: float=bridge.right
	var z: float=bridge.z
	var vertices := PackedVector3Array()
	var uv := PackedVector2Array()
	var indices := PackedInt32Array()
	for x in [a,a+RAMP,b-RAMP,b]:
		for offset in [-HALF_WIDTH,HALF_WIDTH]:
			vertices.append(Vector3(x,height(bridge,x),z+offset))
			uv.append(Vector2((x-a)/2.0,(offset+HALF_WIDTH)/2.0))
	for i in range(0,6,2):
		indices.append_array(PackedInt32Array([i,i+2,i+1,i+2,i+3,i+1]))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in indices:
		st.set_uv(uv[i])
		st.add_vertex(vertices[i])
	st.generate_normals()
	return st.commit()

static func rail_bounds(bridge: Dictionary) -> Array[Rect2]:
	var result: Array[Rect2]=[]
	var a: float=bridge.left+RAMP
	var length: float=bridge.right-bridge.left-RAMP*2.0
	for side in [-1,1]:
		result.append(Rect2(a,float(bridge.z)+side*(HALF_WIDTH-0.12)-0.10,length,0.20))
	return result
