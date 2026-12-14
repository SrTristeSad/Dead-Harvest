extends SceneTree
const DAIRY = preload("res://game/wildlife_dairy.gd")
const STATE = preload("res://game/wildlife_state.gd")
const CARRY = preload("res://game/carry_slots.gd")
const ACTOR = preload("res://game/wildlife_actor.gd")
var failures: int=0

func check(ok: bool,label: String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL: ",label)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var cow: Dictionary=STATE.make_record(1,"Cow",false,Vector3.ZERO)
	var calf: Dictionary=STATE.make_record(2,"Cow",false,Vector3.ONE,true,1)
	var p: Dictionary={"alive":true,"carry_slots":[],"backpack":false}
	check(DAIRY.eligible(cow,calf),"healthy lactating cow")
	check(DAIRY.collect(p,cow,calf) and p.get("milk",0)==1,"one portion collected")
	check(not DAIRY.collect(p,cow,calf) and p.get("milk",0)==1,"cooldown prevents duplicate milk")
	check(STATE.valid({"version":1,"next_id":3,"animals":[cow,calf]}),"milk cooldown persisted")
	cow.milk_rest=0.0
	calf.infected=true
	check(not DAIRY.collect(p,cow,calf),"infected calf disallows collection")
	calf.infected=false
	cow.incubation=10.0
	check(not DAIRY.collect(p,cow,calf),"incubating cow disallows collection")
	cow.incubation=0.0
	var full: Dictionary={"alive":true,"carry_slots":[],"backpack":false,"wood":32,"stone":32}
	check(not DAIRY.collect(full,cow,calf) and cow.milk_rest==0.0,"full inventory does not waste milk")
	var animal=ACTOR.new()
	root.add_child(animal)
	animal.set_physics_process(false)
	animal.model_id="Cow"
	animal.milk_rest=120.0
	animal.tick_breeding(30.0)
	check(animal.milk_rest==90.0,"milk production advances with simulation")
	animal.receive_damage(1,null,true)
	check(animal.milk_rest==0.0,"infection cancels dairy cooldown")
	animal.free()
	var hunter: Dictionary={"alive":true,"carry_slots":[],"backpack":false,"hide":4}
	check(CARRY.next_pack_recipe(hunter)=={"wood":12},"original backpack recipe retained")
	check(CARRY.upgrade_pack(hunter,true) and CARRY.pack_tier(hunter)==1 and hunter.hide==0,"hide backpack consumes only hide and expands slots")
	check(not CARRY.upgrade_pack(hunter,true) and CARRY.pack_tier(hunter)==1,"failed upgrade preserves tier")
	hunter.hide=6
	hunter.iron=4
	check(CARRY.upgrade_pack(hunter,true) and CARRY.pack_tier(hunter)==2 and hunter.hide==0 and hunter.iron==0,"reinforced hide upgrade")
	print("Wildlife dairy and hide crafting failures: ",failures)
	quit(1 if failures else 0)
