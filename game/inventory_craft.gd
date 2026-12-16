extends "res://game/craft_grid.gd"
## Material portions are reserved visually and paid only by the authoritative recipe.
const PARTS = preload("res://game/recipe_parts.gd")
const CELL = preload("res://game/craft_ingredient_button.gd")
var picker: OptionButton
var ingredients: Array[Button]=[]
var components: Array[Dictionary]=[]
var reserved: Dictionary={}
var feedback: Label
var recipe_signature: String=""
var last_signature: String=""

func setup(controller) -> void:
	survival=controller
	recipes=catalogue().filter(func(item: Dictionary): return not bool(item.bench))
	add_theme_constant_override("separation",5)
	var header := HBoxContainer.new()
	add_child(header)
	var heading: Label=label_for(header,"FABRICAÇÃO 2 × 2",17)
	heading.autowrap_mode=TextServer.AUTOWRAP_OFF
	heading.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
	picker=OptionButton.new()
	picker.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	picker.custom_minimum_size.y=34
	picker.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	picker.clip_text=true
	header.add_child(picker)
	for item in recipes:
		picker.add_item(str(item.title))
	picker.item_selected.connect(choose_recipe)
	var fill := Button.new()
	fill.text="Preencher"
	fill.custom_minimum_size=Vector2(100,34)
	fill.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	fill.pressed.connect(fill_ingredients)
	header.add_child(fill)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation",12)
	add_child(line)
	var squares := GridContainer.new()
	squares.columns=2
	squares.add_theme_constant_override("h_separation",4)
	squares.add_theme_constant_override("v_separation",4)
	line.add_child(squares)
	for i in range(4):
		var cell := CELL.new()
		cell.panel=self
		cell.ingredient_index=i
		cell.custom_minimum_size=Vector2(120,62)
		cell.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
		cell.vertical_icon_alignment=VERTICAL_ALIGNMENT_TOP
		cell.add_theme_constant_override("icon_max_width",24)
		cell.add_theme_font_size_override("font_size",12)
		cell.pressed.connect(click_ingredient.bind(i))
		squares.add_child(cell)
		ingredients.append(cell)
	var arrow := label_for(line,"→",26)
	arrow.autowrap_mode=TextServer.AUTOWRAP_OFF
	arrow.custom_minimum_size.x=24
	arrow.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	action=Button.new()
	action.custom_minimum_size=Vector2(156,128)
	action.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
	action.vertical_icon_alignment=VERTICAL_ALIGNMENT_TOP
	action.add_theme_constant_override("icon_max_width",44)
	action.pressed.connect(execute_selected)
	line.add_child(action)
	var column := VBoxContainer.new()
	column.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	column.custom_minimum_size.x=270
	line.add_child(column)
	item_preview=ITEM_PREVIEW.new()
	column.add_child(item_preview)
	item_preview.setup()
	status=label_for(column,"",14)
	feedback=label_for(column,"",14)
	label_for(column,"Arraste materiais ou use Preencher.\nBotão direito limpa. Clique no resultado.",13)
	add_child(HSeparator.new())
	var initial: int=0
	for i in range(recipes.size()):
		if recipes[i].id=="gear_wood_pick":
			initial=i
			break
	choose_recipe(initial)
	free_grid=FREE_GRID.new()
	add_child(free_grid)
	free_grid.setup(self,true)

func choose_recipe(index: int) -> void:
	if index<0 or index>=recipes.size(): return
	picker.select(index)
	selected=str(recipes[index].id)
	reserved.clear()
	recipe_signature=""
	last_signature=""
	feedback.text=""
	refresh()

func state() -> Dictionary:
	return survival.world.rules.living("local")

func costs() -> Dictionary:
	var item: Dictionary=recipe(selected)
	return {} if item.is_empty() else costs_for(item,state())

func reconcile_costs(cost: Dictionary) -> void:
	var signature: String=selected+str(cost)
	if recipe_signature==signature: return
	recipe_signature=signature
	reserved.clear()
	components=PARTS.layout(selected,cost)

func fill_ingredients() -> void:
	var p: Dictionary=state()
	var cost: Dictionary=costs()
	reconcile_costs(cost)
	reserved=PARTS.filled(components,p)
	last_signature=""
	refresh()

func can_place_stack(index: int, slot: int) -> bool:
	if index<0 or index>=components.size() or components[index].is_empty(): return false
	var inventory=survival.world.inventory
	if not inventory.opened or not inventory.valid_slot(slot): return false
	var cell: Dictionary=components[index]
	var p: Dictionary=state()
	var stack: Dictionary=CARRY.stack(p,inventory.slot_key(slot))
	return str(stack.get("kind",""))==str(cell.kind) and int(stack.get("count",0))>0 and int(reserved.get(index,0))<int(cell.amount)

