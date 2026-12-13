extends SceneTree
const HIGHLIGHT = preload("res://game/interaction_highlight.gd")
var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL: ",label)

func _initialize() -> void:
	call_deferred("run")

func make_mesh(parent: Node3D) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.mesh=BoxMesh.new()
	parent.add_child(mesh)
	return mesh

func run() -> void:
	var a := Node3D.new()
	var b := Node3D.new()
	root.add_child(a)
	root.add_child(b)
	var ma := make_mesh(a)
	var mb := make_mesh(b)
	var existing := make_mesh(a)
	var original := StandardMaterial3D.new()
	var prior_overlay := StandardMaterial3D.new()
	ma.material_override=original
	existing.material_overlay=prior_overlay
	var effect := HIGHLIGHT.new()
	effect.focus(a)
	check(ma.material_overlay==effect.overlay,"selected mesh highlighted")
	check(ma.material_override==original,"original material preserved")
	check(existing.material_overlay==prior_overlay,"existing overlay respected")
	check(mb.material_overlay==null,"other object untouched")
	check(not effect.overlay.no_depth_test,"depth testing enabled")
	effect.focus(a)
	check(effect.meshes.size()==1,"same focus does not duplicate overlay")
	effect.focus(b)
	check(ma.material_overlay==null and mb.material_overlay==effect.overlay,"switch target restores previous")
	mb.material_overlay=prior_overlay
	effect.clear()
	check(mb.material_overlay==prior_overlay,"external overlay change preserved")
	effect.focus(a)
	a.queue_free()
	await process_frame
	await process_frame
	effect.clear()
	check(effect.focused==null and effect.meshes.is_empty(),"deleted target cleaned safely")
	b.queue_free()
	print("Interaction highlight 0.57 failures: ",failures)
	quit(1 if failures else 0)
