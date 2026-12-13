extends SceneTree
const POSE = preload("res://game/pose_buffer.gd")
var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",label)

func _initialize() -> void:
	var buffer = POSE.new()
	check(buffer.sample(0.0).is_empty(),"empty buffer")
	check(buffer.push(1.0,Vector3.ZERO,deg_to_rad(179.0),deg_to_rad(179.0),-1.0),"initial pose snaps")
	check(not buffer.push(1.1,Vector3(2,0,0),deg_to_rad(-179.0),deg_to_rad(-179.0),1.0),"normal update interpolates")
	var mid: Dictionary=buffer.sample(1.05)
	var middle_pos: Vector3 = mid.pos
	check(middle_pos.is_equal_approx(Vector3(1,0,0)),"position midpoint")
	check(absf(absf(mid.yaw)-PI)<0.01,"shortest yaw arc")
	check(absf(absf(mid.spin)-PI)<0.01,"shortest wheel arc")
	check(absf(mid.steer)<0.01,"steering midpoint")
	check(not buffer.push(1.05,Vector3(99,0,0),0.0),"reject old packet")
	check(buffer.latest().time==1.1,"latest remains unchanged")
	check(buffer.sample(9.0).pos==Vector3(2,0,0),"no extrapolation")
	check(buffer.push(1.2,Vector3(2.1,0,0),0.0,0.0,0.0,1),"respawn epoch snaps even nearby")
	check(buffer.samples.size()==1,"old history cleared")
	check(buffer.push(1.3,Vector3(40,0,0),0.0,0.0,0.0,1),"large teleport snaps")
	for i in range(20): buffer.push(2.0+0.1*i,Vector3(40,0,0),0.0,0.0,0.0,1)
	check(buffer.samples.size()==POSE.MAX_SAMPLES,"bounded history")
	print("Pose buffer failures: ",failures)
	quit(1 if failures else 0)