func place_stack(index: int, slot: int) -> void:
	if not can_place_stack(index,slot): return
	var inventory=survival.world.inventory
	var p: Dictionary=state()
	var cell: Dictionary=components[index]
	var stack: Dictionary=CARRY.stack(p,inventory.slot_key(slot))
	var available: int=maxi(0,int(p.get(cell.kind,0))-PARTS.reserved_for(components,reserved,str(cell.kind),index))
	var amount: int=mini(int(cell.amount),mini(available,int(reserved.get(index,0))+int(stack.count)))
	if amount>0: reserved[index]=amount
	inventory.move_from=-1
	inventory.carry_signature=""
	last_signature=""
	inventory.update_view()
	refresh()

func clear_cell(index: int) -> void:
	reserved.erase(index)
	last_signature=""
	refresh()

func click_ingredient(index: int) -> void:
	if index>=components.size() or components[index].is_empty(): return
	var inventory=survival.world.inventory
	if inventory.move_from<0:
		clear_cell(index)
	elif can_place_stack(index,int(inventory.move_from)):
		place_stack(index,int(inventory.move_from))
	else:
		feedback.text="Este componente pede "+str(LABELS.get(components[index].kind,components[index].kind))

func prepared(cost: Dictionary,p: Dictionary) -> bool:
	if PARTS.sum_parts(components)!=cost: return false
	for i in range(components.size()):
		if components[i].is_empty(): continue
		if int(reserved.get(i,0))<int(components[i].amount): return false
	return PARTS.missing(cost,p).is_empty()

func destination(item: Dictionary,p: Dictionary,cost: Dictionary) -> String:
	if str(item.id).begins_with("place_") or str(item.id).begins_with("assemble_furniture_"): return "Resultado no inventário ou no chão. Selecione o móvel e use botão direito para instalar."
	if item.id=="backpack": return "Resultado: mochila equipada."
	if str(item.id).begins_with("gear_") or str(item.id).begins_with("assemble_") or item.id=="rod":
		var trial: Dictionary=p.duplicate(true)
		for kind in cost: trial[kind]=int(trial.get(kind,0))-int(cost[kind])
		if not CARRY.room(trial):
			return "Resultado: no chão (sem espaço livre)."
		return "Resultado: inventário."
	return "O resultado que não couber será largado no chão."

func refresh() -> void:
	if is_instance_valid(free_grid) and free_grid.visible:
		free_grid.refresh()
		return
	if not is_instance_valid(action): return
	var item: Dictionary=recipe(selected)
	var p: Dictionary=state()
	if item.is_empty() or p.is_empty():
		action.disabled=true
		return
	var cost: Dictionary=costs_for(item,p)
	reconcile_costs(cost)
	reserved=PARTS.clamp_reservations(components,reserved,p)
	var error: String=recipe_error(item,p)
	if is_instance_valid(survival.world.player.car): error="Saia do veículo para fabricar."
	var ready: bool=error.is_empty() and prepared(cost,p)
	var missing: Dictionary=PARTS.missing(cost,p)
	var signature: String=str(selected)+str(cost)+str(reserved)+str(missing)+error+str(ready)
	if ready: signature+=str(p.get("carry_slots",[]))+str(p.get("carry_stacks",{}))+str(p.get("carry_overflow",[]))
	if signature==last_signature: return
	last_signature=signature
	for i in range(ingredients.size()):
		var cell: Button=ingredients[i]
		var component: Dictionary=components[i]
		cell.disabled=component.is_empty()
		if cell.disabled:
			cell.text="—"
			cell.icon=null
			cell.tooltip_text=""
			cell.modulate=Color(0.55,0.59,0.56)
			continue
		var kind: String=component.kind
		var icon_key: String=kind if ResourceLoader.exists("res://assets/ui/%s.svg" % kind) else "tool"
		cell.icon=texture_for(icon_key)
		var placed: int=int(reserved.get(i,0))
		var needed: int=int(component.amount)
		cell.text="%s\n%s %d/%d" % [component.purpose,LABELS.get(kind,kind),placed,needed]
		cell.tooltip_text="%s: %d unidades de %s. Possui %d no total. Arraste uma pilha ou use Preencher." % [component.purpose,needed,LABELS.get(kind,kind),int(p.get(kind,0))]
		cell.modulate=Color("b9dfa9") if placed>=needed else (Color("e5a592") if missing.has(kind) else Color.WHITE)
	item_preview.show_recipe(survival.world,item,p)
	action.icon=texture_for(str(item.icon))
	action.text=str(item.title)
	action.disabled=not ready
	if not missing.is_empty():
		var shortages := PackedStringArray()
		for kind in missing: shortages.append("%d %s" % [missing[kind],LABELS.get(kind,kind)])
		status.text="Falta: "+" + ".join(shortages)
		if not error.is_empty() and error!="Materiais insuficientes.": status.text+="\n"+error
	elif not error.is_empty(): status.text=error
	elif ready: status.text=destination(item,p,cost)
	else: status.text="Materiais disponíveis. Complete os componentes."
	status.modulate=Color("9fd6a6") if ready else Color("d6b575")

func execute_selected() -> void:
	refresh()
	if action.disabled: return
	var result: String=survival.craft_from_inventory(selected)
	feedback.text=result
	reserved.clear()
	last_signature=""
	refresh()

func clear_ingredients() -> void:
	if is_instance_valid(free_grid): free_grid.clear()
	reserved.clear()
	last_signature=""
