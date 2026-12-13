extends SceneTree
const AIM = preload("res://game/aim_motion.gd")
var failures: int = 0
func check(ok: bool, label: String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL: ",label)
func _initialize() -> void:
	check(AIM.blend(0.0,true,0.016)>0.0 and AIM.blend(0.0,true,0.016)<1.0,"smooth aim in")
	check(AIM.blend(1.0,false,0.016)<1.0,"smooth aim out")
	check(is_equal_approx(AIM.blend(AIM.blend(0.0,true,0.04),true,0.04),AIM.blend(0.0,true,0.08)),"time independent easing")
	check(AIM.camera_impulse("heavy",0.0,0.0)>AIM.camera_impulse("rifle",0.0,0.0),"distinct impulse")
	check(AIM.camera_impulse("pistol",0.0,1.0)<AIM.camera_impulse("pistol",0.0,0.0),"aim reduces kick")
	check(AIM.camera_impulse("heavy",AIM.MAX_KICK,0.0)<=AIM.MAX_KICK,"cap")
	check(is_zero_approx(AIM.recover(0.04,1.0)),"recovery")
	var rest: Vector3=Vector3(0.27,-0.30,-0.62)
	var offset: Vector3=AIM.aligned_offset(rest,0.15)
	check(is_zero_approx(rest.x+offset.x),"horizontal alignment")
	check(is_equal_approx(rest.y+offset.y+0.15,-0.045),"upper edge below crosshair")
	print("Aim 0.24 failures: ",failures)
	quit(1 if failures else 0)
