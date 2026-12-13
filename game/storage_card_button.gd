extends Button
## A card can be a drag source, a target, or both. The owner performs all mutations.
var storage
var card: Dictionary={}
var deposit: bool=false
var dragged: bool=false

func _ready() -> void:
	button_down.connect(func(): dragged=false)
	pressed.connect(click_transfer)

func click_transfer() -> void:
	if not dragged and is_instance_valid(storage) and card.get("kind","empty")!="empty":
		storage.move_card(card,deposit)

func _get_drag_data(_at: Vector2) -> Variant:
	if not is_instance_valid(storage): return null
	var payload: Dictionary=storage.make_storage_drag(card,deposit)
	if payload.is_empty(): return null
	dragged=true
	var preview := Label.new()
	preview.text=text
	preview.add_theme_font_size_override("font_size",16)
	set_drag_preview(preview)
	return payload

func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	return is_instance_valid(storage) and storage.can_storage_drop(data,deposit)

func _drop_data(_at: Vector2, data: Variant) -> void:
	if is_instance_valid(storage): storage.drop_storage_drag(data,deposit)
