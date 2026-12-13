extends SceneTree
const VISUAL = preload("res://game/build_visual.gd")
const PIECE = preload("res://game/build_piece.gd")
const LAYOUT = preload("res://game/build_layout.gd")
var failures := 0
func check(ok: bool, label: String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL: ",label)
func _initialize() -> void:
	for size in [Vector3(0.3,2.8,0.18),Vector3(3.8,0.18,0.35),Vector3(0.2,0.2,3.8)]:
		var mesh := VISUAL.textured_box(size)
		var arrays := mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var uv: PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
		check(uv.size()==vertices.size(),"UV for every vertex")
		check(mesh.get_aabb().size.is_equal_approx(size),"unchanged box dimensions")
		var repeats := false
		for point in uv:
			check(point.is_finite(),"finite UV")
			if point.y>1.0: repeats=true
		check(repeats,"grain repeats along long dimension")
	for kind in range(LAYOUT.NAMES.size()):
		var piece=PIECE.new()
		piece.configure(Vector2i.ZERO,kind,0,"local")
		for mat in piece.wood_variants:
			check(mat.albedo_texture==PIECE.WOOD_TEXTURE,"shared wood texture")
		var expected=PIECE.METAL_TEXTURE if kind in [7,8,LAYOUT.REINFORCED_DOOR] else PIECE.WOOD_TEXTURE
		check(piece.trim_material.albedo_texture==expected,"correct trim texture")
		piece.set_health(1)
		check(piece.timber_material.albedo_texture==PIECE.WOOD_TEXTURE,"damage preserves texture")
		piece.free()
	var ghost=PIECE.new()
	ghost.configure(Vector2i.ZERO,LAYOUT.REINFORCED_DOOR,0,"local",true)
	check(ghost.ghost_material.albedo_texture==null,"ghost remains untextured")
	ghost.free()
	print("Build textures 0.60 failures: ",failures)
	quit(1 if failures else 0)
