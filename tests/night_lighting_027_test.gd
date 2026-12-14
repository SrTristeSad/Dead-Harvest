extends SceneTree
## godot --headless --path . --script tests/night_lighting_027_test.gd
const LIGHTS = preload("res://game/night_lighting.gd")
const PORTABLE = preload("res://game/portable_light.gd")
const PROP = preload("res://game/held_resource.gd")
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
	LIGHTS.apply_handheld_profile(spot,true)
	check(is_equal_approx(spot.spot_range,PORTABLE.REACH) and is_equal_approx(spot.spot_angle,PORTABLE.ANGLE),"handheld longer and focused beam")
	check(not spot.visible,"profile does not turn on a switched-off light")
	LIGHTS.apply_handheld_profile(spot,false)
	check(is_equal_approx(spot.spot_range,26.0) and is_equal_approx(spot.spot_angle,28.0),"legacy profile restored after switching")
	var pack: Dictionary={"alive":true,"backpack":true,"carry_slots":[],"iron":4,"copper":2,"hide":1}
	check(PORTABLE.craft(pack,false).contains("bancada") and pack.iron==4,"bench required without charging")
	check(PORTABLE.craft(pack,true).contains("inventário") and int(pack.get(PORTABLE.ID,0))==1,"physical flashlight crafted")
	check(pack.iron==0 and pack.copper==0 and pack.hide==0,"recipe costs paid exactly once")
	var slot: int=-1
	for i in range(pack.carry_slots.size()):
		if PORTABLE.CARRY.stack(pack,pack.carry_slots[i]).get("kind","")==PORTABLE.ID: slot=i
	check(slot>=0,"flashlight occupies physical inventory slot")
	if slot>=0:
		PORTABLE.CARRY.swap(pack,slot,0)
		pack.carry_selected=0
		check(PORTABLE.ready(pack,PORTABLE.ID) and not PORTABLE.ready(pack,PORTABLE.ID,true),"only usable while held and free to explore")
		pack.carry_selected=1
		check(not PORTABLE.ready(pack,PORTABLE.ID),"stale held resource cannot grant stronger beam")
	var full: Dictionary={"alive":true,"backpack":false,"carry_slots":[],"iron":32,"copper":32,"hide":16}
	PORTABLE.CARRY.sync(full)
	check(PORTABLE.craft(full,true,func(_items: Dictionary): return false).contains("Sem espaço"),"blocked output does not consume inputs")
	check(full.iron==32 and full.copper==32 and full.hide==16,"failed crafting preserves materials")
	var dropped: Array[Dictionary]=[]
	check(PORTABLE.craft(full,true,func(items: Dictionary):
		dropped.append(items)
		return true).contains("chão"),"full inventory produces physical drop")
	check(dropped==[{"hand_lantern":1}] and full.iron==28 and full.copper==30 and full.hide==15,"ground output conserves costs")
	var prop:=PROP.new()
	root.add_child(prop)
	prop.configure(PORTABLE.ID)
	check(prop.get_child_count()>0,"original flashlight art imported")
	for mesh in prop.get_children():
		check(mesh is MeshInstance3D and mesh.get_meta("source_model","")=="res://assets/survival/Torch.fbx","original source geometry and material")
	check(prop.find_children("*","Light3D",true,false).is_empty(),"preview and loot never emit light")
	prop.free()
	for n in nodes: n.free()
	print("Night lighting 0.27 failures: ",failures)
	quit(1 if failures else 0)
