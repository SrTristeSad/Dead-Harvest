extends RefCounted
## Local visual feedback only: no collision, ray, light or persistent state.
var focused: Node3D
var overlay: StandardMaterial3D
var meshes: Array[WeakRef] = []

func _init() -> void:
	overlay=StandardMaterial3D.new()
	overlay.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	overlay.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	overlay.albedo_color=Color(0.94,0.78,0.36,0.24)
	overlay.no_depth_test=false

func focus(target: Node3D) -> void:
	if is_instance_valid(target) and target.is_queued_for_deletion(): target=null
	if is_instance_valid(target) and is_instance_valid(focused) and target==focused: return
	clear()
	if not is_instance_valid(target): return
	focused=target
	if target is MeshInstance3D: add_mesh(target)
	for node in target.find_children("*","MeshInstance3D",true,false):
		add_mesh(node as MeshInstance3D)

func add_mesh(mesh: MeshInstance3D) -> void:
	if not is_instance_valid(mesh) or mesh.mesh==null or mesh.is_queued_for_deletion(): return
	# Respect overlays owned by other systems instead of replacing them.
	if mesh.material_overlay!=null: return
	mesh.material_overlay=overlay
	meshes.append(weakref(mesh))

func clear() -> void:
	for reference in meshes:
		var mesh := reference.get_ref() as MeshInstance3D
		if is_instance_valid(mesh) and mesh.material_overlay==overlay:
			mesh.material_overlay=null
	meshes.clear()
	focused=null
