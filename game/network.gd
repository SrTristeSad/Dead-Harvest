extends Node
## ENet: host is the authority. Clients send inputs, never damage or rewards.
const UI = preload("res://game/ui_identity.gd")
const PORT := 24560
const VERSION := 33
const GRAPHICS = preload("res://game/graphics_quality.gd")
const SAVE_STORE = preload("res://game/save_store.gd")
const BUILD = preload("res://game/build_layout.gd")
const POSE = preload("res://game/pose_buffer.gd")
const INTERPOLATION_DELAY := 0.15
const LOCAL_RESPONSE := 24.0
var world
var mode := "solo"
var names: Dictionary = {"local":"Anfitrião"}
var peers: Dictionary = {}
var local_name := "Jogador"
var timer := 0.0
var input_timer := 0.0
var client_ready := false
var lobby: CanvasLayer
var status: Label
var address: LineEdit
var nickname: LineEdit
var port_field: SpinBox
var buttons: Array[Button] = []
var quality_option: OptionButton
var mode_picker: OptionButton
var resume_button: Button
var new_button: Button
var description: Label
var world_list: ItemList
var world_name: LineEdit
var slots: Array[Dictionary]=[]
var replicas: Dictionary = {}
var my_server_id := ""
var last_local_hp := 100
var confirmed_flashlight := false
var dedicated := false
var closing := false
var commands: Array = []
var last_command: Dictionary = {}
var pending_combat_fx: Array = []
var pose_buffers: Dictionary = {}
var last_server_time := -1.0
var playback_time := -1.0
var local_target := Vector3.ZERO
var local_pose_ready := false
var local_epoch := -1
var local_driver_key := 0
var last_packet_age := 0.0
var link_warning := false

# Legacy compatibility: this build never creates a multiplayer peer.
func _ready() -> void:
	pass

func start_dedicated(_port: int) -> void:
	push_warning("Dead Harvest is offline only.")

func menu() -> void:
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	lobby=CanvasLayer.new()
	add_child(lobby)
	var bg:=ColorRect.new()
	bg.color=UI.INK
	UI.apply(bg)
	lobby.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center:=CenterContainer.new()
	UI.apply(center)
	lobby.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var frame := PanelContainer.new()
	frame.custom_minimum_size=Vector2(640,0)
	frame.add_theme_stylebox_override("panel",UI.panel_style(UI.PANEL,UI.EDGE,28.0,8,1))
	center.add_child(frame)
	var panel:=VBoxContainer.new()
	panel.custom_minimum_size=Vector2(410,0)
	panel.add_theme_constant_override("separation",7)
	frame.add_child(panel)
	var kicker := Label.new()
	kicker.text="MODO DE JOGO  /  OFFLINE"
	kicker.add_theme_font_size_override("font_size",14)
	kicker.add_theme_color_override("font_color",UI.ACCENT)
	panel.add_child(kicker)
	var title:=Label.new()
	title.text="DEAD HARVEST"
	title.add_theme_font_size_override("font_size",42)
	panel.add_child(title)
	mode_picker=OptionButton.new()
	mode_picker.add_item("Sobrevivência")
	mode_picker.add_item("Criativo")
	mode_picker.item_selected.connect(select_mode)
	panel.add_child(mode_picker)
	description=Label.new()
	description.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	description.add_theme_color_override("font_color",UI.MUTED)
	panel.add_child(description)
	world_list=ItemList.new()
	world_list.custom_minimum_size=Vector2(0,130)
	world_list.add_theme_font_size_override("font_size",16)
	world_list.add_theme_constant_override("v_separation",7)
	world_list.item_selected.connect(select_world)
	world_list.item_activated.connect(func(index):
		select_world(index)
		if not resume_button.disabled: launch(true))
	panel.add_child(world_list)
	resume_button=Button.new()
	resume_button.custom_minimum_size.y=40
	resume_button.pressed.connect(launch.bind(true))
	panel.add_child(resume_button)
	panel.add_child(HSeparator.new())
	var create:=HBoxContainer.new()
	panel.add_child(create)
	world_name=LineEdit.new()
	world_name.max_length=28
	world_name.placeholder_text="Nome do novo mundo"
	world_name.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	create.add_child(world_name)
	new_button=Button.new()
	new_button.text="Criar mundo"
	new_button.custom_minimum_size=Vector2(170,40)
	new_button.pressed.connect(create_world)
	create.add_child(new_button)
	panel.add_child(HSeparator.new())
	var quality := OptionButton.new()
	quality_option=quality
	for label in GRAPHICS.NAMES: quality.add_item("Graficos: "+label)
	quality.select(world.graphics_quality)
	quality.item_selected.connect(world.set_graphics_quality)
	panel.add_child(quality)
	var settings_button := Button.new()
	settings_button.text="Configurações"
	settings_button.pressed.connect(world.open_settings)
	panel.add_child(settings_button)
	var quit_button:=Button.new()
	quit_button.text="Sair"
	panel.add_child(quit_button)
	quit_button.pressed.connect(func(): get_tree().quit())
	status=Label.new()
	status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	status.add_theme_font_size_override("font_size",13)
	status.add_theme_color_override("font_color",UI.MUTED)
	panel.add_child(status)
	select_mode(0)

