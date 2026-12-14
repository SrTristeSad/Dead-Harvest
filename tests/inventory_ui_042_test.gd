extends SceneTree
const UI = preload("res://game/ui_identity.gd")
const INVENTORY = preload("res://game/inventory_view.gd")
const RULES = preload("res://game/rules.gd")
const CARRY = preload("res://game/carry_slots.gd")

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
