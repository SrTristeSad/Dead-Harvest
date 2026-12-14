extends SceneTree
const VISUALS = preload("res://game/vegetation_visuals.gd")
const COVER = preload("res://game/ground_cover.gd")

func _initialize() -> void:
	call_deferred("run")

func verify(mesh: ArrayMesh) -> void:
	assert(mesh!=null and mesh.get_surface_count()==1)
	var arrays: Array=mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
	var colors: PackedColorArray=arrays[Mesh.ARRAY_COLOR]
	assert(vertices.size()>120 and vertices.size()<4500)
	assert(vertices.size()==normals.size() and vertices.size()==colors.size())
	for normal in normals: assert(normal.is_finite() and absf(normal.length()-1.0)<0.01)
	for vertex in vertices: assert(vertex.is_finite())
	assert(mesh.surface_get_material(0).vertex_color_use_as_albedo)

func run() -> void:
	var art=VISUALS.new()
	for pine in [false,true]:
		for variant in range(VISUALS.VARIANTS):
			var mesh: ArrayMesh=art.tree(pine,variant)
			verify(mesh)
			assert(mesh==art.tree(pine,variant))
			var bounds: AABB=mesh.get_aabb()
			assert(bounds.size.y>0.9 and bounds.size.y<1.15)
			assert(bounds.size.x>0.30 and bounds.size.x<1.2)
		assert(art.tree(pine,0)!=art.tree(pine,1))
	for variant in range(VISUALS.SHRUB_VARIANTS):
		var mesh: ArrayMesh=art.shrub(variant)
		verify(mesh)
		assert(mesh==art.shrub(variant))
	assert(art.meshes.size()==VISUALS.VARIANTS*2+VISUALS.SHRUB_VARIANTS)
	assert(COVER.make_mesh("fern").get_aabb().size.y>=0.55)
	# Real resource node: preserve capacity, collision footprint and RNG draw.
	var world=load("res://game/main.tscn").instantiate()
	root.add_child(world)
	current_scene=world
	world.set_physics_process(false)
	world.layout.generate(86)
	var rng:=RandomNumberGenerator.new()
	rng.state=world.layout.rng.state
	rng.randi_range(0,3)
	var at:=Vector3(15,0,15)
	world.make_tree(at,4.5,false)
	var key: String=world.resource_key("wood",at)
	var entry: Dictionary=world.resource_nodes[key]
	assert(entry.capacity==36 and entry.bounds.size.is_equal_approx(Vector2(0.54,0.54)))
	assert(entry.node.get_meta("resource_shape")=={"height":4.5,"pine":false})
	assert(world.layout.rng.state==rng.state)
	var visuals: Array=entry.node.find_children("*","MeshInstance3D",true,false)
	assert(visuals.size()==1)
	var original: Mesh=visuals[0].mesh
	var before: int=world.layout.rng.state
	world.make_tree(at+Vector3(3,0,0),4.5,true,true)
	assert(world.layout.rng.state==before)
	assert(original!=null)
	world.free()
	print("Vegetation: shared faceted variants, resource footprint and RNG compatibility passed")
	quit()