func select_mode(index: int) -> void:
	if world.started: return
	world.creative_mode=index==1
	description.text="Criativo  •  Itens livres em E e B, sem fome, sede ou dano." if world.creative_mode else "Sobrevivência  •  Escolha uma partida ou crie outro mundo."
	world.slot_id=""
	world.slot_title=""
	world_list.clear()
	slots=SAVE_STORE.list_worlds(world.creative_mode)
	resume_button.disabled=true
	resume_button.text="Continuar partida"
	status.text="Nenhum mundo salvo neste modo. Crie um para começar."
	var first: int=-1
	for i in slots.size():
		var slot: Dictionary=slots[i]
		var label: String=slot.title+"    •    "+("Semente %d" % slot.seed if slot.valid else "Arquivo inválido • preservado")
		if slot.valid:
			var date:=Time.get_datetime_string_from_unix_time(slot.modified+int(Time.get_time_zone_from_system().bias)*60,true)
			label+="    •    "+date.left(16)
			if first<0: first=i
		world_list.add_item(label)
		world_list.set_item_disabled(i,not slot.valid)
	if first>=0:
		world_list.select(first)
		select_world(first)

func select_world(index: int) -> void:
	if index<0 or index>=slots.size(): return
	var slot: Dictionary=slots[index]
	resume_button.disabled=not slot.valid
	if not slot.valid: return
	world.slot_id=slot.id
	world.slot_title=slot.title
	resume_button.text="Recuperar partida" if slot.recovery else "Jogar partida selecionada"
	status.text="Cópia de recuperação disponível." if slot.recovery else "F5 salva   •   Esc abre as configurações   •   F10 salva e volta ao menu"

func create_world() -> void:
	if world.started: return
	world.slot_id="w"+Crypto.new().generate_random_bytes(12).hex_encode()
	world.slot_title=world_name.text.strip_edges()
	if world.slot_title.is_empty(): world.slot_title="Mundo %d" % (slots.size()+1)
	launch(false)
	if world.started and not world.survival.save_world(false):
		world.message("Falha ao gravar o novo mundo. Tente F5.")

func launch(resume: bool) -> void:
	world.resume_requested=resume
	start("solo")

func clean_name(value: String) -> String:
	var s:=value.strip_edges().replace("\n", " ").replace("\r", " ").replace("\t", " ").left(20)
	return s if not s.is_empty() else "Jogador"

func start(choice: String) -> void:
	if choice!="solo" or world.started: return
	mode="solo"
	names["local"]="Jogador"
	if world.start_match(false):
		if is_instance_valid(lobby): lobby.queue_free()
	elif is_instance_valid(status):
		status.text="Não foi possível carregar uma cópia válida. Nenhum mundo novo foi iniciado."

func connected() -> void:
	if mode=="client": hello.rpc_id(1,VERSION,local_name)

