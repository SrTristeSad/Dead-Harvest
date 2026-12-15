extends SceneTree
const UI = preload("res://game/ui_identity.gd")
const INVENTORY = preload("res://game/inventory_view.gd")
const RULES = preload("res://game/rules.gd")
const CARRY = preload("res://game/carry_slots.gd")
const ITEMS=preload("res://game/item_presentation.gd")
const LOOT=preload("res://game/loot.gd")
const RESULTS=preload("res://game/loot_results.gd")

class MockWorld extends Node:
	var rules = RULES.new()

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var mock = MockWorld.new()
	root.add_child(mock)
	mock.rules.survival_mode=true
	var p: Dictionary=mock.rules.join("local")
	p.wood=12
	CARRY.sync(p)
	var ui=INVENTORY.new()
	ui.world=mock
	root.add_child(ui)
	assert(UI.theme()==UI.theme())
	assert(ui.panel.theme==UI.theme())
	assert(UI.theme().get_color("font_color","Button")==UI.TEXT)
	assert(UI.theme().get_stylebox("focus","Button") is StyleBoxFlat)
	assert(not UI.theme().get_stylebox("focus","Button").draw_center)
	assert(ui.style(true).border_color==UI.ACCENT)
	assert(ui.carry_buttons.size()==34)
	assert(ui.slots.size()==8)
	assert(not ui.totals_panel.visible and not ui.build_panel.visible)
	ui.refresh_carry(p)
	assert(ui.carry_buttons[0].visible and ui.carry_buttons[1].visible)
	assert(not ui.carry_buttons[2].visible and not ui.carry_grid.visible)
	assert(ui.layout_note.text.contains(" / 2 "))
	var wood_slot: int=-1
	for i in range(2):
		if CARRY.stack(p,ui.slot_key(i)).get("kind","")=="wood": wood_slot=i
	assert(wood_slot>=0)
	assert(ui.carry_buttons[wood_slot].icon==ui.item_texture("wood"))
	assert(INVENTORY.RESOURCE_CARDS==ITEMS.RESOURCE_CARDS)
	for card in ITEMS.RESOURCE_CARDS:
		assert(ITEMS.resource_name(card[0])==card[1])
		assert(ITEMS.resource_icon(card[0])==card[2])
		assert(ResourceLoader.exists("res://assets/ui/%s.svg" % card[2]))
		assert(ITEMS.texture(card[2])==ui.item_texture(card[2]))
	for key in LOOT.KEYS+["ammo"]:
		assert(not ITEMS.name_for(key,{key:1}).is_empty())
		assert(ITEMS.texture(ITEMS.icon_for(key,{key:1}))!=null)
	for item in [{"kind":"axe","tier":1,"wear":0},{"kind":"pick","tier":2,"wear":0},{"kind":"rod","tier":1,"wear":0},{"kind":"gun","model":"pistol"},{"kind":"armor","tier":1,"wear":0},{"kind":"armor","tier":2,"wear":0}]:
		var payload: Dictionary={"equipment":item}
		var icon: String=ITEMS.icon_for("equipment",payload)
		assert(ResourceLoader.exists("res://assets/ui/%s.svg" % icon))
		assert(ITEMS.texture(icon)==ui.item_texture(icon))
		assert(not ITEMS.name_for("equipment",payload).is_empty())
	assert(ITEMS.texture("")==null and ITEMS.texture("missing_test_icon")==ITEMS.texture("chest"))
	assert(RESULTS.amount_for(5,0)==1 and RESULTS.amount_for(5,1)==3 and RESULTS.amount_for(5,2)==5 and RESULTS.amount_for(5,3,20)==5)
	var unchanged: Dictionary=p.duplicate(true)
	RESULTS.available(p,"wood",{"wood":10})
	assert(p==unchanged)

	assert(CARRY.upgrade_pack(p))
	ui.refresh_carry(p)
	assert(ui.carry_grid.visible and ui.carry_buttons[7].visible and ui.carry_buttons[17].visible)
	assert(not ui.carry_buttons[18].visible)
	for i in range(8):
		assert(ui.carry_buttons[i].get_parent()==ui.carry_buttons[0].get_parent())
	for i in range(8,34):
		assert(ui.carry_buttons[i].get_parent()==ui.carry_grid)
	ui.toggle_section(ui.totals_panel,ui.buttons.totals_toggle,"Recursos e estado do jogador")
	assert(ui.totals_panel.visible)
	ui.toggle_section(ui.totals_panel,ui.buttons.totals_toggle,"Recursos e estado do jogador")
	assert(not ui.totals_panel.visible)
	ui.free()
	mock.free()
	print("inventory_ui_042 checks passed")
	quit()
