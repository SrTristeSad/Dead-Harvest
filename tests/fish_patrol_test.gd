extends SceneTree
const FISH = preload("res://game/fish_population.gd")
const TERRAIN = preload("res://game/terrain.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	assert(FISH.swim_clip(PackedStringArray(["Swimming_Fast","Swimming_Impulse","Fish_Armature|Swimming_Normal"]))=="Fish_Armature|Swimming_Normal")
	assert(FISH.swim_clip(PackedStringArray(["Idle","Swim"]))=="Swim")
	assert(FISH.swim_clip(PackedStringArray(["Swimming_Impulse","Swimming_Fast"]))=="")
	assert(FISH.fast_swim_clip(PackedStringArray(["Swimming_Normal","Rig|Swimming_Fast"]))=="Rig|Swimming_Fast")
	assert(FISH.fast_swim_clip(PackedStringArray(["Swimming_Normal","Swimming_Impulse"]))=="")
	var partial=FISH.new()
	partial.named_models={"Koi":"test_koi.fbx"}
	assert(partial.visual_spec(24).species=="Koi")
	assert(partial.visual_spec(0).is_empty())
	partial.free()
	assert(FISH.species_for(0)=="Tetra")
	assert(FISH.species_for(1)=="ArmoredCatfish")
	assert(FISH.species_for(24)=="Koi")
	var terrain=TERRAIN.new()
	for seed_value in [86,971,12345,26026]:
		terrain.generate(seed_value,false)
		var fish=FISH.new()
		fish.initialize(terrain,seed_value)
		var copy=FISH.new()
		copy.initialize(terrain,seed_value,fish.record())
		assert(fish.slots==copy.slots)
		var previous: Dictionary={}
		for id in fish.slots: previous[id]=fish.position_for(int(id))
		for i in range(160):
			fish.step(0.1)
			copy.step(0.1)
			for id in fish.slots:
				var at: Vector3=fish.position_for(int(id))
				var bed: float=terrain.height_at(at.x,at.z)
				assert(at.y<TERRAIN.WATER_Y and at.y>bed)
				assert(at.distance_to(previous[id])<0.35)
				assert(at.is_equal_approx(copy.position_for(int(id))))
				previous[id]=at
		var id: int=int(fish.slots.keys()[0])
		var at: Vector3=fish.position_for(id)
		assert(fish.catch_fish(id,at))
		copy.initialize(terrain,seed_value,fish.record())
		assert(copy.record()==fish.record())
		assert(not copy.alive(id))
		assert(copy.position_for(id).is_equal_approx(at))
		fish.free()
		copy.free()
	var optional=FISH.new()
	optional.find_models()
	for id in [0,1,24,25]:
		var spec: Dictionary=optional.visual_spec(id)
		if spec.is_empty(): continue
		assert(ResourceLoader.exists(spec.path))
		assert(float(spec.length)>0.0 and float(spec.length)<=0.48)
	optional.free()
	print("Fish patrol: deterministic routes, smooth underwater movement, freshwater species, animation selection and saved stock passed")
	quit()
