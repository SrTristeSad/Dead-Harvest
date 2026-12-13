extends Button
var inventory
var slot_index: int
func _get_drag_data(_at: Vector2) -> Variant:
	if not is_instance_valid(inventory) or inventory.slot_key(slot_index).is_empty(): return null
	var preview := Label.new()
	preview.text=text
	set_drag_preview(preview)
	return {"carry_slot":slot_index}

func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	return data is Dictionary and data.has("carry_slot") and is_instance_valid(inventory) and inventory.valid_slot(int(data.carry_slot)) and inventory.valid_slot(slot_index)

func _drop_data(_at: Vector2, data: Variant) -> void:
	inventory.move_slot(int(data.carry_slot),slot_index)
