extends SceneTree
const RULES = preload("res://game/rules.gd")
var failures := 0
func check(condition: bool, description: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: ", description)
func _initialize() -> void:
	var g = RULES.new()
	var a: Dictionary = g.join("a")
	var b: Dictionary = g.join("b")
	check(a.clip == 12 and a.ammo == 24, "initial inventory")
	check(not g.craft("a"), "insufficient iron")
	check(g.mine("a",16) and a.level == 2, "mining and level")
	check(g.craft("a") and a.iron == 11 and a.ammo == 48, "crafting")
	check(g.upgrade("a","rifle") and not g.upgrade("a","heavy"), "exclusive upgrade")
	check(g.fire("a") == 25 and g.fire("a") == 0, "fire and cooldown")
	check(g.reload("a"), "reload starts")
	g.tick(1.2)
	check(a.clip == 24 and a.ammo == 23, "reload completes")
	check(g.zombie("a",1,12), "zombie reward")
	g.hurt("a",40)
	check(g.eat("a") and a.hp == 85, "food heals")
	check(g.boss_kill("a") and not g.boss_kill("b"), "unique legend")
	var expiry: float = g.legend_until
	check(g.hurt("a",100,"b") and g.holder == "b" and g.legend_until == expiry, "transfer without timer reset")
	for i in range(40):
		check(g.fire("b") == 65, "legendary shot")
		g.tick(0.13)
	check(b.legend_clip == 0 and g.reload("b"), "legendary reload")
	g.tick(1.2)
	check(b.legend_clip == 40 and b.ammo == 24, "infinite reserve")
	g.tick(expiry - g.time + 0.001)
	check(g.holder == "" and not g.boss_alive and g.active("b") == "pistol" and b.clip == 12, "expiry restores ordinary clip")
	g.tick(g.BOSS_RESPAWN)
	check(g.boss_alive, "boss respawn")
	check(g.boss_kill("b") and g.hurt("b",100) and g.holder == "", "death without killer")
	g.join("b")
	check(g.players.b.level == 1 and g.players.b.iron == 0, "fresh respawn")
	print("Failures: ", failures)
	quit(1 if failures else 0)
