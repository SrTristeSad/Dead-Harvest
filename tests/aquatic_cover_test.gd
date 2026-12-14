extends SceneTree
const COVER = preload("res://game/aquatic_cover.gd")
const TERRAIN = preload("res://game/terrain.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var terrain=TERRAIN.new()
	for kind in COVER.KINDS:
		var mesh: ArrayMesh=COVER.make_mesh(kind)
		var bounds: AABB=mesh.get_aabb()
		assert(bounds.size.y>0.10)
		assert(bounds.end.y<=float(COVER.MAX_HEIGHT[kind]))
		assert(maxf(absf(bounds.position.x),absf(bounds.end.x))<=float(COVER.RADIUS[kind]))
		assert(maxf(absf(bounds.position.z),absf(bounds.end.z))<=float(COVER.RADIUS[kind]))
		var vertices: PackedVector3Array=mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		assert(vertices.size()>40 and vertices.size()<1000)
		for vertex in vertices: assert(vertex.is_finite())
	for seed_value in [86,971,12345]:
		terrain.generate(seed_value,false)
		var heights: PackedFloat32Array=terrain.heights.duplicate()
		var plan: Array=COVER.plan(terrain,seed_value)
		assert(plan==COVER.plan(terrain,seed_value))
		var counts: Dictionary={"ribbon":0,"pondweed":0,"pebbles":0}
		var rivers: int=0
		var lakes: int=0
		for region in plan:
			for kind in COVER.KINDS:
				var items: Array=region.groups[kind]
				assert(items.size()<=COVER.LIMIT)
				counts[kind]+=items.size()
				for item in items:
					var at: Vector3=item.position
					var point:=Vector2(at.x,at.z)
					var size: float=item.scale
					assert(region.rect.has_point(point))
					assert(terrain.water_depth(at.x,at.z)>=0.30)
					assert(at.y+float(COVER.MAX_HEIGHT[kind])*size<=TERRAIN.WATER_Y-0.09+0.0001)
					assert(at.y<=terrain.height_at(at.x,at.z))
					var extent: float=float(COVER.RADIUS[kind])*size+(0.13 if kind!="pebbles" else 0.0)
					assert(COVER.footprint_depth(terrain,point,extent).x>=0.07)
					if terrain.river_influence(point)>0.5: rivers+=1
					else: lakes+=1
		assert(rivers>20 and lakes>20)
		for kind in COVER.KINDS: assert(counts[kind]>5)
		assert(terrain.heights==heights)
	var world=load("res://game/main.tscn").instantiate()
	root.add_child(world)
	current_scene=world
	world.set_process(false)
	world.set_physics_process(false)
	world.map_seed=86
	world.terrain.generate(86,false)
	world.make_daylight()
	world.make_water_surface()
	var parent: Node3D=world.aquatic_cover
	assert(is_instance_valid(parent) and parent.get_child_count()>0)
	assert(parent.find_children("*","CollisionObject3D",true,false).is_empty())
	var plant: ShaderMaterial=parent.get_meta("plant_material")
	var meshes: Dictionary={}
	for quality in [0,1,2]:
		world.graphics_quality=quality
		world.daylight_elapsed=101.0
		world.apply_graphics()
		assert(plant.get_shader_parameter("motion_enabled")== (quality>0))
		assert(plant.get_shader_parameter("wind_direction").is_normalized())
		for child in parent.get_children():
			assert(child is MultiMeshInstance3D)
			assert(child.multimesh.visible_instance_count==ceili(child.multimesh.instance_count*float(COVER.DENSITY[quality])))
			assert(child.visibility_range_end==COVER.RANGE[quality])
			meshes[child.multimesh.mesh.get_instance_id()]=true
	assert(meshes.size()==3)
	world.free()
	print("Aquatic cover: deterministic submerged placement, bounded shared batches, non-solid detail and quality passed")
	quit()
