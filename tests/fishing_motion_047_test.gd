extends SceneTree
const MOTION = preload("res://game/fishing_motion.gd")
const HOMESTEAD = preload("res://game/homestead.gd")
const HANDS = preload("res://game/first_person_hands.gd")

func _initialize() -> void:
	var rest := MOTION.sample(0.0,0.0,0.0,0.0,0.0)
	assert(rest.position==Vector3.ZERO and rest.rotation==Vector3.ZERO and rest.crank==Vector3.ZERO)
	var cast := MOTION.sample(MOTION.CAST_TIME*0.75,8.0,0.0,0.0,0.0)
	assert(cast.rotation.x>0.0 and cast.position.z<0.0)
	var forward := MOTION.sample(MOTION.CAST_TIME*0.25,8.0,0.0,0.0,0.0)
	assert(forward.rotation.x<0.0)
	var wait := MOTION.sample(0.0,5.0,0.0,0.0,0.0)
	assert(wait.rotation.x<0.0 and wait.crank==Vector3.ZERO)
	var bite := MOTION.sample(0.0,0.0,2.0,0.0,0.3)
	assert(bite.rotation.x<wait.rotation.x and bite.position.z<0.0)
	var reel := MOTION.sample(0.0,0.0,0.0,MOTION.REEL_TIME*0.5,0.0)
	assert(reel.rotation.x>0.0 and reel.crank.length()>0.0)
	var production := HOMESTEAD.new()
	production.fishing=5.0
	production.cast_left=0.4
	production.fishing_rod=42
	production.cancel_fishing()
	assert(production.fishing_rod==-1 and production.fishing_pose(0.0)==rest)
	var hands := HANDS.new()
	root.add_child(hands)
	hands.configure("rod_0",Vector3.ZERO)
	assert(hands.left_hand.visible and hands.left_arm.visible)
	var wrist: Vector3=hands.left_hand.position
	hands.apply_fishing_reel(reel.crank)
	assert(hands.left_hand.position.is_equal_approx(wrist+Vector3(0.0,0.0,0.045)))
	hands.apply_pose(0.0,false,0.0)
	assert(hands.left_hand.position.is_equal_approx(wrist))
	hands.free()
	print("fishing_motion_047 checks passed")
	quit()
