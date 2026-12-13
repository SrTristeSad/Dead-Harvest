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
	check(AUDIO.STREAMS.size()==6 and AUDIO.MAX_VOICES==6,"bounded audio")
	for source in AUDIO.STREAMS.values():
		check(source.get_length()>0.1,"valid audio stream")
	print("Structure audio 0.51 failures: ",failures)
	quit(1 if failures else 0)
