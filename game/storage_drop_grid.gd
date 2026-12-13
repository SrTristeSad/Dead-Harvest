extends GridContainer
## Accept drops on the empty portion of a storage pane, even when it has no items.
var storage
var deposit: bool=false

func _can_drop_data(_at: Vector2,data: Variant) -> bool:
	return is_instance_valid(storage) and storage.can_storage_drop(data,deposit)

func _drop_data(_at: Vector2,data: Variant) -> void:
	if is_instance_valid(storage): storage.drop_storage_drag(data,deposit)
