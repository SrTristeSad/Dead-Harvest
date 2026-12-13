extends SceneTree
const FX = preload("res://game/combat_fx.gd")
var failures := 0
func check(ok: bool, label: String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL: ",label)
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var world = load("res://game/main.tscn").instantiate()
	root.add_child(world)
	world.make_hud()
	world.rules.join("local")
	world.make_player()
	world.player.set_physics_process(false)
	world.player.global_position=Vector3(0,1,5)
	world.rules.mine("local",150)
	world.refresh()
	check(world.evolution_options.size()==2 and world.evolution_panel.visible,"two choice cards")
	world.rules.upgrade("local","rifle")
	world.rules.upgrade("local","miner")
	world.refresh()
	check(world.evolution_history.visible and "Minerador" in world.evolution_history.text,"selected perk history")
	var fx=FX.new()
	root.add_child(fx)
	fx.configure(Vector3.ZERO,Vector3.FORWARD,Vector3.BACK,true,true,true,false,true)
	check(fx.chips.size()==7,"mining fragments")
	await create_timer(0.5).timeout
	check(not is_instance_valid(fx),"mining fragments cleaned up")
	print("World 0.14 failures: ",failures)
	quit(1 if failures else 0)
