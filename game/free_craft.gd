extends VBoxContainer
## A virtual work surface. Only the existing craft transaction spends stock.
const ITEMS=preload("res://game/item_presentation.gd")
const PARTS=preload("res://game/recipe_parts.gd")
const PREVIEW=preload("res://game/craft_item_preview.gd")
const CELL=preload("res://game/craft_ingredient_button.gd")
const CARRY=preload("res://game/carry_slots.gd")
var host
var inventory: bool
var side: int
var cells: Array[Dictionary]=[]
var buttons: Array[Button]=[]
var sources:=OptionButton.new()
var amount:=SpinBox.new()
var results:=OptionButton.new()
var craft:=Button.new()
var hint:=Label.new()
var preview:=PREVIEW.new()
var choices: Array[Dictionary]=[]
var signature: String=""
var book: Array[Node]=[]
var heading:=Label.new()
var toggle:=Button.new()
var transfer:=Button.new()

static func pattern(id: String,cost: Dictionary,width: int) -> Array[Dictionary]:
	var small:=PARTS.layout(id,cost)
	if width==2: return small
	var board: Array[Dictionary]=[{},{},{},{},{},{},{},{},{}]
	# The bench has a wider working edge and a centered shaft.
	if id.begins_with("gear_") and (id.ends_with("_axe") or id.ends_with("_pick") or id.ends_with("_tool")):
		var axe:=id.ends_with("_axe")
		var handle: Dictionary=small[2 if axe else 3]
		var n: int=small[0].amount+int(small[1].get("amount",0))
		var width_head:=2 if axe else 3
		for i in range(width_head):
			var units:=ceili(float(n)/(width_head-i))
			board[i]=PARTS.part(small[0].kind,units,"Cabeça")
			n-=units
		if int(handle.amount)>1:
			board[4]=PARTS.part("wood",int(handle.amount)-1,"Cabo")
		board[7]=PARTS.part("wood",1,"Cabo")
	else:
		for i in range(4): board[[0,2,6,8][i]]=small[i]
	return board

static func matches(board: Array[Dictionary],expected: Array[Dictionary]) -> bool:
	if board.size()!=expected.size(): return false
	for i in range(board.size()):
		if board[i].get("kind","")!=expected[i].get("kind","") or board[i].get("amount",0)!=expected[i].get("amount",0): return false
	return true

func setup(panel,in_inventory: bool) -> void:
	host=panel
	inventory=in_inventory
	side=2 if inventory or not host.survival.bench_access() else 3
	for child in host.get_children():
		if child!=self and child is Control: book.append(child)
	var mode:=HBoxContainer.new()
	host.add_child(mode)
	host.move_child(mode,0)
	heading.add_theme_color_override("font_color",Color("d6b575"))
	mode.add_child(heading)
	mode.add_child(toggle)
	toggle.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	toggle.pressed.connect(func(): switch(not visible))
	mode.add_child(transfer)
	transfer.text="Levar receita para a grade"
	transfer.pressed.connect(load_selected)
	var top:=HBoxContainer.new()
	add_child(top)
	sources.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	sources.clip_text=true
	sources.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	top.add_child(sources)
	amount.min_value=1
	amount.max_value=99
	amount.step=1
	amount.prefix="Qtd."
	top.add_child(amount)
	var reset:=Button.new()
	reset.text="Limpar grade"
	reset.pressed.connect(clear)
	top.add_child(reset)
	var row:=HBoxContainer.new()
	add_child(row)
	var grid:=GridContainer.new()
	grid.columns=side
	row.add_child(grid)
	for i in range(side*side):
		cells.append({})
		var button:=CELL.new()
		button.panel=self
		button.ingredient_index=i
		button.custom_minimum_size=Vector2(115,59)
		button.expand_icon=true
		button.clip_text=true
		button.add_theme_font_size_override("font_size",13)
		button.add_theme_constant_override("icon_max_width",24)
		button.pressed.connect(place.bind(i))
		grid.add_child(button)
		buttons.append(button)
	row.add_child(preview)
	preview.setup()
	var result:=VBoxContainer.new()
	row.add_child(result)
	result.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	results.clip_text=true
	results.item_selected.connect(select_result)
	result.add_child(results)
	result.add_child(craft)
	craft.pressed.connect(make)
	hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size.x=205
	hint.add_theme_font_size_override("font_size",14)
	result.add_child(hint)
	switch(false)

func switch(enabled: bool) -> void:
	if not host.pending_recipe.is_empty(): return
	for child in book: child.visible=not enabled
	heading.text=("GRADE LIVRE  %d × %d" % [side,side]) if enabled else "RECEITAS"
	toggle.text="Livro de receitas" if enabled else "Grade livre  %d × %d" % [side,side]
	transfer.visible=not enabled
	visible=enabled
	if enabled:
		if inventory: host.reserved.clear()
		refresh(true)
	else:
		clear()
		host.refresh()

func clear() -> void:
	for i in range(cells.size()): cells[i]={}
	signature=""
	if visible: refresh(true)

