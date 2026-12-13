extends SceneTree
const TERRAIN=preload("res://game/terrain.gd")
const SETTLEMENT=preload("res://game/settlement.gd")
func _initialize() -> void:
	for value in range(32):
		var terrain=TERRAIN.new()
		terrain.generate(value,true)
		if not terrain.flat_area(SETTLEMENT.TOWN):
			push_error("Town must be flat: seed %d" % value)
			quit(1)
			return
		for shop in SETTLEMENT.SHOPS:
			if not SETTLEMENT.TOWN.has_point(Vector2(shop.at.x,shop.at.z)):
				push_error("Shop outside town")
				quit(1)
				return
	print("Town placement checks passed")
	quit()
