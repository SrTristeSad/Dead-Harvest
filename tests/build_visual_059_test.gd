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
	# Shared mesh identity and independent conditions, including ghost placement.
	var a=PIECE.new()
	var b=PIECE.new()
	var ghost=PIECE.new()
	a.configure(Vector2i.ZERO,0,0,"local")
	b.configure(Vector2i(1,0),0,1,"local")
	ghost.configure(Vector2i.ZERO,0,0,"local",true)
	var a_meshes: Array[Node]=a.find_children("*","MeshInstance3D",true,false)
	var b_meshes: Array[Node]=b.find_children("*","MeshInstance3D",true,false)
	var ghost_meshes: Array[Node]=ghost.find_children("*","MeshInstance3D",true,false)
	check(a_meshes.size()==b_meshes.size() and a_meshes.size()==ghost_meshes.size(),"same render groups for preview and built pieces")
	for i in range(a_meshes.size()):
		check(a_meshes[i].mesh==b_meshes[i].mesh and a_meshes[i].mesh==ghost_meshes[i].mesh,"repeated construction shares render geometry")
		check(a_meshes[i].material_override!=b_meshes[i].material_override,"per-piece damage materials remain independent")
	a.set_health(1)
	check(b.wood_variants[0].albedo_color==PIECE.WOOD_COLORS[0],"damaging one wall does not darken another")
	check(ghost.find_children("*","CollisionShape3D",true,false).is_empty(),"preview remains nonphysical")
	var slab: Array=VISUAL.boards(2,Vector3.ZERO,Vector3(3.98,0.18,3.98))
	var ramp: Array=VISUAL.boards(4,Vector3.ZERO,Vector3(3.98,0.18,3.98))
	check(ramp.size()>slab.size(),"ramps feature distinct traction slats")
	for piece in [a,b,ghost]: piece.free()
	for material in range(3):
		var door=PIECE.new()
		door.configure(Vector2i.ZERO,BUILD.DOOR,0,"local",false,0,material)
		var hardware: Node3D=door.door_panel.get_node_or_null("DoorHardware")
		check(is_instance_valid(hardware),"door includes attached hardware")
		var col_count: int=door.find_children("*","CollisionShape3D",true,false).size()
		check(col_count==BUILD.parts(BUILD.DOOR).size()+1,"door hardware does not create a new collider")
		door.set_door_open(true)
		check(door.door_panel.transform.is_equal_approx(door.door_collision.transform),"opening moves visual leaf and original collider together")
		door.free()
	print("Build visuals 0.59 failures: ",failures)
	quit(1 if failures else 0)
