extends SceneTree
const POPULATION = preload("res://game/wildlife_population.gd")
const STATE = preload("res://game/wildlife_state.gd")
const ACTOR = preload("res://game/wildlife_actor.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	assert(FileAccess.file_exists("res://assets/wildlife/License.txt"))
	var license: String=FileAccess.get_file_as_string("res://assets/wildlife/License.txt")
	assert(license.contains("CC0 1.0"))
	var world=load("res://game/main.tscn").instantiate()
	root.add_child(world)
	current_scene=world
	world.set_process(false)
	world.set_physics_process(false)
	world.terrain.generate(86,false)
	var population=POPULATION.new()
	population.world=world
	world.add_child(population)
	population.set_physics_process(false)
	var count: int=0
	for model in STATE.MODELS:
		var kind: String=str(STATE.MODELS[model][0])
		var height: float=STATE.height_for(str(model),false)
		assert(ResourceLoader.exists(POPULATION.ROOT+str(model)+".gltf"))
		var animal=population.spawn_animal(kind,str(model),height,false,Vector3(float(count)*3.0,0.0,0.0))
		assert(is_instance_valid(animal))
		animal.set_physics_process(false)
		assert(is_equal_approx(animal.body_height,height))
		assert(animal.visual_root!=null)
		assert(absf(absf(animal.visual_root.rotation.y)-PI)<0.001)
		assert(is_instance_valid(animal.body_collider))
		var bounds: Vector3=animal.visual_root.get_meta("model_size")
		assert(bounds.is_finite() and is_equal_approx(bounds.y,height))
		var skeletons: Array=animal.visual_root.find_children("*","Skeleton3D",true,false)
		assert(not skeletons.is_empty())
		var skeleton: Skeleton3D=skeletons[0]
		assert(skeleton.get_bone_count()>10)
		assert(skeleton.find_bone("Head")>=0)
		var head: Vector3=skeleton.to_global(skeleton.get_bone_global_rest(skeleton.find_bone("Head")).origin)
		var torso_index: int=skeleton.find_bone("Torso")
		assert(torso_index>=0)
		var torso: Vector3=skeleton.to_global(skeleton.get_bone_global_rest(torso_index).origin)
		assert(head.z<torso.z)
		assert(is_instance_valid(animal.animation))
		for key in ["idle","walk","run","attack","death"]:
			assert(animal.clips.has(key))
			var clip: Animation=animal.animation.get_animation(animal.clips[key])
			assert(clip.length>0.0)
			assert(clip.loop_mode==(Animation.LOOP_LINEAR if key in ["idle","walk","run"] else Animation.LOOP_NONE))
		animal.play_clip("attack")
		assert(animal.attack_pose_left>0.5 and animal.attack_pose_left<=1.4)
		assert(animal.animation.current_animation==animal.clips.attack)
		animal.set_corpse({},120.0,true)
		assert(animal.dead and animal.collision_layer==0 and animal.attack_pose_left==0.0)
		assert(not animal.animation.is_playing())
		assert(is_equal_approx(animal.animation.current_animation_position,animal.animation.get_animation(animal.clips.death).length))
		count+=1
	assert(count==12)
	var cow=population.spawn_animal("cow","Cow",STATE.height_for("Cow",false),false,Vector3(0,0,6))
	var infected=population.spawn_animal("cow","Cow",STATE.height_for("Cow",false),true,Vector3(3,0,6))
	var calf=population.spawn_animal("cow","Cow",STATE.height_for("Cow",true),false,Vector3(6,0,6),true)
	for animal in [cow,infected,calf]:
		assert(is_instance_valid(animal))
		animal.set_physics_process(false)
	assert(calf.juvenile and is_equal_approx(calf.body_height,0.75))
	assert(calf.corpse_size.y<cow.corpse_size.y)
	var healthy_mesh: MeshInstance3D=cow.visual_root.find_children("*","MeshInstance3D",true,false)[0]
	var sick_mesh: MeshInstance3D=infected.visual_root.find_children("*","MeshInstance3D",true,false)[0]
	var original: BaseMaterial3D=healthy_mesh.get_active_material(0)
	var tinted: BaseMaterial3D=sick_mesh.get_active_material(0)
	assert(is_instance_valid(original) and is_instance_valid(tinted) and original!=tinted)
	assert(tinted.albedo_color.is_equal_approx(Color(original.albedo_color.r*0.52,original.albedo_color.g*0.83,original.albedo_color.b*0.45,original.albedo_color.a)))
	assert(cow.infected==false and infected.infected==true)
	world.free()
	print("Wildlife assets: twelve original imported rigs, forward orientation, required animation loops, death, calf scale and isolated infected materials passed")
	quit()
