extends SceneTree
const HANDS = preload("res://game/first_person_hands.gd")
var failures: int=0
func check(ok: bool, label: String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL: ",label)
func _initialize() -> void:
	for key in ["pistol","rifle","heavy","legendary"]:
		var rest: Vector3=HANDS.support_position(key,0.0,false)
		check(HANDS.support_position(key,0.0,true).is_equal_approx(rest),"reload starts at rest: "+key)
		check(HANDS.support_position(key,1.0,true).is_equal_approx(rest),"reload ends at rest: "+key)
		check(HANDS.support_position(key,0.30,true).distance_to(rest)>0.10,"support moves during reload: "+key)
		check(HANDS.support_position(key,0.5,false).is_equal_approx(rest),"interrupted reload returns to rest: "+key)
		for boundary in [0.30,0.67]:
			check(HANDS.support_position(key,boundary-0.0001,true).distance_to(HANDS.support_position(key,boundary+0.0001,true))<0.001,"continuous phase transition")
	var hands := HANDS.new()
	root.add_child(hands)
	hands.configure("pick_0",Vector3(0.0,-0.055,0.0))
	check(not hands.left_hand.visible and not hands.left_arm.visible,"one-hand tool pose")
	check(hands.right_hand.position.is_equal_approx(Vector3(0.0,-0.055,0.0)),"tool grip follows handle")
	hands.free()
	quit(1 if failures else 0)
