extends SceneTree
const INTERIORS = preload("res://game/site_interiors.gd")
const SITES = preload("res://game/settlement.gd")
const TERRAIN = preload("res://game/terrain.gd")
const ATMOSPHERE=preload("res://game/site_atmosphere.gd")
const STOCK=preload("res://game/fixture_stock.gd")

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
	# Deterministic decorative traces must never overlap the reserved
	# envelopes of fixtures, cache positions, entrance or wardrobe.
	for id in range(13):
		var items: Array[Dictionary]=SITES.interior_items(id,8)
		var caches: Array[Dictionary]=SITES.cache_plan(id,8)
		var marks: Array[Dictionary]=ATMOSPHERE.plan(id,8,64,items,caches)
		assert(marks==ATMOSPHERE.plan(id,8,64,items,caches))
		assert(ATMOSPHERE.plan(id,1,64,items,caches).is_empty())
		if not ATMOSPHERE.PROFILES.has(id):
			assert(marks.is_empty())
			continue
		assert(marks.size()>=3 and marks.size()<=ATMOSPHERE.LIMIT)
		var reserved: Array[Rect2]=ATMOSPHERE.reserved(id,items,caches)
		for mark in marks:
			assert(mark.kind in ATMOSPHERE.PROFILES[id] and mark.at.is_finite())
			var radius: float=mark.radius
			var bounds:=Rect2(Vector2(mark.at)-Vector2.ONE*radius,Vector2.ONE*radius*2.0)
			assert(ATMOSPHERE.room(id).encloses(bounds))
			for prior in reserved: assert(not bounds.intersects(prior))
			reserved.append(bounds.grow(0.04))
		var mesh: ArrayMesh=ATMOSPHERE.mesh_for(marks)
		assert(mesh!=null and mesh.get_surface_count()==1)
		var arrays: Array=mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var colors: PackedColorArray=arrays[Mesh.ARRAY_COLOR]
		assert(vertices.size()==colors.size() and vertices.size()<=ATMOSPHERE.LIMIT*30)
		for vertex in vertices:
			assert(vertex.is_finite() and vertex.y>=0.08 and vertex.y<0.10)
		var local_parent:=Node3D.new()
		var art: MeshInstance3D=ATMOSPHERE.attach(local_parent,marks)
		assert(art.get_meta("trace_count")==marks.size() and local_parent.get_child_count()==1)
		assert(local_parent.find_children("*","CollisionShape3D",true,false).is_empty())
		local_parent.free()
	# Physical stock is a finite representation, not a second inventory.
	for id in range(13):
		for cache in SITES.cache_plan(id,8):
			if not cache.has("fixture"): continue
			var groups: Array[Dictionary]=STOCK.plan(cache.loot)
			assert(groups==STOCK.plan(cache.loot) and groups.size()<=STOCK.MAX_PROPS)
			var represented: Dictionary={}
			for group in groups:
				assert(int(group.amount)>0)
				represented[group.kind]=int(represented.get(group.kind,0))+int(group.amount)
			assert(represented==cache.loot)
	assert(STOCK.plan({}).is_empty())
	assert(STOCK.plan({"wood":3,"food":2}).size()==5)
	assert(STOCK.plan({"food":2}).size()==2)
	assert(STOCK.plan({"food":99999}).size()==STOCK.MAX_PROPS)
	for asset in STOCK.ASSETS:
		for index in range(STOCK.MAX_PROPS):
			var slot: Dictionary=STOCK.slot(asset,index)
			assert(slot.at.is_finite() and slot.fit.is_finite() and slot.fit.x>0.0 and slot.fit.y>0.0 and slot.fit.z>0.0)
	print("Site interiors, deterministic abandonment traces and bounded fixture stock checks passed")
	quit()
