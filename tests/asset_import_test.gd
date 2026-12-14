extends SceneTree
## Run after Godot imports the project: checks mesh nodes and imported weapon props.
var failures := 0
const WEAPON_VISUAL = preload("res://game/weapon_visual.gd")
func check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",detail)

func check_colormap(node: Node, label: String) -> void:
	var meshes: Array = node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D: meshes.append(node)
	var surfaces: int = 0
	for mesh in meshes:
		for index in range(mesh.mesh.get_surface_count()):
			surfaces += 1
			var material: Material = mesh.get_active_material(index)
			check(material is BaseMaterial3D and material.albedo_texture != null, "imported color texture: " + label)
	check(surfaces > 0, "textured surfaces exist: " + label)

func _initialize() -> void:
	for file in ["blaster-a","blaster-e","blaster-k","blaster-r"]:
		var scene := load("res://assets/blaster/"+file+".glb") as PackedScene
		check(scene!=null,"weapon scene: "+file)
		if scene==null: continue
		var node := scene.instantiate()
		check(node is MeshInstance3D or not node.find_children("*","MeshInstance3D",true,false).is_empty(),"weapon mesh: "+file)
		check_colormap(node, file)
		node.free()
	for file in ["sedan","hatchback-sports","truck"]:
		var scene := load("res://assets/car/"+file+".glb") as PackedScene
		check(scene!=null,"car scene: "+file)
		if scene==null: continue
		var node := scene.instantiate()
		check(node.find_children("wheel*","Node3D",true,false).size()==4,"four wheels: "+file)
		check_colormap(node, file)
		node.free()
	for file in ["apple", "burger-cheese", "can-small"]:
		var path: String = "res://assets/food/" + file + ".glb"
		var scene := load(path) as PackedScene
		check(scene != null, "food scene: " + file)
		if scene == null: continue
		var node := scene.instantiate()
		check_colormap(node, file)
		node.free()
	for path in ["res://assets/blaster/crate-small.glb", "res://assets/car/debris-bumper.glb", "res://assets/car/debris-drivetrain.glb", "res://assets/car/debris-plate-a.glb", "res://assets/car/debris-tire.glb"]:
		var scene := load(path) as PackedScene
		check(scene != null, "prop scene: " + path)
		if scene == null: continue
		var node := scene.instantiate()
		check_colormap(node, path)
		node.free()
	var sam := load("res://assets/characters/Characters_Sam.gltf") as PackedScene
	check(sam!=null,"Sam scene")
	if sam!=null:
		var node := sam.instantiate()
		for prop in ["Pistol","Rifle","SMG","Shotgun"]:
			check(node.find_child(prop,true,false) is Node3D,"original rig prop: "+prop)
		node.free()
	var visuals=WEAPON_VISUAL.new()
	var host:=Node3D.new()
	for key in WEAPON_VISUAL.PROPS:
		var art: Node3D=visuals.attach(host,str(key),Vector3.ZERO)
		check(is_instance_valid(art),"original weapon art: "+str(key))
		if not is_instance_valid(art): continue
		var dimensions: Vector3=art.get_meta("model_size")
		var anchor: Vector3=art.get_meta("grip_anchor")
		check(dimensions.is_finite() and dimensions.z>dimensions.y and dimensions.y>dimensions.x,"aligned weapon proportions: "+str(key))
		check(is_equal_approx(dimensions.z,float(WEAPON_VISUAL.LENGTHS[key])),"normalized display length: "+str(key))
		check(anchor.is_finite() and anchor.y>=0.0 and anchor.y<=dimensions.y and absf(anchor.z)<=dimensions.z*0.5,"original grip remains inside art bounds: "+str(key))
		check_colormap(art,"shared original "+str(key))
		check(art.find_children("*","Skeleton3D",true,false).is_empty(),"only static prop instantiated")
	host.free()
	print("Asset import failures: ",failures)
	quit(1 if failures else 0)
