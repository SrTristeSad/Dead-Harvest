extends RefCounted
## Visual animation controller. Actor retains authority over movement and combat.
const WALK_REFERENCE := 1.45
const RUN_REFERENCE := 3.2
var animator: AnimationPlayer
var clips: Dictionary={}
var state: String=""
var gait: String="idle"
var measured_speed: float=0.0
var rate: float=1.0

func bind_player(value: AnimationPlayer) -> void:
	animator=value
	clips.clear()
	state=""
	gait="idle"
	measured_speed=0.0
	rate=1.0
	if not is_instance_valid(animator): return
	for key in animator.get_animation_list():
		var name: String=str(key).get_file()
		if not clips.has(name): clips[name]=key
		if name in ["Idle","Walk","Run","Run_Arms"]:
			animator.get_animation(key).loop_mode=Animation.LOOP_LINEAR
		elif name in ["Idle_Attack","Punch","HitReact","Death"]:
			animator.get_animation(key).loop_mode=Animation.LOOP_NONE
	play_state("idle","Idle",0.0,1.0,true)

static func gait_for(kind: String, speed: float, nominal: float, previous: String) -> String:
	if speed<(0.24 if previous=="idle" else 0.13): return "idle"
	if kind in ["boss","brute"]: return "walk"
	if speed/maxf(nominal,0.1)>=(0.62 if previous=="run" else 0.78): return "run"
	return "walk"

static func playback_rate(gait_name: String,speed: float,height: float) -> float:
	if gait_name=="idle": return 1.0
	var reference: float=RUN_REFERENCE if gait_name=="run" else WALK_REFERENCE
	return clampf(speed/(reference*maxf(0.5,height/1.8)),0.35,1.8)

static func timed_rate(clip_length: float,duration: float) -> float:
	return clampf(clip_length/maxf(duration,0.05),0.35,3.0)

func find_clip(name: String) -> StringName:
	return StringName(clips.get(name,clips.get("Idle","")))

func play_state(next: String,name: String,blend: float,next_rate: float,restart: bool=false) -> void:
	if not is_instance_valid(animator) or (state=="death" and next!="death"): return
	var key: StringName=find_clip(name)
	if key==&"": return
	if state!=next or animator.current_animation!=key or restart:
		animator.speed_scale=next_rate
		animator.play(key,blend)
		state=next
	rate=next_rate
	animator.speed_scale=rate

func locomotion(kind: String,actual: float,nominal: float,height: float,dt: float,locked: bool) -> void:
	if not is_instance_valid(animator) or state=="death": return
	measured_speed=lerpf(measured_speed,maxf(actual,0.0),1.0-exp(-maxf(dt,0.0)*12.0))
	if locked: return
	var next: String=gait_for(kind,measured_speed,nominal,gait)
	var clip: String="Idle"
	if next=="walk": clip="Walk"
	elif next=="run": clip="Run_Arms" if kind in ["runner","hunter"] and clips.has("Run_Arms") else "Run"
	var target_rate: float=playback_rate(next,measured_speed,height)
	if state==next: target_rate=lerpf(rate,target_rate,1.0-exp(-maxf(dt,0.0)*9.0))
	gait=next
	play_state(gait,clip,0.15,target_rate)

func attack(kind: String,windup: float,recovery: float) -> void:
	if not is_instance_valid(animator) or state=="death": return
	var clip: String="Punch" if kind in ["runner","brute","boss"] and clips.has("Punch") else "Idle_Attack"
	if not clips.has(clip): clip="Punch" if clips.has("Punch") else "Idle"
	var key: StringName=find_clip(clip)
	if key==&"": return
	play_state("attack",clip,0.08,timed_rate(animator.get_animation(key).length,windup+recovery),true)

func hit_react(stagger: float) -> void:
	if not is_instance_valid(animator) or state=="death" or not clips.has("HitReact"): return
	play_state("hit","HitReact",0.045,timed_rate(animator.get_animation(find_clip("HitReact")).length,maxf(stagger,0.2)),true)

func die() -> void:
	if not is_instance_valid(animator) or state=="death": return
	play_state("death","Death",0.07,1.0,true)
