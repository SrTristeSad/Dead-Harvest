extends VBoxContainer
## Read-only survival presentation; never changes player state or performs physics queries.
const CARRY = preload("res://game/carry_slots.gd")
const PROTECTION = preload("res://game/protection.gd")
const AQUATIC = preload("res://game/aquatic_movement.gd")
const WOUNDS = preload("res://game/wounds.gd")
const ILLNESS = preload("res://game/illness.gd")
const LOW_THRESHOLD: float=25.0
const DANGER_THRESHOLD: float=10.0
const COLORS := {"health":Color("84c895"),"food":Color("e1b66e"),"water":Color("77b9dd"),"xp":Color("b4a5e0"),"armor":Color("a9b7c2"),"tool":Color("a6c3a6"),"air":Color("8ad5dc")}
var meters: Dictionary={}
var equipment_label: Label
var equipment_detail: Label
var capacity_label: Label
var warning_label: Label
var last_view: Dictionary={}

static func meter_value(value: float,maximum: float) -> float:
	return clampf(value/maxf(maximum,0.001)*100.0,0.0,100.0) if is_finite(value) and is_finite(maximum) and maximum>0.0 else 0.0

static func occupied_slots(own: Dictionary) -> int:
	var slots: Array=own.get("carry_slots",[])
	var count: int=0
	for i in range(mini(slots.size(),CARRY.capacity(own))):
		if not str(slots[i]).is_empty(): count+=1
	return count

static func warnings(health: float,food: float,water: float,armor: float,tool: float,full: bool) -> String:
	var parts := PackedStringArray()
	if health<=LOW_THRESHOLD: parts.append("Vida baixa")
	if food<=DANGER_THRESHOLD: parts.append("Fome crítica")
	elif food<=LOW_THRESHOLD: parts.append("Precisa comer")
	if water<=DANGER_THRESHOLD: parts.append("Sede crítica")
	elif water<=LOW_THRESHOLD: parts.append("Precisa beber")
	if armor>=0.0 and armor<=20.0: parts.append("Colete gasto")
	if tool>=0.0 and tool<=20.0: parts.append("Ferramenta gasta")
	if full: parts.append("Sem espaços livres")
	return " • ".join(parts)

## Keep immediate threats first and each temporary condition readable.
## Display only: all remaining times come from the existing simulation.
static func status_lines(own: Dictionary,air: float,show_air: bool,needs_warning: String) -> String:
	var lines := PackedStringArray()
	if show_air and air<=5.0:
		lines.append("Sem oxigênio!" if air<=0.0 else "Oxigênio crítico • Suba à superfície")
	var wound: Dictionary=WOUNDS.state(own)
	if not wound.is_empty():
		lines.append("%s (%d s) • Use curativo ou kit médico" % [WOUNDS.description(own),ceili(float(wound.remaining))])
	var illness: Dictionary=ILLNESS.state(own)
	if illness.has("food"):
		lines.append("Intoxicação alimentar (%d s) • Evite alimentos crus" % ceili(float(illness.food)))
	if illness.has("water"):
		lines.append("Mal-estar por água imprópria (%d s) • Prefira água potável" % ceili(float(illness.water)))
	if not needs_warning.is_empty():
		lines.append(needs_warning)
	return "\n".join(lines)

static func view(state: Dictionary,own: Dictionary,needs: Vector2,xp: float,equipment: Dictionary) -> Dictionary:
	var max_hp: int=maxi(1,int(state.get("max_hp",100)))
	var hp: int=clampi(int(state.get("hp",0)),0,max_hp)
	var food: int=roundi(clampf(needs.x,0.0,100.0))
	var water: int=roundi(clampf(needs.y,0.0,100.0))
	var armor: int=clampi(int(own.get("armor_tier",0)),0,2)
	var armor_life: int=PROTECTION.LIFE[armor]
	var armor_left: int=clampi(armor_life-int(own.get("armor_wear",0)),0,armor_life)
	var capacity: int=CARRY.capacity(own)
	var used: int=occupied_slots(own)
	var tool_max: int=maxi(0,int(equipment.get("tool_max",0)))
	var tool_left: int=clampi(int(equipment.get("tool_left",0)),0,tool_max)
	var health_pct: float=meter_value(hp,max_hp)
	var armor_pct: float=meter_value(armor_left,armor_life) if armor>0 else -1.0
	var tool_pct: float=meter_value(tool_left,tool_max) if tool_max>0 else -1.0
	var air: float=clampf(float(equipment.get("air",AQUATIC.MAX_AIR)),0.0,AQUATIC.MAX_AIR)
	var show_air: bool=bool(equipment.get("underwater",false)) or bool(equipment.get("swimming",false)) or air<AQUATIC.MAX_AIR-0.01
	var warning: String=status_lines(own,air,show_air,warnings(health_pct,food,water,armor_pct,tool_pct,used>=capacity))
	return {"hp":hp,"max_hp":max_hp,"health_pct":health_pct,"food":food,"water":water,"xp":clampf(xp,0.0,100.0),"level":int(state.get("level",1)),"points":int(own.get("skill_points",0)),"armor":armor,"armor_left":armor_left,"armor_life":armor_life,"armor_pct":armor_pct,"tool_max":tool_max,"tool_left":tool_left,"tool_pct":tool_pct,"equipment":str(equipment.get("name","Mãos livres")),"detail":str(equipment.get("detail","")),"used":used,"capacity":capacity,"pack":CARRY.PACK_NAMES[CARRY.pack_tier(own)],"warning":warning,"air":ceili(air),"air_pct":meter_value(air,AQUATIC.MAX_AIR),"show_air":show_air}

