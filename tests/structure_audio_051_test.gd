extends SceneTree
const AUDIO = preload("res://game/structure_audio.gd")
var failures := 0
func check(ok: bool, label: String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL: ",label)
func _initialize() -> void:
	check(AUDIO.audible("gate_open",10.0),"nearby gate")
	check(not AUDIO.audible("gate_close",21.0),"distant gate")
	check(not AUDIO.audible("unknown",0.0),"unknown event")
	check(AUDIO.audible("break",28.0),"break range boundary")
	var busy: Array[bool] = [true,false,true]
	var ranks: Array[int] = [0,0,1]
	check(AUDIO.choose_voice(busy,ranks,2)==1,"free voice first")
	busy=[true,true,true]
	ranks=[1,0,1]
	check(AUDIO.choose_voice(busy,ranks,2)==1,"break preempts chest")
	check(AUDIO.choose_voice(busy,ranks,0)==-1,"chest cannot preempt")
	check(AUDIO.STREAMS.size()==29 and AUDIO.STREAMS.has("stone_impact") and AUDIO.MAX_VOICES==6,"extended events use same bounded pool")
	for material in ["wood","stone","metal"]:
		var strike: String=AUDIO.structural_event(material,false)
		var collapse: String=AUDIO.structural_event(material,true)
		check(strike==material+"_strike" and collapse==material+"_collapse","select correct material and phase: "+material)
		check(AUDIO.STREAMS.has(strike) and AUDIO.STREAMS.has(collapse),"registered structural cues: "+material)
		check(AUDIO.PRIORITY[collapse]>AUDIO.PRIORITY[strike] and AUDIO.RANGES[collapse]>AUDIO.RANGES[strike],"collapse takes precedence over small impacts: "+material)
		check(AUDIO.PITCH[strike]!=AUDIO.PITCH[collapse],"phase-specific playback pitch: "+material)
	check(AUDIO.PITCH.wood_strike!=AUDIO.PITCH.stone_strike and AUDIO.PITCH.stone_strike!=AUDIO.PITCH.metal_strike,"distinct strike pitch by material")
	check(AUDIO.PITCH.wood_collapse!=AUDIO.PITCH.stone_collapse and AUDIO.PITCH.stone_collapse!=AUDIO.PITCH.metal_collapse,"distinct collapse pitch by material")
	check(AUDIO.structural_event("unknown",false)=="repair" and AUDIO.structural_event("unknown",true)=="break","unknown material falls back to legacy cues")
	for asset in ["desk.glb","kitchenCabinet.glb","kitchenFridge.glb"]:
		var opening: String=AUDIO.fixture_event(asset,true)
		var closing: String=AUDIO.fixture_event(asset,false)
		check(opening.ends_with("_open") and closing.ends_with("_close"),"fixture cue follows opening phase")
		check(AUDIO.STREAMS.has(opening) and AUDIO.STREAMS.has(closing),"both fixture cues registered")
		check(AUDIO.PRIORITY[opening]==0 and AUDIO.PRIORITY[closing]==0 and AUDIO.RANGES[opening]<=10.0,"quiet fixture audio shares low-priority bounded pool")
	check(AUDIO.fixture_event("table.glb",true)=="" and AUDIO.fixture_event("unknown",false)=="","non-articulated furniture has no invented hinge sound")
	check(AUDIO.craft_contact({"wood":4,"part_handle":1})=="craft_wood","woodwork contact sound")
	check(AUDIO.craft_contact({"part_axe_steel":1,"part_handle_heavy":1})=="craft_metal","metal assembly contact sound")
	for event in AUDIO.STREAMS:
		check(AUDIO.RANGES.has(event) and AUDIO.PRIORITY.has(event) and AUDIO.VOLUME.has(event),"complete event profile: "+event)
		check(not AUDIO.audible(event,float(AUDIO.RANGES[event])+0.1),"event range bounded: "+event)
		check(float(AUDIO.PITCH.get(event,1.0))>0.0,"valid playback pitch: "+event)
	var timing=preload("res://game/workbench_timing.gd")
	check(timing.contact_crossed(0.2,0.4) and timing.contact_crossed(0.55,0.7),"two contact moments")
	check(not timing.contact_crossed(0.4,0.5) and not timing.contact_crossed(0.61,0.7),"no duplicate cue in same stage")
	check(timing.contact_strength(0.32)>0.99 and timing.contact_strength(0.61)>0.99 and timing.contact_strength(0.0)==0.0,"mallet impacts synchronized to cues")
	for source in AUDIO.STREAMS.values():
		check(source.get_length()>0.1,"valid audio stream")
	print("Structure audio 0.51 failures: ",failures)
	quit(1 if failures else 0)
