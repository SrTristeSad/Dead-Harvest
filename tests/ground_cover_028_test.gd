extends SceneTree
## godot --headless --path . --script tests/ground_cover_028_test.gd
const COVER = preload("res://game/ground_cover.gd")
const TERRAIN = preload("res://game/terrain.gd")
const MAP = preload("res://game/map_layout.gd")
var failures := 0
var exclusion := Rect2(-60,-60,8,8)

func check(ok: bool, description: String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL: ",description)

func clear(p: Vector3, radius: float) -> bool:
	return not exclusion.grow(radius).has_point(Vector2(p.x,p.z))

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var terrain := TERRAIN.new()
	terrain.generate(12345)
	var layout := MAP.new()
	layout.generate(12345)
	var rng_before := layout.rng.state
	var total := 0
	for lot in layout.lots:
		var first := COVER.samples(12345,lot,terrain,clear)
		var second := COVER.samples(12345,lot,terrain,clear)
		check(first==second,"decoration deterministic")
		var budget: Vector3i=COVER.BUDGET[lot.kind]
		for k in range(COVER.KINDS.size()):
			var items: Array=first[COVER.KINDS[k]]
			check(items.size()<=budget[k],"sector budget")
			total+=items.size()
			for item in items:
				var p: Vector3=item.position
				var point := Vector2(p.x,p.z)
				check(lot.rect.has_point(point),"within sector")
				check(point.length()>=7.0,"spawn clearing")
				check(terrain.dry_area(point,0.35),"dry ground")
				check(clear(p,0.45),"static obstacle exclusion")
				check(is_equal_approx(p.y,terrain.height_at(p.x,p.z)),"matches terrain")
	check(total>0 and total<=36*220,"bounded global cover")
	check(layout.rng.state==rng_before,"layout RNG unchanged")
	var group := Node3D.new()
	root.add_child(group)
	var drawn := COVER.populate(group,[layout.lots[0]],12345,terrain,clear)
	var counted := 0
	for child in group.get_children():
		check(child is MultiMeshInstance3D,"batched, no collision nodes")
		if child is MultiMeshInstance3D:
			counted+=child.multimesh.instance_count
			check(child.visibility_range_end==COVER.RANGE,"limited draw distance")
			check(child.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"no extra shadow pass")
	check(drawn==counted and group.get_child_count()<=3,"at most three batches per sector")
	group.free()
	print("Ground cover 0.28 failures: ",failures)
	quit(1 if failures else 0)
