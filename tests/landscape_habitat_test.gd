extends SceneTree
const HABITAT = preload("res://game/landscape_habitat.gd")
const COVER = preload("res://game/ground_cover.gd")
const TERRAIN = preload("res://game/terrain.gd")
const MAP = preload("res://game/map_layout.gd")
const GRAPHICS = preload("res://game/graphics_quality.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var terrain=TERRAIN.new()
	terrain.generate(86,false)
	var layout=MAP.new()
	layout.generate(86)
	var before: int=layout.rng.state
	var trees: Array=[{"at":Vector3(13,0,13),"height":5.0},{"at":Vector3(17,0,13),"height":4.5}]
	var mask: Image=HABITAT.make_mask(terrain,trees)
	assert(mask.get_width()==HABITAT.SIZE and mask.get_height()==HABITAT.SIZE)
	assert(mask.get_data()==HABITAT.make_mask(terrain,trees).get_data())
	assert(HABITAT.sample(mask,Vector2(13,13)).r>0.8)
	assert(HABITAT.sample(mask,Vector2(60,60)).r==0.0)
	assert(HABITAT.sample(mask,Vector2(15,13)).r>0.25)
	var strip:=Rect2(-10,-120,20,240)
	var clear: Callable=func(p: Vector3,radius: float) -> bool:
		return not strip.grow(radius).has_point(Vector2(p.x,p.z))
	var reed_count: int=0
	var shore_lot: Dictionary={}
	for lot in layout.lots:
		var groups: Dictionary=COVER.samples(86,lot,terrain,clear,mask)
		assert(groups==COVER.samples(86,lot,terrain,clear,mask))
		var reeds: Array=groups.reed
		assert(reeds.size()<=COVER.REED_LIMIT)
		if not reeds.is_empty(): shore_lot=lot
		reed_count+=reeds.size()
		for item in reeds:
			var at: Vector3=item.position
			var point:=Vector2(at.x,at.z)
			assert(terrain.dry_area(point,0.35))
			assert(COVER.near_shore(point,terrain))
			assert(clear.call(at,0.5))
			assert(HABITAT.sample(mask,point).g>=0.13)
			assert(is_equal_approx(at.y,terrain.height_at(at.x,at.z)))
	assert(reed_count>0 and reed_count<=layout.lots.size()*COVER.REED_LIMIT)
	assert(layout.rng.state==before)
	assert(COVER.make_mesh("reed").get_aabb().size.y>=0.9)
	var parent:=Node3D.new()
	root.add_child(parent)
	COVER.populate(parent,[shore_lot],86,terrain,clear,mask)
	assert(parent.get_child_count()<=4)
	var reed_batch: MultiMeshInstance3D
	for child in parent.get_children():
		assert(child is MultiMeshInstance3D)
		assert(child.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		if str(child.name).begins_with("Cover_reed_"): reed_batch=child
	assert(is_instance_valid(reed_batch))
	GRAPHICS.apply_cover(parent,0)
	assert(reed_batch.multimesh.visible_instance_count==ceili(reed_batch.multimesh.instance_count*0.35))
	assert(reed_batch.visibility_range_end==35.0)
	parent.free()
	print("Habitat mask and shoreline cover: ",reed_count," reeds; deterministic generation and quality budget passed")
	quit()
