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
const PAINTS := [Color("687c80"),Color("8b8065"),Color("586b52"),Color("815b4d"),Color("a4a69b"),Color("555b60")]
# RGS source materials are named explicitly; never repaint glass or light lenses.
const BODY_PAINT := ["body grey","body dark yellow","body dark green"]
var car_materials: Dictionary={}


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

# Imported FBX objects can have arbitrary local axes and eccentric origins.
# Measure the actual tire mesh centers in the normalized visual coordinate space.
static func wheel_center(art: Node3D,wheel: MeshInstance3D) -> Vector3:
	return art.to_local(wheel.global_transform*wheel.get_aabb().get_center())

static func normalize_vehicle_facing(art: Node3D,wheels: Array[Node3D]) -> bool:
	if wheels.size()!=4 or art.get_child_count()!=1: return false
	var front := Vector3.ZERO
	var rear := Vector3.ZERO
	var front_count: int=0
	var rear_count: int=0
	for wheel in wheels:
		if not wheel is MeshInstance3D: return false
		var center: Vector3=wheel_center(art,wheel)
		if not center.is_finite(): return false
		if "front" in str(wheel.name).to_lower():
			front+=center
			front_count+=1
		else:
			rear+=center
			rear_count+=1
	if front_count!=2 or rear_count!=2: return false
	var direction: Vector3=(front-rear)*0.5
	direction.y=0.0
	if direction.length()<0.1: return false
	# Rotate the imported model within its pivot, not the gameplay body.
	var model_root: Node3D=art.get_child(0)
	var yaw: float=atan2(direction.x,direction.z)
	model_root.transform=Transform3D(Basis(Vector3.UP,-yaw),Vector3.ZERO)*model_root.transform
	var bounds := AABB()
	var found: bool=false
	for child in art.find_children("*","MeshInstance3D",true,false):
		var mesh: MeshInstance3D=child
		if mesh.mesh==null: continue
		var part_bounds: AABB=(art.global_transform.affine_inverse()*mesh.global_transform)*mesh.get_aabb()
		bounds=bounds.merge(part_bounds) if found else part_bounds
		found=true
	if not found or not bounds.size.is_finite(): return false
	art.set_meta("model_size",bounds.size)
	return true

# The simulation expects +Y steering and +X axle spin, regardless of the
# mesh's imported rotation/scale. Identity pivots in car space guarantee this.
# Preserve the original mesh transform exactly when moving under the new pivot.
static func wheel_pivots(art: Node3D,wheels: Array[Node3D]) -> Array[Node3D]:
	var result: Array[Node3D]=[]
	if wheels.size()!=4: return result
	for wheel in wheels:
		if not wheel is MeshInstance3D: return []
	for wheel in wheels:
		var center: Vector3=wheel_center(art,wheel)
		var front: bool="front" in str(wheel.name).to_lower()
		var pivot := Node3D.new()
		pivot.name="wheel_%s_%d" % ["front" if front else "rear",result.size()]
		art.add_child(pivot)
		pivot.position=center
		wheel.reparent(pivot,true)
		result.append(pivot)
	return result

static func wheel_radius(art: Node3D,wheels: Array[Node3D]) -> float:
	var total: float=0.0
	var count: int=0
	for wheel in wheels:
		if not wheel is MeshInstance3D: continue
		var bounds: AABB=(art.global_transform.affine_inverse()*wheel.global_transform)*wheel.get_aabb()
		total+=bounds.size.y*0.5
		count+=1
	return clampf(total/maxi(count,1),0.12,0.65)

# Optional models include a skinned backpack mesh. It is presentation only.
static func show_survivor_pack(art: Node3D,pack_tier: int) -> int:
	if not is_instance_valid(art): return 0
	var count: int=0
	for child in art.find_children("*","MeshInstance3D",true,false):
		var mesh: MeshInstance3D=child
		if str(mesh.name).to_lower().contains("backpack"):
			mesh.visible=pack_tier>0
			if pack_tier>0: tint_pack_mesh(mesh,pack_tier)
			count+=1
	return count

# Stable list order is recorded in the existing car save array. Color does
# not change when a car is moved, saved or restored; no RNG or schema change.
static func paint_index(ordinal: int,car_index: int) -> int:
	return posmod(ordinal+car_index*3,PAINTS.size())

