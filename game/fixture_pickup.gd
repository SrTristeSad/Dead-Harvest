extends Node3D
## A receipt-only visual snapshot. It never grants, stores or drops loot.
## Clone the actual stock meshes before the authoritative stock is rebuilt.
const HANDS=preload("res://game/first_person_hands.gd")
const DURATION: float=0.58
const MAX_MESHES: int=32
const HOLD:=Vector3(0.43,-0.29,-0.65)
const STOW:=Vector3(0.50,-0.76,-0.38)
var elapsed: float=0.0
var art: Node3D
var hands: Node3D
var source_at:=Vector3.ZERO
var source_basis:=Basis.IDENTITY
var source_scale:=Vector3.ONE
var hold_scale:=Vector3.ONE
var resource: String=""
var receipt: Dictionary={}

static func pose(progress: float,origin: Vector3) -> Dictionary:
	var p: float=clampf(progress,0.0,1.0)
	var lift: float=smoothstep(0.10,0.60,p)
	var stow: float=smoothstep(0.60,1.0,p)
	var at: Vector3=origin.lerp(HOLD,lift)
	at.y+=sin(PI*lift)*0.09
	at=at.lerp(STOW,stow)
	# Keep the hands near the body rather than stretching across the room.
	var wrist:=Vector3(clampf(at.x+0.06,-0.35,0.55),clampf(at.y-0.06,-0.84,0.15),clampf(at.z+0.03,-0.88,-0.29))
	var rest:=Vector3(0.34,-0.66,-0.28)
	wrist=rest.lerp(wrist,smoothstep(0.0,0.24,p))
	return {"at":at,"wrist":wrist,"lift":lift,"stow":stow}

func configure(source: Node3D,kind: String,taken: Dictionary) -> bool:
	if not is_instance_valid(source) or not source.is_inside_tree() or not source.is_visible_in_tree(): return false
	if not taken.has(kind) or int(taken[kind])<=0: return false
	var meshes: Array=source.find_children("*","MeshInstance3D",true,false)
	if meshes.is_empty() or meshes.size()>MAX_MESHES: return false
	var bounds:=AABB()
	var found: bool=false
	var snapshots: Array[Dictionary]=[]
	for original in meshes:
		if original.mesh==null or not original.visible: continue
		var local: Transform3D=source.global_transform.affine_inverse()*original.global_transform
		var box: AABB=local*original.get_aabb()
		bounds=bounds.merge(box) if found else box
		found=true
		var overrides: Array=[]
		for index in range(original.get_surface_override_material_count()):
			overrides.append(original.get_surface_override_material(index))
		snapshots.append({"mesh":original.mesh,"pose":local,"material":original.material_override,"surfaces":overrides})
	if not found: return false
	var center: Vector3=bounds.get_center()
	var relative: Transform3D=global_transform.affine_inverse()*source.global_transform
	source_at=relative*center
	if not source_at.is_finite() or source_at.z>=-0.12: return false
	source_basis=relative.basis.orthonormalized()
	source_scale=relative.basis.get_scale()
	var largest: float=maxf(bounds.size.x,maxf(bounds.size.y,bounds.size.z))
	if largest<=0.0001 or not source_scale.is_finite(): return false
	hold_scale=Vector3.ONE*(0.20/largest)
	resource=kind
	receipt=taken.duplicate(true)
	art=Node3D.new()
	art.name="CollectedObject"
	add_child(art)
	for snapshot in snapshots:
		var mesh:=MeshInstance3D.new()
		mesh.mesh=snapshot.mesh
		mesh.material_override=snapshot.material
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		art.add_child(mesh)
		var local: Transform3D=snapshot.pose
		local.origin-=center
		mesh.transform=local
		for index in range(snapshot.surfaces.size()):
			if snapshot.surfaces[index]!=null: mesh.set_surface_override_material(index,snapshot.surfaces[index])
	hands=HANDS.new()
	hands.name="PickupHands"
	add_child(hands)
	hands.configure("pickup")
	apply_pose()
	return true

func apply_pose() -> void:
	if not is_instance_valid(art): return
	var p: float=clampf(elapsed/DURATION,0.0,1.0)
	var sample: Dictionary=pose(p,source_at)
	art.position=sample.at
	var lift: float=sample.lift
	var stow: float=sample.stow
	var display_basis:=Basis(Vector3.UP,-0.24)
	var orient: Basis=source_basis.slerp(display_basis,lift)*Basis(Vector3.RIGHT,0.50*stow)
	var scale_value: Vector3=source_scale.lerp(hold_scale,lift)*(1.0-0.22*stow)
	art.basis=orient.scaled_local(scale_value)
	hands.apply_pickup(sample.wrist,p)

func advance(dt: float) -> bool:
	elapsed=minf(DURATION,elapsed+maxf(0.0,dt))
	apply_pose()
	return elapsed<DURATION
