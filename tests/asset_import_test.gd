extends SceneTree
## Run after Godot imports the project: checks mesh nodes and imported weapon props.
var failures := 0
func check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",detail)

func _initialize() -> void:
	for file in ["blaster-a","blaster-e","blaster-k","blaster-r"]:
		var scene := load("res://assets/blaster/"+file+".glb") as PackedScene
		check(scene!=null,"weapon scene: "+file)
		if scene==null: continue
		var node := scene.instantiate()
		check(node is MeshInstance3D or not node.find_children("*","MeshInstance3D",true,false).is_empty(),"weapon mesh: "+file)
		node.free()
	for file in ["sedan","hatchback-sports","truck"]:
		var scene := load("res://assets/car/"+file+".glb") as PackedScene
		check(scene!=null,"car scene: "+file)
		if scene==null: continue
		var node := scene.instantiate()
		check(node.find_children("wheel*","Node3D",true,false).size()==4,"four wheels: "+file)
		node.free()
	var sam := load("res://assets/characters/Characters_Sam.gltf") as PackedScene
	check(sam!=null,"Sam scene")
	if sam!=null:
		var node := sam.instantiate()
		for prop in ["Pistol","Rifle","SMG","Shotgun"]:
			check(node.find_child(prop,true,false) is Node3D,"original rig prop: "+prop)
		node.free()
	print("Asset import failures: ",failures)
	quit(1 if failures else 0)