func finish_car(art: Node3D,variant: int) -> int:
	if not is_instance_valid(art): return 0
	var changed: int=0
	var shade: int=posmod(variant,PAINTS.size())
	for child in art.find_children("*","MeshInstance3D",true,false):
		var mesh: MeshInstance3D=child
		if mesh.mesh==null: continue
		for i in range(mesh.mesh.get_surface_count()):
			var source: Material=mesh.get_active_material(i)
			if not source is StandardMaterial3D: continue
			var original: StandardMaterial3D=source
			var name: String=original.resource_name.to_lower().replace("_"," ").strip_edges()
			var paint: bool=name in BODY_PAINT
			if not paint and name not in ["body white","body black","wheels","tires"]: continue
			var key: String="%d:%d" % [original.get_instance_id(),shade if paint else -1]
			if not car_materials.has(key):
				var finish: StandardMaterial3D=original.duplicate()
				if paint:
					finish.albedo_color=PAINTS[shade]
					finish.roughness=0.82
					finish.metallic=0.16
				else:
					var dust: Color=Color("827661")
					finish.albedo_color=original.albedo_color.lerp(dust,0.10 if name=="body white" else 0.13)
					finish.roughness=0.90
				car_materials[key]=finish
			mesh.set_surface_override_material(i,car_materials[key])
			changed+=1
	return changed

static func expected_asset_paths() -> Array[String]:
	var result: Array[String]=[]
	for kind in ZOMBIES:
		for file in ZOMBIES[kind]:
			var path: String=CHAR_ROOT+str(file)+".glb"
			if path not in result: result.append(path)
	for i in range(CARS.size()): result.append(car_path(i))
	result.append(SURVIVOR)
	result.append(CHAR_ROOT+"survivor_f.glb")
	return result

# Explicit offline validation only, never hash large models every frame.
# Accept both the original 0.89 and compact 0.89.2 manifests.
static func manifest_errors() -> PackedStringArray:
	var errors := PackedStringArray()
	var manifest_path: String="res://assets/visual_upgrade/manifest.json"
	if not FileAccess.file_exists(manifest_path):
		errors.append("Manifesto ausente")
		return errors
	var records: Variant=JSON.parse_string(FileAccess.get_file_as_string(manifest_path))
	if not records is Array:
		errors.append("Manifesto inválido")
		return errors
	var expected: Array[String]=expected_asset_paths()
	var seen: Array[String]=[]
	for record in records:
		if not record is Dictionary:
			errors.append("Entrada inválida")
			continue
		var path: String="res://"+str(record.get("file",""))
		if path not in expected or path in seen:
			errors.append("Arquivo inesperado ou duplicado: "+path)
			continue
		seen.append(path)
		if not FileAccess.file_exists(path):
			errors.append("Arquivo ausente: "+path)
			continue
		var file := FileAccess.open(path,FileAccess.READ)
		if file==null or file.get_length()!=int(record.get("bytes",-1)):
			errors.append("Tamanho incorreto: "+path)
			continue
		file.close()
		if FileAccess.get_sha256(path)!=str(record.get("sha256","")):
			errors.append("SHA-256 incorreto: "+path)
	for path in expected:
		if path not in seen: errors.append("Sem registro: "+path)
	return errors

static func finish_pack(art: Node3D,tier: int) -> void:
	for node in art.find_children("*","MeshInstance3D",true,false):
		tint_pack_mesh(node,tier)

static func tint_pack_mesh(mesh: MeshInstance3D,tier: int) -> void:
	if mesh.mesh==null: return
	var sources: Dictionary=mesh.get_meta("pack_original_materials",{})
	for i in range(mesh.mesh.get_surface_count()):
		var source: Material=sources.get(i,mesh.get_active_material(i))
		if not source is BaseMaterial3D: continue
		sources[i]=source
		if tier<=1:
			mesh.set_surface_override_material(i,source)
			continue
		var material: BaseMaterial3D=source.duplicate() as BaseMaterial3D
		var tint: Color=Color("777b4d") if tier==2 else Color("465f62")
		material.albedo_color=material.albedo_color.lerp(tint,0.28 if tier==2 else 0.40)
		mesh.set_surface_override_material(i,material)
	mesh.set_meta("pack_original_materials",sources)
