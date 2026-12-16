extends SceneTree
const TERRAIN = preload("res://game/terrain.gd")
var failures := 0
func check(ok: bool, label: String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL: ",label)
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var terrain := TERRAIN.new()
	var copy := TERRAIN.new()
	for seed_value in [12345,54321,971,0]:
		# Keep the original shallow-basin checks for legacy maps.
		terrain.generate(seed_value,false,false)
		copy.generate(seed_value,false,false)
		check(terrain.heights==copy.heights,"same seed shares river and lake")
		check(terrain.flat_area(Rect2(-6,-6,12,12)),"central spawn remains flat")
		check(terrain.dry_area(Vector2.ZERO,6),"central spawn dry")
		var lake := terrain.lake_center
		var bed := terrain.height_at(lake.x,lake.y)
		var depth := terrain.water_depth(lake.x,lake.y)
		check(depth>0.65 and depth<=0.861,"lake is shallow")
		check(not terrain.flat_area(Rect2(lake-Vector2.ONE,Vector2(2,2))),"no construction in lake")
		check(not terrain.dry_area(lake,2),"no resource spawn in lake")
		var feet := Vector3(lake.x,bed+0.9,lake.y)
		check(is_equal_approx(terrain.movement_factor(feet,0.9),0.56),"wading speed")
		check(is_equal_approx(terrain.movement_factor(feet,0.9,true),0.32),"vehicle water speed")
		check(is_equal_approx(terrain.movement_factor(feet+Vector3.UP*2,0.9),1.0),"airborne not slowed")
		check(is_equal_approx(terrain.movement_factor(Vector3(0,0.9,0),0.9),1.0),"dry land full speed")
		for z in range(-118,119,4):
			check(terrain.water_depth(terrain.river_x(z),z)>0.40,"continuous river")
		# Current maps deepen the interior. Measure clearance from the surface.
		copy.generate(seed_value)
		check(copy.water_depth(lake.x,lake.y)>copy.SWIM_DEPTH,"modern lake supports swimming")
		var above:=Vector3(lake.x,copy.WATER_Y+2.0,lake.y)
		check(is_equal_approx(copy.movement_factor(above,0.9),1.0),"above modern lake")
		for x in range(-110,111):
			var bank:=Vector2(x,0)
			check(terrain.dry_area(bank,0.6)==copy.dry_area(bank,0.6),"pump bank preserved")
	print("Water 0.23 failures: ",failures)
	quit(1 if failures else 0)
