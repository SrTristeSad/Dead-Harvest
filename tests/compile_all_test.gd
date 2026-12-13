extends SceneTree
## Load every production and test script, including scripts not used by the main scene.
## Run after editor import: godot --headless --path . -s tests/compile_all_test.gd
const FOLDERS := ["res://game","res://tests"]
const SELF_PATH := "res://tests/compile_all_test.gd"

func _initialize() -> void:
	var checked: int=0
	var failed: int=0
	for folder in FOLDERS:
		var directory: DirAccess=DirAccess.open(folder)
		if directory==null:
			printerr("FAIL: cannot open ",folder)
			failed+=1
			continue
		var names: PackedStringArray=directory.get_files()
		names.sort()
		for name in names:
			if not name.ends_with(".gd"): continue
			var path: String=folder.path_join(name)
			if path==SELF_PATH: continue
			checked+=1
			var script: GDScript=ResourceLoader.load(path,"GDScript") as GDScript
			if script==null or not script.can_instantiate():
				printerr("FAIL: invalid script ",path)
				failed+=1
	print("Script validation: ",checked," checked; ",failed," failed")
	quit(1 if failed>0 or checked==0 else 0)
