extends SceneTree
## Real physics rays and physical workbench access, without a generated map or saves.
var failures: int = 0
var world

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", label)

func _initialize() -> void:
	call_deferred("run")

func place_resource(kind: String, at: Vector3, capacity: int) -> Dictionary:
	var node := Node3D.new()
	world.add_child(node)
	node.position = at
	var body: StaticBody3D = world.collider(node, Vector3.ZERO, Vector3.ONE)
	world.register_resource(kind, node, body, at, capacity)
	return {"node":node, "key":world.resource_key(kind, at)}

func run() -> void:
	world = load("res://game/main.tscn").instantiate()
	root.add_child(world)
	current_scene = world
	world.set_physics_process(false)
	world.rules.survival_mode = true
	var state: Dictionary = world.rules.join("local")
	world.survival = world.SURVIVAL.new()
	world.survival.world = world
	world.add_child(world.survival)
	world.make_hud()
	world.make_player()
	world.player.set_physics_process(false)
	world.player.position = Vector3(0,20,0)
	world.refresh()
	var origin: Vector3 = world.player.global_position

	world.rules.equip_tool_kind("local","pick")
	var stone: Dictionary = place_resource("stone", origin + Vector3(0,0,-2), 1)
	await physics_frame
	await physics_frame
	var event: Dictionary = world.resolve_attack("local", world.player, origin, Vector3.FORWARD, true)
	check(event.get("impact_material", "") == "stone", "last stone hit retains surface material")
	check(event.get("stone_gain", 0) == 1 and event.get("resource_left", -1) == 0, "last hit grants only remaining stone")
	check(not world.resource_nodes.has(stone.key), "exhausted resource is removed")
	check(world.dormant_resources.has(stone.key), "exhausted resource still enters regrowth")
	await physics_frame
	await physics_frame

	var tree: Dictionary = place_resource("wood", origin + Vector3(0,0,-2), 36)
	state.owned_weapons = ["pistol"]
	state.weapon = "pistol"
	state.clip = 12
	await physics_frame
	await physics_frame
	var wood_before: int = int(state.wood)
	event = world.resolve_attack("local", world.player, origin, Vector3.FORWARD, true)
	check(event.get("wrong_tool", "") == "wood" and int(state.wood) == wood_before and world.resource_left(tree.key) == 36, "pickaxe cannot harvest a tree")
	event = world.resolve_attack("local", world.player, origin, Vector3.FORWARD, false)
	check(event.get("impact_material", "") == "wood" and event.get("contact", false), "bullet identifies tree surface")
	check(not event.get("hit", true) and int(state.wood) == wood_before and world.resource_left(tree.key) == 36, "bullet impact does not harvest wood")
	check(int(state.clip) == 11, "one successful shot consumes one bullet")
	world.rules.tick(0.5)
	state.clip = 0
	event = world.resolve_attack("local", world.player, origin, Vector3.FORWARD, false)
	check(event.is_empty(), "empty gun produces no attack event")
	tree.node.queue_free()
	world.resource_nodes.erase(tree.key)
	await physics_frame
	await physics_frame

	var copper: Dictionary = place_resource("copper", origin + Vector3(0,0,-2), 24)
	state.tool_tier = 0
	await physics_frame
	await physics_frame
	event = world.resolve_attack("local", world.player, origin, Vector3.FORWARD, true)
	check(event.get("impact_material", "") == "copper" and event.get("requires_stone", false), "insufficient tool still identifies copper")
	check(not event.get("hit", true) and int(state.raw_copper) == 0 and world.resource_left(copper.key) == 24, "impact feedback does not bypass tool requirement")
	copper.node.queue_free()
	world.resource_nodes.erase(copper.key)
	await physics_frame
	await physics_frame

	world.spawn_mob(origin + Vector3(0,0,-2), false, "common")
	var mob = world.mobs.back()
	mob.set_physics_process(false)
	await physics_frame
	await physics_frame
	var hp_before: int = int(mob.hp)
	var damage: int = world.rules.tool_damage("local")
	event = world.resolve_attack("local", world.player, origin, Vector3.FORWARD, true)
	check(event.get("impact_material", "") == "flesh" and event.get("hit", false), "actor contact has character feedback")
	check(int(mob.hp) == hp_before - damage, "feedback preserves tool damage")
	check(float(mob.stagger) > 0.0, "existing zombie hit reaction remains active")
	mob.queue_free()
	world.mobs.clear()
	await physics_frame
	await physics_frame

	# Exercise the same menu callbacks as gameplay, not only the rules' bench flag.
	state.iron = 15
	state.ammo = 0
	world.survival.open_market(true, true)
	check(not world.survival.market_open, "bench menu refuses missing physical bench")
	world.survival.open_market(true, false)
	world.survival.trade("ammo")
	check(int(state.ammo) == 0 and int(state.iron) == 15, "basic crafting cannot make ammunition")
	world.survival.close_market()
	world.survival.furniture.add_piece("bench", origin + Vector3(2,0,0))
	world.survival.open_market(true, true)
	check(world.survival.bench_access(), "nearby physical bench enables its menu")
	world.survival.trade("ammo")
	check(int(state.ammo) == 24 and int(state.iron) == 10, "bench produces one paid batch")
	world.player.position += Vector3(8,0,0)
	world.survival.trade("ammo")
	check(int(state.ammo) == 24 and int(state.iron) == 10, "moving away blocks stale crafting callback")
	world.player.position = origin
	world.survival.furniture.pieces[0].node.queue_free()
	world.survival.trade("ammo")
	check(int(state.ammo) == 24 and int(state.iron) == 10, "removed bench blocks stale crafting callback")
	world.survival.close_market()
	world.queue_free()
	await process_frame
	await process_frame
	print("Combat world 0.26 failures: ", failures)
	quit(1 if failures else 0)
