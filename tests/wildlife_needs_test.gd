extends SceneTree
const NEEDS = preload("res://game/wildlife_needs.gd")
const STATE = preload("res://game/wildlife_state.gd")
const ACTOR = preload("res://game/wildlife_actor.gd")
const BREEDING = preload("res://game/wildlife_breeding.gd")
const DAIRY = preload("res://game/wildlife_dairy.gd")
const FURNITURE = preload("res://game/furniture.gd")
var failures: int=0

func check(ok: bool,label: String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL: ",label)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	check(is_equal_approx(NEEDS.level(100.0,100.0,true,false),90.0),"confined hunger")
	check(is_equal_approx(NEEDS.level(100.0,100.0,true,true),85.0),"confined thirst")
	check(NEEDS.level(50.0,100.0,false,true)==100.0,"wild nutrition recovers")
	var stock: Dictionary={"carrot":2}
	check(NEEDS.consume("trough_feed",stock) and stock.carrot==1,"one portion used")
	check(not NEEDS.consume("trough_water",stock),"food cannot supply water")
	var tank: Dictionary={}
	var fraction: float=NEEDS.rain_fill(tank,0.0,1.0,12.5,true)
	check(tank.get("water",0)==1 and is_zero_approx(fraction),"rain adds water")
	NEEDS.rain_fill(tank,0.0,1.0,100.0,false)
	check(tank.water==1,"roof blocks collection")
	NEEDS.rain_fill(tank,0.0,1.0,1000.0,true)
	check(tank.water==NEEDS.CAPACITY,"rain respects capacity")
	var cow: Dictionary=STATE.make_record(1,"Cow",false,Vector3.ZERO)
	var bull: Dictionary=STATE.make_record(2,"Bull",false,Vector3.ONE)
	var calf: Dictionary=STATE.make_record(3,"Cow",false,Vector3.ONE,true,1)
	cow.hydration=10.0
	check(not BREEDING.can_conceive(cow,bull,false,2.0,3,3),"dehydration prevents breeding")
	check(not DAIRY.eligible(cow,calf),"dehydration prevents milking")
	check(STATE.valid({"version":1,"next_id":4,"animals":[cow,bull,calf]}),"needs persisted")
	cow.hydration=-1.0
	check(not STATE.valid({"version":1,"next_id":4,"animals":[cow,bull,calf]}),"invalid need rejected")
	var animal=ACTOR.new()
	root.add_child(animal)
	animal.set_physics_process(false)
	animal.model_id="Cow"
	animal.pen_cells={Vector2i.ZERO:true}
	animal.hydration=0.0
	animal.gestation=50.0
	animal.tick_breeding(10.0)
	check(animal.gestation==50.0,"dehydration pauses gestation")
	var hp_before: int=animal.hp
	animal.tick_needs(25.0)
	check(animal.hp==hp_before-2,"prolonged deprivation damages animal")
	animal.free()
	var pack: Dictionary={"alive":true,"water":2}
	var water: Dictionary={}
	check(FURNITURE.transfer(pack,water,"water",1,true,NEEDS.CAPACITY)==1 and pack.water==1 and water.water==1,"water deposit conserves resource")
	check(FURNITURE.recipe_cost("trough_feed")=={"wood":8},"feeder recipe")
	check(FURNITURE.recipe_cost("trough_water")=={"wood":6,"iron":2},"water trough recipe")
	var collector: Dictionary={}
	var partial: float=NEEDS.rain_fill(collector,0.0,1.0,2.0,true,FURNITURE.RAIN_COLLECTOR_CAPACITY,FURNITURE.RAIN_COLLECTOR_RATE)
	check(is_equal_approx(partial,0.5) and collector.is_empty(),"collector keeps fractional rainfall")
	partial=NEEDS.rain_fill(collector,partial,1.0,2.0,false,36,0.25)
	check(is_equal_approx(partial,0.5),"roof blocks rain collector")
	partial=NEEDS.rain_fill(collector,partial,1.0,2.0,true,36,0.25)
	check(collector.water==1 and is_zero_approx(partial),"collector adds untreated water")
	NEEDS.rain_fill(collector,partial,1.0,1000.0,true,36,0.25)
	check(collector.water==36 and not collector.has("clean_water"),"collector capacity and water quality")
	var supplies: Dictionary={"alive":true,"wood":8,"iron":4,"cloth":2,"backpack":true,"carry_slots":[]}
	FURNITURE.CARRY.sync(supplies)
	check(FURNITURE.craft_item(supplies,"rain_collector").contains("inventário") and supplies.furniture_rain_collector==1,"collector recipe")
	print("Wildlife nutrition failures: ",failures)
	quit(1 if failures else 0)
