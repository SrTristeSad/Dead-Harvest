extends Node3D
## Offline wildlife population. No placeholder meshes when original assets are missing.
const ACTOR = preload("res://game/wildlife_actor.gd")
const ROOT := "res://assets/wildlife/"
const HERD := [
	["deer","Deer",1.25,false], ["deer","Stag",1.55,false],
	["wolf","Wolf",0.85,false], ["fox","Fox",0.55,false],
	["cow","Cow",1.45,false], ["bull","Bull",1.55,false],
	["horse","Horse",1.65,false], ["horse","Horse_White",1.65,false],
	["donkey","Donkey",1.2,false], ["alpaca","Alpaca",1.35,false],
	["dog","Husky",0.65,false], ["dog","ShibaInu",0.48,false],
	["wolf","Wolf",0.85,true], ["deer","Deer",1.25,true],
	["cow","Cow",1.45,true], ["dog","Husky",0.65,true]
]
var world
var animals: Array[Node3D] = []

func initial_population() -> void:
	if not animals.is_empty():
		return
	for entry in HERD:
		var point: Vector3 = find_spawn()
		if point == Vector3.INF:
			continue
		var animal: Node3D = spawn_animal(str(entry[0]),str(entry[1]),float(entry[2]),bool(entry[3]),point)
		if is_instance_valid(animal) and entry[0] == "cow" and not bool(entry[3]):
			var calf_point: Vector3 = point + Vector3(3.0,0.0,0.0)
			if not world.landscape_open(calf_point,0.7) or not world.spawn_is_clear(calf_point,0.7):
				calf_point = point + Vector3(-3.0,0.0,0.0)
			if world.landscape_open(calf_point,0.7) and world.spawn_is_clear(calf_point,0.7):
				var young: Node3D = spawn_animal("cow","Cow",0.75,false,world.terrain.grounded(calf_point),true)
				if is_instance_valid(young):
					animal.set("calf",young)
					young.set("mother",animal)

func find_spawn() -> Vector3:
	for attempt in range(12):
		var point: Vector3 = world.zombie_spawn_position()
		if point == Vector3.INF or not world.landscape_open(point,1.6):
			continue
		var clear: bool = true
		for animal in animals:
			if is_instance_valid(animal) and animal.global_position.distance_to(point) < 7.0:
				clear = false
				break
		if clear:
			return point
	return Vector3.INF

func spawn_animal(kind: String, file_name: String, height: float, sick: bool, point: Vector3, young: bool = false) -> Node3D:
	var path: String = ROOT + file_name + ".gltf"
	if not ResourceLoader.exists(path):
		return null
	var animal = ACTOR.new()
	animal.species = kind
	animal.infected = sick
	animal.juvenile = young
	animal.hp = 30 if young else roundi(45.0 + height * 25.0)
	animal.attack_damage = roundi(7.0 + height * 6.0)
	animal.walk_speed = 1.3 if not young else 1.1
	animal.run_speed = 4.0 if not young else 3.2
	animal.floor_snap_length = 0.35
	animal.collision_layer = 2
	animal.collision_mask = 1 | 2 | 4 | 8
	add_child(animal)
	animal.global_position = point + Vector3(0,height/2.0,0)
	var art: Node3D = world.model(animal,path,Vector3(0,-height/2.0,0),height)
	if not is_instance_valid(art):
		animal.queue_free()
		return null
	var dimensions: Vector3 = art.get_meta("model_size",Vector3(height*0.6,height,height))
	var shape := BoxShape3D.new()
	shape.size = Vector3(maxf(0.25,dimensions.x*0.8),height,maxf(0.4,dimensions.z*0.8))
	var collider := CollisionShape3D.new()
	collider.shape = shape
	animal.add_child(collider)
	animal.attack_range = maxf(1.7,shape.size.z*0.55+0.85)
	animal.animation = animal.find_animation(art)
	animal.clips = {"idle":"Idle","walk":"Walk","run":"Gallop","attack":"Attack" if kind in ["wolf","fox","dog"] else "Attack_Headbutt","death":"Death"}
	if is_instance_valid(animal.animation):
		for key in ["idle","walk","run"]:
			var clip: StringName = StringName(str(animal.clips[key]))
			if animal.animation.has_animation(clip):
				animal.animation.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	animal.play_clip("idle")
	if sick:
		tint_infected(art)
	animal.attack_requested.connect(_on_attack.bind(animal))
	animals.append(animal)
	return animal

func tint_infected(art: Node3D) -> void:
	# Preserve the original mesh, skeleton, surface details and animations.
	for node in art.find_children("*","MeshInstance3D",true,false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		if mesh.mesh == null:
			continue
		for i in range(mesh.mesh.get_surface_count()):
			var original: Material = mesh.get_active_material(i)
			if original is BaseMaterial3D:
				var material: BaseMaterial3D = original.duplicate() as BaseMaterial3D
				var color: Color = material.albedo_color
				material.albedo_color = Color(color.r*0.52,color.g*0.83,color.b*0.45,color.a)
				mesh.set_surface_override_material(i,material)

func _physics_process(_delta: float) -> void:
	if not is_instance_valid(world) or not is_instance_valid(world.player):
		return
	var target: Node3D = world.player if not world.rules.living("local").is_empty() else null
	for animal in animals:
		if is_instance_valid(animal) and not bool(animal.get("dead")):
			animal.set("target",target)

func _on_attack(target: Node3D, damage: int, source: Node3D) -> void:
	if not is_instance_valid(source) or bool(source.get("dead")):
		return
	if is_instance_valid(target) and target == world.player and world.clear_shot(source,target):
		world.hurt_player(damage,"")
