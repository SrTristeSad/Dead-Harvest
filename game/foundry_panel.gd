extends CanvasLayer
## The panel holds a node reference, never an index into a mutable list.
const R=preload("res://game/recycling.gd")
const UI=preload("res://game/ui_identity.gd")
var furniture
var station: Dictionary
var status:=Label.new()
var feedback:=Label.new()
var buttons: Dictionary={}
var refresh_left:=0.0

func setup(owner_furniture,item: Dictionary) -> void:
	furniture=owner_furniture
	station=item
	layer=30
	var bg:=ColorRect.new()
	bg.color=UI.OVERLAY
	UI.apply(bg)
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center:=CenterContainer.new()
	bg.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card:=PanelContainer.new()
	center.add_child(card)
	card.add_theme_stylebox_override("panel",UI.panel_style(UI.PANEL,UI.EDGE,20,10))
	var column:=VBoxContainer.new()
	card.add_child(column)
	column.custom_minimum_size.x=760
	column.add_theme_constant_override("separation",9)
	var title:=Label.new()
	var hot: bool=item.kind=="furnace"
	title.text="FORNALHA    /    Fundição" if hot else "RECICLADORA    /    Moldes"
	title.add_theme_font_size_override("font_size",23)
	title.add_theme_color_override("font_color",UI.ACCENT)
	column.add_child(title)
	status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	status.max_lines_visible=3
	status.add_theme_font_size_override("font_size",15)
	column.add_child(status)
	var guide:=Label.new()
	guide.text="Até 12 unidades por lote  •  2 madeiras  •  Molde o metal líquido na recicladora a até 5 m." if hot else "Escolha um molde. O metal vem da fornalha mais próxima com quantidade suficiente."
	guide.add_theme_color_override("font_color",UI.MUTED)
	guide.add_theme_font_size_override("font_size",15)
	column.add_child(guide)
	var grid:=GridContainer.new()
	grid.columns=3
	column.add_child(grid)
	if hot:
		for prefix in ["scrap_","bar_"]:
			for metal in R.METALS:
				add_action(grid,prefix+metal,("Fundir sucata" if prefix=="scrap_" else "Refundir barra")+"\n"+R.METALS[metal])
		column.add_child(HSeparator.new())
		var other:=GridContainer.new()
		other.columns=3
		column.add_child(other)
		add_action(other,"sort","Separar outros restos\nVidro, tecido, madeira e peças")
		add_action(other,"coal","Carvão vegetal\n4 madeiras → 1 carvão")
		add_action(other,"collect","Recolher produto sólido")
		add_action(other,"iron","Minério antigo\n5 ferro bruto + 2 madeiras")
		add_action(other,"copper","Minério antigo\n5 cobre bruto + 1 carvão")
		add_action(other,"steel","Aço • Ferramenta de ferro\n5 ferro + 2 carvões")
	else:
		for key in R.MOLDS:
			var mold: Array=R.MOLDS[key]
			add_action(grid,key,"%s ×%d\n%d de %s líquido" % [mold[3],mold[2],mold[1],R.METALS[mold[0]]])
	feedback.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	feedback.custom_minimum_size.y=45
	feedback.add_theme_color_override("font_color",UI.ACCENT)
	column.add_child(feedback)
	var close:=Button.new()
	close.text="Voltar  •  Esc"
	close.pressed.connect(furniture.survival.close_market)
	column.add_child(close)
	refresh()

func add_action(grid: GridContainer,key: String,title: String) -> void:
	var button:=Button.new()
	button.custom_minimum_size=Vector2(249,62)
	button.add_theme_font_size_override("font_size",14)
	button.text=title
	button.pressed.connect(run_action.bind(key))
	grid.add_child(button)
	buttons[key]=button

func allowed() -> bool:
	var s=furniture.survival
	return s.market_open and s.market_layer==self and is_instance_valid(station.node) and not station.node.is_queued_for_deletion() and furniture.use_distance(station)<3.5 and not is_instance_valid(s.world.player.car) and not s.world.rules.living("local").is_empty()

