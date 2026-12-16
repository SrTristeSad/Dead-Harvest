extends VBoxContainer
## Shares the B menu, item artwork, physical slots and placement rules.
const CARRY=preload("res://game/carry_slots.gd")
const ITEMS=preload("res://game/item_presentation.gd")
const RULES=preload("res://game/rules.gd")
const UI=preload("res://game/ui_identity.gd")
const PAGES:=["Estruturas","Móveis","Recursos","Equipamentos","Todos"]
const FURNITURE=preload("res://game/furniture.gd")
const USES:={
	"table":"Guardar até 40 itens", "chair":"Descansar e recuperar vida", "sofa":"Descansar e recuperar vida",
	"bed":"Dormir e renascer", "chest":"Guardar até 240 itens", "shelf":"Guardar até 120 itens",
	"bench":"Fabricar na grade 3 × 3", "furnace":"Fundir materiais", "recycler":"Moldar metal líquido",
	"pump":"Captar água na margem", "shower":"Tomar banho", "switch":"Controlar um circuito", "floodlight":"Iluminar à distância",
	"generator":"Gerar energia com carvão", "lamp":"Iluminar com energia", "torch":"Iluminar com madeira",
	"rain_collector":"Captar chuva", "water_tank":"Armazenar água", "water_station":"Tratar água",
	"sprinkler":"Irrigar plantações", "trough_feed":"Alimentar animais", "trough_water":"Dar água aos animais"
}
var search:=LineEdit.new()
var menu
var structures: Control
var tabs: Array[Button]=[]
var grid: GridContainer
var scroll: ScrollContainer
var status: Label
var page:=0
var entries: Array[Dictionary]=[]

func setup(owner_menu,construction: Control) -> void:
	menu=owner_menu
	structures=construction
	var row:=HBoxContainer.new()
	add_child(row)
	for i in range(PAGES.size() if menu.world.creative_mode else 2):
		var tab:=Button.new()
		tab.text=PAGES[i]
		tab.toggle_mode=true
		tab.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		tab.pressed.connect(select_page.bind(i))
		row.add_child(tab)
		tabs.append(tab)
	search.placeholder_text="Pesquisar itens, móveis e equipamentos"
	search.clear_button_enabled=true
	search.text_changed.connect(filter_items)
	add_child(search)
	scroll=ScrollContainer.new()
	scroll.custom_minimum_size.y=300
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	grid=GridContainer.new()
	grid.columns=3
	grid.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(grid)
	status=Label.new()
	status.add_theme_color_override("font_color",UI.ACCENT)
	status.add_theme_font_size_override("font_size",14)
	add_child(status)
	select_page(0)

func add_entry(key: String,equipment: Dictionary={}) -> void:
	var payload: Dictionary={"equipment":equipment}
	var title:=ITEMS.name_for(key,payload)
	var icon:=ITEMS.icon_for(key,payload)
	if equipment.get("kind","") in ["pick","axe","rod"]: title=RULES.item_name(equipment)
	var amount: int=int(CARRY.LIMITS.get(key,1))
	var button:=Button.new()
	button.icon=ITEMS.texture(icon)
	button.expand_icon=true
	button.add_theme_constant_override("icon_max_width",26)
	button.add_theme_font_size_override("font_size",13)
	button.custom_minimum_size=Vector2(198,48)
	button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	button.text=title+(" ×%d" % amount if amount>1 else "")
	if key.begins_with("furniture_"):
		var kind:=key.trim_prefix("furniture_")
		var pack: Dictionary=menu.world.rules.living("local")
		var price:="Livre"
		if not menu.world.creative_mode:
			var costs:=FURNITURE.recipe_cost(kind)
			var bill:=PackedStringArray()
			for part in costs: bill.append("%d %s" % [costs[part],str(FURNITURE.LABELS.get(part,part)).to_lower()])
			price="Pronto na mochila" if int(pack.get(key,0))>0 else " + ".join(bill)
		button.text="%s\n%s\n%s" % [title,USES.get(kind,"Usar"),price]
		button.custom_minimum_size.y=73
	button.tooltip_text=button.text
	button.clip_text=true
	button.pressed.connect(take.bind(entries.size()))
	grid.add_child(button)
	entries.append({"key":key,"equipment":equipment,"title":title,"amount":amount})

func filter_items(value: String) -> void:
	var query:=value.strip_edges().to_lower()
	var found:=0
	for i in entries.size():
		var show_item: bool=query.is_empty() or str(entries[i].title).to_lower().contains(query)
		grid.get_child(i).visible=show_item
		if show_item: found+=1
	scroll.scroll_vertical=0
	status.text="Nenhum item encontrado." if found==0 else "%d opções • Clique para pegar ou posicionar. E abre a mochila." % found

func select_page(index: int) -> void:
	if index<0 or index>=tabs.size(): return
	page=index
	for i in range(tabs.size()): tabs[i].set_pressed_no_signal(page==i)
	structures.visible=page==0
	search.placeholder_text="Pesquisar móveis e estações" if page==1 else "Pesquisar itens, móveis e equipamentos"
	search.visible=page!=0
	search.text=""
	scroll.visible=page!=0
	status.visible=page!=0
	for child in grid.get_children():
		grid.remove_child(child)
		child.queue_free()
	entries.clear()
	if page==0: return
	scroll.scroll_vertical=0
	status.text="Escolha um móvel para posicionar. Q gira e o botão direito cancela." if page==1 else "Clique para adicionar à mochila. O botão mostra o tamanho de uma pilha."
	if page==1:
		for kind in USES: add_entry("furniture_"+kind)
		if not menu.world.creative_mode: status.text="Usa o móvel da mochila primeiro. Se precisar fabricar, só cobra ao colocar."
		return
	if page in [3,4]:
		for kind in ["axe","pick","rod"]:
			for tier in range(4):
				if kind=="rod" and not CARRY.RODS.valid_tier(tier): continue
				add_entry("equipment",{"kind":kind,"tier":tier,"wear":0})
		for tier in [1,2]: add_entry("equipment",{"kind":"armor","tier":tier,"wear":0})
		for model in ["pistol","rifle","heavy"]: add_entry("equipment",{"kind":"gun","model":model})
	if page!=3:
		for key in CARRY.LIMITS:
			if page==4 or not str(key).begins_with("furniture_"): add_entry(key)
	if page==4: filter_items("")

func take(index: int) -> void:
	if not menu.opened or index<0 or index>=entries.size(): return
	var world=menu.world
	var pack: Dictionary=world.rules.living("local")
	if pack.is_empty() or is_instance_valid(world.player.car): return
	var entry: Dictionary=entries[index]
	var key: String=entry.key
	if key.begins_with("furniture_"):
		var kind:=key.trim_prefix("furniture_")
		if not is_instance_valid(world.survival): return
		var ready:=not bool(world.creative_mode) and int(pack.get(key,0))>0
		var error: String=world.survival.furniture.placement_error(kind,ready)
		if not error.is_empty():
			status.text=error
			return
		menu.close(true)
		world.survival.furniture.begin_placement(kind,ready)
		return
	if not world.creative_mode: return
	var amount: int=entry.amount
	if key=="equipment":
		if not CARRY.receive_equipment(pack,entry.equipment):
			status.text="Verifique o espaço ou se já possui esse equipamento."
			return
	else:
		amount=mini(amount,CARRY.space_for(pack,key))
		if amount<=0 or not CARRY.try_change(pack,{key:amount}):
			status.text="Mochila cheia. Libere espaço para pegar mais itens."
			return
	status.text="+%d %s  •  E abre a mochila" % [amount,entry.title]
	world.refresh()
