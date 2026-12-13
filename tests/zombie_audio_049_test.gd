extends SceneTree
const AUDIO = preload("res://game/zombie_audio.gd")
var failures := 0
func check(ok: bool, label: String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL: ",label)
func _initialize() -> void:
	var busy: Array[bool]=[true,true,false]
	var ranks: Array[int]=[2,0,-1]
	check(AUDIO.choose_voice(busy,ranks,0)==2,"free voice first")
	busy[2]=true
	ranks[2]=1
	check(AUDIO.choose_voice(busy,ranks,2)==1,"replace lowest priority")
	check(AUDIO.choose_voice(busy,ranks,0)==-1,"idle cannot interrupt")
	ranks=[3,3,3]
	check(AUDIO.choose_voice(busy,ranks,3)==-1,"equal priority does not interrupt")
	check(AUDIO.audible("alert",24.0),"alert near")
	check(not AUDIO.audible("idle",19.0),"idle range")
	check(not AUDIO.audible("unknown",0.0),"unknown event")
	check(AUDIO.base_pitch("runner")>AUDIO.base_pitch("common"),"runner pitch")
	check(AUDIO.base_pitch("boss")<AUDIO.base_pitch("brute"),"boss pitch")
	check(AUDIO.MAX_VOICES==8,"voice budget")
	for key in AUDIO.STREAMS:
		check(AUDIO.STREAMS[key].get_length()>0.0,"valid stream "+str(key))
	print("Zombie audio 0.49 failures: ",failures)
	quit(1 if failures else 0)
