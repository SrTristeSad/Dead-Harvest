extends Button
var panel
var ingredient_index: int

func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	if not is_instance_valid(panel) or not data is Dictionary or not data.has("carry_slot"): return false
	return panel.can_place_stack(ingredient_index,int(data.carry_slot))

func _drop_data(_at: Vector2, data: Variant) -> void:
	panel.place_stack(ingredient_index,int(data.carry_slot))

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT:
		if is_instance_valid(panel): panel.clear_cell(ingredient_index)
		accept_event()
