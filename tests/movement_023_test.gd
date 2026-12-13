extends SceneTree
const MOVE = preload("res://game/player_movement.gd")
var failures: int = 0
func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",label)

func _initialize() -> void:
	var m := MOVE.new()
	var forward := MOVE.horizontal(Vector2.ZERO,Vector2(0,-1),6.0,true,1.0)
	var diagonal := MOVE.horizontal(Vector2.ZERO,Vector2(1,-1),6.0,true,1.0)
	check(is_equal_approx(forward.length(),diagonal.length()),"no diagonal speed advantage")
	check(MOVE.horizontal(Vector2(4,0),Vector2.ZERO,6.0,true,1.0).is_zero_approx(),"ground braking")
	check(MOVE.horizontal(Vector2.ZERO,Vector2.RIGHT,6.0,false,0.1).length() < MOVE.horizontal(Vector2.ZERO,Vector2.RIGHT,6.0,true,0.1).length(),"limited air acceleration")
	check(MOVE.horizontal(Vector2(6,0),Vector2.RIGHT,6.0,true,0.1,false)==Vector2.ZERO,"menus stop horizontal movement")
	check(is_equal_approx(MOVE.pace(6.0,0.0,true),8.1),"sprint speed")
	check(is_equal_approx(MOVE.pace(6.0,1.0,false),4.32),"aim speed")
	check(m.jump_requested(true,true,true,0.016),"jump on press")
	check(not m.jump_requested(true,true,true,0.016),"held jump does not repeat")
	m.reset()
	m.jump_requested(false,true,true,0.016)
	check(m.jump_requested(true,false,true,0.05),"coyote jump")
	m.reset()
	m.jump_requested(false,true,true,0.016)
	check(not m.jump_requested(true,false,true,0.15),"expired coyote window")
	m.reset()
	check(not m.jump_requested(true,false,true,0.016),"jump buffered in air")
	check(m.jump_requested(false,true,true,0.05),"buffer consumed on landing")
	m.reset()
	m.jump_requested(true,false,true,0.016)
	check(not m.jump_requested(true,true,false,0.016),"menu clears pending jump")
	check(not m.jump_requested(true,true,true,0.016),"closing menu does not trigger held jump")
	print("Movement 0.23 failures: ",failures)
	quit(1 if failures else 0)
