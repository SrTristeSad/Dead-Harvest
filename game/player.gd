extends CharacterBody3D
const WALK_CAMERA := Vector3(0,0.65,0)
const VIEWMODEL_REST := Vector3(0.27,-0.30,-0.62)
var world
var camera: Camera3D
var viewmodel: Node3D
var hand_rig: Node3D
var support_rig: Node3D
var support_key: String = ""
var support_swing_left: float = 0.0
var support_swing_key: String = ""
var support_swing_epoch: int = -1
var suppress_support_until_release: bool = false
var aim_rig: Node3D
var motion_rig: Node3D
const SETTINGS = preload("res://game/local_settings.gd")
const MOTION = preload("res://game/weapon_motion.gd")
const CONSUMPTION = preload("res://game/consumption_motion.gd")
const CONSUMPTION_PROP = preload("res://game/held_resource.gd")
const CONSUMPTION_HANDS = preload("res://game/first_person_hands.gd")
var consumption_node: Node3D
var consumption_elapsed: float = 0.0
var consumption_epoch: int = -1
var consumption_kind: String="food"
const MOVEMENT = preload("res://game/player_movement.gd")
const AIM = preload("res://game/aim_motion.gd")
var aim_offset: Vector3 = Vector3(-VIEWMODEL_REST.x,0.12,-0.08)
var camera_kick: float = 0.0
var camera_kick_epoch: int = -1
var locomotion := MOVEMENT.new()
var sprinting: bool = false
var crouching: bool=false
var crouch_shape: CapsuleShape3D
var crawling: bool=false
var crawl_requested: bool=false
var crawl_shape: CapsuleShape3D
var crawl_rig: Node3D
var search_rig: Node3D
var crawl_phase: float=0.0
var crawl_effort: float=0.0
var swimming: bool = false
const AQUATIC = preload("res://game/aquatic_movement.gd")
var aquatic := AQUATIC.new()
var swim_rig: Node3D
var stroke_phase: float=0.0
var locomotion_epoch: int = -1
var recoil := 0.0
var switch_left := 0.0
var motion_phase := 0.0
var movement_blend := 0.0
var sprint_blend: float=0.0
var airborne_blend: float=0.0
var landing_weight: float=0.0
var motion_last_pos := Vector3.ZERO
var motion_sampled := false
var motion_epoch := -1
var aim_blend := 0.0
const HIP_FOV := 80.0
const AIM_FOV := 48.0
var empty_hand := false
var held_resource: String = ""
var tool_mode := false
var build_mode := false
var build_kind := 0
var cottage_plan := false
var build_turn := 0
var build_level := 0
var build_material: int=0
var build_auto_snap: bool=true
const BUILD = preload("res://game/build_layout.gd")
var current_model := ""
var attack_timer := 0.0
var tap_serial := 0
var preview_tap := false
var suppress_attack_until_release: bool = false
var right_interaction_consumed: bool=false
var preview_age := 10.0
const RULES = preload("res://game/rules.gd")
var car: Node3D
var steer := 0.0
var drive_speed := 0.0
const DRIVE_CAMERA_NAMES := ["Primeira pessoa","Terceira pessoa","Capô"]
var drive_camera_mode: int=0
var drive_camera_snap: bool=true

static func next_drive_camera(mode: int) -> int:
	return posmod(mode+1,DRIVE_CAMERA_NAMES.size())

static func drive_camera_offset(mode: int,dimensions: Vector3) -> Vector3:
	# Existing exterior models have no modeled cabin; put the eyes just above
	# the opaque body and keep the analog instrumentation in the HUD.
	if mode==0:
		return Vector3(-dimensions.x*0.16,dimensions.y*0.5+0.12,-dimensions.z*0.16)
	if mode==2:
		return Vector3(0,dimensions.y*0.5+0.06,-dimensions.z*0.46)
	return Vector3(0,maxf(2.5,dimensions.y*1.5),maxf(5.3,dimensions.z*1.28))

