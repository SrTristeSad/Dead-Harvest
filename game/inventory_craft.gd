extends "res://game/craft_grid.gd"
## Materials are reserved visually, not removed from inventory until the result is clicked.
## Selecting a recipe disambiguates tools that have identical material costs.
var picker: OptionButton
var ingredients: Array[Button]=[]
var ingredient_kinds: Array[String]=[]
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
	label_for(header,"FABRICAÇÃO 2 × 2",17)
	picker=OptionButton.new()
	picker.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	header.add_child(picker)
	for item in recipes: picker.add_item(str(item.title))
	picker.item_selected.connect(choose_recipe)
	var fill := Button.new()
	fill.text="Preencher"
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
		var cell := Button.new()
		cell.custom_minimum_size=Vector2(92,48)
		cell.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
		cell.vertical_icon_alignment=VERTICAL_ALIGNMENT_TOP
		cell.add_theme_constant_override("icon_max_width",24)
		cell.pressed.connect(click_ingredient.bind(i))
		squares.add_child(cell)
		ingredients.append(cell)
	var arrow := label_for(line,"→",26)
	arrow.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	action=Button.new()
	action.custom_minimum_size=Vector2(154,100)
	action.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
	action.vertical_icon_alignment=VERTICAL_ALIGNMENT_TOP
	action.add_theme_constant_override("icon_max_width",44)
	action.pressed.connect(execute_selected)
	line.add_child(action)
	var column := VBoxContainer.new()
	column.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	line.add_child(column)
	status=label_for(column,"",14)
	feedback=label_for(column,"",14)
	label_for(column,"Selecione a receita e preencha, ou selecione uma pilha abaixo e clique no quadrado. Clique no resultado para fabricar.",13)
	add_child(HSeparator.new())
	var initial: int=0
	for i in range(recipes.size()):
		if recipes[i].id=="gear_wood_pick":
			initial=i
			break
	picker.select(initial)
	choose_recipe(initial)

func choose_recipe(index: int) -> void:
	if index<0 or index>=recipes.size(): return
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
	var signature: String=str(cost)
	if recipe_signature==signature: return
	recipe_signature=signature
	reserved.clear()
	ingredient_kinds.clear()
	for kind in cost: ingredient_kinds.append(str(kind))

func fill_ingredients() -> void:
	var p: Dictionary=state()
	var cost: Dictionary=costs()
	reconcile_costs(cost)
	for kind in cost: reserved[kind]=mini(int(cost[kind]),int(p.get(kind,0)))
	last_signature=""
	refresh()

func click_ingredient(index: int) -> void:
	if index>=ingredient_kinds.size(): return
	var kind: String=ingredient_kinds[index]
	var inventory=survival.world.inventory
	var p: Dictionary=state()
	var stack: Dictionary=CARRY.stack(p,inventory.slot_key(inventory.move_from))
	if stack.is_empty():
		reserved.erase(kind)
	elif str(stack.kind)==kind:
		var cost: Dictionary=costs()
		reserved[kind]=mini(int(cost[kind]),mini(int(p.get(kind,0)),int(reserved.get(kind,0))+int(stack.count)))
		inventory.move_from=-1
		inventory.carry_signature=""
		inventory.update_view()
	else:
		feedback.text="Este quadrado pede "+str(LABELS.get(kind,kind))
	last_signature=""
	refresh()

func prepared(cost: Dictionary,p: Dictionary) -> bool:
	if cost.size()>4: return false
	for kind in cost:
		if int(reserved.get(kind,0))<int(cost[kind]) or int(p.get(kind,0))<int(cost[kind]): return false
	return true

func refresh() -> void:
	if not is_instance_valid(action): return
	var item: Dictionary=recipe(selected)
	var p: Dictionary=state()
	if item.is_empty() or p.is_empty():
		action.disabled=true
		return
	var cost: Dictionary=costs_for(item,p)
	reconcile_costs(cost)
	for kind in cost: reserved[kind]=mini(int(reserved.get(kind,0)),mini(int(cost[kind]),int(p.get(kind,0))))
	var error: String=recipe_error(item,p)
	if is_instance_valid(survival.world.player.car): error="Saia do veículo para fabricar."
	var ready: bool=error.is_empty() and prepared(cost,p)
	var signature: String=str(selected)+str(cost)+str(reserved)+error+str(ready)
	if signature==last_signature: return
	last_signature=signature
	for i in range(ingredients.size()):
		var cell: Button=ingredients[i]
		cell.disabled=i>=ingredient_kinds.size()
		if cell.disabled:
			cell.text="—"
			cell.icon=null
			continue
		var kind: String=ingredient_kinds[i]
		var icon_key: String=kind if ResourceLoader.exists("res://assets/ui/%s.svg" % kind) else "tool"
		cell.icon=texture_for(icon_key)
		cell.text="%s %d/%d" % [LABELS.get(kind,kind),reserved.get(kind,0),cost[kind]]
		cell.tooltip_text="Clique para preencher com a pilha selecionada ou limpar."
	action.icon=texture_for(str(item.icon))
	action.text=str(item.title)
	action.disabled=not ready
	status.text=error if not error.is_empty() else ("Clique no resultado. Sem espaço? O item cai no chão." if ready else "Coloque os materiais ou use Preencher.")
	status.modulate=Color("9fd6a6") if ready else Color("d6b575")

func execute_selected() -> void:
	refresh()
	if action.disabled: return
	var result: String=survival.craft_from_inventory(selected)
	feedback.text=result
	# Nothing is held in these visual squares; the authoritative recipe paid once.
	reserved.clear()
	last_signature=""
	refresh()

func clear_ingredients() -> void:
	reserved.clear()
	last_signature=""
