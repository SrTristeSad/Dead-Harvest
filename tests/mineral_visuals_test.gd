extends SceneTree
const MINERALS = preload("res://game/mineral_visuals.gd")

func _initialize() -> void:
	call_deferred("run")

func has_color(mesh: ArrayMesh,kind: String) -> bool:
	var colors: PackedColorArray=mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	for color in colors:
		match kind:
			"ore":
				if color.r>0.62 and color.g>0.62 and color.b>0.62: return true
			"coal":
				if color.r<0.17 and color.g<0.18 and color.b<0.19: return true
			"copper":
				if color.g>0.45 and color.g>color.r*1.45 and color.b>color.r*1.2: return true
	return false

func run() -> void:
	var cache=MINERALS.new()
	for kind in MINERALS.KINDS:
		for variant in range(MINERALS.VARIANTS):
			var mesh: ArrayMesh=cache.rock(kind,variant)
			assert(mesh==cache.rock(kind,variant))
			assert(mesh.get_surface_count()==1)
			var bounds: AABB=mesh.get_aabb()
			assert(bounds.size.x>0.90 and bounds.size.x<1.5)
			assert(bounds.size.z>0.75 and bounds.size.z<1.5)
			assert(bounds.size.y>0.65 and bounds.size.y<0.85)
			var arrays: Array=mesh.surface_get_arrays(0)
			var vertices: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
			var colors: PackedColorArray=arrays[Mesh.ARRAY_COLOR]
			assert(vertices.size()>120 and vertices.size()<1300)
			assert(vertices.size()==normals.size() and vertices.size()==colors.size())
			for i in range(vertices.size()):
				assert(vertices[i].is_finite() and normals[i].is_finite())
				assert(absf(normals[i].length()-1.0)<0.01)
			assert(mesh.surface_get_material(0)==cache.material())
		assert(cache.rock(kind,0)!=cache.rock(kind,1))
	assert(cache.meshes.size()==16)
	for kind in ["ore","coal","copper"]:
		assert(has_color(cache.rock(kind,0),kind))
	assert(cache.rock("ore",0).surface_get_arrays(0)[Mesh.ARRAY_COLOR]!=cache.rock("copper",0).surface_get_arrays(0)[Mesh.ARRAY_COLOR])
	var world=load("res://game/main.tscn").instantiate()
	root.add_child(world)
	world.set_process(false)
	world.set_physics_process(false)
	world.layout.generate(86)
	var before: int=world.layout.rng.state
	var at:=Vector3(14,0,14)
	world.make_rock(at,1.2)
	var key: String=world.resource_key("stone",at)
	var entry: Dictionary=world.resource_nodes[key]
	assert(entry.capacity==24 and entry.body.has_meta("stone_source"))
	assert(entry.bounds.size.is_equal_approx(Vector2(1.2,1.2)))
	assert(entry.body.position.is_equal_approx(Vector3(0,1.2*0.37,0)))
	assert(entry.node.get_meta("resource_shape")=={"scale":1.2})
	assert(entry.node.get_node("MineralVisual").mesh is ArrayMesh)
	var i: int=0
	for kind in ["ore","coal","copper"]:
		var point: Vector3=at+Vector3(4.0+float(i)*3.0,0,0)
		world.spawn_iron(point,kind)
		var item: Dictionary=world.resource_nodes[world.resource_key(kind,point)]
		assert(item.capacity==(30 if kind=="ore" else 24))
		assert(item.body.has_meta("iron_node") and item.node.get_meta("mineral_kind")==kind)
		assert(item.node.find_children("*","MeshInstance3D",true,false).size()==1)
		assert(item.body.position.is_equal_approx(Vector3(0,0.4,0)))
		i+=1
	assert(world.layout.rng.state==before)
	world.free()
	print("Minerals: shared faceted variants, material differentiation, resource capacity and unchanged collision passed")
	quit()
