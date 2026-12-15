extends Node
## Cosmetic articulation of the original imported furniture parts.
## The existing static fixture collider continues to own all interactions.
const PARTS: Dictionary={
	"desk.glb":[["drawer","slide",0.115]],
	"kitchenCabinet.glb":[["door","hinge",1.05]],
	"kitchenFridge.glb":[["doorFridge","hinge",1.05],["doorFreezer","hinge",0.78]]
}
const OPEN_SECONDS: float=0.34
const CLOSE_SECONDS: float=0.30
var parts: Array[Dictionary]=[]
var amount: float=0.0
var target: float=0.0
var asset: String=""
var transitions: int=0

static func for_fixture(body: Node3D) -> Node:
	if not is_instance_valid(body): return null
	return body.get_node_or_null("FixtureMotion")

static func attach(body: StaticBody3D,model: Node3D,asset_name: String) -> Node:
	if not PARTS.has(asset_name) or not is_instance_valid(model): return null
	var existing: Node=for_fixture(body)
	if is_instance_valid(existing): return existing
	var controller=load("res://game/fixture_motion.gd").new()
	controller.name="FixtureMotion"
	controller.asset=asset_name
	for spec in PARTS[asset_name]:
		var part: Node3D=model.find_child(str(spec[0]),true,false) as Node3D
		if not is_instance_valid(part): continue
		controller.parts.append({"node":part,"closed":part.transform,"mode":str(spec[1]),"travel":float(spec[2])})
	# Do not animate a partial or unexpectedly changed imported asset.
	if controller.parts.size()!=PARTS[asset_name].size():
		controller.free()
		return null
	body.add_child(controller)
	controller.set_process(false)
	return controller

func set_open(value: bool) -> bool:
	var next: float=1.0 if value else 0.0
	if is_equal_approx(next,target): return false
	target=next
	transitions+=1
	set_process(not is_equal_approx(amount,target))
	return true

func apply_pose() -> void:
	var eased: float=smoothstep(0.0,1.0,amount)
	for entry in parts:
		var part: Node3D=entry.node
		if not is_instance_valid(part): continue
		var closed: Transform3D=entry.closed
		var pose: Transform3D=closed
		if entry.mode=="slide":
			# GLB drawer front is +Z in model-local space.
			pose.origin+=closed.basis*Vector3(0,0,float(entry.travel)*eased)
		else:
			# Original left-side hinge extends along +X; negative yaw
			# swings the front outward into +Z without moving its pivot.
			pose.basis=closed.basis*Basis(Vector3.UP,-float(entry.travel)*eased)
		part.transform=pose

func advance(dt: float) -> void:
	var duration: float=OPEN_SECONDS if target>amount else CLOSE_SECONDS
	amount=move_toward(amount,target,maxf(0.0,dt)/duration)
	apply_pose()
	if is_equal_approx(amount,target): set_process(false)

func _process(dt: float) -> void:
	advance(dt)
