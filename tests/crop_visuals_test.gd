extends SceneTree
const CROPS = preload("res://game/crop_visuals.gd")
const SURVIVAL = preload("res://game/survival.gd")

func _initialize() -> void:
	call_deferred("run")

func has_color(mesh: ArrayMesh,kind: String) -> bool:
	var arrays: Array=mesh.surface_get_arrays(0)
	var colors: PackedColorArray=arrays[Mesh.ARRAY_COLOR]
	for color in colors:
		if kind=="red" and color.r>0.66 and color.r>color.g*1.8 and color.g<0.38: return true
		if kind=="orange" and color.r>0.70 and color.g>0.38 and color.g<0.65 and color.b<0.25: return true
	return false

func run() -> void:
	assert(CROPS.stage_for(-0.1)==0)
	assert(CROPS.stage_for(0.199)==0)
	assert(CROPS.stage_for(0.20)==1)
	assert(CROPS.stage_for(0.55)==2)
	assert(CROPS.stage_for(0.999)==2)
	assert(CROPS.stage_for(1.0)==3)
	var art=CROPS.new()
	for kind in CROPS.KINDS:
		var previous_height: float=0.0
		for stage in range(CROPS.STAGES):
			var mesh: ArrayMesh=art.mesh_for(kind,stage)
			assert(mesh==art.mesh_for(kind,stage))
			assert(mesh.get_surface_count()==1)
			var bounds: AABB=mesh.get_aabb()
			assert(bounds.size.x>=1.34 and bounds.size.z>=1.34)
			assert(bounds.size.x<1.6 and bounds.size.z<1.6)
			assert(bounds.size.y>=previous_height)
			previous_height=bounds.size.y
			var arrays: Array=mesh.surface_get_arrays(0)
			var vertices: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
			var colors: PackedColorArray=arrays[Mesh.ARRAY_COLOR]
			assert(vertices.size()>50 and vertices.size()<18000)
			assert(vertices.size()==normals.size() and vertices.size()==colors.size())
			for vertex in vertices: assert(vertex.is_finite())
			for normal in normals: assert(normal.is_finite() and absf(normal.length()-1.0)<0.01)
	assert(art.meshes.size()==12)
	assert(art.mesh_for("tomato",3).get_aabb().size.y>art.mesh_for("greens",3).get_aabb().size.y)
	assert(not has_color(art.mesh_for("carrot",2),"orange"))
	assert(has_color(art.mesh_for("carrot",3),"orange"))
	assert(not has_color(art.mesh_for("tomato",2),"red"))
	assert(has_color(art.mesh_for("tomato",3),"red"))
	# Real plots reuse the same mesh and only switch on stage boundaries.
	var world=load("res://game/main.tscn").instantiate()
	root.add_child(world)
	world.set_process(false)
	world.set_physics_process(false)
	world.rules.time=100.0
	var survival=SURVIVAL.new()
	survival.world=world
	var at:=Vector3(15,0,15)
	survival.add_plot(at,100.0,"tomato")
	survival.add_plot(at+Vector3(2,0,0),100.0,"tomato")
	var first: Dictionary=survival.plots[0]
	var second: Dictionary=survival.plots[1]
	assert(first.visual_stage==0 and first.plants.mesh==second.plants.mesh)
	var start_mesh: Mesh=first.plants.mesh
	world.rules.time=110.0
	survival.update_plot(first)
	assert(first.plants.mesh==start_mesh)
	world.rules.time=177.0
	survival.update_plot(first)
	assert(first.visual_stage==2)
	assert(first.planted==100.0 and first.pos==at)
	world.rules.time=239.9
	survival.update_plot(first)
	assert(first.visual_stage==2)
	world.rules.time=240.0
	survival.update_plot(first)
	assert(first.visual_stage==3)
	survival.add_plot(at+Vector3(4,0,0),100.0,"tomato")
	assert(survival.plots.back().visual_stage==3)
	assert(survival.plots.back().plants.mesh==first.plants.mesh)
	survival.free()
	world.free()
	print("Crops: species meshes, four growth stages, harvest appearance, shared meshes and saved planting times passed")
	quit()
