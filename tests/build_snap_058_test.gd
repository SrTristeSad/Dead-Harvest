extends SceneTree
const BUILD = preload("res://game/build_layout.gd")
var failures := 0
func check(ok: bool, label: String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL: ",label)
func _initialize() -> void:
	for cell in [Vector2i.ZERO,Vector2i(-12,7),Vector2i(29,-29)]:
		for kind in range(BUILD.NAMES.size()):
			for turn in range(4):
				check(BUILD.snap_cell(BUILD.location(cell,kind,turn),kind,turn)==cell,"snap exact piece center")
	var point := Vector3(0,1,-2.1)
	var north := BUILD.snap_cell(point,0,0)
	var south := BUILD.snap_cell(point,0,2)
	check(BUILD.key(north,0,0)==BUILD.key(south,0,2),"opposite orientation shares same edge")
	check(north==Vector2i.ZERO,"north edge stays at aimed edge")
	check(BUILD.slab_extension(Vector3(1.7,0,0),Vector2i.ZERO)==Vector2i(1,0),"east slab extension")
	check(BUILD.slab_extension(Vector3(-1.8,0,0),Vector2i.ZERO)==Vector2i(-1,0),"west slab extension")
	check(BUILD.slab_extension(Vector3(0,0,-1.9),Vector2i.ZERO)==Vector2i(0,-1),"north slab extension")
	check(BUILD.slab_extension(Vector3(0,0,1.9),Vector2i.ZERO)==Vector2i(0,1),"south slab extension")
	check(BUILD.slab_extension(Vector3(0.4,0,0.5),Vector2i.ZERO)==Vector2i.ZERO,"center retains occupied cell")
	var origin := Vector3(0,1.7,0)
	check(BUILD.aim_point(origin,Vector3.DOWN,2)==origin,"vertical aim keeps horizontal position")
	var direction := Vector3(0,0.5,-1).normalized()
	var roof := BUILD.aim_point(origin,direction,3)
	check(is_equal_approx(roof.z,-2.2),"roof aims at upper slab height")
	check(not BUILD.valid(BUILD.snap_cell(Vector3(200,0,0),0,0),0,0),"out of map remains invalid")
	print("Build snap 0.58 failures: ",failures)
	quit(1 if failures else 0)
