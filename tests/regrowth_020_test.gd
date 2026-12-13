extends SceneTree
const REGROWTH = preload("res://game/resource_regrowth.gd")

func _initialize() -> void:
	var at := Vector3(10.5,2.0,-12.25)
	var shape := {"height":4.5,"pine":true}
	var tree := REGROWTH.record("wood",at,shape,100.0)
	assert(tree.ready==820.0)
	assert(not REGROWTH.due(tree,819.99))
	assert(REGROWTH.due(tree,820.0))
	shape.height=9.0
	assert(tree.shape.height==4.5)
	assert(REGROWTH.record("stone",at,{},100.0).ready==1540.0)
	for kind in ["ore","coal","copper"]:
		assert(REGROWTH.record(kind,at,{},100.0).ready==2260.0)
	var planted := REGROWTH.record("wood",at,shape,100.0,true)
	assert(planted.ready==460.0)
	assert(not REGROWTH.due(planted,459.0))
	assert(REGROWTH.due(planted.duplicate(true),460.0))
	assert(REGROWTH.point_from_key("ore:10500:-12250")==Vector3(10.5,0,-12.25))
	assert(REGROWTH.point_from_key("ore:bad:1")==Vector3.INF)
	assert(REGROWTH.point_from_key("unknown:1:2")==Vector3.INF)
	print("Resource regrowth 0.20 checks passed")
	quit()
