extends SceneTree
const PEN = preload("res://game/wildlife_pen.gd")
const HUSBANDRY = preload("res://game/wildlife_husbandry.gd")
const STATE = preload("res://game/wildlife_state.gd")
const CARRY = preload("res://game/carry_slots.gd")
const BUILD = preload("res://game/build_layout.gd")
var failures: int=0

func check(ok: bool,label: String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL: ",label)

func _initialize() -> void:
	var pen=PEN.new()
	for turn in range(4):
		pen.edges[BUILD.edge(Vector2i.ZERO,turn)]=6 if turn==0 else 5
	check(pen.region(Vector2i.ZERO).size()==1,"one-cell fenced pen")
	check(pen.region(Vector2i(0,-1)).is_empty(),"outside is not enclosed")
	pen.edges.erase(BUILD.edge(Vector2i.ZERO,0))
	pen.cache.clear()
	check(pen.region(Vector2i.ZERO).is_empty(),"opened gate releases enclosure")
	pen.edges[BUILD.edge(Vector2i.ZERO,0)]=6
	pen.cache.clear()
	check(pen.region(Vector2i.ZERO).size()==1,"closing gate restores enclosure")
	check(not PEN.closed_edge(6,true) and PEN.closed_edge(6,false),"gate state respected")
	check(not PEN.closed_edge(BUILD.DOOR,false,true),"moving door not closed")
	check(not PEN.closed_edge(1,false),"open entrance cannot enclose animals")
	var cow: Dictionary=STATE.make_record(1,"Cow",false,Vector3.ZERO)
	var p: Dictionary={"alive":true,"backpack":false,"carry_slots":[],"greens":3}
	CARRY.sync(p)
	p.carry_selected=0
	check(CARRY.selected_stack_kind(p)=="greens","vegetables selected")
	check(HUSBANDRY.feed(p,cow,"greens") and cow.trust==1 and p.greens==2,"feed consumes one vegetable")
	check(not HUSBANDRY.feed(p,cow,"greens") and p.greens==2,"cooldown prevents spam")
	cow.feed_rest=0.0
	check(HUSBANDRY.feed(p,cow,"greens"),"second feed")
	cow.feed_rest=0.0
	check(HUSBANDRY.feed(p,cow,"greens") and HUSBANDRY.tame(cow),"third feed tames")
	check(STATE.valid({"version":1,"next_id":2,"animals":[cow]}),"trust and feeding cooldown saved")
	cow.feed_rest=0.0
	check(not HUSBANDRY.feed(p,cow,"greens"),"cannot feed nonexistent vegetables")
	var sick: Dictionary=STATE.make_record(2,"Bull",true,Vector3.ZERO)
	check(not HUSBANDRY.eligible(sick),"infected bull not tameable")
	var calf: Dictionary=STATE.make_record(3,"Cow",false,Vector3.ZERO,true,1)
	check(not HUSBANDRY.eligible(calf),"calf follows mother rather than fed commands")
	cow.trust=4
	check(not STATE.valid({"version":1,"next_id":2,"animals":[cow]}),"invalid trust rejected")
	print("Wildlife husbandry failures: ",failures)
	quit(1 if failures else 0)
