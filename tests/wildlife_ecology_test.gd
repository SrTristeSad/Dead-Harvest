extends SceneTree
const ECOLOGY = preload("res://game/wildlife_ecology.gd")
const ACTOR = preload("res://game/wildlife_actor.gd")
const STATE = preload("res://game/wildlife_state.gd")
var failures: int=0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL: ",label)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	check(ECOLOGY.relation("wolf",false,false,"deer",false,false)==ECOLOGY.Relation.PREY,"wolf hunts deer")
	check(ECOLOGY.relation("wolf",false,false,"cow",false,true)==ECOLOGY.Relation.PREY,"wolf hunts calf")
	check(ECOLOGY.relation("wolf",false,false,"cow",false,false)==ECOLOGY.Relation.NEUTRAL,"adult cow is not routine prey")
	check(ECOLOGY.relation("wolf",false,false,"deer",false,false,true)==ECOLOGY.Relation.NEUTRAL,"sated wolf stops hunting")
	check(ECOLOGY.relation("deer",false,false,"wolf",false,false)==ECOLOGY.Relation.THREAT,"deer fears predator")
	check(ECOLOGY.relation("cow",false,true,"wolf",false,false)==ECOLOGY.Relation.THREAT,"calf fears predator")
	check(ECOLOGY.relation("horse",false,false,"cow",false,false)==ECOLOGY.Relation.NEUTRAL,"healthy herbivores coexist")
	check(ECOLOGY.relation("horse",true,false,"cow",false,false)==ECOLOGY.Relation.PREY,"infected horse hunts healthy cow")
	check(ECOLOGY.relation("horse",true,false,"cow",true,false)==ECOLOGY.Relation.NEUTRAL,"infected animals ignore each other")
	var animal=ACTOR.new()
	root.add_child(animal)
	animal.set_physics_process(false)
	animal.model_id="Cow"
	animal.species="cow"
	animal.wildlife_id=1
	animal.receive_damage(1,null,true)
	check(animal.incubation_left==ECOLOGY.INCUBATION_SECONDS and not animal.infected,"bite begins incubation")
	animal.tick_ecology(10.0)
	animal.receive_damage(1,null,true)
	check(animal.incubation_left==ECOLOGY.INCUBATION_SECONDS-10.0,"repeated bites do not reset incubation")
	var snapshot: Dictionary={"version":1,"next_id":2,"animals":[animal.save_record()]}
	check(STATE.valid(snapshot),"incubating animal can be saved")
	animal.tick_ecology(30.0)
	check(animal.infected and animal.incubation_left==0.0,"incubation completes")
	check(STATE.valid({"version":1,"next_id":2,"animals":[animal.save_record()]}),"converted animal can be saved")
	animal.free()
	var doomed=ACTOR.new()
	root.add_child(doomed)
	doomed.set_physics_process(false)
	doomed.receive_damage(100,null,true)
	check(doomed.dead and doomed.infected and doomed.harvest_remaining.is_empty(),"fatal infected bite contaminates corpse")
	doomed.free()
	print("Wildlife ecology failures: ",failures)
	quit(1 if failures else 0)