func failed() -> void:
	mode="solo"
	multiplayer.multiplayer_peer=null
	if is_instance_valid(status): status.text="Conexão recusada ou indisponível."
	for b in buttons:
		if is_instance_valid(b): b.disabled=false

func disconnected() -> void:
	if mode=="client": back_to_menu()

func back_to_menu() -> void:
	if closing or dedicated: return
	if world.started and is_instance_valid(world.survival):
		if not world.survival.save_world(): return
	closing=true
	var peer:=multiplayer.multiplayer_peer
	if peer!=null: peer.close()
	multiplayer.multiplayer_peer=null
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	get_tree().call_deferred("reload_current_scene")

func _unhandled_input(event: InputEvent) -> void:
	if world.gameplay_ui_open(): return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_F10:
		back_to_menu()

func peer_left(peer_id: int) -> void:
	if mode!="host" or closing or not peers.has(peer_id): return
	var id: String=peers[peer_id]
	peers.erase(peer_id)
	last_command.erase(id)
	if world.rules.holder==id: world.rules.end_legend()
	world.remove_owner_pieces(id)
	world.rules.players.erase(id)
	var avatar=world.remote_players.get(id)
	if is_instance_valid(avatar): world.release_vehicle(avatar,false)
	world.remote_players.erase(id)
	if is_instance_valid(avatar): avatar.queue_free()
	names.erase(id)
	world.refresh()

@rpc("any_peer","call_remote","reliable")
func hello(version: int, value: String) -> void:
	if mode!="host" or not world.started: return
	var sender:=multiplayer.get_remote_sender_id()
	if sender<=1 or peers.has(sender): return
	if version!=VERSION:
		multiplayer.multiplayer_peer.disconnect_peer(sender)
		return
	var id:="p%d" % sender
	peers[sender]=id
	names[id]=clean_name(value)
	world.rules.join(id)
	world.spawn_remote(id,world.open_position()+Vector3(0,0.92,0),false)
	begin.rpc_id(sender,world.map_seed,id,world.rules.time)
	world.refresh()

@rpc("authority","call_remote","reliable")
func begin(seed_value: int, id: String, match_time: float) -> void:
	if mode!="client" or client_ready: return
	my_server_id=id
	world.map_seed=seed_value
	world.rules.time=maxf(0.0,match_time)
	if is_instance_valid(lobby): lobby.queue_free()
	world.start_match(true)
	client_ready=true

@rpc("any_peer","call_remote","unreliable_ordered",1)
func input_state(move: Vector2, yaw: float, pitch: float, jump: bool, firing: bool, pick: bool, tap_serial: int, flashlight_on: bool) -> void:
	if mode!="host" or not move.is_finite() or not is_finite(yaw) or not is_finite(pitch): return
	var id: String=peers.get(multiplayer.get_remote_sender_id(),"")
	var avatar=world.remote_players.get(id)
	if not is_instance_valid(avatar): return
	avatar.move_input=move.limit_length(1.0)
	if not is_instance_valid(avatar.car):
		avatar.yaw=wrapf(yaw,-PI,PI)
		avatar.pitch=clampf(pitch,-1.45,1.45)
	avatar.jump=jump
	avatar.firing=firing
	if tap_serial>avatar.last_tap_serial:
		avatar.last_tap_serial=tap_serial
		avatar.tap_pending=true
	avatar.pick=pick
	avatar.flashlight_enabled=flashlight_on
	avatar.last_input=world.rules.time

@rpc("any_peer","call_remote","reliable")
func request_action(kind: String, argument: int=0, turn: int=0) -> void:
	if mode!="host": return
	var id: String=peers.get(multiplayer.get_remote_sender_id(),"")
	var a=world.remote_players.get(id)
	if not is_instance_valid(a) or world.rules.living(id).is_empty(): return
	if kind not in ["craft","reload","eat","rifle","heavy","miner","medic","supplier","quick_reload","armor","runner","recycler","hunter","prospector","field_medic","vehicle","build","edit_piece","repair_piece","loot"]: return
	if world.rules.time-float(last_command.get(id,-1.0))<0.12: return
	last_command[id]=world.rules.time
	commands.append([id,kind,argument,turn])

