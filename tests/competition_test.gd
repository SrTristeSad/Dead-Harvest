extends SceneTree
const RULES = preload("res://game/rules.gd")
var failures := 0
func check(condition: bool, description: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: ", description)
func _initialize() -> void:
	var g = RULES.new()
	g.join("local")
	g.join("Neko")
	g.join("Ghost")
	g.mine("Neko",16)
	g.zombie("Ghost",1,12)
	check(g.leaderboard()[0].id=="Neko", "ranking sorts by score")
	check(g.players.local.iron==0, "peer reward is not local reward")
	check(g.upgrade("Neko","heavy"), "peer uses shared progression")
	check(g.boss_kill("Ghost"), "peer can hold legend")
	var expiry: float=g.legend_until
	check(g.hurt("Ghost",100,"Neko"), "peer elimination")
	check(g.holder=="Neko" and g.legend_until==expiry, "legend transfers between peers")
	check(g.leaderboard().size()==2, "dead peer absent from live ranking")
	check(g.hurt("Neko",100,"local"), "human eliminates peer")
	check(g.holder=="local" and g.legend_until==expiry, "human inherits same deadline")
	g.join("Neko")
	check(g.players.Neko.score==0 and g.players.Neko.weapon=="pistol", "respawn resets progress")
	check(g.hurt("local",100,"Neko") and g.holder=="Neko", "peer inherits from human")
	g.tick(expiry-g.time+0.01)
	check(g.holder=="" and not g.boss_alive, "event expires globally")
	g.tick(g.BOSS_RESPAWN)
	check(g.boss_alive, "boss returns")
	print("Competition failures: ", failures)
	quit(1 if failures else 0)