var weapon_tween: Tween
var vehicle_transition := false
var pose_epoch := 0
var flashlight_enabled := false
var flashlight: SpotLight3D

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if world.gameplay_ui_open(): return
	if world.fixture_search_active():
		if event is InputEventMouseButton and event.pressed:
			world.cancel_fixture_search("Busca interrompida.")
			suppress_attack_until_release=true
			suppress_support_until_release=true
			get_viewport().set_input_as_handled()
			return
		if event is InputEventKey and event.pressed and not event.echo:
			world.cancel_fixture_search("Busca interrompida.")
			if event.keycode in [KEY_T,KEY_ESCAPE]:
				get_viewport().set_input_as_handled()
				return
	if world.resting():
		if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
			world.survival.stop_rest("Descanso encerrado.")
			suppress_attack_until_release=true
			get_viewport().set_input_as_handled()
			return
		if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
			world.survival.stop_rest("Descanso encerrado.")
			get_viewport().set_input_as_handled()
			return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if not is_instance_valid(car):
			var sensitivity := SETTINGS.mouse_factor(world.local_settings,aim_blend)
			rotate_y(-event.screen_relative.x*sensitivity)
			camera.rotation.x = clampf(camera.rotation.x-event.screen_relative.y*sensitivity,-1.45,1.45)
	if world.furniture_placement_active(): return
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED and not build_mode:
		world.submit_interaction(event.shift_pressed)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.pressed and world.rules.survival_mode and is_instance_valid(world.inventory) and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		world.inventory.cycle_slot(-1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if world.rules.survival_mode and is_instance_valid(world.inventory) and event.keycode>=KEY_1 and event.keycode<=KEY_8 and not event.ctrl_pressed and not event.alt_pressed and not event.shift_pressed:
			world.inventory.activate_slot(int(event.keycode)-int(KEY_1))
			get_viewport().set_input_as_handled()
			return
		if build_mode and world.rules.survival_mode:
			if event.keycode not in [KEY_Q,KEY_R,KEY_Z,KEY_X,KEY_V,KEY_L,KEY_F5,KEY_ESCAPE,KEY_B]: return
			if event.keycode==KEY_V and is_instance_valid(world.build_menu): world.build_menu.tools.select("")
		match event.keycode:
			KEY_ESCAPE: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			KEY_1:
				build_mode=false
				tool_mode=true
			KEY_2:
				build_mode=false
				if world.rules.gun_owned("local"): tool_mode=false
				else: world.message("Fabrique uma arma na bancada (botão direito)")
			KEY_L:
				if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED and not is_instance_valid(car):
					flashlight_enabled=not flashlight_enabled
					var light_name: String="Lanterna de mão" if world.handheld_light_ready() else "Lanterna"
					world.message(light_name+(" ligada" if flashlight_enabled else " desligada"))
			KEY_I:
				if is_instance_valid(world.survival): world.survival.request("farm")
			KEY_O:
				if is_instance_valid(world.survival): world.survival.request("cycle_crop")
			KEY_J:
				if is_instance_valid(world.survival): world.survival.request("trap")
			KEY_N:
				if is_instance_valid(world.survival): world.survival.request("craft_menu")
			KEY_P:
				if is_instance_valid(world.survival): world.survival.request("cycle_bait" if event.shift_pressed else "fish")
			KEY_Y:
				if is_instance_valid(world.survival): world.survival.request("chicken")
			KEY_F1:
				if is_instance_valid(world.survival): world.survival.request("vehicle_storage")
			KEY_F2:
				if is_instance_valid(world.survival): world.survival.request("chest")
			KEY_F3:
				if is_instance_valid(world.survival): world.survival.request("bed")
			KEY_F4:
				if is_instance_valid(world.survival): world.survival.request("dismantle")
			KEY_F7:
				if is_instance_valid(world.survival): world.survival.request("skills")
			KEY_F9:
				if is_instance_valid(world.survival): world.survival.request("furnace")
			KEY_F11:
				if is_instance_valid(world.survival): world.survival.request("generator")
			KEY_F12:
				if is_instance_valid(world.survival): world.survival.request("sprinkler" if event.shift_pressed else "lamp")
			KEY_F8:
				if is_instance_valid(world.survival): world.survival.request("bench")
			KEY_M:
				if is_instance_valid(world.survival): world.survival.request("replant" if event.shift_pressed else "forage")
			KEY_K:
				if is_instance_valid(world.survival): world.survival.request("camp")
			KEY_U:
				world.toggle_survival_map()
			KEY_F5:
				if is_instance_valid(world.survival): world.survival.request("save")
			KEY_T: world.submit_loot()
			KEY_C:
				if is_instance_valid(car):
					drive_camera_mode=next_drive_camera(drive_camera_mode)
					drive_camera_snap=true
					get_viewport().set_input_as_handled()
					return
				if not world.rules.survival_mode: world.action("craft")
				else: world.message("Munição: use a bancada de trabalho (botão direito)")
			KEY_R:
				if build_mode: build_auto_snap=true
				else: world.action("reload")
			KEY_F:
				if not world.rules.survival_mode: world.action("eat")
				else: world.submit_distraction()
			KEY_B:
				if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED and not is_instance_valid(car) and not swimming and not crawling:
					build_mode=not build_mode
					preview_tap=false
					build_turn=posmod(roundi(rotation.y/(PI/2.0)),4)
					build_level=world.SITE.floor_at(world,global_position)
			KEY_V:
				if build_mode:
					cottage_plan=false
					build_kind=posmod(build_kind+(-1 if event.shift_pressed else 1),BUILD.NAMES.size())
					build_material=BUILD.normalize_material(build_kind,build_material)
					build_auto_snap=true
			KEY_Q:
				if build_mode:
					build_turn=(build_turn+1)%4
					build_auto_snap=false
				elif world.rules.survival_mode and is_instance_valid(world.inventory): world.inventory.switch_hand()
			KEY_Z:
				if build_mode: build_level=maxi(0,build_level-1)
				elif world.rules.survival_mode and not is_instance_valid(car) and not world.client_mode and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED: crawl_requested=not crawl_requested
			KEY_X:
				if build_mode and not cottage_plan: build_level=mini(BUILD.MAX_LEVEL,build_level+1)
			KEY_3: world.choose_evolution(0)
			KEY_4: world.choose_evolution(1)
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		suppress_attack_until_release=true
	elif event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and build_mode:
		world.submit_build()
	elif event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and world.client_mode and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED and not is_instance_valid(car):
		tap_serial+=1
		preview_tap=true

# Independent camera-local rig: do not swap the actual equipped item or stack.
func play_consumption(kind: String="food") -> void:
	if not is_instance_valid(camera) or is_instance_valid(car) or build_mode: return
	cancel_consumption()
	consumption_kind=kind
	consumption_node=Node3D.new()
	camera.add_child(consumption_node)
	var meal := CONSUMPTION_PROP.new()
	consumption_node.add_child(meal)
	meal.configure(kind,true)
	var hands := CONSUMPTION_HANDS.new()
	consumption_node.add_child(hands)
	hands.configure("resource:"+kind,CONSUMPTION_PROP.GRIP)
	consumption_node.position=CONSUMPTION.REST
	consumption_node.hide()
	consumption_elapsed=0.0
	consumption_epoch=pose_epoch

func cancel_consumption() -> void:
	if is_instance_valid(consumption_node):
		consumption_node.hide()
		consumption_node.queue_free()
		consumption_node=null
		if is_instance_valid(viewmodel):
			viewmodel.visible=not build_mode and not is_instance_valid(car) and (not empty_hand or not held_resource.is_empty())
	consumption_elapsed=0.0

func update_consumption(dt: float) -> void:
	if not is_instance_valid(consumption_node): return
	if consumption_epoch!=pose_epoch or is_instance_valid(car) or build_mode:
		cancel_consumption()
		return
	if world.gameplay_ui_open() or Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:
		consumption_node.hide()
		return
	if consumption_kind in ["bandage","medkit"]:
		if not is_instance_valid(world.survival) or not world.survival.medical_active():
			cancel_consumption()
			return
		var info: Dictionary=world.survival.MEDICAL.ITEMS[consumption_kind]
		var progress: float=float(world.survival.medical_session.elapsed)/float(info.duration)
		var medical_pose: Dictionary=CONSUMPTION.medical_sample(progress,consumption_kind)
		consumption_node.position=medical_pose.position
		consumption_node.rotation=medical_pose.rotation
		var hands=consumption_node.get_child(1)
		hands.apply_medical_hand(medical_pose.left_offset,CONSUMPTION_PROP.GRIP)
		consumption_node.show()
		viewmodel.hide()
		return
	consumption_elapsed+=maxf(0.0,dt)
	if consumption_elapsed>=CONSUMPTION.DURATION:
		cancel_consumption()
		return
	var pose := CONSUMPTION.sample(consumption_elapsed)
	consumption_node.position=pose.position
	consumption_node.rotation=pose.rotation
	consumption_node.show()
	viewmodel.hide()

func reset_weapon_pose() -> void:
	if weapon_tween != null and weapon_tween.is_valid(): weapon_tween.kill()
	viewmodel.position=VIEWMODEL_REST
	viewmodel.rotation=Vector3.ZERO

func kick_weapon() -> void:
	if tool_mode or build_mode or is_instance_valid(car): return
	var key: String = str(world.data.get("weapon","pistol"))
	recoil=MOTION.kick_amount(key,recoil)
	if not bool(world.client_mode) and bool(world.rules.survival_mode):
		set_camera_kick(AIM.camera_impulse(key,camera_kick,aim_blend))

func set_camera_kick(amount: float) -> void:
	var base: float = clampf(camera.rotation.x-camera_kick,-1.45,1.45)
	camera.rotation.x=clampf(base+amount,-1.45,1.45)
	camera_kick=camera.rotation.x-base

func begin_equip() -> void:
	reset_weapon_pose()
	set_camera_kick(0.0)
	recoil=0.0
	switch_left=MOTION.SWITCH_TIME
	motion_rig.position=Vector3(0,-0.34,0)
	motion_rig.rotation=Vector3(-0.48,0,0)

func update_weapon_motion(dt: float) -> void:
	var pos := global_position
	var displacement := Vector2(pos.x-motion_last_pos.x,pos.z-motion_last_pos.z).length()
	var epoch: int = int(world.network.local_epoch) if world.client_mode else pose_epoch
	var valid_motion := motion_sampled and epoch==motion_epoch and displacement<1.0
	motion_last_pos=pos
	motion_sampled=true
	motion_epoch=epoch
	if motion_sampled and not valid_motion and displacement>=1.0:
		reset_weapon_pose()
	if not valid_motion:
		movement_blend=0.0
		recoil=0.0
		sprint_blend=0.0
		airborne_blend=0.0
		landing_weight=0.0
	var hidden: bool=(empty_hand and held_resource.is_empty()) or build_mode or is_instance_valid(car) or world.furniture_placement_active()
	var speed: float=displacement/maxf(dt,0.001) if valid_motion and not hidden else 0.0
	var ground_motion: bool=bool(world.client_mode) or is_on_floor()
	movement_blend=lerpf(movement_blend,clampf(speed/6.0,0.0,1.0) if ground_motion else 0.0,1.0-exp(-dt*12.0))
	var travel_enabled: bool=not hidden and valid_motion and not world.client_mode and not bool(world.gameplay_ui_open())
	sprint_blend=lerpf(sprint_blend,1.0 if travel_enabled and ground_motion and sprinting and speed>1.0 else 0.0,1.0-exp(-dt*9.0))
	airborne_blend=lerpf(airborne_blend,1.0 if travel_enabled and not ground_motion else 0.0,1.0-exp(-dt*8.0))
	landing_weight*=exp(-maxf(dt,0.0)*10.0)
	motion_phase=fmod(motion_phase+dt*lerpf(3.0,10.0,movement_blend),TAU*100.0)
	recoil=move_toward(recoil,0.0,dt*0.85)
	switch_left=move_toward(switch_left,0.0,dt)
	if hidden:
		sprint_blend=0.0
		airborne_blend=0.0
		landing_weight=0.0
		motion_rig.position=Vector3.ZERO
		motion_rig.rotation=Vector3.ZERO
		return
	var reloading: bool=bool(world.data.get("reloading",false)) and not tool_mode and held_resource.is_empty() and not empty_hand
	var progress := float(world.data.get("reload_progress",0.0))
	var pose := MOTION.sample(motion_phase,movement_blend,aim_blend,recoil,switch_left,progress,reloading)
	var travel: Dictionary=MOTION.travel_pose(sprint_blend if not reloading and switch_left<=0.0 else 0.0,airborne_blend,landing_weight,aim_blend)
	motion_rig.position=motion_rig.position.lerp(pose.position+travel.position,1.0-exp(-dt*30.0))
	motion_rig.rotation=motion_rig.rotation.lerp(pose.rotation+travel.rotation,1.0-exp(-dt*30.0))

func swing_tool() -> void:
	reset_weapon_pose()
	# Draw back, arc forward, brief follow-through, recover. 0.42 seconds total.
	weapon_tween=create_tween().set_trans(Tween.TRANS_QUAD)
	weapon_tween.tween_property(viewmodel,"position",VIEWMODEL_REST+Vector3(0.08,0.09,0.12),0.09).set_ease(Tween.EASE_OUT)
	weapon_tween.parallel().tween_property(viewmodel,"rotation",Vector3(0.45,-0.12,-0.20),0.09)
	weapon_tween.tween_property(viewmodel,"position",VIEWMODEL_REST+Vector3(-0.07,-0.06,-0.21),0.11).set_ease(Tween.EASE_IN)
	weapon_tween.parallel().tween_property(viewmodel,"rotation",Vector3(-0.72,0.10,0.24),0.11)
	weapon_tween.tween_property(viewmodel,"position",VIEWMODEL_REST+Vector3(-0.09,-0.13,-0.16),0.035)
	weapon_tween.parallel().tween_property(viewmodel,"rotation",Vector3(-0.91,0.10,0.28),0.035)
	weapon_tween.tween_property(viewmodel,"position",VIEWMODEL_REST,0.185).set_ease(Tween.EASE_OUT)
	weapon_tween.parallel().tween_property(viewmodel,"rotation",Vector3.ZERO,0.185)

func reset_driving_camera() -> void:
	crouching=false
	locomotion.reset(Input.is_physical_key_pressed(KEY_SPACE))
	sprinting=false
	vehicle_transition=true
	drive_speed=0.0
	steer=0.0
	drive_camera_snap=true
	camera.position=WALK_CAMERA
	camera.rotation=Vector3.ZERO
	camera_kick=0.0
	aim_blend=0.0
	camera.fov=HIP_FOV
	aim_rig.position=Vector3.ZERO
	motion_sampled=false
	motion_rig.position=Vector3.ZERO
	motion_rig.rotation=Vector3.ZERO
	viewmodel.show()

func drive_camera(dt: float) -> void:
	var dimensions: Vector3=car.get_meta("size",Vector3(1.9,1.5,4.0))
	var camera_offset: Vector3=drive_camera_offset(drive_camera_mode,dimensions)
	if drive_camera_mode!=1:
		camera.position=camera_offset
		camera.rotation=Vector3.ZERO
		drive_camera_snap=false
		return
	# Follow the vehicle from outside, retract against walls to avoid looking through them.
	var focus := global_position+Vector3(0,0.95,0)
	var desired := to_global(camera_offset)
	var query := PhysicsRayQueryParameters3D.create(focus,desired,1,[get_rid()])
	var parked: StaticBody3D=car.get_meta("parked_body")
	query.exclude=[get_rid(),parked.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var offset: Vector3=hit.position-focus
		desired=focus+offset.normalized()*maxf(0.15,offset.length()-0.3)
	# Move inward immediately; extend smoothly once clear.
	var local_target := to_local(desired)
	if drive_camera_snap or camera.position.distance_to(to_local(focus))>local_target.distance_to(to_local(focus)):
		camera.position=local_target
	else:
		camera.position=camera.position.lerp(local_target,minf(dt*9,1.0))
	drive_camera_snap=false
	if camera.global_position.distance_to(focus)>0.05: camera.look_at(focus)

func update_aim(dt: float) -> void:
	var driving: bool = is_instance_valid(car)
	var active: bool = not world.fixture_search_active() and not crawling and not world.resting() and not swimming and not aquatic.underwater and not is_instance_valid(consumption_node) and held_resource.is_empty() and not empty_hand and not bool(world.gameplay_ui_open()) and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and not right_interaction_consumed and world.interaction_requested==0 and not tool_mode and not build_mode and not bool(world.furniture_placement_active()) and not driving and not bool(world.data.get("reloading",false)) and switch_left<=0.0
	if not bool(world.client_mode) and bool(world.rules.survival_mode):
		active=active and bool(world.rules.gun_owned("local"))
		if driving:
			camera_kick=0.0
		elif camera_kick_epoch!=pose_epoch or tool_mode or build_mode:
			set_camera_kick(0.0)
		else:
			set_camera_kick(AIM.recover(camera_kick,dt))
		camera_kick_epoch=pose_epoch
	aim_blend=0.0 if driving or swimming else AIM.blend(aim_blend,active,dt)
	camera.fov=lerpf(HIP_FOV,AIM_FOV,aim_blend)
	# Separate pivot: recoil/swing tweens never override aim alignment.
	aim_rig.position=Vector3.ZERO.lerp(aim_offset,aim_blend)

func _physics_process(dt: float) -> void:
	if is_instance_valid(consumption_node) and not world.gameplay_ui_open() and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		cancel_consumption()
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT): right_interaction_consumed=false
	update_aim(dt)
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT): suppress_support_until_release=false
	elif bool(world.gameplay_ui_open()) or Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED or build_mode or is_instance_valid(car):
		suppress_support_until_release=true
		right_interaction_consumed=true
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): suppress_attack_until_release=false
	elif bool(world.gameplay_ui_open()) or Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED: suppress_attack_until_release=true
	if world.client_mode:
		world.network.send_input(dt)
		preview_age+=dt
		attack_timer=maxf(0,attack_timer-dt)
		var pressed := preview_tap or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		preview_tap=false
		if is_instance_valid(car):
			viewmodel.hide()
			drive_camera(dt)
			return
		viewmodel.visible=not build_mode and not world.furniture_placement_active() and (not empty_hand or not held_resource.is_empty())
		if not world.gameplay_ui_open() and not build_mode and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED and pressed and attack_timer<=0:
			if tool_mode:
				swing_tool()
				attack_timer=0.45
			elif int(world.data.get("clip",0))>0 and not world.data.get("reloading",false):
				var weapon: Dictionary=RULES.WEAPONS.get(world.data.get("weapon","pistol"),RULES.WEAPONS.pistol)
				kick_weapon()
				preview_age=0.0
				attack_timer=float(weapon.interval)
		return
	# Collision changes are deferred until the current physics step ends.
	if vehicle_transition:
		vehicle_transition=false
		return
	var captured: bool = not bool(world.gameplay_ui_open()) and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED
	var x := ((1.0 if Input.is_physical_key_pressed(KEY_D) else 0.0)-(1.0 if Input.is_physical_key_pressed(KEY_A) else 0.0)) if captured else 0.0
	var z := ((1.0 if Input.is_physical_key_pressed(KEY_S) else 0.0)-(1.0 if Input.is_physical_key_pressed(KEY_W) else 0.0)) if captured else 0.0
	if world.fixture_search_active() and (x!=0.0 or z!=0.0 or Input.is_physical_key_pressed(KEY_SPACE) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)):
		world.cancel_fixture_search("Busca interrompida.")
		suppress_attack_until_release=true
		suppress_support_until_release=true
	var driving := is_instance_valid(car)
	var measured_crawl_speed: float=0.0
	var jump_down: bool = Input.is_physical_key_pressed(KEY_SPACE)
	if locomotion_epoch != pose_epoch:
		locomotion.reset(jump_down)
		locomotion_epoch = pose_epoch
	if driving:
		swimming=false
		aquatic.diving=false
		locomotion.reset(jump_down)
		sprinting = false
		world.drive_vehicle(self,x,z,dt,"local")
		if is_instance_valid(car):
			viewmodel.hide()
			drive_camera(dt)
	else:
		var d := transform.basis * Vector3(x,0,z).normalized()
		var grounded: bool = is_on_floor()
		var was_swimming: bool=swimming
		swimming=bool(world.rules.survival_mode) and world.terrain.swimming(global_position)
		if swimming and not was_swimming:
			build_mode=false
			cancel_consumption()
			if world.furniture_placement_active(): world.survival.furniture.cancel_placement()
			if is_instance_valid(world.survival):
				world.survival.homestead.cancel_fishing()
		if not swimming: aquatic.diving=false
		if crawl_requested:
			crawl_requested=false
			if captured and not set_crawling(not crawling): world.message("Sem espaço para mudar de postura.")
		if swimming and crawling and can_stand(): reset_crouch()
		var want_crouch: bool=captured and grounded and not swimming and bool(world.rules.survival_mode) and not world.resting() and Input.is_physical_key_pressed(KEY_CTRL)
		if not crawling:
			if want_crouch: set_crouching(true)
			elif crouching: set_crouching(false)
		var speed: float = world.rules.walk_speed("local") * world.terrain.movement_factor(global_position,0.9)
		sprinting = captured and not swimming and not crouching and bool(world.rules.survival_mode) and z < 0.0 and Input.is_physical_key_pressed(KEY_SHIFT) and not build_mode and aim_blend < 0.05 and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not (Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and world.can_attack_support()) and not bool(world.data.get("reloading",false))
		if bool(world.rules.survival_mode):
			speed = MOVEMENT.pace(speed, aim_blend, sprinting,crouching,crawling)
		if swimming: speed=world.rules.walk_speed("local")*(0.46 if aquatic.diving else 0.54)
		var planar := MOVEMENT.horizontal(Vector2(velocity.x,velocity.z),Vector2(d.x,d.z),speed,grounded or swimming,dt,captured)
		velocity.x = planar.x
		velocity.z = planar.y
		if swimming:
			locomotion.reset(jump_down)
			velocity.y=aquatic.vertical(world.terrain,global_position,velocity.y,captured and Input.is_physical_key_pressed(KEY_CTRL),not captured or jump_down,dt)
		elif locomotion.jump_requested(jump_down, grounded, captured and not crouching, dt):
			velocity.y = MOVEMENT.JUMP_SPEED
		elif not grounded:
			velocity.y = maxf(-MOVEMENT.TERMINAL_SPEED,velocity.y - dt * MOVEMENT.GRAVITY)
		elif velocity.y < 0.0:
			velocity.y = 0.0
		var falling_speed: float=maxf(0.0,-velocity.y)
		var before_move: Vector3=global_position
		if not swimming and grounded and velocity.y<=0.0:
			step_onto_building(Vector3(velocity.x,0,velocity.z)*dt)
		move_and_slide()
		if crawling:
			var offset: Vector3=global_position-before_move
			measured_crawl_speed=Vector2(offset.x,offset.z).length()/maxf(dt,0.001)
		if not swimming and not grounded and is_on_floor() and locomotion_epoch==pose_epoch:
			landing_weight=maxf(landing_weight,MOTION.landing_impulse(falling_speed))
		viewmodel.visible=not world.fixture_pickup_active() and not world.loot_results_open() and not world.fixture_search_active() and not crawling and not world.resting() and not swimming and not build_mode and not world.furniture_placement_active() and (not empty_hand or not held_resource.is_empty())
	update_aquatic(dt,driving)
	update_crawl_visual(dt,measured_crawl_speed)
	attack_timer=maxf(0,attack_timer-dt)
	if not world.fixture_search_active() and not crawling and not world.resting() and not swimming and not aquatic.underwater and not world.furniture_placement_active() and not driving and not empty_hand and not build_mode and captured and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not suppress_attack_until_release and attack_timer<=0 and (switch_left<=0.0 or not bool(world.rules.survival_mode)):
		world.attack(tool_mode)
		attack_timer=0.45 if tool_mode else 0.06

	# One shared cooldown: dual tools are convenient, not twice as fast.
	elif not world.fixture_search_active() and not crawling and not swimming and not aquatic.underwater and not world.furniture_placement_active() and not driving and not build_mode and captured and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and not suppress_support_until_release and not right_interaction_consumed and world.interaction_requested==0 and attack_timer<=0 and switch_left<=0.0:
		if world.attack_support(): attack_timer=0.45
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and not world.can_attack_support():
		suppress_support_until_release=true

