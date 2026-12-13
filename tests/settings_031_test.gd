extends SceneTree
const SETTINGS = preload("res://game/local_settings.gd")
const RETICLE = preload("res://game/reticle.gd")
var failures := 0
func check(ok: bool, label: String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL: ",label)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var defaults := SETTINGS.normalize({})
	check(defaults==SETTINGS.DEFAULTS,"preserve initial preferences")
	check(is_equal_approx(SETTINGS.mouse_factor(defaults,0.0),0.002),"original hip sensitivity")
	check(is_equal_approx(SETTINGS.mouse_factor(defaults,1.0),0.0011),"original aim sensitivity")
	var clamped := SETTINGS.normalize({"sensitivity":99.0,"aim_sensitivity":-4.0,"volume":-2.0,"fullscreen":"yes","reticle_color":999,"reticle_style":-2,"resolution":999,"reticle_scale":0.0})
	check(clamped.sensitivity==3.0 and clamped.aim_sensitivity==0.25 and clamped.volume==0.0,"input clamped")
	check(not clamped.fullscreen and clamped.resolution==3 and clamped.reticle_color==3 and clamped.reticle_style==0,"enum bounds and type checks")
	check(is_equal_approx(clamped.reticle_scale,0.7),"reticle scale clamped")
	check(SETTINGS.normalize({"sensitivity":NAN,"volume":"bad"})==defaults,"malformed values use defaults")
	var path := "user://settings_test_%d.cfg" % Time.get_ticks_usec()
	check(SETTINGS.save_values(clamped,path)==OK,"save preferences")
	check(SETTINGS.load_values(path)==clamped,"round trip")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var reticle=RETICLE.new()
	reticle.configure(Color.GREEN,1,1.4)
	check(reticle.tint==Color.GREEN and reticle.style==1 and is_equal_approx(reticle.scale_factor,1.4),"reticle preferences")
	reticle.free()
	var world=load("res://game/main.tscn").instantiate()
	root.add_child(world)
	world.open_settings()
	check(world.settings_open(),"settings accessible from lobby")
	var previous: float=world.local_settings.sensitivity
	world.settings_menu.fields.sensitivity.value=0.25 if previous>0.25 else 3.0
	world.settings_menu.close()
	check(not world.settings_open() and is_equal_approx(world.local_settings.sensitivity,previous),"cancel closes menu")
	world.queue_free()
	print("Settings 0.31 failures: ",failures)
	quit(1 if failures else 0)
