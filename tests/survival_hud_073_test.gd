extends SceneTree
const HUD = preload("res://game/survival_hud.gd")
var checks: int=0
var failures: int=0
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",label)
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	check(HUD.meter_value(75,150)==50.0,"health relative to max")
	check(HUD.meter_value(-10,100)==0.0 and HUD.meter_value(120,100)==100.0,"bounded percentage")
	check(HUD.meter_value(1,0)==0.0,"zero maximum")
	var state: Dictionary={"hp":60,"max_hp":150,"level":4}
	var own: Dictionary={"carry_slots":["item:1","stack:1"],"backpack":false,"skill_points":2,"armor_tier":1,"armor_wear":85}
	var equipment: Dictionary={"name":"Machado de ferro","tool_max":180,"tool_left":12}
	var copy: Dictionary=own.duplicate(true)
	var v: Dictionary=HUD.view(state,own,Vector2(16,8),42,equipment)
	check(v.health_pct==40.0 and v.food==16 and v.water==8,"vital values")
	check(v.used==2 and v.capacity==2,"physical slots")
	check(v.armor_left==15 and v.armor_pct==15.0,"equipped armor condition")
	check(v.tool_left==12 and v.warning.contains("Ferramenta gasta"),"tool wear")
	check(v.warning.contains("Sede crítica") and v.warning.contains("Sem espaços livres"),"critical warnings")
	check(v.warning.contains("Precisa comer") and v.warning.contains("Colete gasto"),"hunger and armor warning")
	check(own==copy,"presentation is read-only")
	var panel=HUD.new()
	root.add_child(panel)
	panel.setup()
	panel.update_view(state,own,Vector2(16,8),42,equipment)
	check(panel.meters.health.bar.value==40.0 and panel.meters.health.value.text=="60 / 150","health rendered")
	check(panel.meters.food.bar.value==16.0 and panel.meters.water.bar.value==8.0,"needs rendered")
	check(panel.meters.armor.row.visible and panel.meters.tool.row.visible,"conditional wear bars")
	check(panel.warning_label.visible and panel.capacity_label.text.contains("2/2"),"warning and capacity rendered")
	own.armor_tier=0
	own.backpack=true
	own.carry_slots=["item:1",""]
	panel.update_view({"hp":150,"max_hp":150,"level":4},own,Vector2(100,100),60,{"name":"Mãos livres"})
	check(not panel.meters.armor.row.visible and not panel.meters.tool.row.visible,"hide absent equipment bars")
	check(not panel.warning_label.visible and panel.capacity_label.text.contains("1/18"),"warning clears after recovery")
	check(panel.equipment_label.text=="Mãos livres","equipped name updates")
	check(not panel.meters.air.row.visible,"breath meter hidden on land")
	panel.update_view(state,own,Vector2(100,100),60,{"name":"Mergulho","air":4.0,"underwater":true,"swimming":true})
	check(panel.meters.air.row.visible and panel.meters.air.value.text=="4 s","breath visible underwater")
	check(panel.warning_label.text.contains("Oxigênio crítico"),"low breath warning")
	panel.update_view(state,own,Vector2(100,100),60,{"name":"Natação","air":30.0,"swimming":true})
	check(panel.meters.air.row.visible and panel.meters.air.bar.value==100.0,"full breath shown during swimming")
	panel.update_view(state,own,Vector2(100,100),60,{"name":"Mãos livres"})
	check(not panel.meters.air.row.visible,"breath hidden after leaving water")
	own.wounds={"severity":2,"remaining":45.0,"credit":0.0}
	panel.update_view(state,own,Vector2(100,100),60,{"name":"Mãos livres"})
	check(panel.warning_label.visible and panel.warning_label.text.contains("Sangramento moderado"),"visible active wound warning")
	own.erase("wounds")
	panel.update_view({"hp":150,"max_hp":150,"level":4},own,Vector2(100,100),60,{"name":"Mãos livres"})
	check(not panel.warning_label.text.contains("Sangramento"),"wound warning clears after treatment")
	# Mixed conditions use their own simulation timers and never mutate the player.
	own.wounds={"severity":2,"remaining":17.2,"credit":0.0}
	own.illness={"food":12.1,"water":4.2}
	var before: Dictionary=own.duplicate(true)
	panel.update_view(state,own,Vector2(16,8),42,{"name":"Mergulho","air":3.0,"underwater":true})
	var lines: PackedStringArray=panel.warning_label.text.split("\n")
	check(lines.size()==5 and lines[0].begins_with("Oxigênio crítico"),"oxygen precedes conditions and needs")
	check(lines[1].contains("Sangramento moderado (18 s)") and lines[1].contains("kit médico"),"wound time and treatment")
	check(lines[2].contains("Intoxicação alimentar (13 s)") and lines[3].contains("água imprópria (5 s)"),"independent illness countdowns")
	check(lines[4].contains("Sede crítica"),"ordinary warnings retained")
	check(own==before,"status display does not advance simulation")
	own.illness.water=3.0
	panel.update_view(state,own,Vector2(16,8),42,{"name":"Mergulho","air":0.0,"underwater":true})
	check(panel.warning_label.text.begins_with("Sem oxigênio!") and panel.warning_label.text.contains("água imprópria (3 s)"),"updates changed timers")
	own.erase("illness")
	own.erase("wounds")
	panel.update_view({"hp":150,"max_hp":150,"level":4},own,Vector2(100,100),60,{"name":"Mãos livres"})
	check(not panel.warning_label.visible and panel.warning_label.text.is_empty(),"resolved statuses leave no stale warnings")
	panel.free()
	print("Survival HUD 0.73 checks: ",checks,"; failures: ",failures)
	quit(1 if failures else 0)