func execute_command(id: String, kind: String, argument: int, turn: int) -> void:
	var a=world.remote_players.get(id)
	if not is_instance_valid(a) or world.rules.living(id).is_empty(): return
	if kind=="build":
		if turn<0 or turn>=(BUILD.MAX_LEVEL+1)*BUILD.LEVEL_STRIDE: return
		a.firing=false
		a.tap_pending=false
		var result: String=world.try_build_piece(a,id,BUILD.decode(argument),floori(float(turn%BUILD.LEVEL_STRIDE)/4.0),turn%4,floori(float(turn)/BUILD.LEVEL_STRIDE))
		var build_peer:=int(id.trim_prefix("p"))
		if peers.has(build_peer): vehicle_notice.rpc_id(build_peer,result)
		return
	if kind in ["edit_piece","repair_piece"]:
		a.firing=false
		a.tap_pending=false
		var result: String=world.maintain_aimed_piece(a,id,kind)
		var maintenance_peer:=int(id.trim_prefix("p"))
		if peers.has(maintenance_peer): vehicle_notice.rpc_id(maintenance_peer,result)
		return
	if kind=="loot":
		var result: String=world.collect_loot(a,id)
		var loot_peer:=int(id.trim_prefix("p"))
		if peers.has(loot_peer): vehicle_notice.rpc_id(loot_peer,result)
		return
	if kind=="vehicle":
		var msg: String=world.toggle_vehicle(a,id)
		var peer_id:=int(id.trim_prefix("p"))
		if peers.has(peer_id): vehicle_notice.rpc_id(peer_id,msg)
		return
	if kind in ["craft","reload","eat"]: world.rules.call(kind,id)
	elif kind in ["rifle","heavy","miner","medic","supplier","quick_reload","armor","runner","recycler","hunter","prospector","field_medic"]: world.rules.upgrade(id,kind)

@rpc("authority","call_remote","reliable")
func vehicle_notice(value: String) -> void:
	if mode=="client" and client_ready: world.message(value)

func send_input(dt: float) -> void:
	if not client_ready: return
	input_timer+=dt
	if input_timer<0.04: return
	input_timer=fmod(input_timer,0.04)
	var p=world.player
	var captured: bool = not bool(world.gameplay_ui_open()) and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED
	var move:=Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W))) if captured else Vector2.ZERO
	input_state.rpc_id(1,move,p.rotation.y,p.camera.rotation.x,captured and Input.is_physical_key_pressed(KEY_SPACE),captured and not p.build_mode and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT),p.tool_mode,p.tap_serial,p.flashlight_enabled)

func _physics_process(dt: float) -> void:
	if mode=="client" and client_ready:
		advance_poses(dt)
		return
	if mode!="host" or not world.started: return
	for cmd in commands: execute_command(cmd[0],cmd[1],cmd[2],cmd[3])
	commands.clear()
	if peers.is_empty(): return
	timer+=dt
	if timer<0.10: return
	timer=fmod(timer,0.10)
	var public_players: Dictionary={}
	var transforms: Dictionary={}
	for id in world.rules.players:
		var state: Dictionary=world.rules.players[id]
		public_players[id]={"id":id,"score":state.score,"level":state.level,"alive":state.alive,"weapon":state.weapon}
		var a: Node3D=world.competitor_node(id)
		if is_instance_valid(a):
			transforms[id]=[a.global_position,a.rotation.y,bool(a.get("tool_mode") if id=="local" else a.get("pick")),int(a.get("pose_epoch")),bool(a.get("flashlight_enabled")),float(a.get("camera").rotation.x if id=="local" else a.get("pitch"))]
	var entities: Array=[]
	for a in world.mobs:
		if is_instance_valid(a) and not a.dead:
			entities.append([a.get_instance_id(),"mob",a.global_position,a.rotation.y,a.boss,a.hp,a.animation.current_animation if a.animation!=null else "Idle"])
	for n in world.deposits:
		if is_instance_valid(n) and not n.is_queued_for_deletion(): entities.append([n.get_instance_id(),"iron",n.global_position])
	for i in range(world.cars.size()):
		var c: Node3D=world.cars[i]
		entities.append([c.get_instance_id(),"car",c.global_position,c.rotation.y,c.get_meta("car_index",i),c.get_meta("driver",""),c.get_meta("wheel_spin",0.0),c.get_meta("steering",0.0),c.get_meta("speed",0.0)])
	for piece in world.build_pieces:
		if is_instance_valid(piece) and not piece.is_queued_for_deletion():
			entities.append([piece.get_instance_id(),"piece",piece.cell,piece.kind,piece.turn,piece.builder_id,piece.hp,piece.level,piece.gate_open,piece.base_y])
	for crate in world.loot_crates:
		if is_instance_valid(crate) and not crate.is_queued_for_deletion():
			entities.append([crate.get_instance_id(),"loot",crate.global_position,crate.get_meta("loot"),crate.get_meta("expiry"),crate.get_meta("supply")])
	for peer_id in peers:
		var id: String=peers[peer_id]
		if world.rules.players.has(id):
			state_packet.rpc_id(peer_id,world.rules.time,world.rules.holder,world.rules.legend_until,world.rules.boss_alive,public_players,world.rules.players[id],transforms,names,entities)

