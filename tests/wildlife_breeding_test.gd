extends SceneTree
const BREEDING = preload("res://game/wildlife_breeding.gd")
const STATE = preload("res://game/wildlife_state.gd")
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
	var bull: Dictionary=STATE.make_record(2,"Bull",false,Vector3(5,0,0))
	check(BREEDING.can_conceive(cow,bull,false,5.0,2,2),"healthy adult pair can reproduce")
	check(not BREEDING.can_conceive(cow,bull,true,5.0,2,3),"mother with dependent calf cannot reproduce")
	check(not BREEDING.can_conceive(cow,bull,false,11.0,2,2),"distant bull cannot reproduce")
	check(not BREEDING.can_conceive(cow,bull,false,5.0,BREEDING.MAX_CATTLE,15),"cattle cap")
	check(not BREEDING.can_conceive(cow,bull,false,5.0,2,BREEDING.MAX_LIVING),"total live cap")
	bull.infected=true
	check(not BREEDING.can_conceive(cow,bull,false,5.0,2,2),"infected bull cannot breed")
	bull.infected=false
	cow.gestation=60.0
	check(STATE.valid({"version":1,"next_id":3,"animals":[cow,bull]}),"pregnancy persisted")
	cow.gestation=181.0
	check(not STATE.valid({"version":1,"next_id":3,"animals":[cow,bull]}),"invalid gestation rejected")
	cow.gestation=0.0
	var calf: Dictionary=STATE.make_record(3,"Bull",false,Vector3(1,0,1),true,1)
	check(STATE.valid({"version":1,"next_id":4,"animals":[cow,bull,calf]}),"male calf record valid")
	var mother=ACTOR.new()
	root.add_child(mother)
	mother.set_physics_process(false)
	mother.model_id="Cow"
	mother.species="cow"
	mother.gestation=0.01
	mother.tick_breeding(200.0)
	check(mother.gestation==BREEDING.GESTATION_SECONDS,"gestation stops at readiness")
	mother.receive_damage(1,null,true)
	check(mother.gestation==0.0,"infection exposure cancels gestation")
	var young=ACTOR.new()
	root.add_child(young)
	young.set_physics_process(false)
	young.model_id="Bull"
	young.species="bull"
	young.juvenile=true
	young.body_height=0.75
	young.hp=15
	young.mother=mother
	young.mother_id=1
	mother.calf=young
	young.global_position=Vector3(2,0.375,3)
	young.tick_breeding(400.0)
	check(young.mature(STATE.height_for("Bull",false),STATE.max_health("Bull",false)),"calf matures in same actor")
	check(not young.juvenile and young.mother_id==0 and mother.calf==null,"maturity unlinks family")
	check(absf(young.global_position.y-young.body_height*0.5)<0.001,"feet remain grounded")
	check(young.hp==roundi(STATE.max_health("Bull",false)*0.5),"injury fraction retained")
	young.free()
	mother.free()
	print("Wildlife breeding failures: ",failures)
	quit(1 if failures else 0)
