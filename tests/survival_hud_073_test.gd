extends SceneTree
const HUD = preload("res://game/survival_hud.gd")
const PLAYER = preload("res://game/player.gd")
const TRANSMISSION = preload("res://game/vehicle_survival.gd")
const AUDIO = preload("res://game/vehicle_audio.gd")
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
	# Compass follows the map's actual axes and wraps around north.
	check(is_equal_approx(HUD.heading(Vector3(0,0,-1)),0.0),"north is -Z")
	check(is_equal_approx(HUD.heading(Vector3(1,0,0)),90.0),"east is +X")
	check(is_equal_approx(HUD.heading(Vector3(0,0,1)),180.0),"south is +Z")
	check(is_equal_approx(HUD.heading(Vector3(-1,0,0)),270.0),"west is -X")
	check(is_equal_approx(HUD.heading(Vector3.UP,123.0),123.0),"vertical gaze keeps previous bearing")
	check(HUD.heading_delta(0,359)==1.0 and HUD.heading_delta(359,0)==-1.0,"north seam wraps")
	var panel=HUD.new()
	root.add_child(panel)
	panel.size=Vector2(1280,720)
	panel.setup()
	panel.update_view(state,own,Vector2(16,8),42,equipment)
	var rings: Array=panel.last_view.rings
	check(rings.size()==5 and rings[0].id=="health" and rings[0].pct==40.0,"health ring")
	check(rings[1].id=="food" and rings[1].pct==16 and rings[2].pct==8,"needs rings")
	check(rings[3].id=="armor" and rings[4].id=="tool","conditional wear rings")
	check(panel.last_view.warning.contains("Sem espaços livres") and panel.last_view.used==2,"details remain available")
	check(panel.get_child_count()==0 and panel.mouse_filter==Control.MOUSE_FILTER_IGNORE,"no large labels or input capture")
	panel.update_heading(Vector3(1,0,0),true,"12:00")
	check(panel.bearing==90.0 and panel.compass_visible and panel.clock_text=="12:00","compass state")
	panel.update_heading(Vector3.UP,false)
	check(panel.bearing==90.0 and not panel.compass_visible,"compass hides safely")
	await process_frame
	await process_frame
	own.armor_tier=0
	own.backpack=true
	own.carry_slots=["item:1",""]
	panel.update_view({"hp":150,"max_hp":150,"level":4},own,Vector2(100,100),60,{"name":"Mãos livres"})
	check(panel.last_view.rings.size()==3,"healthy character shows three vital icons")
	check(panel.last_view.warning.is_empty() and panel.last_view.capacity==18,"no stale warnings")
	check(panel.last_view.equipment=="Mãos livres","equipped name updates")
	panel.update_view(state,own,Vector2(100,100),60,{"name":"Mergulho","air":4.0,"underwater":true,"swimming":true})
	check(panel.last_view.rings[3].id=="air" and panel.last_view.air==4,"breath shown underwater")
	check(panel.last_view.warning.contains("Oxigênio crítico") and panel.last_view.rings[3].tone==0.0,"critical breath")
	panel.update_view(state,own,Vector2(100,100),60,{"name":"Natação","air":30.0,"swimming":true})
	check(panel.last_view.rings[3].pct==100.0,"full breath during swimming")
	panel.update_view(state,own,Vector2(100,100),60,{"name":"Mãos livres"})
	check(panel.last_view.rings.size()==3,"breath hidden after leaving water")
	own.wounds={"severity":2,"remaining":17.2,"credit":0.0}
	own.illness={"food":12.1,"water":4.2}
	var before: Dictionary=own.duplicate(true)
	panel.update_view(state,own,Vector2(16,8),42,{"name":"Mergulho","air":3.0,"underwater":true})
	rings=panel.last_view.rings
	check(rings.size()==7 and rings[4].id=="wound" and rings[4].tone==0.0,"distinct bleeding icon")
	check(rings[5].id=="ill_food" and rings[6].id=="ill_water","independent illness icons")
	var lines: PackedStringArray=panel.last_view.warning.split("\n")
	check(lines.size()==5 and lines[0].begins_with("Oxigênio crítico"),"inventory retains priority of detailed alerts")
	check(lines[1].contains("Sangramento moderado (18 s)") and lines[1].contains("kit médico"),"wound time and treatment")
	check(lines[2].contains("Intoxicação alimentar (13 s)") and lines[3].contains("água imprópria (5 s)"),"independent illness countdowns")
	check(lines[4].contains("Sede crítica"),"ordinary warnings retained")
	check(own==before,"presentation does not advance simulation")
	panel.update_heading(Vector3(0,0,-1),true)
	await process_frame
	await process_frame
	own.illness.water=3.0
	panel.update_view(state,own,Vector2(16,8),42,{"name":"Mergulho","air":0.0,"underwater":true})
	check(panel.last_view.warning.begins_with("Sem oxigênio!") and panel.last_view.warning.contains("água imprópria (3 s)"),"updated timers")
	own.erase("illness")
	own.erase("wounds")
	panel.update_view({"hp":150,"max_hp":150,"level":4},own,Vector2(100,100),60,{"name":"Mãos livres"})
	check(panel.last_view.warning.is_empty() and panel.last_view.rings.size()==3,"recovery removes condition icons")
	check(PLAYER.next_drive_camera(0)==1 and PLAYER.next_drive_camera(1)==2 and PLAYER.next_drive_camera(2)==0,"camera cycles through all three views")
	var dimensions:=Vector3(1.9,1.5,4.0)
	check(PLAYER.drive_camera_offset(0,dimensions).z<0.0 and PLAYER.drive_camera_offset(1,dimensions).z>0.0,"first person and chase face different positions")
	check(PLAYER.drive_camera_offset(2,dimensions).z<PLAYER.drive_camera_offset(0,dimensions).z,"hood further forward than driver view")
	check(HUD.dial_angle(-1.0)==HUD.dial_angle(0.0) and HUD.dial_angle(2.0)==HUD.dial_angle(1.0),"analog needle clamped to dial")
	check(HUD.vehicle_warning(0.0)=="Sem combustível" and HUD.vehicle_warning(10.0)=="Combustível crítico" and HUD.vehicle_warning(20.0)=="Combustível baixo" and HUD.vehicle_warning(26.0).is_empty(),"fuel warning thresholds")
	var idle: Dictionary=TRANSMISSION.transmission_step({},0.0,0.0,true,1.0)
	check(idle.gear==0 and idle.rpm==TRANSMISSION.IDLE_RPM,"engine idle in neutral")
	var first: Dictionary=TRANSMISSION.transmission_step(idle,3.3,1.0,true,1.0)
	var second: Dictionary=TRANSMISSION.transmission_step(first,3.7,1.0,true,1.0)
	check(first.gear==1 and second.gear==2 and second.rpm<first.rpm,"upshift reduces RPM")
	var holding: Dictionary=TRANSMISSION.transmission_step(second,3.3,1.0,true,1.0)
	check(holding.gear==2,"gear hysteresis avoids hunting")
	var downshift: Dictionary=TRANSMISSION.transmission_step(holding,2.5,1.0,true,1.0)
	check(downshift.gear==1,"automatic downshift")
	var braking: Dictionary=TRANSMISSION.transmission_step(downshift,1.5,-1.0,true,1.0)
	var reverse: Dictionary=TRANSMISSION.transmission_step(braking,0.0,-1.0,true,1.0)
	check(braking.gear==1 and reverse.gear==-1 and TRANSMISSION.gear_label(-1)=="R","reverse engages only near stop")
	var top: Dictionary=TRANSMISSION.transmission_step(first,13.0,1.0,true,1.0)
	check(top.gear==4 and top.rpm<=TRANSMISSION.REDLINE_RPM,"four gears bounded RPM")
	var empty: Dictionary=TRANSMISSION.transmission_step(top,5.0,0.0,false,1.0)
	check(empty.gear==0 and empty.rpm==0.0,"engine stops without fuel")
	check(AUDIO.targets(3.3,1.0,true,0,float(first.rpm)).z>AUDIO.targets(3.7,1.0,true,0,float(second.rpm)).z,"engine pitch follows shift rather than just speed")
	var vehicle: Dictionary={"speed":42,"fuel":64.0,"lights":true,"mode":0,"mode_name":"Primeira pessoa","gear":"4","rpm":roundi(float(top.rpm))}
	panel.update_view(state,own,Vector2(100,100),60,{"vehicle":vehicle})
	check(panel.last_view.vehicle==vehicle and not panel.last_view.vehicle.has("cargo"),"vehicle HUD no cargo")
	check(panel.mirror_rect().get_center().x==panel.size.x*0.5,"central mirror placement")
	panel.update_rearview(null,0.1)
	check(not is_instance_valid(panel.mirror_viewport),"no rear camera while on foot")
	await process_frame
	panel.update_view(state,own,Vector2(100,100),60,{})
	check(panel.last_view.vehicle.is_empty(),"normal HUD restored on exit")
	panel.free()
	print("Hardcore HUD and compass checks: ",checks,"; failures: ",failures)
	quit(1 if failures else 0)
