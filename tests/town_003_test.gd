extends SceneTree
## This historical town test now checks the supported offline settlement model.
## Live shops and the central town were replaced by abandoned exploration sites.
const TERRAIN = preload("res://game/terrain.gd")
const SETTLEMENT = preload("res://game/settlement.gd")

func _initialize() -> void:
	for seed_value in range(12):
		var terrain := TERRAIN.new()
		terrain.generate(seed_value,false)
		var legacy := SETTLEMENT.choose_sites(terrain,seed_value,SETTLEMENT.LEGACY_LAYOUT)
		var current := SETTLEMENT.choose_sites(terrain,seed_value,SETTLEMENT.RESIDENTIAL_LAYOUT)
		if legacy.size()>3 or current.size()>SETTLEMENT.site_limit(SETTLEMENT.RESIDENTIAL_LAYOUT):
			printerr("FAIL: settlement count for seed ",seed_value)
			quit(1)
			return
		for i in range(current.size()):
			var site: Dictionary=current[i]
			var at: Vector3=site.at
			var area: Rect2=site.area
			if int(site.id)!=i or not terrain.flat_area(area) or not terrain.dry_area(Vector2(at.x,at.z),7.0):
				printerr("FAIL: invalid site for seed ",seed_value)
				quit(1)
				return
		if current!=SETTLEMENT.choose_sites(terrain,seed_value,SETTLEMENT.RESIDENTIAL_LAYOUT):
			printerr("FAIL: nondeterministic settlement for seed ",seed_value)
			quit(1)
			return
	print("Offline settlement placement checks passed")
	quit()
