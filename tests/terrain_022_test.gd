extends SceneTree
const TERRAIN = preload("res://game/terrain.gd")
var failures := 0
func check(ok: bool, label: String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL: ",label)
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var terrain := TERRAIN.new()
	var replica := TERRAIN.new()
	var other := TERRAIN.new()
	terrain.generate(12345)
	replica.generate(12345)
	other.generate(54321)
	check(terrain.heights==replica.heights,"identical map from same seed")
	check(terrain.heights!=other.heights,"different terrain from another seed")
	check(terrain.flat_area(Rect2(-6,-6,12,12)),"safe central clearing")
	var max_height := 0.0
	var peak := Vector3.ZERO
	for z in range(-118,119,2):
		for x in range(-118,119,2):
			var h := terrain.height_at(x,z)
			if h>max_height:
				max_height=h
				peak=Vector3(x,h,z)
			check(absf(terrain.height_at(x+2,z)-h)<1.4,"walkable neighboring heights")
	check(max_height>4.0 and max_height<12.0,"real hills")
	check(not terrain.flat_area(Rect2(peak.x-2,peak.z-2,4,4)),"no building on hill")
	var mesh := terrain.make_mesh()
	var arrays := mesh.surface_get_arrays(0)
	check(arrays[Mesh.ARRAY_VERTEX].size()==TERRAIN.SIDE*TERRAIN.SIDE,"complete vertex grid")
	check(arrays[Mesh.ARRAY_INDEX].size()==6*(TERRAIN.SIDE-1)*(TERRAIN.SIDE-1),"complete triangulation")
	var world := Node3D.new()
	root.add_child(world)
	var body := StaticBody3D.new()
	world.add_child(body)
	var col := CollisionShape3D.new()
	var shape := mesh.create_trimesh_shape()
	shape.backface_collision=true
	col.shape=shape
	body.add_child(col)
	await physics_frame
	await physics_frame
	for p in [Vector2(0.4,0.7),Vector2(peak.x+0.55,peak.z+0.75),Vector2(peak.x+1.55,peak.z+1.75)]:
		var ray := PhysicsRayQueryParameters3D.create(Vector3(p.x,20,p.y),Vector3(p.x,-5,p.y))
		var hit := world.get_world_3d().direct_space_state.intersect_ray(ray)
		check(not hit.is_empty(),"terrain collision exists")
		if not hit.is_empty(): check(absf(hit.position.y-terrain.height_at(p.x,p.y))<0.02,"collision equals sampled height")
	print("Terrain 0.22 failures: ",failures)
	quit(1 if failures else 0)
