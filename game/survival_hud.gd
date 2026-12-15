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
const INK := Color(0.055,0.075,0.065,0.72)
const NORMAL := Color("e3e7df")
const LOW := Color("d6ad70")
const CRITICAL := Color("e47b6a")
var last_view: Dictionary={}
var bearing: float=0.0
var compass_visible: bool=true
var clock_text: String=""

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
	return {"hp":hp,"max_hp":max_hp,"health_pct":health_pct,"food":food,"water":water,"xp":clampf(xp,0.0,100.0),"level":int(state.get("level",1)),"points":int(own.get("skill_points",0)),"armor":armor,"armor_left":armor_left,"armor_life":armor_life,"armor_pct":armor_pct,"tool_max":tool_max,"tool_left":tool_left,"tool_pct":tool_pct,"equipment":str(equipment.get("name","Mãos livres")),"detail":str(equipment.get("detail","")),"used":used,"capacity":capacity,"pack":CARRY.PACK_NAMES[CARRY.pack_tier(own)],"warning":warning,"air":ceili(air),"air_pct":meter_value(air,AQUATIC.MAX_AIR),"show_air":show_air,"vehicle":equipment.get("vehicle",{})}

# The map's north is -Z and east is +X.
static func heading(forward: Vector3,previous: float=0.0) -> float:
	if not forward.is_finite() or Vector2(forward.x,forward.z).length_squared()<0.000001: return previous
	return fposmod(rad_to_deg(atan2(forward.x,-forward.z)),360.0)

static func heading_delta(target: float,current: float) -> float:
	return fposmod(target-current+180.0,360.0)-180.0

static func status_rings(data: Dictionary,own: Dictionary) -> Array[Dictionary]:
	var rings: Array[Dictionary]=[
		{"id":"health","pct":data.health_pct,"tone":data.health_pct},
		{"id":"food","pct":data.food,"tone":data.food},
		{"id":"water","pct":data.water,"tone":data.water}]
	if data.show_air: rings.append({"id":"air","pct":data.air_pct,"tone":0.0 if data.air<=5 else 100.0})
	var wound: Dictionary=WOUNDS.state(own)
	if not wound.is_empty():
		var severity: int=int(wound.severity)
		rings.append({"id":"wound","pct":meter_value(float(wound.remaining),float(WOUNDS.DURATIONS[severity])),"tone":0.0 if severity>=2 else 20.0})
	var illness: Dictionary=ILLNESS.state(own)
	for kind in ["food","water"]:
		if illness.has(kind): rings.append({"id":"ill_"+kind,"pct":meter_value(float(illness[kind]),float(ILLNESS.DURATION[kind])),"tone":20.0})
	if data.armor>0 and data.armor_pct<=20.0: rings.append({"id":"armor","pct":data.armor_pct,"tone":data.armor_pct})
	if data.tool_max>0: rings.append({"id":"tool","pct":data.tool_pct,"tone":data.tool_pct})
	return rings

func setup() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func update_view(state: Dictionary,own: Dictionary,needs: Vector2,xp: float,equipment: Dictionary) -> void:
	if state.is_empty(): return
	var data: Dictionary=view(state,own,needs,xp,equipment)
	data.rings=status_rings(data,own)
	if data==last_view: return
	last_view=data
	queue_redraw()

func update_heading(forward: Vector3,show_compass: bool=true,clock: String="") -> void:
	var next: float=fposmod(snappedf(heading(forward,bearing),0.5),360.0)
	if next==bearing and compass_visible==show_compass and clock_text==clock: return
	bearing=next
	compass_visible=show_compass
	clock_text=clock
	queue_redraw()

func caption(at: Vector2,value: String,pixels: int=12,color: Color=NORMAL,width: float=-1.0,centered: bool=false) -> void:
	var font: Font=ThemeDB.fallback_font
	var pos: Vector2=at
	if centered: pos.x-=font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x*0.5
	draw_string(font,pos+Vector2(1,1),value,HORIZONTAL_ALIGNMENT_LEFT,width,pixels,Color(0,0,0,0.85))
	draw_string(font,pos,value,HORIZONTAL_ALIGNMENT_LEFT,width,pixels,color)

func draw_compass() -> void:
	var center: float=size.x*0.5
	var half: float=minf(170.0,size.x*0.35)
	draw_rect(Rect2(center-half,12,half*2,38),Color(0.04,0.06,0.05,0.45))
	var cardinals: Array[String]=["N","NE","L","SE","S","SO","O","NO"]
	for degrees in range(0,360,15):
		var delta: float=heading_delta(float(degrees),bearing)
		if absf(delta)>68.0: continue
		var x: float=center+delta*half/75.0
		var major: bool=degrees%45==0
		var tint: Color=NORMAL if major else Color(0.85,0.88,0.84,0.55)
		draw_line(Vector2(x,31.0 if major else 37.0),Vector2(x,43),tint,1.0,true)
		if major: caption(Vector2(x,27),cardinals[floori(float(degrees)/45.0)],12,NORMAL,-1,true)
	draw_colored_polygon(PackedVector2Array([Vector2(center-4,45),Vector2(center+4,45),Vector2(center,51)]),LOW)
	caption(Vector2(center,65),"%03d°" % posmod(roundi(bearing),360),10,NORMAL,-1,true)

func icon_line(points: Array,color: Color) -> void:
	draw_polyline(PackedVector2Array(points),color,1.7,true)

