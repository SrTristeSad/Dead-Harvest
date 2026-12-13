extends SceneTree
const INTERIORS = preload("res://game/site_interiors.gd")
const SITES = preload("res://game/settlement.gd")
const TERRAIN = preload("res://game/terrain.gd")

func _initialize() -> void:
	var room := Rect2(-2.75,-2.35,5.5,4.7)
	var aisle := Rect2(-1.0,-2.35,2.0,4.7)
	for id in range(9):
		var furniture := INTERIORS.furniture(id)
		assert((not furniture.is_empty())==(id in INTERIORS.CABINS))
		var prior: Array[Rect2]=[]
		for item in furniture:
			var rect := INTERIORS.footprint(item)
			assert(room.encloses(rect) and not aisle.intersects(rect))
			assert(is_equal_approx(float(item.at.y),0.08) and item.size.y<2.8)
			assert(ResourceLoader.exists(INTERIORS.ASSET_ROOT+str(item.asset)))
			if not str(item.prop).is_empty(): assert(ResourceLoader.exists(INTERIORS.PROP_ROOT+str(item.prop)))
			for other in prior: assert(not rect.intersects(other))
			prior.append(rect)
	var terrain := TERRAIN.new()
	terrain.generate(64,false)
	assert(SITES.choose_sites(terrain,64,5)==SITES.choose_sites(terrain,64,6))
	assert(SITES.site_limit(6)==9)
	print("Site interiors 0.64 checks passed")
	quit()
