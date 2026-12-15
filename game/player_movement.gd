extends RefCounted
## Local first-person movement. Timers are transient, never saved.
const GROUND_ACCEL := 38.0
const GROUND_BRAKE := 48.0
const AIR_ACCEL := 12.0
const JUMP_SPEED := 6.0
const GRAVITY := 20.0
const TERMINAL_SPEED := 30.0
const COYOTE_TIME := 0.10
const BUFFER_TIME := 0.12
const SPRINT_MULTIPLIER := 1.35
const AIM_MULTIPLIER := 0.72
const CROUCH_MULTIPLIER := 0.48
const STANDING_HEIGHT := 1.8
const CROUCH_HEIGHT := 1.2
const CROUCH_OFFSET := (CROUCH_HEIGHT-STANDING_HEIGHT)*0.5
const CRAWL_HEIGHT := 0.50
const CRAWL_RADIUS := 0.22
const CRAWL_OFFSET := (CRAWL_HEIGHT-STANDING_HEIGHT)*0.5
const CRAWL_CAMERA := -0.53
const CRAWL_MULTIPLIER := 0.25

var jump_held: bool = false
var buffer_left: float = 0.0
var coyote_left: float = 0.0

func reset(held: bool = false) -> void:
	jump_held = held
	buffer_left = 0.0
	coyote_left = 0.0

static func horizontal(current: Vector2, direction: Vector2, speed: float, grounded: bool, dt: float, enabled: bool = true) -> Vector2:
	if not enabled:
		return Vector2.ZERO
	var target := direction.limit_length(1.0) * speed
	var rate := AIR_ACCEL
	if grounded:
		rate = GROUND_BRAKE if target.is_zero_approx() or current.dot(target) < 0.0 else GROUND_ACCEL
	return current.move_toward(target, rate * maxf(dt, 0.0))

static func pace(base: float, aim: float, sprint: bool, crouching: bool=false,crawling: bool=false) -> float:
	if crawling: return base*CRAWL_MULTIPLIER
	if crouching: return base*CROUCH_MULTIPLIER*lerpf(1.0,AIM_MULTIPLIER,clampf(aim,0.0,1.0))
	return base * (SPRINT_MULTIPLIER if sprint else lerpf(1.0, AIM_MULTIPLIER, clampf(aim, 0.0, 1.0)))

func jump_requested(held: bool, grounded: bool, enabled: bool, dt: float) -> bool:
	if not enabled:
		reset(held)
		return false
	buffer_left = maxf(0.0, buffer_left - dt)
	coyote_left = COYOTE_TIME if grounded else maxf(0.0, coyote_left - dt)
	if held and not jump_held:
		buffer_left = BUFFER_TIME
	jump_held = held
	if buffer_left > 0.0 and coyote_left > 0.0:
		buffer_left = 0.0
		coyote_left = 0.0
		return true
	return false
