extends RefCounted
## Only idle, distant zombies may use cheaper planning/visual updates.
## Physical movement, timers, collision and combat continue on every physics tick.
const ENTER_DISTANCE: float=56.0
const EXIT_DISTANCE: float=46.0
const VISUAL_INTERVAL: float=1.0/12.0
const IDLE_REPATH: float=2.0
var manual: bool=false
var previous_mode: int=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
var elapsed: float=0.0
var advances: int=0

static func far_idle(previous: bool,distance_squared: float,sight: float,engaged: bool) -> bool:
	if engaged: return false
	var limit: float=maxf(EXIT_DISTANCE if previous else ENTER_DISTANCE,sight+12.0)
	return distance_squared>limit*limit

func wake(animator: AnimationPlayer) -> void:
	if not manual: return
	if is_instance_valid(animator):
		# Flush the fractional step so elapsed animation time is preserved.
		if elapsed>0.0: animator.advance(elapsed)
		animator.callback_mode_process=previous_mode
	manual=false
	elapsed=0.0

func step(animator: AnimationPlayer,far: bool,dt: float) -> void:
	if not is_instance_valid(animator):
		manual=false
		elapsed=0.0
		return
	if not far:
		wake(animator)
		return
	if not manual:
		previous_mode=animator.callback_mode_process
		animator.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		manual=true
		elapsed=0.0
	elapsed+=maxf(dt,0.0)
	if elapsed+0.000001>=VISUAL_INTERVAL:
		animator.advance(elapsed)
		advances+=1
		elapsed=0.0
