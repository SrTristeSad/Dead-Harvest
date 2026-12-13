extends SceneTree
const PLAN = preload("res://game/resource_distribution.gd")
const TERRAIN = preload("res://game/terrain.gd")
const MAP = preload("res://game/map_layout.gd")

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
	var layout := MAP.new()
	layout.generate(68)
	assert(PLAN.mineral_plan(68,layout.lots,flat,blocked).is_empty())
	for seed_value in [0,17,68,26026,90117]:
		var terrain := TERRAIN.new()
		terrain.generate(seed_value,false)
		layout.generate(seed_value)
		# Synthetic exclusion strips represent paths and occupied construction.
		var allowed: Callable=func(p: Vector3) -> bool: return absf(p.x-15.0)>2.5 and absf(p.z+30.0)>3.0
		var deposits := PLAN.mineral_plan(seed_value,layout.lots,terrain,allowed)
		assert(deposits==PLAN.mineral_plan(seed_value,layout.lots,terrain,allowed))
		var totals := {"ore":0,"coal":0,"copper":0}
		var nearby := {"ore":0,"coal":0,"copper":0}
		var groups: int=0
		for i in range(deposits.size()):
			var item: Dictionary=deposits[i]
			var at: Vector3=item.at
			var kind: String=item.kind
			totals[kind]+=1
			var p: Vector2=PLAN.point2(at)
			if p.length()<=36.0: nearby[kind]+=1
			assert(PLAN.suitable(p,terrain,allowed,1.6))
			assert(is_equal_approx(at.y,terrain.height_at(at.x,at.z)))
			for j in range(i):
				var old: Dictionary=deposits[j]
				var distance: float=p.distance_to(PLAN.point2(old.at))
				assert(distance>=PLAN.MINERAL_SPACING)
				if kind==old.kind and distance<=8.6 and p.length()>=PLAN.FAR_MIN: groups+=1
		assert(totals==PLAN.MINERAL_COUNTS)
		for kind in nearby: assert(nearby[kind]>=PLAN.STARTER_MINERALS[kind])
		assert(groups>=15)
		print("Resource distribution seed ",seed_value,": ",totals,", nearby ",nearby,", vein neighbors ",groups)
	print("Resource distribution 0.68 checks passed")
	quit()
