extends SceneTree
const HOTBAR = preload("res://game/hotbar.gd")
const INVENTORY = preload("res://game/inventory_view.gd")
var failures := 0
func check(ok: bool, message: String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL: ",message)
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var initial := HOTBAR.normalize(null)
	check(initial==HOTBAR.DEFAULTS,"missing preferences restore defaults")
	var changed := HOTBAR.assign(initial,0,"fish")
	check(changed[0]=="fish" and changed[6]=="item:1","existing shortcut swaps")
	check(initial[0]=="item:1","original unchanged")
	changed=HOTBAR.assign(changed,2,"bench")
	check(changed[2]=="bench" and changed.size()==8,"new shortcut replaces selected slot")
	check(HOTBAR.assign(changed,-1,"eat")==changed,"invalid index ignored")
	check(HOTBAR.assign(changed,0,"ammo")==changed,"no direct ammo fabrication shortcut")
	var normalized := HOTBAR.normalize(["fish","fish","unknown",42])
	check(normalized.size()==8,"malformed preferences normalized")
	var seen: Array[String]=[]
	for action in normalized:
		check(HOTBAR.valid(action) and (action=="empty" or not action in seen),"known unique action")
		seen.append(action)
	var file := "user://hotbar_021_test.cfg"
	check(HOTBAR.save_layout(changed,file)==OK,"save preferences")
	check(HOTBAR.load_layout(file)==changed,"load preferences")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	var ui=INVENTORY.new()
	root.add_child(ui)
	check(ui.slots.size()==8 and ui.slot_options.size()==8,"eight configurable slots")
	check(ui.resource_cards.size()==21,"all inventory resource cards")
	check(ui.buttons.has("basic_craft"),"basic crafting button")
	ui.free()
	print("Hotbar 0.21 failures: ",failures)
	quit(1 if failures else 0)