func client_id(id: String) -> String:
	return "local" if id==my_server_id else "host" if id=="local" else id

@rpc("authority","call_remote","unreliable_ordered",2)
func state_packet(server_time: float, holder: String, expiry: float, boss_alive: bool, public_players: Dictionary, own: Dictionary, transforms: Dictionary, server_names: Dictionary, entities: Array) -> void:
	if mode!="client" or not client_ready or server_time<=last_server_time: return
	last_server_time=server_time
	last_packet_age=0.0
	if link_warning:
		link_warning=false
		world.message("Conexão restabelecida")
	if playback_time<0: playback_time=server_time-INTERPOLATION_DELAY
	world.rules.time=server_time
	world.rules.holder=client_id(holder) if not holder.is_empty() else ""
	world.rules.legend_until=expiry
	world.rules.boss_alive=boss_alive
	world.rules.players.clear()
	names.clear()
	for id in public_players:
		var mapped:=client_id(id)
		var p: Dictionary=own.duplicate(true) if mapped=="local" else public_players[id].duplicate(true)
		p.id=mapped
		world.rules.players[mapped]=p
		names[mapped]=str(server_names.get(id,id))
	if own.hp<last_local_hp: world.damage_flash=0.22
	last_local_hp=int(own.hp)
	for id in transforms:
		var mapped:=client_id(id)
		var t: Array=transforms[id]
		if mapped=="local":
			confirmed_flashlight=bool(t[4])
			local_target=t[0]
			if not local_pose_ready or local_epoch!=int(t[3]) or world.player.global_position.distance_to(local_target)>4.0:
				world.player.global_position=local_target
			local_epoch=int(t[3])
			local_pose_ready=true
		else:
			if not world.remote_players.has(mapped): world.spawn_remote(mapped,t[0],true)
			var a=world.remote_players[mapped]
			a.target_position=t[0]
			a.target_yaw=t[1]
			queue_pose(a,t[0],t[1],0.0,0.0,int(t[3]))
			a.pick=t[2]
			a.flashlight_enabled=bool(t[4])
			a.pitch=clampf(float(t[5]),-1.45,1.45)
	for id in world.remote_players.keys():
		if not world.rules.players.has(id):
			pose_buffers.erase(world.remote_players[id].get_instance_id())
			world.remote_players[id].queue_free()
			world.remote_players.erase(id)
	sync_entities(entities)
	sync_drivers(entities,transforms)
	world.refresh()