func state() -> Dictionary:
	return host.survival.world.rules.living("local")

func load_selected() -> void:
	if not host.pending_recipe.is_empty(): return
	var item: Dictionary=host.recipe(host.selected)
	if item.is_empty(): return
	var cost: Dictionary=host.costs_for(item,state())
	if cost.is_empty(): return
	switch(true)
	cells=pattern(item.id,cost,side)
	refresh(true)
	for i in range(choices.size()):
		if choices[i].id==item.id:
			results.select(i)
			select_result(i)
			break

func can_place_stack(index: int,slot: int) -> bool:
	if not inventory or not visible or index<0 or index>=cells.size(): return false
	var bag=host.survival.world.inventory
	if not bag.opened or not bag.valid_slot(slot): return false
	var stack:=CARRY.stack(state(),bag.slot_key(slot))
	return not stack.is_empty() and sources_for(stack.kind)>=0

func sources_for(kind: String) -> int:
	for i in range(sources.item_count):
		if sources.get_item_metadata(i)==kind: return i
	return -1

func place_stack(index: int,slot: int) -> void:
	if not can_place_stack(index,slot): return
	var bag=host.survival.world.inventory
	var stack:=CARRY.stack(state(),bag.slot_key(slot))
	sources.select(sources_for(stack.kind))
	bag.move_from=-1
	bag.carry_signature=""
	place(index)
	bag.update_view()

func place(index: int) -> void:
	if sources.selected<0: return
	var kind: String=sources.get_item_metadata(sources.selected)
	var used:=int(PARTS.sum_parts(cells).get(kind,0))
	var count:=mini(int(amount.value),int(state().get(kind,0))-used)
	if count<=0:
		hint.text="Sem mais unidades desse material. Botão direito limpa a casa."
		return
	if cells[index].get("kind","")==kind: count+=int(cells[index].amount)
	cells[index]=PARTS.part(kind,count,"")
	refresh(true)

func clear_cell(index: int) -> void:
	cells[index]={}
	refresh(true)

func refresh(force: bool=false) -> void:
	if not visible: return
	var p:=state()
	if p.is_empty(): return
	var stamp:=str(p.get("carry_stacks",{}))+str(p.get("tool_tier",0))+str(CARRY.pack_tier(p))+str(host.survival.homestead.near_camp())
	if not force and stamp==signature: return
	signature=stamp
	var previous: String=sources.get_item_metadata(sources.selected) if sources.selected>=0 else ""
	var kinds: Dictionary={}
	choices.clear()
	results.clear()
	for item in host.recipes:
		if side==2 and item.bench: continue
		var cost: Dictionary=host.costs_for(item,p)
		if cost.is_empty(): continue
		for key in cost:
			if int(p.get(key,0))>0: kinds[key]=true
		if matches(cells,pattern(item.id,cost,side)):
			choices.append(item)
			results.add_item(item.title)
	sources.clear()
	for key in kinds:
		sources.add_item("%s  × %d" % [ITEMS.resource_name(key),p[key]])
		sources.set_item_metadata(sources.item_count-1,key)
		if previous==key: sources.select(sources.item_count-1)
	for i in range(cells.size()):
		var cell:=cells[i]
		var button:=buttons[i]
		button.icon=null if cell.is_empty() else ITEMS.texture(ITEMS.resource_icon(cell.kind))
		button.text="+" if cell.is_empty() else "%s ×%d" % [ITEMS.resource_name(cell.kind),cell.amount]
		button.tooltip_text=button.text if not cell.is_empty() else "Clique para inserir o material selecionado"
	results.visible=choices.size()>1
	select_result(0)
	if kinds.is_empty() and choices.is_empty():
		hint.text="Sem materiais na mochila. Abra o livro de receitas para ver o que coletar."

func select_result(index: int) -> void:
	if choices.is_empty():
		preview.hide()
		preview.shown=""
		craft.disabled=true
		craft.text="Sem combinação"
		hint.text="Escolha o material e a quantidade. Clique nas casas para colocar. Botão direito limpa."
		return
	var item:=choices[index]
	var error: String=host.recipe_error(item,state())
	preview.show_recipe(host.survival.world,item,state())
	craft.disabled=not error.is_empty()
	craft.text="Fabricar • "+str(item.title)
	hint.text=error if craft.disabled else "O custo só é cobrado ao fabricar. Sem espaço, o resultado vai para o chão."

func make() -> void:
	var index:=results.selected
	if index<0 or index>=choices.size(): return
	var item:=choices[index]
	var p:=state()
	if not matches(cells,pattern(item.id,host.costs_for(item,p),side)) or not host.recipe_error(item,p).is_empty():
		refresh(true)
		return
	if inventory:
		var feedback: String=host.survival.craft_from_inventory(item.id)
		clear()
		hint.text=feedback
	else:
		# Reuse the actual workbench animation, cancellation and payment path.
		switch(false)
		host.select_category(item.group)
		host.select_recipe(item.id)
		if host.selected==item.id: host.execute_selected()
