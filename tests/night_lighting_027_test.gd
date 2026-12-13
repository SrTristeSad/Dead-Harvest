extends SceneTree
## godot --headless --path . --script tests/night_lighting_027_test.gd
const LIGHTS = preload("res://game/night_lighting.gd")
var failures := 0

func check(ok: bool, description: String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL: ",description)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	check(not LIGHTS.headlights_on(0.0,true),"day: no headlights")
	check(LIGHTS.headlights_on(300.0,true),"18:00 occupied: headlights")
	check(not LIGHTS.headlights_on(300.0,false),"parked: no headlights")
	check(LIGHTS.headlights_on(480.0,true),"midnight headlights")
	check(not LIGHTS.headlights_on(660.0,true),"06:00 headlights off")
	check(LIGHTS.flashlight_on(true,false),"walking with flashlight enabled")
	check(not LIGHTS.flashlight_on(true,true),"driving suppresses flashlight")
	check(not LIGHTS.flashlight_on(false,false),"manual off")
	var nodes: Array=[]
	for distance in [45.0,12.0,2.0,18.0]:
		var n:=Node3D.new()
		root.add_child(n)
		n.position.x=distance
		nodes.append(n)
	var selected:=LIGHTS.nearby(nodes,Vector3.ZERO,2)
	check(selected.size()==2 and selected[0]==nodes[2] and selected[1]==nodes[1],"nearest two lights only")
	var spot:=LIGHTS.spotlight(nodes[0],Vector3(0,0,1),30.0,29.0,2.0,Color.WHITE)
	check(not spot.visible and spot.spot_range==30.0,"spot starts off with correct range")
	for n in nodes: n.free()
	print("Night lighting 0.27 failures: ",failures)
	quit(1 if failures else 0)
