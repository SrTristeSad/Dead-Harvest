extends SceneTree
const POWER=preload("res://game/power.gd")
const BUILD=preload("res://game/build_layout.gd")
const FURNITURE=preload("res://game/furniture.gd")

func _initialize() -> void:
	var pack: Dictionary={"alive":true,"iron":4,"copper":2}
	assert(not POWER.pay_device(pack,"sprinkler"))
	assert(pack.iron==4 and pack.copper==2)
	pack.copper=3
	assert(POWER.pay_device(pack,"sprinkler"))
	assert(pack.iron==0 and pack.copper==0)
	var generator: Dictionary={"kind":"generator","at":Vector3.ZERO,"fuel_left":3.0}
	var sprinkler: Dictionary={"kind":"sprinkler","at":Vector3(3,0,0),"enabled":true}
	var second: Dictionary={"kind":"sprinkler","at":Vector3(4,0,0),"enabled":true}
	var devices: Array=[generator,sprinkler,second]
	assert(POWER.is_powered(sprinkler,devices))
	assert(is_equal_approx(POWER.irrigation_bonus(Vector3(5,0,0),devices,2.0),1.0))
	assert(is_equal_approx(POWER.irrigation_bonus(Vector3(5,0,0),devices,5.0),1.5))
	assert(POWER.irrigation_bonus(Vector3(10,0,0),devices,1.0)==0.0)
	sprinkler.enabled=false
	second.enabled=false
	assert(POWER.irrigation_bonus(Vector3(5,0,0),devices,1.0)==0.0)
	sprinkler.enabled=true
	second.enabled=true
	POWER.advance(devices,3.0)
	assert(not POWER.is_powered(sprinkler,devices))
	assert(POWER.irrigation_bonus(Vector3(5,0,0),devices,1.0)==0.0)
	assert(BUILD.valid(Vector2i.ZERO,8,0,0) and not BUILD.valid(Vector2i.ZERO,8,0,1))
	assert(BUILD.key(Vector2i.ZERO,8,0)==BUILD.key(Vector2i.ZERO,7,0))
	assert(BUILD.HEALTH[8]==200 and BUILD.COSTS[8]==10 and not BUILD.parts(8).is_empty())
	assert(POWER.fence_contact(Vector3(1.8,0.9,0.61)))
	assert(not POWER.fence_contact(Vector3(0,0.9,2.0)))
	assert(not POWER.fence_contact(Vector3(0,4.0,0)))
	var furniture=FURNITURE.new()
	furniture.pieces.append({"kind":"sprinkler","at":Vector3.ONE,"stock":{},"smelt_left":0.0,"smelt_output":0,"enabled":false})
	var saved: Dictionary=furniture.record()
	assert(saved.pieces[0][0]=="sprinkler" and not saved.pieces[0][7])
	print("Automation 0.14 checks passed")
	quit()
