extends SceneTree
const HANDS=preload("res://game/hand_slots.gd")
var failures: int=0

func check(ok: bool,label: String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL: ",label)

func _initialize() -> void:
	var p: Dictionary={"alive":true,"backpack":false,"carry_selected":0,"carry_slots":["item:1","stack:1"],"tools":[{"id":1,"kind":"axe","tier":1,"wear":7}],"carry_stacks":{"stack:1":{"kind":"wood","count":12}},"wood":12}
	var before: Dictionary=p.duplicate(true)
	check(HANDS.active_key(p)=="item:1","first slot active")
	check(HANDS.support_allowed(p,HANDS.active_key(p)),"axe allows support")
	check(HANDS.support_item(p).get("resource","")=="wood","second hand carries wood")
	check(p==before,"visual query never changes state")
	p.carry_selected=1
	check(HANDS.active_key(p)=="stack:1","second slot active")
	check(HANDS.support_item(p).get("kind","")=="axe_1","first hand now carries axe")
	p.wood=0
	p.carry_selected=0
	check(HANDS.support_item(p).is_empty(),"depleted stack hidden")
	p.carry_slots=["gun:pistol","item:1"]
	check(not HANDS.support_allowed(p,HANDS.active_key(p)),"gun reserves support")
	p.carry_slots=["item:2","item:1"]
	p.tools.append({"id":2,"kind":"rod","tier":0,"wear":0})
	check(not HANDS.support_allowed(p,HANDS.active_key(p)),"rod reserves support")
	p.carry_slots=["item:1","item:2"]
	check(HANDS.support_item(p).is_empty(),"inactive rod not rendered")
	p.backpack=true
	p.carry_slots.append("stack:1")
	p.carry_selected=2
	check(HANDS.support_item(p).is_empty(),"third quick slot has no support")
	p.carry_selected=0
	p.alive=false
	check(HANDS.support_item(p).is_empty() and not HANDS.support_allowed(p,HANDS.active_key(p)),"dead player has no support")
	check(HANDS.support_item({}).is_empty(),"empty player safe")
	print("Hand slots 0.44 failures: ",failures)
	quit(1 if failures else 0)