# Breath is measured at the camera, not the feet. UI does not freeze the world.
func update_aquatic(dt: float,driving: bool) -> void:
	var submerged: bool=bool(world.rules.survival_mode) and not driving and AQUATIC.submerged(world.terrain,camera.global_position,aquatic.underwater)
	var damage: int=aquatic.update_breath(submerged,dt)
	if world.creative_mode:
		aquatic.air=AQUATIC.MAX_AIR
	if damage>0 and not world.rules.living("local").is_empty(): world.hurt_player(damage,"",false)
	world.update_underwater_view(aquatic.underwater)
	if not swimming or driving:
		if is_instance_valid(swim_rig): swim_rig.hide()
		return
	if not is_instance_valid(swim_rig):
		swim_rig=CONSUMPTION_HANDS.new()
		camera.add_child(swim_rig)
		swim_rig.configure("swim")
	swim_rig.show()
	var speed: float=Vector2(velocity.x,velocity.z).length()
	var effort: float=clampf((speed+absf(velocity.y)*0.5)/2.7,0.0,1.0)
	stroke_phase=fmod(stroke_phase+dt*lerpf(1.6,5.8,effort),TAU)
	swim_rig.apply_swim(stroke_phase,effort)

func reset_aquatic() -> void:
	if crouching and not is_instance_valid(car): reset_crouch()
	swimming=false
	aquatic.reset()
	stroke_phase=0.0
	if is_instance_valid(swim_rig): swim_rig.hide()
	world.update_underwater_view(false)

