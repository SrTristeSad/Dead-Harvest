extends SceneTree
const CLEAR = preload("res://game/cover_exclusion.gd")
const COVER = preload("res://game/ground_cover.gd")
const GRAPHICS = preload("res://game/graphics_quality.gd")
const TERRAIN = preload("res://game/terrain.gd")
const BUILD = preload("res://game/build_layout.gd")
const PIECE = preload("res://game/build_piece.gd")

func _initialize() -> void:
	call_deferred("run")

func samples_at(batch: MultiMeshInstance3D,rectangles: Array) -> int:
	var count: int=0
	var radius: float=CLEAR.mesh_radius(batch.multimesh.mesh)
	for item in batch.get_meta("cover_source"):
		if not CLEAR.covered(item.position,radius*float(item.scale),rectangles): count+=1
	return count

func run() -> void:
	var parent:=Node3D.new()
	root.add_child(parent)
	var terrain=TERRAIN.new()
	terrain.generate(86,false)
	var allow: Callable=func(_p: Vector3,_radius: float) -> bool: return true
	var lots: Array=[{"rect":Rect2(10,10,40,40),"kind":"meadow"},{"rect":Rect2(-50,-50,40,40),"kind":"meadow"}]
	COVER.populate(parent,lots,86,terrain,allow)
	var batch: MultiMeshInstance3D
	var far: MultiMeshInstance3D
	for child in parent.get_children():
		if child.position.x>0 and str(child.name).begins_with("Cover_grass_"): batch=child
		if child.position.x<0 and str(child.name).begins_with("Cover_grass_"): far=child
	assert(is_instance_valid(batch) and is_instance_valid(far))
	var total: int=batch.multimesh.instance_count
	var far_total: int=far.multimesh.instance_count
	var source: Array=batch.get_meta("cover_source")
	var point: Vector3=source[0].position
	var area: Rect2=CLEAR.centered(point,Vector2.ONE*4.0)
	var shrub:=MeshInstance3D.new()
	shrub.mesh=BoxMesh.new()
	root.add_child(shrub)
	shrub.position=point
	var manager=CLEAR.new()
	assert(manager.refresh(parent,[shrub],[area]))
	var kept: int=samples_at(batch,[area])
	assert(kept<total and kept>0)
	assert(int(batch.get_meta("cover_available"))==kept)
	assert(far.multimesh.visible_instance_count==-1 or far.multimesh.visible_instance_count==far_total)
	assert(not shrub.visible)
	var updates: int=manager.batch_updates
	assert(not manager.refresh(parent,[shrub],[area]))
	assert(manager.batch_updates==updates)
	GRAPHICS.apply_cover(parent,0)
	assert(batch.multimesh.visible_instance_count==ceili(kept*0.35))
	GRAPHICS.apply_cover(parent,2)
	assert(batch.multimesh.visible_instance_count==kept)
	assert(manager.refresh(parent,[shrub],[]))
	assert(int(batch.get_meta("cover_available"))==total and shrub.visible)
	assert(batch.get_meta("cover_source")==source)
	GRAPHICS.apply_cover(parent,1)
	assert(batch.multimesh.visible_instance_count==total)
	# Floor footprints are cleared, unlike overhead roofs.
	var piece=PIECE.new()
	piece.configure(Vector2i(5,5),2,0,"local")
	assert(CLEAR.structure_rect(piece)==BUILD.footprint(Vector2i(5,5),2,0))
	piece.level=1
	assert(not CLEAR.structure_rect(piece).has_area())
	piece.level=0
	piece.kind=3
	assert(not CLEAR.structure_rect(piece).has_area())
	piece.kind=6
	piece.gate_open=true
	assert(CLEAR.structure_rect(piece).has_area())
	piece.preview=true
	assert(not CLEAR.structure_rect(piece).has_area())
	piece.free()
	shrub.free()
	parent.free()
	print("Cover exclusion: batch clearing, restoration, quality settings, floors and upper levels passed")
	quit()
