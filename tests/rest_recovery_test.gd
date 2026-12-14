extends SceneTree
const REST=preload("res://game/rest_recovery.gd")

func _initialize() -> void:
	var needs:=Vector2(70,70)
	for kind in REST.INTERVALS:
		var period: float=REST.INTERVALS[kind]
		var first: Dictionary=REST.step(kind,50,100,needs,0.0,period-0.1)
		assert(first.hp==50 and not first.done and first.healed==0)
		var next: Dictionary=REST.step(kind,50,100,needs,first.credit,0.2)
		assert(next.hp==51 and next.healed==1 and next.credit>0.0)
		assert(next.needs.is_equal_approx(needs-Vector2(0.4,0.6)))
		var burst: Dictionary=REST.step(kind,98,100,needs,0.0,period*20.0)
		assert(burst.hp==100 and burst.done and burst.healed==2 and burst.credit==0.0)
		assert(burst.needs.is_equal_approx(needs-Vector2(0.8,1.2)))
		var starving: Dictionary=REST.step(kind,50,100,Vector2(20.2,100),0.0,100.0)
		assert(starving.hp==50 and starving.done and starving.needs==Vector2(20.2,100))
		var water: Dictionary=REST.step(kind,50,100,Vector2(70,21.3),0.0,100.0)
		assert(water.hp==52 and water.done and water.needs.y>=20.0)
		assert(not REST.available(kind,0,100,needs))
	assert(REST.step("table",50,100,needs,0.0,90.0).healed==0)
	assert(REST.staying(Vector3.ZERO,Vector3(0.2,0,0),Vector3(1,0,0)))
	assert(not REST.staying(Vector3.ZERO,Vector3(0.5,0,0),Vector3(1,0,0)))
	assert(not REST.staying(Vector3.ZERO,Vector3.ZERO,Vector3(4,0,0)))
	print("Rest recovery: per-furniture rates, needs conservation and movement limit")
	quit()