func make_label(parent: Control,value: String,size: int,color: Color) -> Label:
	var label := Label.new()
	label.text=value
	label.add_theme_font_size_override("font_size",size)
	label.add_theme_color_override("font_color",color)
	label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

func fill_style(color: Color) -> StyleBoxFlat:
	var result := StyleBoxFlat.new()
	result.bg_color=color
	result.set_corner_radius_all(3)
	return result

func add_meter(key: String,title: String) -> void:
	var col := VBoxContainer.new()
	col.mouse_filter=Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation",2)
	add_child(col)
	var line := HBoxContainer.new()
	line.mouse_filter=Control.MOUSE_FILTER_IGNORE
	col.add_child(line)
	var heading := make_label(line,title,13,Color("d3dfdc"))
	heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var value := make_label(line,"",13,Color("f0f3ed"))
	value.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	var bar := ProgressBar.new()
	col.add_child(bar)
	bar.mouse_filter=Control.MOUSE_FILTER_IGNORE
	bar.custom_minimum_size=Vector2(236,8)
	bar.show_percentage=false
	bar.max_value=100.0
	bar.add_theme_stylebox_override("background",fill_style(Color("34443e")))
	var normal: StyleBoxFlat=fill_style(COLORS[key])
	var low: StyleBoxFlat=fill_style(Color("df8c5d"))
	bar.add_theme_stylebox_override("fill",normal)
	meters[key]={"row":col,"title":heading,"value":value,"bar":bar,"normal":normal,"low":low}

func setup() -> void:
	custom_minimum_size.x=236
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation",5)
	add_meter("health","Vida")
	add_meter("food","Saciedade")
	add_meter("water","Hidratação")
	add_meter("air","Oxigênio")
	meters.air.row.hide()
	add_meter("xp","Nível")
	add_meter("armor","Colete")
	equipment_label=make_label(self,"Mãos livres",15,Color("f1e0ba"))
	equipment_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	equipment_detail=make_label(self,"",13,Color("cfdbd7"))
	equipment_detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	add_meter("tool","Durabilidade")
	capacity_label=make_label(self,"",13,Color("c1d2ce"))
	capacity_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	warning_label=make_label(self,"",13,Color("ffb487"))
	warning_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	meters.armor.row.hide()
	meters.tool.row.hide()
	equipment_detail.hide()
	warning_label.hide()

func show_meter(key: String,percent: float,value: String,critical: bool=false,title: String="") -> void:
	var row: Dictionary=meters[key]
	if not title.is_empty(): row.title.text=title
	row.value.text=value
	row.bar.value=clampf(percent,0.0,100.0)
	row.bar.add_theme_stylebox_override("fill",row.low if critical else row.normal)

func update_view(state: Dictionary,own: Dictionary,needs: Vector2,xp: float,equipment: Dictionary) -> void:
	if state.is_empty(): return
	var data: Dictionary=view(state,own,needs,xp,equipment)
	if data==last_view: return
	last_view=data
	show_meter("health",data.health_pct,"%d / %d" % [data.hp,data.max_hp],data.health_pct<=LOW_THRESHOLD)
	show_meter("food",data.food,"%d%%" % data.food,data.food<=LOW_THRESHOLD)
	show_meter("water",data.water,"%d%%" % data.water,data.water<=LOW_THRESHOLD)
	meters.air.row.visible=data.show_air
	if data.show_air: show_meter("air",data.air_pct,"%d s" % data.air,data.air<=5)
	show_meter("xp",data.xp,"%d%%" % roundi(data.xp),false,"Nível %d" % data.level)
	meters.armor.row.visible=data.armor>0
	if data.armor>0: show_meter("armor",data.armor_pct,"%d / %d" % [data.armor_left,data.armor_life],data.armor_pct<=20.0,"Colete improvisado" if data.armor==1 else "Colete balístico")
	equipment_label.text=data.equipment
	equipment_detail.text=data.detail
	equipment_detail.visible=not data.detail.is_empty()
	meters.tool.row.visible=data.tool_max>0
	if data.tool_max>0: show_meter("tool",data.tool_pct,"%d / %d" % [data.tool_left,data.tool_max],data.tool_pct<=20.0)
	capacity_label.text="%s • %d/%d espaços" % [data.pack,data.used,data.capacity]
	if data.points>0: capacity_label.text+="\nF7: %d ponto(s) de habilidade" % data.points
	warning_label.text=data.warning
	warning_label.visible=not data.warning.is_empty()
