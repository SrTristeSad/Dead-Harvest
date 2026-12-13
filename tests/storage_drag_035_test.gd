extends SceneTree
const FURNITURE=preload("res://game/furniture.gd")
const CARD=preload("res://game/storage_card_button.gd")
const GRID=preload("res://game/storage_drop_grid.gd")

class Receiver extends RefCounted:
	var clicks: int=0
	var drops: int=0
	var side: bool=false
	func move_card(_card: Dictionary,deposit: bool) -> void:
		clicks+=1
		side=deposit
	func can_storage_drop(data: Variant,deposit: bool) -> bool:
		return FURNITURE.drag_matches(data,deposit,42,2,"current")
	func drop_storage_drag(data: Variant,deposit: bool) -> void:
		if can_storage_drop(data,deposit):
			drops+=1
			side=deposit

func _initialize() -> void:
	var payload: Dictionary={"storage_owner":42,"session":2,"signature":"current","card":{"kind":"resource","key":"wood","count":12},"deposit":true}
	assert(FURNITURE.drag_matches(payload,false,42,2,"current"))
	assert(not FURNITURE.drag_matches(payload,true,42,2,"current"))
	assert(not FURNITURE.drag_matches(payload,false,99,2,"current"))
	assert(not FURNITURE.drag_matches(payload,false,42,3,"current"))
	assert(not FURNITURE.drag_matches(payload,false,42,2,"changed"))
	assert(not FURNITURE.drag_matches({"carry_slot":0},false,42,2,"current"))
	assert(not FURNITURE.drag_matches(null,false,42,2,"current"))
	var bad: Dictionary=payload.duplicate(true)
	bad.card={"kind":"empty"}
	assert(not FURNITURE.drag_matches(bad,false,42,2,"current"))
	var receiver := Receiver.new()
	var button := CARD.new()
	button.storage=receiver
	button.deposit=true
	button.card=payload.card
	button.click_transfer()
	assert(receiver.clicks==1 and receiver.side)
	button.dragged=true
	button.click_transfer()
	assert(receiver.clicks==1)
	var empty := CARD.new()
	empty.storage=receiver
	empty.deposit=false
	assert(empty._can_drop_data(Vector2.ZERO,payload))
	empty._drop_data(Vector2.ZERO,payload)
	assert(receiver.drops==1 and not receiver.side)
	var grid := GRID.new()
	grid.storage=receiver
	grid.deposit=false
	assert(grid._can_drop_data(Vector2.ZERO,payload))
	grid._drop_data(Vector2.ZERO,payload)
	assert(receiver.drops==2)
	payload.deposit=false
	assert(not grid._can_drop_data(Vector2.ZERO,payload))
	assert(button._can_drop_data(Vector2.ZERO,payload))
	button._drop_data(Vector2.ZERO,payload)
	assert(receiver.drops==3 and receiver.side)
	button.free()
	empty.free()
	grid.free()
	print("storage_drag_035 checks passed")
	quit()
