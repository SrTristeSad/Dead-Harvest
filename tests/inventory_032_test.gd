extends SceneTree
const INVENTORY = preload("res://game/inventory_view.gd")
const RULES = preload("res://game/rules.gd")
var failures := 0
func check(ok: bool, message: String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL: ",message)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var rules := RULES.new()
	var p := rules.join("local")
	var v := INVENTORY.view(rules.snapshot("local"),[],"pistol",false,false,0,false)
	check(v.selected==1 and v.clip==12 and v.ammo==24,"initial weapon and stock")
	check(not v.can_craft and not v.can_reload and not v.can_eat,"initial actions disabled")
	p.iron=9
	p.food=2
	p.hp=70
	p.clip=2
	p.perks=["supplier","recycler","medic"]
	v=INVENTORY.view(rules.snapshot("local"),p.perks,"pistol",true,false,0,false)
	check(v.selected==0 and v.cost==3 and v.batch==32 and v.heal==35,"perks and tool selection")
	check(v.can_craft and v.can_reload and v.can_eat,"valid actions enabled")
	check(rules.craft("local"),"authoritative craft")
	v=INVENTORY.view(rules.snapshot("local"),p.perks,"pistol",false,true,4,false)
	check(v.selected==2 and v.kind==4 and v.iron==6 and v.ammo==56,"construction selection and live stock")
	rules.boss_kill("local")
	v=INVENTORY.view(rules.snapshot("local"),p.perks,"pistol",false,false,0,true)
	check(v.legend and v.capacity==40 and v.normal=="Pistola" and v.cost==3,"legend uses normal crafting cost")
	check(v.selected==-1 and not v.can_equip,"vehicle blocks equipment selection")
	# Instantiate the new presentation without generating the full world.
	var ui=INVENTORY.new()
	root.add_child(ui)
	check(ui.slots.size()==8 and ui.piece_buttons.size()==INVENTORY.BUILD.NAMES.size() and ui.piece_buttons[INVENTORY.BUILD.STAIRS].text.contains("Escada") and not ui.opened,"quickbar and piece cards created")
	ui.free()
	print("Inventory 0.32 failures: ",failures)
	quit(1 if failures else 0)
