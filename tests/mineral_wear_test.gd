extends SceneTree
const MINERALS = preload("res://game/mineral_visuals.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	assert(MINERALS.wear_stage(30,30)==0)
	assert(MINERALS.wear_stage(21,30)==0)
	assert(MINERALS.wear_stage(20,30)==1)
	assert(MINERALS.wear_stage(11,30)==1)
	assert(MINERALS.wear_stage(10,30)==2)
	assert(MINERALS.wear_stage(1,30)==2)
	var cache=MINERALS.new()
	for kind in MINERALS.KINDS:
		for variant in range(MINERALS.VARIANTS):
			var full: ArrayMesh=cache.rock(kind,variant)
			var chipped: ArrayMesh=cache.rock(kind,variant,1)
			var worn: ArrayMesh=cache.rock(kind,variant,2)
			assert(full!=chipped and chipped!=worn)
			assert(worn==cache.rock(kind,variant,2))
			assert(full.get_aabb().size.y>chipped.get_aabb().size.y)
			assert(chipped.get_aabb().size.y>worn.get_aabb().size.y)
			for mesh in [chipped,worn]:
				var bounds: AABB=mesh.get_aabb()
				assert(bounds.size.x>0.85 and bounds.size.z>0.75 and bounds.size.y>0.5)
				var arrays: Array=mesh.surface_get_arrays(0)
				var vertices: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
				var normals: PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
				for i in range(vertices.size()):
					assert(vertices[i].is_finite() and normals[i].is_finite())
					assert(absf(normals[i].length()-1.0)<0.01)
	assert(cache.meshes.size()==48)
	var world=load("res://game/main.tscn").instantiate()
	root.add_child(world)
	current_scene=world
	world.set_process(false)
	world.set_physics_process(false)
	world.rules.survival_mode=true
	var player_data: Dictionary=world.rules.join("local")
	world.rules.ensure_tools("local")
	world.layout.generate(86)
	var at:=Vector3(18,0,18)
	world.spawn_iron(at,"ore")
	var key: String=world.resource_key("ore",at)
	var entry: Dictionary=world.resource_nodes[key]
	var visual: MeshInstance3D=entry.node.get_node("MineralVisual")
	var full_mesh: Mesh=visual.mesh
	var collision_before: Transform3D=entry.body.transform
	# Wrong tool and insufficient tool tier never affect wear.
	assert(world.take_resource("local",entry.body).get("wrong_tool","")=="ore")
	assert(world.resource_left(key)==30 and visual.mesh==full_mesh)
	assert(world.rules.equip_tool_kind("local","pick"))
	assert(world.take_resource("local",entry.body).get("requires_stone",false))
	assert(world.resource_left(key)==30 and visual.mesh==full_mesh)
	world.rules.add_tool("local","pick",1)
	while world.resource_left(key)>20:
		var result: Dictionary=world.take_resource("local",entry.body)
		assert(int(result.get("amount",0))>0)
		assert(world.resource_left(key)==int(result.left))
	assert(int(visual.get_meta("mineral_wear"))==1)
	var chipped_mesh: Mesh=visual.mesh
	while world.resource_left(key)>10:
		var result: Dictionary=world.take_resource("local",entry.body)
		assert(int(result.get("amount",0))>0)
	assert(int(visual.get_meta("mineral_wear"))==2 and visual.mesh!=chipped_mesh)
	assert(entry.body.transform==collision_before)
	assert(int(player_data.raw_iron)+world.resource_left(key)==30)
	var balances: Dictionary=world.resource_remaining.duplicate(true)
	var worn_mesh: Mesh=visual.mesh
	world.restore_resources(balances)
	assert(world.resource_left(key)==int(balances[key]) and visual.mesh==worn_mesh)
	while world.resource_left(key)>0:
		var result: Dictionary=world.take_resource("local",entry.body)
		assert(int(result.get("amount",0))>0)
	assert(not world.resource_nodes.has(key) and world.dormant_resources.has(key))
	assert(int(player_data.raw_iron)==30)
	# Recreate as a regrown source, with the original resource key and full mesh.
	world.spawn_resource_record(world.dormant_resources[key])
	world.resource_remaining.erase(key)
	world.dormant_resources.erase(key)
	world.refresh_resource_visual(key)
	assert(world.resource_left(key)==30)
	var restored: Node3D=world.resource_nodes[key].node
	assert(restored.get_node("MineralVisual").mesh==full_mesh)
	# A real full physical inventory must not prevent exhausting the deposit.
	player_data.raw_iron=0
	player_data.backpack=false
	preload("res://game/carry_slots.gd").sync(player_data)
	assert(preload("res://game/carry_slots.gd").space_for(player_data,"raw_iron")==0)
	var dropped: int=0
	while world.resource_left(key)>0:
		var result: Dictionary=world.take_resource("local",world.resource_nodes[key].body)
		assert(int(result.get("amount",0))>0)
		dropped+=int(result.get("dropped",0))
	assert(dropped==30 and int(player_data.raw_iron)==0)
	var on_ground: int=0
	for crate in world.loot_crates:
		on_ground+=int(crate.get_meta("loot",{}).get("raw_iron",0))
	assert(on_ground==30)
	world.free()
	print("Mineral wear: staged meshes, successful mining, failed tool checks, resource conservation, restoration and regrowth passed")
	quit()