func draw_symbol(id: String,at: Vector2,color: Color) -> void:
	draw_set_transform(at)
	match id:
		"health":
			icon_line([Vector2(-8,-2),Vector2(-8,-5),Vector2(-5,-7),Vector2(-2,-7),Vector2(0,-4),Vector2(2,-7),Vector2(5,-7),Vector2(8,-5),Vector2(8,-2),Vector2(0,7),Vector2(-8,-2)],color)
		"food","ill_food":
			for x in [-5.0,-2.0,1.0]: draw_line(Vector2(x,-8),Vector2(x,-2),color,1.5,true)
			icon_line([Vector2(-5,-2),Vector2(-2,1),Vector2(1,-2)],color)
			draw_line(Vector2(-2,1),Vector2(-2,8),color,1.7,true)
			icon_line([Vector2(6,-8),Vector2(3,-2),Vector2(6,0),Vector2(6,8)],color)
		"water","ill_water","wound":
			icon_line([Vector2(0,-8),Vector2(-6,1),Vector2(-6,4),Vector2(-3,7),Vector2(3,7),Vector2(6,4),Vector2(6,1),Vector2(0,-8)],color)
			if id=="wound":
				draw_line(Vector2(-3,2),Vector2(3,2),color,1.5,true)
				draw_line(Vector2(0,-1),Vector2(0,5),color,1.5,true)
		"air":
			draw_arc(Vector2(-3,0),5,-PI*0.5,PI*0.8,16,color,1.6,true)
			draw_arc(Vector2(4,0),5,PI*0.2,PI*1.5,16,color,1.6,true)
			draw_line(Vector2(0,-8),Vector2(0,2),color,1.5,true)
		"armor":
			icon_line([Vector2(-7,-6),Vector2(-3,-8),Vector2(0,-4),Vector2(3,-8),Vector2(7,-6),Vector2(7,6),Vector2(-7,6),Vector2(-7,-6)],color)
		"tool":
			draw_line(Vector2(-6,7),Vector2(5,-5),color,2.3,true)
			icon_line([Vector2(-5,-6),Vector2(1,-8),Vector2(7,-3),Vector2(8,2)],color)
	if id.begins_with("ill_"):
		draw_circle(Vector2(8,-7),4.0,INK)
		draw_line(Vector2(8,-10),Vector2(8,-7),color,1.4,true)
		draw_circle(Vector2(8,-5),0.8,color)
	draw_set_transform(Vector2.ZERO)

func draw_ring(item: Dictionary,at: Vector2) -> void:
	var tone: float=float(item.tone)
	var color: Color=CRITICAL if tone<=DANGER_THRESHOLD else (LOW if tone<=LOW_THRESHOLD else NORMAL)
	draw_circle(at,18.0,INK)
	draw_arc(at,17.0,-PI*0.5,PI*1.5,40,Color(0.78,0.82,0.78,0.25),2.0,true)
	var pct: float=clampf(float(item.pct),0.0,100.0)
	if pct>0.0: draw_arc(at,17.0,-PI*0.5,-PI*0.5+TAU*pct/100.0,40,color,2.0,true)
	draw_symbol(str(item.id),at,color)

func draw_vehicle(vehicle: Dictionary) -> void:
	var at:=Vector2(20,size.y-132)
	var w: float=minf(230.0,maxf(130.0,size.x-220.0))
	draw_rect(Rect2(at,Vector2(w,112)),INK)
	caption(at+Vector2(12,19),"VEÍCULO",11,NORMAL)
	caption(at+Vector2(12,49),"%d km/h" % int(vehicle.speed),25,NORMAL)
	var fuel: float=clampf(float(vehicle.fuel),0.0,100.0)
	var fuel_color: Color=CRITICAL if fuel<=10.0 else (LOW if fuel<=25.0 else NORMAL)
	caption(at+Vector2(12,69),"Tanque %d%%" % ceili(fuel),12,fuel_color)
	draw_rect(Rect2(at+Vector2(12,76),Vector2(w-24,4)),Color(0.78,0.82,0.78,0.25))
	draw_rect(Rect2(at+Vector2(12,76),Vector2((w-24)*fuel/100.0,4)),fuel_color)
	caption(at+Vector2(12,97),"Carga %d/%d" % [vehicle.cargo,vehicle.capacity],12,LOW if int(vehicle.cargo)>=int(vehicle.capacity) else NORMAL)
	if bool(vehicle.lights): caption(at+Vector2(w-60,19),"FARÓIS",10,NORMAL)

func _draw() -> void:
	if last_view.is_empty(): return
	if compass_visible: draw_compass()
	if not clock_text.is_empty(): caption(Vector2(20,26),clock_text,12)
	var rings: Array=last_view.rings
	for i in range(rings.size()):
		var col: int=i%4
		var row: int=floori(float(i)/4.0)
		draw_ring(rings[i],Vector2(size.x-20.0-(3-col)*42.0-18.0,size.y-24.0-row*42.0-18.0))
	var vehicle: Dictionary=last_view.get("vehicle",{})
	if not vehicle.is_empty():
		draw_vehicle(vehicle)
		caption(Vector2(20,size.y-8),"Botão direito: sair",11,NORMAL)
		return
	var equipment: String=str(last_view.equipment)
	var detail: String=str(last_view.detail)
	var width: float=minf(350.0,maxf(100.0,size.x*0.5-230.0))
	caption(Vector2(20,size.y-43),equipment,15,NORMAL,width)
	if not detail.is_empty(): caption(Vector2(20,size.y-23),detail,12,NORMAL,width)
