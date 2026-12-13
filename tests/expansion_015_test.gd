extends SceneTree
const RULES = preload("res://game/rules.gd")
const FX = preload("res://game/combat_fx.gd")
var failures := 0
func check(ok: bool, label: String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL: ",label)
func _initialize() -> void:
	call_deferred("run")
func reach_five(g, id: String) -> void:
	for perk in ["rifle","miner","supplier","armor"]:
		check(g.upgrade(id,perk),"earlier perk: "+perk)
func run() -> void:
	var g = RULES.new()
	var a: Dictionary = g.join("a")
	g.mine("a",360)
	check(a.level==7,"level 7 threshold")
	check(not g.upgrade("a","prospector"),"future choice rejected")
	reach_five(g,"a")
	check(g.next_evolution("a")==["recycler","hunter"],"level 6 choices")
	check(g.upgrade("a","recycler") and not g.upgrade("a","hunter"),"exclusive level 6")
	var iron: int=a.iron
	check(g.craft("a") and a.iron==iron-6,"discounted rifle ammo")
	check(g.upgrade("a","prospector") and g.next_evolution("a").is_empty(),"level 7 choice")
	check(g.mining_amount("a")==8,"prospector stacks with miner")
	var b: Dictionary=g.join("b")
	g.mine("b",360)
	reach_five(g,"b")
	check(g.upgrade("b","hunter") and g.zombie("b",1,12) and b.food==2,"hunter food reward")
	check(g.upgrade("b","field_medic"),"level seven healing perk")
	b.hp=10
	check(g.eat("b") and b.hp==50,"healing perk gives 40 HP")
	var world=load("res://game/main.tscn").instantiate()
	root.add_child(world)
	world.rules=g
	world.spawn_iron(Vector3(10,0,0))
	var ore: Node3D=world.deposits[0]
	for i in range(20): check(world.collect_iron("b",ore),"permanent deposit")
	check(world.deposits.size()==1 and not ore.is_queued_for_deletion(),"deposit survives")
	g.hurt("b",500)
	g.join("b")
	check(not g.has_perk("b","field_medic") and g.next_evolution("b").is_empty(),"death resets new perks")
	for name in FX.SOUNDS:
		check(FX.SOUNDS[name].get_length()>0.05,"audio imported: "+name)
	print("Expansion 0.15 failures: ",failures)
	quit(1 if failures else 0)