func sync_entities(entities: Array) -> void:
	var seen: Dictionary={}
	for e in entities:
		if e[1] not in ["mob","iron","car","piece","loot"]: continue
		var id: int=e[0]
		seen[id]=true
		var n=replicas.get(id)
		if not is_instance_valid(n):
			match e[1]:
				"mob":
					world.spawn_mob(e[2]-Vector3(0,1.6 if e[4] else 0.9,0),e[4])
					n=world.mobs.back()
					n.set_physics_process(false)
				"iron":
					world.spawn_iron(e[2])
					n=world.deposits.back()
				"car": n=world.spawn_car(e[2],e[4])
				"loot": n=world.spawn_loot_crate(e[2],e[3],e[4],e[5])
				"piece": n=world.spawn_build_piece(e[2],e[3],e[4],client_id(str(e[5])),int(e[7]) if e.size()>7 else 0,0,float(e[9]) if e.size()>9 else 0.0)
			if not is_instance_valid(n): continue
			replicas[id]=n
		if e[1]=="mob": queue_pose(n,e[2],e[3])
		elif e[1]=="car":
			var driver_key := str(e[5]).hash()
			queue_pose(n,e[2],e[3],e[6],e[7],driver_key)
		elif e[1]!="piece":
			n.global_position=e[2]
		if e[1]=="piece":
			n.set_health(e[6])
			if e.size()>8 and n.gate_open!=bool(e[8]):
				if n.kind==6: n.set_gate_open(bool(e[8]))
				elif BUILD.is_door(n.kind): n.set_door_open(bool(e[8]))
		if e[1]=="mob":
			n.hp=e[5]
			n.hp_bar.scale.x=maxf(0.001,float(n.hp)/n.max_hp)
			n.play_anim(str(e[6]).get_file())
		elif e[1]=="car":
			n.set_meta("driver",client_id(str(e[5])) if not str(e[5]).is_empty() else "")
			n.set_meta("speed",e[8])
	for id in replicas.keys():
		if seen.has(id): continue
		var n=replicas[id]
		if is_instance_valid(n):
			pose_buffers.erase(n.get_instance_id())
			world.mobs.erase(n)
			world.deposits.erase(n)
			world.loot_crates.erase(n)
			world.cars.erase(n)
			if n in world.build_pieces:
				world.build_pieces.erase(n)
				n.collision_layer=0
				n.hide()
			if world.boss_actor==n: world.boss_actor=null
			n.queue_free()
		replicas.erase(id)

# Occupancy and car pose arrive in the same snapshot. Clients never claim cars locally.
func sync_drivers(entities: Array, transforms: Dictionary) -> void:
	var occupied: Dictionary={}
	for e in entities:
		if e[1]!="car" or str(e[5]).is_empty(): continue
		var car=replicas.get(e[0])
		if is_instance_valid(car): occupied[client_id(str(e[5]))]=car
	var p=world.player
	var previous: Node3D=p.car if is_instance_valid(p.car) else null
	p.car=occupied.get("local")
	if is_instance_valid(p.car):
		p.drive_speed=float(p.car.get_meta("speed",0.0))
		p.viewmodel.hide()
	elif is_instance_valid(previous):
		p.reset_driving_camera()
		if transforms.has(my_server_id): p.rotation.y=transforms[my_server_id][1]
		p.vehicle_transition=false
	var current_key: int = p.car.get_instance_id() if is_instance_valid(p.car) else 0
	if current_key!=local_driver_key:
		local_driver_key=current_key
		if local_pose_ready: p.global_position=local_target
	for id in world.remote_players:
		var a=world.remote_players[id]
		a.car=occupied.get(id)
		a.visible=not is_instance_valid(a.car)
		a.collision_layer=8 if a.visible else 0


func queue_pose(n: Node3D, pos: Vector3, yaw: float, spin: float = 0.0, steer: float = 0.0, epoch: int = 0) -> void:
	var key := n.get_instance_id()
	if not pose_buffers.has(key): pose_buffers[key]=POSE.new()
	var buffer = pose_buffers[key]
	if buffer.push(last_server_time,pos,yaw,spin,steer,epoch):
		n.global_position=pos
		n.rotation.y=yaw
		if n.has_meta("car_index"):
			world.set_vehicle_wheels(n,spin,steer)
			world.update_vehicle_suspension(n,0.0,true)