func _process(dt: float) -> void:
	refresh_left-=dt
	if refresh_left>0 or is_queued_for_deletion(): return
	refresh_left=0.2
	if not allowed():
		if furniture.survival.market_layer==self: furniture.survival.close_market()
		return
	refresh()

func refresh() -> void:
	var w=furniture.survival.world
	var pack: Dictionary=w.rules.living("local")
	var lines:=PackedStringArray()
	if station.kind=="furnace":
		var liquid:=R.liquid(station)
		var busy: bool=station.smelt_output>0
		var product: String=R.METALS.get(station.smelt_kind,"Carvão")
		if not liquid.is_empty(): product=R.METALS[liquid]+" líquido"
		lines.append(("Fornalha livre" if not busy else "%s ×%d   •   %s" % [product,station.smelt_output,("%d s" % ceili(station.smelt_left)) if station.smelt_left>0 else ("Pronto para moldar" if liquid!="" else "Pronto para recolher")])+"     |     Madeira %d   •   Carvão %d" % [pack.wood,pack.get("coal",0)])
		var amounts:=PackedStringArray()
		for metal in R.METALS:
			amounts.append("%s  %d sucata / %d barras" % [R.METALS[metal],pack.get("scrap_"+metal,0),pack.get(metal,0)])
		lines.append("     •     ".join(amounts))
		for key in buttons:
			buttons[key].disabled=busy
		buttons.collect.disabled=not busy or liquid!="" or station.smelt_left>0
		buttons.sort.disabled=R.batch(pack).is_empty()
	else:
		var pools:=PackedStringArray()
		for item in furniture.pieces:
			if item.kind!="furnace" or station.at.distance_to(item.at)>R.FEED_RANGE: continue
			var liquid:=R.liquid(item)
			if liquid!="": pools.append("%s ×%d%s" % [R.METALS[liquid],item.smelt_output," (%d s)" % ceili(item.smelt_left) if item.smelt_left>0 else ""])
		status.tooltip_text="  /  ".join(pools)
		var more: String="   +%d" % (pools.size()-3) if pools.size()>3 else ""
		lines.append("Fundição próxima    •    "+("Sem metal líquido" if pools.is_empty() else "  /  ".join(pools.slice(0,3))+more))
		lines.append("Mochila    •    %d engrenagens    •    %d placas    •    %d fios" % [pack.get("gear",0),pack.get("plate",0),pack.get("wire",0)])
		for key in R.MOLDS:
			var mold: Array=R.MOLDS[key]
			buttons[key].disabled=R.source_for(station,furniture.pieces,mold[0],mold[1]).is_empty()
	status.text="\n".join(lines)

func run_action(key: String) -> void:
	if not allowed() or not buttons.has(key): return
	refresh()
	if buttons[key].disabled: return
	var w=furniture.survival.world
	var pack: Dictionary=w.rules.living("local")
	var msg: String="Faltam materiais ou espaço na mochila"
	if station.kind=="recycler":
		msg=R.cast(pack,station,furniture.pieces,key)
	elif key=="sort":
		msg=R.process_batch(w,pack,w.player.position-Vector3.UP*0.8).message
	elif key.begins_with("scrap_") or key.begins_with("bar_"):
		msg=R.start(pack,station,key.get_slice("_",1),key.begins_with("bar_"))
	elif key=="coal":
		if R.CARRY.try_change(pack,{"wood":-4,"coal":1}): msg="Carvão produzido"
	elif key=="collect":
		if w.rules.collect_smelting("local",station): msg="Produto recolhido"
	elif w.rules.start_smelting("local",station,key,"wood" if key=="iron" else "coal"):
		msg="Processando"
	for piece in furniture.pieces:
		if piece.kind=="furnace": furniture.update_furnace(piece)
	feedback.text=msg
	if is_instance_valid(w.inventory): w.inventory.apply_selected()
	w.refresh()
	refresh()
