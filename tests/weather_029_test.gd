extends SceneTree
## godot --headless --path . --script tests/weather_029_test.gd
const WEATHER = preload("res://game/weather.gd")
const GRAPHICS = preload("res://game/graphics_quality.gd")
var failures := 0

func check(condition: bool, description: String) -> void:
	if not condition:
		failures+=1
		printerr("FAIL: ",description)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	check(WEATHER.sample(77,0.0).kind==WEATHER.CLEAR,"clear initial sky")
	var events: Dictionary={}
	for seed_value in range(20):
		for slot in range(1,12):
			var t := float(slot)*WEATHER.SLOT_SECONDS
			var before := WEATHER.sample(seed_value,t-0.001)
			var after := WEATHER.sample(seed_value,t)
			var full := WEATHER.sample(seed_value,t+WEATHER.TRANSITION_SECONDS)
			check(before.kind!=after.kind,"alternating weather")
			check(is_equal_approx(before.cloud,after.cloud) and is_equal_approx(before.rain,after.rain) and is_equal_approx(before.fog,after.fog),"continuous transitions")
			check(full==WEATHER.sample(seed_value,t+WEATHER.TRANSITION_SECONDS),"same seed and time")
			check(full.rain>=0.0 and full.rain<=1.0 and full.fog>=0.0,"bounded intensity")
			events[full.kind]=true
	check(events.size()==4,"all weather kinds available")
	check(GRAPHICS.normalized(-10)==0 and GRAPHICS.normalized(90)==2,"bounded preset")
	var group := Node3D.new()
	root.add_child(group)
	var rain := WEATHER.make_rain(group)
	check(not rain.emitting and rain.multimesh.visible_instance_count==0,"rain starts off, world-space drops")
	check(rain.multimesh.mesh is BoxMesh and rain.material_override is StandardMaterial3D,"rain visual")
	var batch := MultiMeshInstance3D.new()
	var multi := MultiMesh.new()
	multi.transform_format=MultiMesh.TRANSFORM_3D
	multi.mesh=BoxMesh.new()
	multi.instance_count=100
	batch.multimesh=multi
	group.add_child(batch)
	GRAPHICS.apply_cover(group,0)
	check(multi.visible_instance_count==35 and batch.visibility_range_end==35.0,"low preset")
	GRAPHICS.apply_cover(group,2)
	check(multi.visible_instance_count==100 and batch.visibility_range_end==80.0,"high restores full density")
	check(multi.instance_count==100,"preset does not regenerate data")
	group.free()
	print("Weather 0.29 failures: ",failures)
	quit(1 if failures else 0)