func advance_poses(dt: float) -> void:
	if last_server_time<0: return
	last_packet_age+=dt
	if last_packet_age>1.0 and not link_warning:
		link_warning=true
		world.message("Conexão instável | aguardando servidor")
	# Advance continuously, gently correcting clock drift. Never extrapolate past the last state.
	var desired := last_server_time+minf(last_packet_age,0.10)-INTERPOLATION_DELAY
	var rate := clampf(1.0+(desired-playback_time)*3.0,0.5,1.5)
	playback_time=minf(last_server_time,playback_time+dt*rate)
	var weight := 1.0-exp(-LOCAL_RESPONSE*dt)
	var p=world.player
	for key in pose_buffers.keys():
		var n := instance_from_id(key) as Node3D
		if not is_instance_valid(n):
			pose_buffers.erase(key)
			continue
		var buffer=pose_buffers[key]
		var local_car: bool=is_instance_valid(p.car) and n==p.car
		var state: Dictionary=buffer.latest() if local_car else buffer.sample(playback_time)
		if state.is_empty(): continue
		var old_pos := n.global_position
		n.global_position=n.global_position.lerp(state.pos,weight) if local_car else state.pos
		n.rotation.y=lerp_angle(n.rotation.y,state.yaw,weight) if local_car else state.yaw
		if n.has_meta("car_index"):
			var spin: float = lerp_angle(float(n.get_meta("wheel_spin",0.0)),float(state.spin),weight) if local_car else float(state.spin)
			var steer: float = lerpf(float(n.get_meta("steering",0.0)),float(state.steer),weight) if local_car else float(state.steer)
			world.set_vehicle_wheels(n,spin,steer)
			world.update_vehicle_suspension(n,dt)
		elif n.has_method("update_art") and not is_instance_valid(n.car):
			var moving := old_pos.distance_to(n.global_position)>0.3*dt
			var weapon: String="pick" if n.pick else world.rules.active(n.player_id) if world.rules.players.has(n.player_id) else "pistol"
			n.update_art(weapon,moving)
	for id in world.remote_players:
		var avatar=world.remote_players[id]
		if is_instance_valid(avatar.car):
			var size: Vector3=avatar.car.get_meta("size")
			avatar.global_position=avatar.car.global_position+Vector3(0,size.y/2,0)
			avatar.rotation.y=avatar.car.rotation.y-PI
	if is_instance_valid(p.car):
		var size: Vector3=p.car.get_meta("size")
		p.global_position=p.car.global_position+Vector3(0,size.y/2,0)
		p.rotation.y=p.car.rotation.y-PI
	elif local_pose_ready:
		p.global_position=p.global_position.lerp(local_target,weight)
	play_combat_fx()

# Only the authority produces these events. The shooter gets reliable confirmation;
# observers receive lightweight disposable cosmetics on a separate ordered channel.
func broadcast_attack(event: Dictionary) -> void:
	for peer_id in peers:
		if peers[peer_id]==event.id: combat_confirm.rpc_id(peer_id,event)
		else: combat_visual.rpc_id(peer_id,event)

@rpc("authority","call_remote","reliable")
func combat_confirm(event: Dictionary) -> void:
	if mode!="client" or not client_ready or event.id!=my_server_id: return
	if int(event.epoch)<local_epoch: return
	if last_server_time-float(event.time)>0.75: return
	# Recoil is cosmetic, predicted locally; never infer a hit from a local ray.
	if not event.pick and not world.player.tool_mode and not is_instance_valid(world.player.car) and world.player.preview_age>0.35:
		world.player.kick_weapon()
	world.confirm_attack(event)

@rpc("authority","call_remote","unreliable_ordered",3)
func combat_visual(event: Dictionary) -> void:
	if mode!="client" or not client_ready: return
	if pending_combat_fx.size()>=96: pending_combat_fx.pop_front()
	pending_combat_fx.append(event)

func play_combat_fx() -> void:
	while not pending_combat_fx.is_empty():
		var event: Dictionary=pending_combat_fx.front()
		if float(event.time)>playback_time: break
		pending_combat_fx.pop_front()
		if playback_time-float(event.time)<=0.5: world.render_attack(event)
