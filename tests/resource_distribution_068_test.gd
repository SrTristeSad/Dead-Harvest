extends SceneTree
const PLAN = preload("res://game/resource_distribution.gd")
const TERRAIN = preload("res://game/terrain.gd")

class FlatTerrain extends RefCounted:
	func dry_area(_p: Vector2,_radius: float) -> bool: return true
	func height_at(_x: float,_z: float) -> float: return 0.0
	func grounded(p: Vector3) -> Vector3: return Vector3(p.x,0,p.z)

func _initialize() -> void:
	assert(PLAN.layout_from_save({})==PLAN.CURRENT_LAYOUT)
	assert(PLAN.layout_from_save({"version":21})==PLAN.LEGACY_LAYOUT)
	assert(PLAN.layout_from_save({"resource_layout":2})==PLAN.CURRENT_LAYOUT)
	assert(PLAN.layout_from_save({"resource_layout":999})==PLAN.CURRENT_LAYOUT)
	var flat := FlatTerrain.new()
	var clear: Callable=func(_p: Vector3) -> bool: return true
	var blocked: Callable=func(_p: Vector3) -> bool: return false
	var initial := PLAN.starter_plan(68,flat,[],clear)
	assert(initial.size()==5 and initial==PLAN.starter_plan(68,flat,[],clear))
	assert(PLAN.starter_plan(68,flat,initial,clear).is_empty())
	assert(PLAN.starter_plan(68,flat,[],blocked).is_empty())
	for i in range(initial.size()):
		var at: Vector3=initial[i].at
		assert(PLAN.point2(at).length()>=PLAN.STARTER_MIN and PLAN.point2(at).length()<=PLAN.STARTER_MAX)
		for j in range(i): assert(PLAN.point2(at).distance_to(PLAN.point2(initial[j].at))>=PLAN.NATURAL_SPACING)
	for seed_value in [0,17,68,26026,90117]:
		var terrain := TERRAIN.new()
		terrain.generate(seed_value,false)
		# Synthetic exclusion strips represent paths and occupied construction.
		var allowed: Callable=func(p: Vector3) -> bool: return absf(p.x-15.0)>2.5 and absf(p.z+30.0)>3.0
		var sources := PLAN.starter_plan(seed_value,terrain,[],allowed)
		assert(sources==PLAN.starter_plan(seed_value,terrain,[],allowed))
		var totals := {"wood":0,"stone":0}
		for item in sources:
			assert(totals.has(item.kind))
			totals[item.kind]+=1
			assert(PLAN.suitable(PLAN.point2(item.at),terrain,allowed,1.5))
			assert(is_equal_approx(item.at.y,terrain.height_at(item.at.x,item.at.z)))
		assert(totals==PLAN.STARTER_NATURAL)
	print("Starter trees and stone checked on five seeds")
	quit()
