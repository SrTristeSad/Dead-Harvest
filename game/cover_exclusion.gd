extends RefCounted
## Visual clearing only. Keep the immutable original samples, compact only
## affected batches, and allow the same plants to return after demolition.
const BUILD = preload("res://game/build_layout.gd")
const MARGIN := 0.10
var previous: Dictionary={}
var batch_updates: int=0

static func centered(at: Vector3,size: Vector2) -> Rect2:
	return Rect2(Vector2(at.x,at.z)-size*0.5,size)

static func structure_rect(piece: Node3D) -> Rect2:
	if not is_instance_valid(piece) or piece.is_queued_for_deletion(): return Rect2()
	if bool(piece.get("preview")) or int(piece.get("level"))>0 or int(piece.get("hp"))<=0: return Rect2()
	var kind: int=int(piece.get("kind"))
	# A roof or upper floor does not remove vegetation from the land below.
	if BUILD.is_roof(kind): return Rect2()
	return BUILD.footprint(piece.get("cell"),kind,int(piece.get("turn")))

static func mesh_radius(mesh: Mesh) -> float:
	if mesh==null: return 0.0
	var bounds: AABB=mesh.get_aabb()
	var extent:=Vector2(maxf(absf(bounds.position.x),absf(bounds.end.x)),maxf(absf(bounds.position.z),absf(bounds.end.z)))
	return extent.length()

static func covered(at: Vector3,radius: float,rectangles: Array) -> bool:
	var point:=Vector2(at.x,at.z)
	for rect in rectangles:
		if rect.grow(radius+MARGIN).has_point(point): return true
	return false

static func intersects_any(area: Rect2,rectangles: Array) -> bool:
	for rect in rectangles:
		if area.intersects(rect,true): return true
	return false

func refresh(parent: Node3D,shrubs: Array,rectangles: Array) -> bool:
	if not is_instance_valid(parent): return false
	var next: Dictionary={}
	for rect in rectangles:
		if rect is Rect2 and rect.has_area(): next[rect]=true
	if next==previous: return false
	var changed: Array=[]
	for rect in previous:
		if not next.has(rect): changed.append(rect)
	for rect in next:
		if not previous.has(rect): changed.append(rect)
	var current: Array=next.keys()
	for child in parent.get_children():
		if not child is MultiMeshInstance3D or not child.has_meta("cover_source"): continue
		var batch: MultiMeshInstance3D=child
		var area: Rect2=batch.get_meta("cover_area")
		if not intersects_any(area,changed): continue
		var local_rectangles: Array=[]
		for rect in current:
			if area.intersects(rect,true): local_rectangles.append(rect)
		repack(batch,local_rectangles)
		batch_updates+=1
	for shrub in shrubs:
		if not is_instance_valid(shrub) or shrub.is_queued_for_deletion(): continue
		var radius: float=mesh_radius(shrub.mesh)*maxf(absf(shrub.scale.x),absf(shrub.scale.z))
		var area: Rect2=centered(shrub.position,Vector2.ONE*(radius+MARGIN)*2.0)
		if intersects_any(area,changed): shrub.visible=not covered(shrub.position,radius,current)
	previous=next
	return true

func repack(batch: MultiMeshInstance3D,rectangles: Array) -> void:
	var multi: MultiMesh=batch.multimesh
	var original: Array=batch.get_meta("cover_source")
	var base_radius: float=mesh_radius(multi.mesh)
	var count: int=0
	for item in original:
		var scale_value: float=float(item.scale)
		if covered(item.position,base_radius*scale_value,rectangles): continue
		var basis:=Basis(Vector3.UP,float(item.yaw)).scaled(Vector3.ONE*scale_value)
		multi.set_instance_transform(count,Transform3D(basis,item.position-batch.position))
		multi.set_instance_color(count,item.tint)
		count+=1
	# The unused tail of the GPU buffer is never drawn. Graphics quality
	# adjusts the visible prefix, rather than restoring hidden plants.
	batch.set_meta("cover_available",count)
	multi.visible_instance_count=count
