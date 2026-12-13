extends SceneTree
const FX = preload("res://game/combat_fx.gd")
const MATERIALS = preload("res://game/impact_profile.gd")
var failures: int=0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL: ",label)

func stop_sounds(effect: Node3D) -> void:
	for sound in effect.sounds: sound.stop()

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	check(MATERIALS.resolve("stone",true,true)=="stone","explicit collider material wins over legacy harvest flags")
	check(MATERIALS.resolve("",false,true)=="wood","old wood events remain supported")
	check(MATERIALS.resolve("",true,false)=="ore","old mining events remain supported")
	check(MATERIALS.resolve("unexpected")=="generic","unknown material has a safe fallback")
	check(MATERIALS.for_material("stone").tint!=MATERIALS.for_material("ore").tint,"stone and iron have different feedback")
	check(MATERIALS.for_material("coal").tint!=MATERIALS.for_material("copper").tint,"coal and copper retain their own colors")
	for surface in ["wood","stone","ore","coal","copper","flesh","generic"]:
		var effect := FX.new()
		root.add_child(effect)
		effect.configure(Vector3.ZERO,Vector3(0,0,-2),Vector3.BACK,true,true,false,false,false,false,surface)
		var profile := MATERIALS.for_material(surface)
		check(effect.chips.size()==int(profile.count),"bounded chip count: "+surface)
		check(effect.chips.size()<=7,"no unbounded particle burst: "+surface)
		check(effect.chips[0].mesh.size.is_equal_approx(profile.size),"material shape: "+surface)
		for velocity in effect.chip_velocities:
			check(velocity.dot(Vector3.BACK)>0.0,"chips start outside the struck surface")
		var expected_sound: String="mine" if surface in ["stone","ore","coal","copper"] else "impact"
		check(effect.sounds[0].stream==FX.SOUNDS[expected_sound],"contact sound: "+surface)
		effect._process(0.13)
		check(not effect.visual_parts[0].visible and effect.chips[0].visible,"contact flash ends before debris: "+surface)
		stop_sounds(effect)
		effect.free()

	var miss := FX.new()
	root.add_child(miss)
	miss.configure(Vector3.ZERO,Vector3(0,0,-75),Vector3.ZERO,false,false,false,false)
	check(miss.chips.is_empty(),"miss never emits impact particles")
	check(miss.visual_parts.size()==2,"shot has only trace and muzzle flash")
	miss._process(0.05)
	check(miss.visual_parts[0].visible and not miss.visual_parts[1].visible,"muzzle flash ends before trace")
	miss._process(0.01)
	check(not miss.visual_parts[0].visible,"trace ends without waiting for sound")
	check(miss.has_playing_sound() and not miss.is_queued_for_deletion(),"live shot audio survives the short trace")
	stop_sounds(miss)
	miss._process(0.0)
	check(miss.is_queued_for_deletion(),"effect retires after both visual and audio completion")
	await process_frame
	print("combat_fx_026: ","PASS" if failures==0 else "FAIL")
	quit(1 if failures else 0)
