extends RefCounted
## Optional imported CC0 art. Gameplay remains independent of asset availability.
const CHAR_ROOT := "res://assets/visual_upgrade/characters/"
const CAR_ROOT := "res://assets/visual_upgrade/vehicles/"
const SURVIVOR := CHAR_ROOT+"survivor_m.glb"
const ZOMBIES := {
	"common":["infected_m_hoodie","infected_f_casual","infected_m_farmer","infected_f_worker","infected_m_punk","infected_f_punk"],
	"runner":["infected_m_punk","infected_f_punk","infected_f_casual","infected_m_hoodie"],
	"brute":["infected_m_worker","infected_m_farmer","infected_f_worker"],
	"hunter":["infected_f_soldier","infected_m_hoodie","infected_f_punk"],
	"boss":["infected_m_worker","infected_f_soldier"]
}
const CARS := ["sedan","hatchback","pickup"]
const REQUIRED := ["Idle","Walk","Run","Run_Arms","Idle_Attack","Punch","HitReact","Death"]

static func zombie_path(kind: String, at: Vector3) -> String:
	var choices: Array=ZOMBIES.get(kind,ZOMBIES.common)
	var index: int=posmod(hash(Vector3i(roundi(at.x*10),roundi(at.y*10),roundi(at.z*10))),choices.size())
	return CHAR_ROOT+str(choices[index])+".glb"

static func car_path(index: int) -> String:
	if index<0 or index>=CARS.size(): return ""
	return CAR_ROOT+CARS[index]+".fbx"

static func has_zombie_clips(art: Node3D) -> bool:
	if not is_instance_valid(art): return false
	var animators: Array=art.find_children("*","AnimationPlayer",true,false)
	if animators.is_empty(): return false
	var clips: Array[String]=[]
	for key in animators[0].get_animation_list(): clips.append(str(key).get_file())
	for required in REQUIRED:
		if required not in clips: return false
	return true

static func vehicle_wheels(art: Node3D) -> Array[Node3D]:
	var wheels: Array[Node3D]=[]
	if not is_instance_valid(art): return wheels
	for node in art.find_children("*","MeshInstance3D",true,false):
		var lower: String=str(node.name).to_lower()
		if "wheel" in lower and ("front" in lower or "rear" in lower) and node.mesh!=null:
			wheels.append(node)
	return wheels

static func normalize_vehicle_facing(art: Node3D,wheels: Array[Node3D]) -> bool:
	if wheels.size()!=4 or art.get_child_count()!=1: return false
	var front: float=0.0
	var rear: float=0.0
	var front_count: int=0
	var rear_count: int=0
	for wheel in wheels:
		var z: float=art.to_local(wheel.global_position).z
		if "front" in str(wheel.name).to_lower():
			front+=z
			front_count+=1
		else:
			rear+=z
			rear_count+=1
	if front_count!=2 or rear_count!=2 or absf(front-rear)<0.1: return false
	if front<rear:
		# Turn the imported model within its pivot, not the physics body.
		var model_root: Node3D=art.get_child(0)
		model_root.transform=Transform3D(Basis(Vector3.UP,PI),Vector3.ZERO)*model_root.transform
	return true

static func wheel_radius(art: Node3D,wheels: Array[Node3D]) -> float:
	var total: float=0.0
	var count: int=0
	for wheel in wheels:
		if not wheel is MeshInstance3D: continue
		var bounds: AABB=(art.global_transform.affine_inverse()*wheel.global_transform)*wheel.get_aabb()
		total+=bounds.size.y*0.5
		count+=1
	return clampf(total/maxi(count,1),0.12,0.65)
