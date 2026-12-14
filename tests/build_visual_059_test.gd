extends SceneTree
const BUILD = preload("res://game/build_layout.gd")
const VISUAL = preload("res://game/build_visual.gd")
const PIECE = preload("res://game/build_piece.gd")
var failures := 0
func check(ok: bool, label: String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL: ",label)
func _initialize() -> void:
	for kind in range(BUILD.NAMES.size()):
		for part in BUILD.parts(kind):
			var entries := VISUAL.boards(kind,part[0],part[1])
			var half: Vector3=part[1]*0.5
			check(not entries.is_empty(),"visual exists")
			for entry in entries:
				var size: Vector3=entry[1]
				var extent: Vector3=entry[0].abs()+size*0.5
				check(size.x>0 and size.y>0 and size.z>0,"positive dimensions")
				check(extent.x<=half.x+0.001 and extent.y<=half.y+0.001 and extent.z<=half.z+0.001,"visual within collision")
			for i in range(4):
				var mesh := VISUAL.mesh_for(entries,i)
				if mesh!=null: check(mesh.get_surface_count()==1,"one surface per material")
		var piece=PIECE.new()
		piece.configure(Vector2i.ZERO,kind,0,"local")
		piece.set_health(1)
		check(piece.wood_variants[1].albedo_color!=PIECE.WOOD_COLORS[1],"damage darkens variants")
		piece.set_health(BUILD.HEALTH[kind])
		check(piece.wood_variants[1].albedo_color.is_equal_approx(PIECE.WOOD_COLORS[1]),"repair restores variants")
		piece.free()
	for material in [1,2]:
		for kind in range(BUILD.NAMES.size()):
			if not BUILD.supports_material(kind): continue
			for part in BUILD.parts(kind):
				for entry in VISUAL.boards(kind,part[0],part[1],material):
					var size: Vector3=entry[1]
					var extent: Vector3=entry[0].abs()+size*0.5
					var half: Vector3=part[1]*0.5
					check(size.x>0 and size.y>0 and size.z>0,"alternative material positive dimensions")
					check(extent.x<=half.x+0.001 and extent.y<=half.y+0.001 and extent.z<=half.z+0.001,"alternative material fits collision")
			var piece=PIECE.new()
			piece.configure(Vector2i.ZERO,kind,0,"local",false,0,material)
			check(piece.hp==BUILD.max_health(kind,material),"material-specific durability")
			check(piece.wood_variants[0].albedo_color!=PIECE.WOOD_COLORS[0],"distinct material palette")
			piece.set_health(1)
			piece.set_health(BUILD.max_health(kind,material))
			check(piece.wood_variants[0].albedo_color.is_equal_approx(piece.palette[0]),"repair restores material tone")
			piece.free()
	print("Build visuals 0.59 failures: ",failures)
	quit(1 if failures else 0)