# Preserve the original body origin/foot height for swimming, saves and terrain.
# The reduced capsule sits lower relative to that origin.
func can_stand() -> bool:
	if not crouching: return true
	var query:=PhysicsShapeQueryParameters3D.new()
	query.shape=world.walking_shape
	query.transform=Transform3D(global_transform.basis,global_position+Vector3(0,0.035,0))
	query.collision_mask=collision_mask
	query.exclude=[get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()

func set_crouching(value: bool) -> bool:
	if value==crouching: return true
	if is_instance_valid(car): return false
	if not value and not can_stand(): return false
	var body: CollisionShape3D=get_node("BodyCollision")
	if value:
		if crouch_shape==null:
			crouch_shape=CapsuleShape3D.new()
			crouch_shape.radius=world.walking_shape.radius
			crouch_shape.height=MOVEMENT.CROUCH_HEIGHT
		body.shape=crouch_shape
		body.position.y=MOVEMENT.CROUCH_OFFSET
		crouching=true
		sprinting=false
		camera.position.y=WALK_CAMERA.y-0.55
	else:
		reset_crouch()
	return true

# Called only after a checked stand, respawn, or an accepted vehicle transition.
func reset_crouch() -> void:
	if is_instance_valid(crawl_rig): crawl_rig.hide()
	crawl_phase=0.0
	crawl_effort=0.0
	crawling=false
	crawl_requested=false
	var body: CollisionShape3D=get_node("BodyCollision")
	body.shape=world.walking_shape
	body.position.y=0.0
	crouching=false
	camera.position.y=WALK_CAMERA.y

# Crawl remains a physical low posture, never an invulnerability or teleport.
func set_crawling(value: bool,restoring: bool=false) -> bool:
	if value==crawling: return true
	if is_instance_valid(car): return false
	if not value:
		if not can_stand(): return false
		reset_crouch()
		return true
	if not restoring:
		if not world.rules.survival_mode or not is_on_floor() or swimming or aquatic.underwater or build_mode or world.resting() or world.furniture_placement_active(): return false
		if is_instance_valid(consumption_node) or (is_instance_valid(world.survival) and world.survival.medical_active()): return false
	var body: CollisionShape3D=get_node("BodyCollision")
	if crawl_shape==null:
		crawl_shape=CapsuleShape3D.new()
		crawl_shape.radius=MOVEMENT.CRAWL_RADIUS
		crawl_shape.height=MOVEMENT.CRAWL_HEIGHT
	body.shape=crawl_shape
	body.position.y=MOVEMENT.CRAWL_OFFSET
	camera.position.y=MOVEMENT.CRAWL_CAMERA
	crawling=true
	crouching=true
	sprinting=false
	velocity=Vector3.ZERO
	suppress_attack_until_release=true
	suppress_support_until_release=true
	return true

func posture() -> String:
	return "crawl" if crawling else ("crouch" if crouching else "stand")

func restore_posture(value: String) -> void:
	if value=="crawl": set_crawling(true,true)
	elif value=="crouch": set_crouching(true)
	else: reset_crouch()

# Only the measured displacement advances the crawl cycle. Keep the cosmetic
# rig independent of the equipment viewmodel, collider, camera and attack ray.
func update_crawl_visual(dt: float,measured_speed: float) -> void:
	if not crawling or swimming or aquatic.underwater or is_instance_valid(car):
		if is_instance_valid(crawl_rig): crawl_rig.hide()
		crawl_effort=0.0
		return
	if not is_instance_valid(crawl_rig):
		crawl_rig=CONSUMPTION_HANDS.new()
		crawl_rig.name="CrawlHands"
		camera.add_child(crawl_rig)
		crawl_rig.configure("crawl")
	var speed: float=maxf(0.0,measured_speed)
	var pace: float=maxf(0.1,world.rules.walk_speed("local")*MOVEMENT.CRAWL_MULTIPLIER)
	crawl_effort=move_toward(crawl_effort,clampf(speed/pace,0.0,1.0),maxf(0.0,dt)*8.0)
	crawl_phase=fposmod(crawl_phase+speed*TAU*maxf(0.0,dt)/0.80,TAU)
	crawl_rig.show()
	crawl_rig.apply_crawl(crawl_phase,crawl_effort)

# A dedicated camera-local rig keeps searching independent of equipment.
func update_search_visual() -> void:
	if not world.fixture_search_active():
		if is_instance_valid(search_rig): search_rig.hide()
		return
	if not is_instance_valid(search_rig):
		search_rig=CONSUMPTION_HANDS.new()
		search_rig.name="SearchHands"
		camera.add_child(search_rig)
		search_rig.configure("search")
	if is_instance_valid(viewmodel): viewmodel.hide()
	search_rig.show()
	search_rig.apply_search(world.fixture_search_progress())

# Sweep the actual capsule up, across and down. Only step over low built lips.
# Walls, closed doors, steep terrain and insufficient headroom still block.
func step_onto_building(motion: Vector3) -> bool:
	if motion.length_squared()<0.000001 or world.build_pieces.is_empty(): return false
	var hit:=KinematicCollision3D.new()
	if not test_move(global_transform,motion,hit): return false
	var piece=hit.get_collider()
	if piece not in world.build_pieces or piece.kind not in [2,3,4,BUILD.STAIRS,BUILD.TRIANGLE]: return false
	if is_instance_valid(car) and (piece.level!=0 or not BUILD.is_floor(piece.kind)): return false
	if hit.get_normal().y>0.82: return false
	var up:=Vector3.UP*0.29
	var raised:=global_transform
	if test_move(raised,up): return false
	raised.origin+=up
	var advance:=motion.normalized()*maxf(0.12,motion.length())
	if test_move(raised,advance): return false
	raised.origin+=advance
	var down:=KinematicCollision3D.new()
	if not test_move(raised,-up,down) or down.get_normal().y<0.68: return false
	var rise:=up.y+down.get_travel().y
	if rise<0.01 or rise>0.28: return false
	global_position.y+=rise
	return true
