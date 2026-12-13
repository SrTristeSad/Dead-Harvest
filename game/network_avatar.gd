extends CharacterBody3D
## Human-controlled peer. No autonomous decision making.
var world
var player_id := ""
var animation: AnimationPlayer
var dead := false
var invulnerable := 3.0
var tag: Label3D
var weapon_art: Node3D
var weapon_props: Dictionary = {}
var shown_weapon := ""
var move_input := Vector2.ZERO
var yaw := 0.0
var pitch := 0.0
var jump := false
var firing := false
var last_tap_serial := 0
var tap_pending := false
var pick := false
var last_input := 0.0
var attack_timer := 0.0
var target_position := Vector3.ZERO
var target_yaw := 0.0
var replica := false
var pose_epoch := 0
var flashlight_enabled := false
var flashlight: SpotLight3D
var car: Node3D
var steer:=0.0
var drive_speed:=0.0
var vehicle_transition:=false

func hit(amount: int, attacker: String = "local") -> void:
	if not replica: world.hurt_competitor(player_id,amount,attacker)

func play_anim(key: String) -> void:
	if animation == null: return
	for name_value in animation.get_animation_list():
		if str(name_value).get_file()==key:
			if animation.current_animation!=name_value or not animation.is_playing(): animation.play(name_value,0.12)
			return

func update_art(key: String, moving: bool) -> void:
	if key!=shown_weapon:
		shown_weapon=key
		world.remote_weapon(self,key)
	play_anim(("Run" if moving else "Idle") if key=="pick" else ("Run_Gun" if moving else "Idle_Gun"))
	tag.text=world.display_name(player_id)+( " ★" if world.rules.has_legend(player_id) else "")

func _physics_process(dt: float) -> void:
	if replica: return # Rendered by Network.advance_poses.
	invulnerable=maxf(0,invulnerable-dt)
	attack_timer=maxf(0,attack_timer-dt)
	if world.rules.time-last_input>0.6:
		move_input=Vector2.ZERO
		jump=false
		firing=false
		tap_pending=false
	if vehicle_transition:
		vehicle_transition=false
		return
	if is_instance_valid(car):
		tap_pending=false
		world.drive_vehicle(self,move_input.x,move_input.y,dt,player_id)
		yaw=rotation.y
		return
	rotation.y=yaw
	var direction:=transform.basis*Vector3(move_input.x,0,move_input.y).limit_length(1.0)
	var speed: float=world.rules.walk_speed(player_id)*world.terrain.movement_factor(global_position,0.9)
	velocity.x=move_toward(velocity.x,direction.x*speed,dt*28.0)
	velocity.z=move_toward(velocity.z,direction.z*speed,dt*28.0)
	if is_on_floor() and jump: velocity.y=6.0
	if not is_on_floor(): velocity.y-=20.0*dt
	elif velocity.y<0: velocity.y=0
	move_and_slide()
	if (firing or tap_pending) and attack_timer<=0:
		tap_pending=false
		world.remote_attack(self)
		attack_timer=0.45 if pick else 0.06
	# A tap during cooldown is not buffered into a later automatic shot.
	tap_pending=false
	update_art("pick" if pick else world.rules.active(player_id),Vector2(velocity.x,velocity.z).length()>0.3)
