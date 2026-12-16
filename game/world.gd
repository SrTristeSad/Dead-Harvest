extends Node3D
const SURVIVAL = preload("res://game/survival.gd")
var survival
var resume_requested := false
var slot_id := ""
var slot_title := ""
var creative_mode := false
const RULES = preload("res://game/rules.gd")
const PLAYER = preload("res://game/player.gd")
const AIM_MOTION = preload("res://game/aim_motion.gd")
const ACTOR = preload("res://game/actor.gd")
const ZOMBIE_VISIBILITY = preload("res://game/zombie_visibility.gd")
const DISTRACTION = preload("res://game/distraction.gd")
const ZOMBIE_ART = preload("res://game/zombie_appearance.gd")
const VISUAL_UPGRADE = preload("res://game/visual_upgrade.gd")
const WEAPON_VISUAL = preload("res://game/weapon_visual.gd")
var weapon_art_cache := WEAPON_VISUAL.new()
var upgraded_art_finish := VISUAL_UPGRADE.new()
var zombie_art := ZOMBIE_ART.new()
const ZOMBIE_TYPES = preload("res://game/zombie_types.gd")
const REMOTE = preload("res://game/network_avatar.gd")
const NETWORK = preload("res://game/network.gd")
const UI = preload("res://game/ui_identity.gd")
const RETICLE = preload("res://game/reticle.gd")
var reticle
const COMBAT_FX = preload("res://game/combat_fx.gd")
const AMBIENT_AUDIO = preload("res://game/ambient_audio.gd")
const FOOTSTEPS=preload("res://game/footstep_surface.gd")
var ambient_audio
const ZOMBIE_AUDIO = preload("res://game/zombie_audio.gd")
var zombie_audio
const VEHICLE_AUDIO = preload("res://game/vehicle_audio.gd")
var vehicle_audio
const STRUCTURE_AUDIO = preload("res://game/structure_audio.gd")
var structure_audio
var ambient_sun_energy := 0.0
var live_fx: Array[Node3D] = []
const STRUCTURAL_FX_LIMIT: int=12
const STRUCTURAL_FX_DISTANCE: float=55.0
var network
var started := false
var client_mode := false
const NAVIGATION = preload("res://game/navigation.gd")
const MAP_LAYOUT = preload("res://game/map_layout.gd")
var layout := MAP_LAYOUT.new()
const RURAL_PATHS = preload("res://game/rural_paths.gd")
const ROADSIDE_VEHICLES = preload("res://game/roadside_vehicles.gd")
var rural_paths := RURAL_PATHS.new()
const RURAL_BRIDGE = preload("res://game/rural_bridge.gd")
var road_mask: Image
const GROUND_COVER = preload("res://game/ground_cover.gd")
const LANDSCAPE_HABITAT = preload("res://game/landscape_habitat.gd")
const FOREST_LIGHTING = preload("res://game/forest_lighting.gd")
var habitat_image: Image
var habitat_texture: ImageTexture
var canopy_dirty: bool=true
const COVER_EXCLUSION = preload("res://game/cover_exclusion.gd")
var cover_exclusion := COVER_EXCLUSION.new()
var cover_exclusion_clock: float=0.0
const TERRAIN = preload("res://game/terrain.gd")
const WATER_APPEARANCE = preload("res://game/water_appearance.gd")
const UNDERWATER_LIGHTING = preload("res://game/underwater_lighting.gd")
const UNDERWATER_VISIBILITY = preload("res://game/underwater_visibility.gd")
const UNDERWATER_PARTICLES = preload("res://game/underwater_particles.gd")
var underwater_particles: Node3D
const AQUATIC_COVER = preload("res://game/aquatic_cover.gd")
var aquatic_cover: Node3D
var water_surface_material: ShaderMaterial
var terrain := TERRAIN.new()
var map_texture: ImageTexture
var map_seed: int = 0
var spawn_exclusions: Array[Rect2] = []
var boss_spawn := Vector3.ZERO
var remote_players: Dictionary = {}
var ranking: Label
var navigation = NAVIGATION.new()
var boss_navigation = NAVIGATION.new()
var building_bounds: Array[Rect2] = []
var navigation_furniture: Array[Rect2] = []
var navigation_dirty := false
var hit_marker: Label
var hit_time := 0.0
var health_bar: ProgressBar
var damage_overlay: ColorRect
var underwater_overlay: ColorRect
var underwater_environment: Environment
var surface_camera_environment: Environment
var damage_flash := 0.0
var xp_bar: ProgressBar
var status_panel: PanelContainer
const SURVIVAL_HUD = preload("res://game/survival_hud.gd")
var survival_hud: VBoxContainer
var interaction_panel: PanelContainer
var controls_hint: Label
var starter_panel: PanelContainer
var starter_heading: Label
var starter_progress: Label
var starter_instruction: Label
var last_starter_view: Dictionary={}
var last_hint_text: String=""
var car_requested := false
var interaction_requested: int=0
const BUILD = preload("res://game/build_layout.gd")
const SITE = preload("res://game/build_site.gd")
const FRAME = preload("res://game/build_frame.gd")
const STABILITY = preload("res://game/build_stability.gd")
const BUILD_PLACEMENT = preload("res://game/build_placement.gd")
const INTERACTION = preload("res://game/interaction_target.gd")
const INTERACTION_HIGHLIGHT = preload("res://game/interaction_highlight.gd")
var interaction_highlight := INTERACTION_HIGHLIGHT.new()
var highlight_candidate: Node3D
const PIECE = preload("res://game/build_piece.gd")
var build_pieces: Array[Node3D] = []
# Ground slabs only. Wheel contact must not pick up upper floors or roofs.
var drive_slabs: Dictionary={}
const COTTAGE=preload("res://game/cottage.gd")
var build_preview: Node3D
var build_preview_key := -1
var build_preview_error: String=""
var build_stability_text: String=""
var build_guide: MeshInstance3D
var build_guide_material: StandardMaterial3D
var build_guide_signature: Array=[]
var build_request: Array = []
var maintenance_request := ""
var walking_shape: CapsuleShape3D
var rules = RULES.new()
var player
var hud: Label
var notice: Label
var notice_time := 0.0
var minimap: Control
var map_on_demand: bool=false
const PRESENTATION_CADENCE = preload("res://game/presentation_cadence.gd")
var minimap_cadence := PRESENTATION_CADENCE.new()
var boss_actor
var mobs: Array = []
var pending_environment_noise: Array[Dictionary]=[]
var distraction_flights: Array[Dictionary]=[]
var distraction_requested: String=""
var distraction_cooldown: float=0.0
var machine_noise_clock: float=0.0
var sight_sample_frame: int=-1
var sight_exposure: float=1.0
const WILDLIFE = preload("res://game/wildlife_population.gd")
const FISH_POPULATION = preload("res://game/fish_population.gd")
const FISHING_LINE = preload("res://game/fishing_line.gd")
var fish_population: Node3D
var fishing_line: Node3D
var wildlife: Node3D
var cars: Array = []
var deposits: Array = []
# Stable position keys; only changed resource quantities are persisted.
var resource_nodes: Dictionary = {}
var resource_remaining: Dictionary = {}
const REGROWTH = preload("res://game/resource_regrowth.gd")
const RESOURCE_DISTRIBUTION = preload("res://game/resource_distribution.gd")
var resource_layout: int=RESOURCE_DISTRIBUTION.CURRENT_LAYOUT
const NATURE_MESHES = preload("res://game/nature_mesh_cache.gd")
var nature_meshes := NATURE_MESHES.new()
const MINERAL_VISUALS = preload("res://game/mineral_visuals.gd")
var mineral_visuals := MINERAL_VISUALS.new()
const VEGETATION = preload("res://game/vegetation_visuals.gd")
const VEGETATION_WIND = preload("res://game/vegetation_wind.gd")
const VEGETATION_CONTACT = preload("res://game/vegetation_contact.gd")
var vegetation_contact := VEGETATION_CONTACT.new()
var vegetation := VEGETATION.new()
var dormant_resources: Dictionary = {}
var planted_trees: Dictionary = {}
var sapling_markers: Dictionary = {}
var regrowth_clock: float=0.0

func resource_key(kind: String, at: Vector3) -> String:
	return "%s:%d:%d" % [kind,roundi(at.x*1000),roundi(at.z*1000)]

func register_resource(kind: String, root: Node3D, body: StaticBody3D, at: Vector3, capacity: int, bounds: Rect2=Rect2()) -> void:
	var key := resource_key(kind,at)
	body.set_meta("resource_key",key)
	resource_nodes[key]={"node":root,"body":body,"capacity":capacity,"bounds":bounds,"kind":kind}
	if kind=="wood": canopy_dirty=true

func resource_left(key: String) -> int:
	if not resource_nodes.has(key): return 0
	return clampi(int(resource_remaining.get(key,resource_nodes[key].capacity)),0,int(resource_nodes[key].capacity))

func refresh_resource_visual(key: String) -> void:
	if network.dedicated or not resource_nodes.has(key): return
	var entry: Dictionary=resource_nodes[key]
	var kind: String=str(entry.kind)
	if kind not in MINERAL_VISUALS.KINDS or not is_instance_valid(entry.node): return
	var visual: MeshInstance3D=entry.node.get_node_or_null("MineralVisual")
	if not is_instance_valid(visual): return
	var stage: int=MINERAL_VISUALS.wear_stage(resource_left(key),int(entry.capacity))
	if int(visual.get_meta("mineral_wear",0))==stage: return
	visual.mesh=mineral_visuals.rock(kind,posmod(hash(key),MINERAL_VISUALS.VARIANTS),stage)
	visual.set_meta("mineral_wear",stage)

func exhaust_resource(key: String, animate: bool=false) -> void:
	if not resource_nodes.has(key): return
	var entry: Dictionary=resource_nodes[key]
	var root: Node3D=entry.node
	if interaction_highlight.focused==root: interaction_highlight.clear()
	if REGROWTH.DELAYS.has(entry.kind) and not dormant_resources.has(key):
		dormant_resources[key]=REGROWTH.record(str(entry.kind),root.position,root.get_meta("resource_shape",{}),rules.time)
	resource_nodes.erase(key)
	if entry.kind=="wood": canopy_dirty=true
	var body: StaticBody3D=entry.body
	body.collision_layer=0
	body.collision_mask=0
	if entry.kind in ["ore","coal","copper"]: deposits.erase(root)
	else: building_bounds.erase(entry.bounds)
	navigation_dirty=true
	if animate and entry.kind=="wood":
		var tween := create_tween()
		var heading: float=float(posmod(hash(key),360))*PI/180.0
		var axis := Vector3(cos(heading),0,sin(heading))
		var fall_pose := Quaternion(axis,1.45)
		tween.tween_property(root,"quaternion",fall_pose,0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.tween_callback(root.queue_free)
	else:
		root.hide()
		root.queue_free()

func restore_resources(saved: Dictionary, dormant: Dictionary={}, planted: Dictionary={}) -> void:
	resource_remaining=saved.duplicate(true)
	dormant_resources=dormant.duplicate(true)
	planted_trees=planted.duplicate(true)
	# Keep harvested wood/stone and planted saplings. Retire old vein timers
	# as well as their balances, without touching player or container stock.
	for key in resource_remaining.keys():
		if not REGROWTH.DELAYS.has(str(key).get_slice(":",0)): resource_remaining.erase(key)
	for key in dormant_resources.keys():
		if not REGROWTH.DELAYS.has(dormant_resources[key].kind): dormant_resources.erase(key)
	for key in planted_trees.keys():
		if planted_trees[key].kind!="wood": planted_trees.erase(key)
	# Trees planted by the player are not part of the original map seed.
	for key in planted_trees.keys():
		if resource_nodes.has(key) or dormant_resources.has(key): continue
		spawn_resource_record(planted_trees[key])
	for key in resource_nodes.keys():
		if resource_left(key)<=0: exhaust_resource(key)
		else: refresh_resource_visual(key)
	for key in planted_trees.keys():
		if dormant_resources.has(key) and not resource_nodes.has(key): add_sapling_marker(str(key),planted_trees[key].at)

func spawn_resource_record(entry: Dictionary) -> void:
	var at: Vector3=entry.at
	var kind: String=str(entry.kind)
	var shape: Dictionary=entry.get("shape",{})
	match kind:
		"wood": make_tree(at,float(shape.get("height",4.5)),bool(shape.get("pine",false)),true)
		"stone": make_rock(at,float(shape.get("scale",1.0)))

func resource_site_clear(at: Vector3, clearance: float, planting: bool=false) -> bool:
	if not is_open(at,clearance): return false
	var point := Vector2(at.x,at.z)
	if point.distance_to(Vector2(spawn.x,spawn.z))<2.5: return false
	for piece in build_pieces:
		if not is_instance_valid(piece) or piece.is_queued_for_deletion(): continue
		if BUILD.footprint(piece.cell,piece.kind,piece.turn).grow(clearance).has_point(point): return false
	for node in deposits+cars+mobs+remote_players.values():
		if not is_instance_valid(node) or node.is_queued_for_deletion(): continue
		var other: Vector3=node.position
		if point.distance_to(Vector2(other.x,other.z))<clearance+(2.5 if node in cars else 1.5): return false
	if is_instance_valid(player):
		var here: Vector3=player.position
		if point.distance_to(Vector2(here.x,here.z))<(2.0 if planting else REGROWTH.SAFE_DISTANCE): return false
	if is_instance_valid(survival):
		for plot in survival.plots:
			if at.distance_to(plot.pos)<clearance+1.0: return false
		for camp in survival.camps:
			if is_instance_valid(camp) and at.distance_to(camp.position)<clearance+1.5: return false
		for trap in survival.traps:
			if at.distance_to(trap.pos)<clearance+0.8: return false
		if not survival.homestead.near_pen(at,clearance+1.0).is_empty(): return false
	return true

func add_sapling_marker(key: String, at: Vector3) -> void:
	if sapling_markers.has(key): return
	var marker := Node3D.new()
	add_child(marker)
	marker.position=at
	box(marker,Vector3(0,0.22,0),Vector3(0.08,0.44,0.08),Color("795a3e"))
	var leaves := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius=0.19
	mesh.height=0.36
	leaves.mesh=mesh
	leaves.material_override=color_mat(Color("638b46"))
	marker.add_child(leaves)
	leaves.position.y=0.43
	sapling_markers[key]=marker

func plant_tree(at: Vector3) -> bool:
	if at==Vector3.INF or planted_trees.size()>=REGROWTH.MAX_PLANTED or not resource_site_clear(at,1.4,true): return false
	var key := resource_key("wood",at)
	if resource_nodes.has(key) or dormant_resources.has(key): return false
	for waiting in dormant_resources.values():
		if at.distance_to(waiting.at)<2.8: return false
	var entry := REGROWTH.record("wood",at,{"height":4.5,"pine":false},rules.time,true)
	planted_trees[key]=entry.duplicate(true)
	dormant_resources[key]=entry
	resource_remaining[key]=0
	add_sapling_marker(key,at)
	return true

func tick_regrowth(dt: float) -> void:
	regrowth_clock+=dt
	if regrowth_clock<5.0: return
	regrowth_clock=0.0
	var renewed: int=0
	for key in dormant_resources.keys():
		var entry: Dictionary=dormant_resources[key]
		if not REGROWTH.due(entry,rules.time) or not resource_site_clear(entry.at,1.4 if entry.kind=="wood" else 1.0): continue
		if resource_nodes.has(key): continue
		spawn_resource_record(entry)
		if not resource_nodes.has(key): continue
		resource_remaining.erase(key)
		refresh_resource_visual(key)
		dormant_resources.erase(key)
		if sapling_markers.has(key):
			var marker: Node3D=sapling_markers[key]
			if is_instance_valid(marker): marker.queue_free()
			sapling_markers.erase(key)
		navigation_dirty=true
		renewed+=1
		if renewed>=4: break

func take_resource(id: String, target: Node3D) -> Dictionary:
	var key := str(target.get_meta("resource_key",""))
	var left := resource_left(key)
	if left<=0: return {}
	var kind := str(resource_nodes[key].kind)
	if not rules.tool_matches(id,kind): return {"wrong_tool":kind}
	var material: String={"ore":"raw_iron","copper":"raw_copper"}.get(kind,kind)
	var room: int=RULES.CARRY.space_for(rules.living(id),material)
	var amount: int=0
	var ok: bool=false
	var expected: int=mini(left,rules.wood_amount(id) if kind=="wood" else (rules.stone_amount(id) if kind=="stone" else rules.mining_amount(id)))
	if kind in ["ore","coal","copper"] and rules.effective_tool_tier(id)<1: return {"requires_stone":true}
	var excess: int=maxi(0,expected-room)
	if excess>0 and not drop_harvest_overflow(target.global_position,material,excess): return {"inventory_full":true}
	match kind:
		"wood":
			amount=mini(left,rules.wood_amount(id))
			ok=rules.gather_wood(id,amount)
		"stone":
			amount=mini(left,rules.stone_amount(id))
			ok=rules.gather_stone(id,amount)
		"ore","coal","copper":
			if rules.effective_tool_tier(id)<1: return {"requires_stone":true}
			amount=mini(left,rules.mining_amount(id))
			ok=rules.mine_coal(id,amount) if kind=="coal" else (rules.mine_copper(id,amount) if kind=="copper" else rules.mine_raw(id,amount))
	if not ok: return {}
	var pack: Dictionary=rules.living(id)
	if excess>0: pack[material]=int(pack.get(material,0))-excess
	if pack.has("carry_slots"): RULES.CARRY.sync(pack)
	resource_remaining[key]=left-amount
	if left==amount: exhaust_resource(key,true)
	else: refresh_resource_visual(key)
	return {"kind":kind,"amount":amount,"left":left-amount,"dropped":excess}

const LOOT = preload("res://game/loot.gd")
const SITE_SUPPLIES = preload("res://game/site_supplies.gd")
const FIXTURE_MOTION=preload("res://game/fixture_motion.gd")
const FIXTURE_STOCK=preload("res://game/fixture_stock.gd")
const FIXTURE_PICKUP=preload("res://game/fixture_pickup.gd")
var pickup_effect: Node3D
var pickup_epoch: int=-1
var pickup_origin:=Vector3.ZERO
const SITE_NOTES = preload("res://game/site_notes.gd")
const SITE_LIGHTING = preload("res://game/site_lighting.gd")
var indoor_environment: Environment
var prior_indoor_environment: Environment
var indoor_shelter: float=0.0
var indoor_blend: float=0.0
var indoor_probe_left: float=0.0
var indoor_probe_at:=Vector3.INF
var indoor_probe_epoch: int=-1
const VEST_MODEL = preload("res://game/vest_model.gd")
var loot_crates: Array[Node3D] = []
var loot_requested := false
var search_cache: Node3D
var search_fixture: StaticBody3D
var search_origin:=Vector3.ZERO
var search_epoch: int=-1
var search_elapsed: float=0.0
var search_duration: float=0.0
var evolution_panel: PanelContainer
var evolution_title: Label
var evolution_options: Array[Label] = []
var evolution_history: Label
var interaction_hint: Label
var hint_acc := 0.0
const DAY_CYCLE = preload("res://game/day_cycle.gd")
const NIGHT_LIGHT = preload("res://game/night_lighting.gd")
const PORTABLE_LIGHT = preload("res://game/portable_light.gd")
const MEDICAL = preload("res://game/medical.gd")
const ILLNESS = preload("res://game/illness.gd")
const WOUNDS = preload("res://game/wounds.gd")
const WEATHER = preload("res://game/weather.gd")
const GRAPHICS = preload("res://game/graphics_quality.gd")
var graphics_quality := 1
const SETTINGS = preload("res://game/local_settings.gd")
const SETTINGS_MENU = preload("res://game/settings_menu.gd")
var local_settings: Dictionary=SETTINGS.DEFAULTS.duplicate()
var settings_menu
const INVENTORY = preload("res://game/inventory_view.gd")
const BUILD_MENU = preload("res://game/build_menu.gd")
var build_menu: BUILD_MENU
const STRUCTURE_MENU = preload("res://game/structure_menu.gd")
var structure_menu: STRUCTURE_MENU
const LOOT_RESULTS=preload("res://game/loot_results.gd")
var loot_menu: LOOT_RESULTS
var renovation_request: Array=[]
var inventory
var ground_cover: Node3D
var terrain_surface_material: ShaderMaterial
var cosmetic_shrubs: Array[MeshInstance3D]=[]
var rain_particles
var weather_state: Dictionary = {}
var daylight_environment: Environment
var daylight_sky: ShaderMaterial
var daylight_sun: DirectionalLight3D
var daylight_clock: Label
var daylight_elapsed := 0.0
var daylight_acc := 0.0
const MAP_EDGE := MAP_LAYOUT.EDGE
const ZOMBIE_COUNT := 10
const ZOMBIE_SPACING := 22.0
const CAR_COUNT := 9
const VEHICLE_CONTACT=preload("res://game/vehicle_contact.gd")
const RUNOVER_SPEED := 5.0
const VEHICLE_GROUND = preload("res://game/vehicle_ground.gd")
const VEHICLE_SURVIVAL = preload("res://game/vehicle_survival.gd")
const VEHICLE_MODULE_ART = preload("res://game/furniture_art.gd")
const ZOMBIE_RESPAWN := 35.0
var pending: Array = []
var data: Dictionary = {}
var spawn := Vector3(0,1,0)
var tick_acc := 0.0
var safe := 0.0
var ground_y := 0.0
func _ready() -> void:
	graphics_quality=GRAPHICS.read_quality()
	network=NETWORK.new()
	network.name="Network"
	network.world=self
	add_child(network)
	local_settings=SETTINGS.load_values()
	SETTINGS.apply_audio(local_settings)
	SETTINGS.apply_window(local_settings)
	settings_menu=SETTINGS_MENU.new()
	settings_menu.world=self
	add_child(settings_menu)
	network.menu()

func start_match(replica: bool) -> bool:
	if started or replica: return false
	var saved: Dictionary={}
	var recovered: bool=false
	if resume_requested:
		var paths:=SURVIVAL.SAVE_STORE.paths(creative_mode,slot_id)
		var best: Dictionary=SURVIVAL.SAVE_STORE.inspect(paths).best
		if best.is_empty(): return false
		saved=best.record
		recovered=best.path!=paths[0]
	started=true
	search_duration=0.0
	search_elapsed=0.0
	search_cache=null
	search_fixture=null
	pending_environment_noise.clear()
	distraction_requested=""
	distraction_cooldown=0.0
	machine_noise_clock=0.0
	sight_sample_frame=-1
	rules.survival_mode=true
	if settings_open(): settings_menu.close()
	client_mode=replica
	if not replica:
		map_seed=randi()
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--seed=") and arg.trim_prefix("--seed=").is_valid_int(): map_seed=int(arg.trim_prefix("--seed="))
	survival=SURVIVAL.new()
	survival.world=self
	add_child(survival)
	resource_layout=RESOURCE_DISTRIBUTION.layout_from_save(saved)
	if not saved.is_empty():
		map_seed=int(saved.seed)
		# Do not add new structures to a legacy world with player-built bases.
		survival.exploration_layout=clampi(int(saved.get("exploration_layout",1)),1,survival.exploration_layout)
	make_hud()
	if not network.dedicated: rules.join("local")
	if saved.is_empty():
		rules.players["local"].food=0
		rules.players["local"].wood=0
	make_world()
	rebuild_navigation()
	make_player()
	if not network.dedicated and DisplayServer.get_name()!="headless":
		ambient_audio=AMBIENT_AUDIO.new()
		add_child(ambient_audio)
		zombie_audio=ZOMBIE_AUDIO.new()
		add_child(zombie_audio)
		vehicle_audio=VEHICLE_AUDIO.new()
		add_child(vehicle_audio)
		structure_audio=STRUCTURE_AUDIO.new()
		add_child(structure_audio)
	if network.dedicated:
		player.set_physics_process(false)
		player.set_process_unhandled_input(false)
		player.collision_layer=0
		player.collision_mask=0
		player.position=Vector3(0,-100,0)
		player.hide()
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	if not replica:
		if saved.is_empty():
			spawn_initial_vehicles()
			spawn_supply_crates()
			survival.spawn_exploration_loot()
		else: survival.restore(saved)
		rules.ensure_tools("local")
		var local_state: Dictionary=rules.players["local"]
		if saved.is_empty():
			# Leave one hand free for the first stack of wood.
			local_state.tools=[local_state.tools[0]]
			spawn_loot_crate(terrain.grounded(player.position+Vector3(1.0,0,1.0)),{"food":2,"seed_greens":2},0.0,true)
		elif int(saved.get("version",0))<13 and not local_state.get("backpack",false):
			# Old saves may have two tools and reserves; never discard those.
			local_state.backpack=true
		if creative_mode and saved.is_empty():
			local_state.backpack=true
			local_state.backpack_tier=RULES.CARRY.PACK_SIZES.size()-1
		survival.initialize_farm_inventory(local_state,saved.is_empty())
		RULES.CARRY.sync(local_state,not saved.is_empty())
		player.tool_mode=not rules.gun_owned("local")
		if is_instance_valid(inventory): inventory.apply_selected()
		for i in range(ZOMBIE_COUNT):
			var point := zombie_spawn_position()
			if point != Vector3.INF: spawn_mob(point,false,choose_zombie_type())
			else: pending.append({"type":"mob","time":5.0})
		if not network.dedicated:
			wildlife=WILDLIFE.new()
			wildlife.set("world",self)
			add_child(wildlife)
			if saved.has("wildlife"):
				wildlife.call("restore_population",saved.wildlife)
			else:
				wildlife.call("initial_population")
			fish_population=FISH_POPULATION.new()
			fish_population.set("world",self)
			add_child(fish_population)
			fish_population.call("initialize",terrain,map_seed,saved.get("aquatic_fauna",{}))
		rebuild_navigation()
	survival.refresh_objectives()
	refresh()
	var welcome: String="Criativo • B abre construções, móveis e itens • E abre a mochila" if creative_mode else "Dead Harvest | 1–2: mãos | E: mochila e receitas | botão direito: usar"
	message("Mundo recuperado de uma cópia válida | F5 salva" if recovered else welcome)
	return true

func roadside_vehicle_clear(point: Vector2) -> bool:
	var p := Vector3(point.x,0,point.y)
	return is_open(p,ROADSIDE_VEHICLES.CLEARANCE) and spawn_surface_ok(p,true) and spawn_is_clear(p,ROADSIDE_VEHICLES.CLEARANCE)

func spawn_initial_vehicles() -> void:
	# Called only for a new game. Restored cars keep their saved locations,
	# fuel and cargo; the existing terrain layout is unchanged.
	var parked: Array[Dictionary]=ROADSIDE_VEHICLES.plan(rural_paths,map_seed,roadside_vehicle_clear)
	var count := 0
	for slot in parked:
		var point: Vector2=slot.point
		if not roadside_vehicle_clear(point): continue
		var car := spawn_car(terrain.grounded(Vector3(point.x,0,point.y)),count%3)
		car.rotation.y=float(slot.yaw)
		car.set_meta("fuel",float(slot.fuel))
		car.set_meta("cargo",slot.cargo.duplicate(true))
		update_vehicle_suspension(car,0.0,true)
		count+=1
	for i in range(count,CAR_COUNT): spawn_car(open_position(2.6,true),i%3)

func spawn_car(p: Vector3, car_index: int,paint_override: int=-1) -> Node3D:
	var car := Node3D.new()
	add_child(car)
	car.position = p
	var orientation_rng := RandomNumberGenerator.new()
	orientation_rng.seed=hash(Vector2i(roundi(p.x*100),roundi(p.z*100)))
	car.rotation.y=orientation_rng.randf_range(-PI,PI)
	var car_names := ["sedan","hatchback-sports","truck"]
	var lengths := [4.0,3.8,4.6]
	var visual: Node3D
	var upgraded: bool=false
	var upgrade_wheels: Array[Node3D]=[]
	var next_path: String=VISUAL_UPGRADE.car_path(car_index)
	if not next_path.is_empty() and ResourceLoader.exists(next_path):
		visual=model(car,next_path,Vector3.ZERO,1.5,lengths[car_index])
		if is_instance_valid(visual):
			upgrade_wheels=VISUAL_UPGRADE.vehicle_wheels(visual)
			upgraded=VISUAL_UPGRADE.normalize_vehicle_facing(visual,upgrade_wheels)
			if not upgraded:
				car.remove_child(visual)
				visual.queue_free()
				visual=null
	if not upgraded:
		visual=model(car,"res://assets/car/"+car_names[car_index]+".glb",Vector3.ZERO,1.5,lengths[car_index])
	car.set_meta("upgraded_art",upgraded)
	if upgraded and not network.dedicated:
		var paint: int=VISUAL_UPGRADE.paint_index(cars.size(),car_index) if paint_override<0 else posmod(paint_override,VISUAL_UPGRADE.PAINTS.size())
		upgraded_art_finish.finish_car(visual,paint)
		car.set_meta("paint_index",paint)
	var size := Vector3(1.9,1.65,lengths[car_index])
	if visual != null:
		size = visual.get_meta("model_size",size)
		size.y = maxf(1.3,size.y)
		car.set_meta("visual",visual)
		var radius: float=VISUAL_UPGRADE.wheel_radius(visual,upgrade_wheels) if upgraded else 0.3*float(visual.get_meta("model_scale",1.0))
		var wheels: Array=VISUAL_UPGRADE.wheel_pivots(visual,upgrade_wheels) if upgraded else visual.find_children("wheel*","Node3D",true,false)
		car.set_meta("wheels",wheels)
		car.set_meta("wheel_radius",radius)
		var half_track := 0.0
		var first_axle := INF
		var last_axle := -INF
		for wheel in wheels:
			var anchor: Vector3=visual.to_local(wheel.global_position)
			# The GLB wheel origins are on the inner hub, not the tire center.
			if wheel is MeshInstance3D: anchor=VISUAL_UPGRADE.wheel_center(visual,wheel)
			wheel.set_meta("rest_position",wheel.position)
			wheel.set_meta("rest_basis",wheel.basis)
			wheel.set_meta("anchor",anchor)
			half_track=maxf(half_track,absf(anchor.x))
			first_axle=minf(first_axle,anchor.z)
			last_axle=maxf(last_axle,anchor.z)
		car.set_meta("half_track",maxf(0.35,half_track))
		if last_axle>first_axle:
			car.set_meta("half_wheelbase",(last_axle-first_axle)*0.5)
			car.set_meta("axle_offset",(last_axle+first_axle)*0.5)
	car.set_meta("driver", "")
	car.set_meta("car_index",car_index)
	car.set_meta("integrity",100)
	car.set_meta("salvage_left",VEHICLE_SURVIVAL.salvage_hits(car_index))
	car.set_meta("fuel",VEHICLE_SURVIVAL.INITIAL_FUEL)
	car.set_meta("cargo",{})
	car.set_meta("steering",0.0)
	car.set_meta("speed",0.0)
	car.set_meta("transmission",VEHICLE_SURVIVAL.transmission_reset())
	car.set_meta("components",VEHICLE_SURVIVAL.components_default())
	car.set_meta("modules",{})
	car.set_meta("component_wall_contact",false)
	car.set_meta("engine_started",false)
	car.set_meta("size",size)
	car.set_meta("upright_size",size)
	car.set_meta("rolled",0)
	car.set_meta("wheel_spin",0.0)
	var parked:=collider(car,Vector3(0,size.y/2,0),size)
	car.set_meta("parked_body",parked)
	parked.set_meta("parked_car",car)
	if not network.dedicated: make_headlights(car,size)
	cars.append(car)
	update_vehicle_suspension(car,0.0,true)
	return car

# Module models are children of the sprung visual chassis. Rebuilding
# affects visuals only and does not mint or remove inventory.
func refresh_vehicle_modules(car: Node3D) -> void:
	if not is_instance_valid(car): return
	var mount: Node3D=car.get_meta("visual",car)
	if not is_instance_valid(mount): mount=car
	var old: Node=mount.get_node_or_null("VehicleModules")
	if is_instance_valid(old):
		mount.remove_child(old)
		old.queue_free()
	var modules: Dictionary=car.get_meta("modules",{})
	var kind: int=int(car.get_meta("car_index",0))
	if modules.is_empty() or not VEHICLE_SURVIVAL.valid_modules(kind,modules): return
	var root:=Node3D.new()
	root.name="VehicleModules"
	mount.add_child(root)
	var dimensions: Vector3=car.get_meta("size",Vector3(1.9,1.5,4.6))
	for slot in VEHICLE_SURVIVAL.MODULE_SLOTS:
		if not modules.has(slot): continue
		var module: String=modules[slot]
		var node:=Node3D.new()
		node.name=slot.capitalize()
		root.add_child(node)
		node.position=VEHICLE_SURVIVAL.module_anchor(dimensions,slot,module)
		node.set_meta("module_kind",module)
		var model_size: Vector3=VEHICLE_MODULE_ART.SIZES[module]
		var factor: float=VEHICLE_SURVIVAL.module_scale(dimensions,module,model_size)
		VEHICLE_MODULE_ART.attach(node,module,factor)

# A mobile bed is usable only while its actual mounted model exists and the
# vehicle is parked. The same predicate protects the entire rest session.
func vehicle_rest_bed(car: Node3D) -> Node3D:
	if is_instance_valid(car) and int(car.get_meta("rolled",0))!=0: return null
	if not rules.survival_mode or client_mode or not is_instance_valid(car) or car.is_queued_for_deletion() or car not in cars: return null
	if int(car.get_meta("car_index",0))!=2 or not str(car.get_meta("driver","")).is_empty(): return null
	if bool(car.get_meta("engine_started",false)) or absf(float(car.get_meta("speed",0.0)))>0.05: return null
	if car.get_meta("modules",{}).get("front","")!="bed": return null
	var mount: Node3D=car.get_meta("visual",car)
	if not is_instance_valid(mount): return null
	var bed: Node3D=mount.get_node_or_null("VehicleModules/Front")
	if not is_instance_valid(bed) or bed.is_queued_for_deletion() or bed.get_meta("module_kind","")!="bed": return null
	return bed

func is_open(p: Vector3, clearance: float = 1.3) -> bool:
	var v := Vector2(p.x,p.z)
	if not terrain.dry_area(v,clearance): return false
	if not terrain.bridge.is_empty() and RURAL_BRIDGE.bounds(terrain.bridge).grow(clearance).has_point(v): return false
	if absf(p.x)>MAP_EDGE-2-clearance or absf(p.z)>MAP_EDGE-2-clearance: return false
	for rect in building_bounds:
		if rect.grow(clearance).has_point(v): return false
	for rect in spawn_exclusions:
		if rect.grow(clearance).has_point(v): return false
	if is_instance_valid(survival):
		for rect in survival.furniture.bounds():
			if rect.grow(clearance).has_point(v): return false
	for piece in build_pieces:
		if is_instance_valid(piece) and not piece.is_queued_for_deletion():
			for rect in piece.nav_rects():
				if rect.grow(clearance).has_point(v): return false
	return true

# Only natural generation uses this exclusion; roads remain buildable and walkable.
func landscape_open(p: Vector3, clearance: float=1.3) -> bool:
	return not rural_paths.near(Vector2(p.x,p.z),clearance) and is_open(p,clearance)

func open_position(clearance: float = 1.3, require_flat: bool=false) -> Vector3:
	for attempt in range(240):
		var p := Vector3(randf_range(-MAP_EDGE+5,MAP_EDGE-5),0,randf_range(-MAP_EDGE+5,MAP_EDGE-5))
		if p.length()<8 or not landscape_open(p,clearance): continue
		if spawn_is_clear(p,clearance) and spawn_surface_ok(p,require_flat): return terrain.grounded(p)
	# Search open terrain if random sampling is exhausted.
	for i in range(-int(MAP_EDGE)+6,int(MAP_EDGE)-5,2):
		for p in [Vector3(i,0,0),Vector3(0,0,i)]:
			if p.length()>=8 and landscape_open(p,clearance) and spawn_is_clear(p,clearance) and spawn_surface_ok(p,require_flat): return terrain.grounded(p)
	for x in range(-int(MAP_EDGE)+6,int(MAP_EDGE)-5,3):
		for z in range(-int(MAP_EDGE)+6,int(MAP_EDGE)-5,3):
			var candidate := Vector3(x,0,z)
			if candidate.length()>=8 and landscape_open(candidate,clearance) and spawn_is_clear(candidate,clearance) and spawn_surface_ok(candidate,require_flat):
				return terrain.grounded(candidate)
	return terrain.grounded(Vector3(0,0,7))

func spawn_surface_ok(p: Vector3, require_flat: bool) -> bool:
	return not require_flat or terrain.flat_area(Rect2(Vector2(p.x-3.5,p.z-3.5),Vector2(7,7)))

func zombie_spawn_position() -> Vector3:
	# No immediate respawn next to a human, and no clusters at birth.
	for attempt in range(360):
		var p := Vector3(randf_range(-MAP_EDGE+5,MAP_EDGE-5),0,randf_range(-MAP_EDGE+5,MAP_EDGE-5))
		if p.length()<10 or not is_open(p,1.3) or not spawn_is_clear(p,1.3): continue
		var spaced := true
		for n in mobs:
			if is_instance_valid(n) and Vector2(p.x-n.position.x,p.z-n.position.z).length()<ZOMBIE_SPACING: spaced=false
		for id in rules.players:
			var n: Node3D=competitor_node(id)
			if is_instance_valid(n) and Vector2(p.x-n.position.x,p.z-n.position.z).length()<14.0: spaced=false
		if spaced: return terrain.grounded(p)
	return Vector3.INF

func spawn_is_clear(p: Vector3, clearance: float) -> bool:
	for node in mobs+deposits+cars+remote_players.values():
		if not is_instance_valid(node): continue
		var other: Vector3=node.position
		if Vector2(p.x-other.x,p.z-other.z).length()<clearance+2.0: return false
	if is_instance_valid(player) and Vector2(p.x-player.position.x,p.z-player.position.z).length()<clearance+2.0: return false
	return true
func color_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color=c
	m.roughness=0.88
	return m
func box(parent: Node3D, pos: Vector3, size: Vector3, c: Color, collision: bool=false) -> Node3D:
	var n: Node3D
	if collision: n = StaticBody3D.new()
	else: n = Node3D.new()
	parent.add_child(n)
	n.position=pos
	var mesh := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size=size
	mesh.mesh=b
	mesh.material_override=color_mat(c)
	n.add_child(mesh)
	if collision:
		var col := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size=size
		col.shape=sh
		n.add_child(col)
	return n
func collider(parent: Node3D, center: Vector3, size: Vector3) -> StaticBody3D:
	var n := StaticBody3D.new()
	parent.add_child(n)
	n.position=center
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size=size
	col.shape=sh
	n.add_child(col)
	return n
func model(parent: Node3D, path: String, pos: Vector3, height: float, width: float=0.0) -> Node3D:
	if not ResourceLoader.exists(path): return null
	var packed = load(path)
	if not packed is PackedScene: return null
	var pivot := Node3D.new()
	parent.add_child(pivot)
	var item = packed.instantiate()
	pivot.add_child(item)
	var bounds := AABB()
	var found := false
	var meshes: Array = item.find_children("*","MeshInstance3D",true,false)
	if item is MeshInstance3D: meshes.append(item)
	for mesh in meshes:
		var a: AABB = (pivot.global_transform.affine_inverse()*mesh.global_transform)*mesh.get_aabb()
		if found: bounds=bounds.merge(a)
		else: bounds=a; found=true
	if found:
		var factor := height/maxf(bounds.size.y,0.001) if width<=0 else width/maxf(bounds.size.x,bounds.size.z)
		item.scale *= factor
		item.position -= Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)*factor
		pivot.set_meta("model_size",bounds.size*factor)
		pivot.set_meta("model_scale",factor)
	pivot.position=pos
	return pivot
func make_weapon_art(parent: Node3D,key: String,at: Vector3,length: float=0.0) -> Node3D:
	var art: Node3D=weapon_art_cache.attach(parent,key,at,length)
	if is_instance_valid(art): return art
	var paths: Dictionary={"pistol":"blaster-a","rifle":"blaster-e","heavy":"blaster-k","legendary":"blaster-r"}
	return model(parent,"res://assets/blaster/"+str(paths.get(key,"blaster-a"))+".glb",at,0.25,length if length>0.0 else float(WEAPON_VISUAL.LENGTHS.get(key,0.42)))

func make_world() -> void:
	if not network.dedicated: make_daylight()
	terrain.generate(map_seed,false)
	var ground := StaticBody3D.new()
	ground.name="NaturalTerrain"
	ground.set_meta("natural_footstep_ground",true)
	add_child(ground)
	var ground_mesh := MeshInstance3D.new()
	ground_mesh.mesh=terrain.make_mesh()
	var terrain_material := ShaderMaterial.new()
	terrain_material.shader=preload("res://game/terrain.gdshader")
	terrain_material.set_shader_parameter("surface_grain",TERRAIN.ground_grain())
	ground_mesh.material_override=terrain_material
	terrain_surface_material=terrain_material
	GRAPHICS.apply_surface_detail(terrain_surface_material,daylight_sky,graphics_quality)
	ground.add_child(ground_mesh)
	var ground_collision := CollisionShape3D.new()
	var ground_shape := ground_mesh.mesh.create_trimesh_shape()
	ground_shape.backface_collision=true
	ground_collision.shape=ground_shape
	ground.add_child(ground_collision)
	if not network.dedicated: make_water_surface()
	for v in [-MAP_EDGE,MAP_EDGE]:
		collider(self,Vector3(v,10,0),Vector3(1,24,MAP_EDGE*2+2))
		collider(self,Vector3(0,10,v),Vector3(MAP_EDGE*2+2,24,1))
	print("Dead Harvest map seed: ",map_seed)
	layout.generate(map_seed)
	if is_instance_valid(survival):
		survival.make_exploration()
		if survival.exploration_layout>=4:
			if survival.exploration_layout>=5:
				terrain.bridge=RURAL_BRIDGE.choose(terrain,survival.settlement.sites)
				if not terrain.bridge.is_empty(): make_rural_bridge()
			rural_paths.plan(terrain,survival.settlement.sites,terrain.bridge)
			if not network.dedicated and not rural_paths.routes.is_empty():
				road_mask=rural_paths.make_mask()
				terrain_material.set_shader_parameter("road_mask",ImageTexture.create_from_image(road_mask))
				terrain_material.set_shader_parameter("roads_enabled",true)
	if not network.dedicated: make_map_texture()
	for lot in layout.lots:
		var r: Rect2=lot.rect
		match lot.kind:
			"forest": make_woods(r,true)
			"grove": make_woods(r,false)
			"meadow":
				for i in range(8):
					var p := lot_point(r,1.0)
					if p.length()>7.0 and landscape_open(p,0.8): make_shrub(p,layout.rng.randf_range(0.28,0.65))
				for i in range(2):
					var p := lot_point(r,2.0)
					if p.length()>7.0 and landscape_open(p,1.5): make_rock(p,layout.rng.randf_range(0.7,1.3))

	if resource_layout>=RESOURCE_DISTRIBUTION.CURRENT_LAYOUT: ensure_starter_resources()

	# Decorative cover is built after all collision obstacles, never on the server.
	if not network.dedicated:
		ground_cover=Node3D.new()
		ground_cover.name="GroundCover"
		add_child(ground_cover)
		initialize_forest_habitat()
		GROUND_COVER.populate(ground_cover,layout.lots,map_seed,terrain,landscape_open,habitat_image)
		var cover_material: ShaderMaterial=ground_cover.get_meta("wind_material",null)
		if is_instance_valid(cover_material): cover_material.set_shader_parameter("canopy_mask",habitat_texture)
		GRAPHICS.apply_cover(ground_cover,graphics_quality)
		update_vegetation_wind()
		update_forest_lighting()

func habitat_trees() -> Array:
	var trees: Array=[]
	for entry in resource_nodes.values():
		if entry.kind!="wood" or not is_instance_valid(entry.node) or entry.node.is_queued_for_deletion(): continue
		var shape: Dictionary=entry.node.get_meta("resource_shape",{})
		trees.append({"at":entry.node.position,"height":float(shape.get("height",4.5)),"pine":bool(shape.get("pine",false))})
	return trees

func initialize_forest_habitat() -> void:
	if network.dedicated: return
	habitat_image=LANDSCAPE_HABITAT.make_mask(terrain,habitat_trees())
	habitat_texture=ImageTexture.create_from_image(habitat_image)
	canopy_dirty=false
	if is_instance_valid(terrain_surface_material):
		terrain_surface_material.set_shader_parameter("habitat_mask",habitat_texture)
		terrain_surface_material.set_shader_parameter("habitat_enabled",true)

func refresh_forest_canopy() -> bool:
	if not canopy_dirty or not is_instance_valid(habitat_image) or not is_instance_valid(habitat_texture): return false
	LANDSCAPE_HABITAT.refresh_canopy(habitat_image,habitat_trees())
	habitat_texture.update(habitat_image)
	canopy_dirty=false
	return true

func update_forest_lighting() -> void:
	if not is_instance_valid(habitat_texture): return
	refresh_forest_canopy()
	var cover_material: ShaderMaterial
	if is_instance_valid(ground_cover): cover_material=ground_cover.get_meta("wind_material",null)
	FOREST_LIGHTING.apply(terrain_surface_material,cover_material,habitat_texture,ambient_sun_energy,float(weather_state.get("cloud",0.0)),graphics_quality)

func make_rural_bridge() -> void:
	var bridge: Dictionary=terrain.bridge
	var root := StaticBody3D.new()
	root.name="RuralBridge"
	root.set_meta("step_surface","wood")
	add_child(root)
	var deck := MeshInstance3D.new()
	deck.mesh=RURAL_BRIDGE.deck_mesh(bridge)
	var material := color_mat(Color("967754"))
	material.albedo_texture=preload("res://assets/construction/wood_grain.png")
	deck.material_override=material
	root.add_child(deck)
	var col := CollisionShape3D.new()
	var shape := deck.mesh.create_trimesh_shape()
	shape.backface_collision=true
	col.shape=shape
	root.add_child(col)
	# Rails cover the flat span only, leaving both ramps unobstructed.
	for area in RURAL_BRIDGE.rail_bounds(bridge):
		var c: Vector2=area.get_center()
		var pos := Vector3(c.x,RURAL_BRIDGE.DECK_Y+0.35,c.y)
		var size := Vector3(area.size.x,0.70,area.size.y)
		box(self,pos,size,Color("5d4833"),true)
		mark_solid(pos,size)
		for x in range(ceili(area.position.x),floori(area.end.x)+1,3):
			box(root,Vector3(x,RURAL_BRIDGE.DECK_Y+0.42,c.y),Vector3(0.20,0.84,0.26),Color("76583c"))
	# Decorative beams below the deck; they do not obstruct the river.
	for x in range(roundi(bridge.left+RURAL_BRIDGE.RAMP),roundi(bridge.right-RURAL_BRIDGE.RAMP)+1,4):
		box(root,Vector3(x,RURAL_BRIDGE.DECK_Y-0.10,bridge.z),Vector3(0.28,0.20,RURAL_BRIDGE.HALF_WIDTH*2.0),Color("614b34"))

func make_daylight() -> void:
	var env := WorldEnvironment.new()
	daylight_environment=Environment.new()
	daylight_environment.background_mode=Environment.BG_SKY
	daylight_environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	daylight_environment.ambient_light_sky_contribution=0.0
	daylight_environment.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	var sky := Sky.new()
	sky.radiance_size=Sky.RADIANCE_SIZE_32
	daylight_sky=ShaderMaterial.new()
	daylight_sky.shader=preload("res://game/atmosphere_sky.gdshader")
	sky.sky_material=daylight_sky
	daylight_environment.sky=sky
	env.environment=daylight_environment
	add_child(env)
	daylight_sun=DirectionalLight3D.new()
	daylight_sun.shadow_enabled=true
	add_child(daylight_sun)
	daylight_elapsed=rules.time
	rain_particles=WEATHER.make_rain(self)
	apply_graphics()

func apply_daylight() -> void:
	if not is_instance_valid(daylight_sun): return
	var state := DAY_CYCLE.sample(daylight_elapsed)
	ambient_sun_energy=float(state.sun_energy)
	weather_state=WEATHER.sample(map_seed,daylight_elapsed)
	update_vegetation_wind()
	update_forest_lighting()
	var cloud: float=weather_state.cloud
	var top: Color=state.top
	var horizon: Color=state.horizon
	var ground: Color=state.ground
	var day_amount: float=smoothstep(0.0,0.8,float(state.sun_energy))
	var neutral := Color("252c3b").lerp(Color("82909a"),day_amount)
	var sky_top: Color=top.lerp(neutral,cloud*0.78)
	var sky_horizon: Color=horizon.lerp(neutral,cloud*0.60)
	var sky_ground: Color=ground.lerp(neutral,cloud*0.35)
	var cloud_tint: Color=Color("34425b").lerp(Color("d7dde0"),day_amount)
	cloud_tint=cloud_tint.lerp(sky_horizon,0.24+cloud*0.18)
	daylight_sun.rotation_degrees=Vector3(-float(state.elevation),float(state.azimuth),0.0)
	daylight_sky.set_shader_parameter("top_color",sky_top)
	daylight_sky.set_shader_parameter("horizon_color",sky_horizon)
	daylight_sky.set_shader_parameter("ground_color",sky_ground)
	daylight_sky.set_shader_parameter("sun_color",state.sun_color)
	daylight_sky.set_shader_parameter("cloud_color",cloud_tint)
	daylight_sky.set_shader_parameter("sun_direction",daylight_sun.transform.basis.z.normalized())
	daylight_sky.set_shader_parameter("sunlight",clampf(float(state.sun_energy),0.0,1.0))
	daylight_sky.set_shader_parameter("cloud_cover",cloud)
	daylight_sky.set_shader_parameter("drift",daylight_elapsed*0.002)
	update_water_appearance()
	var ambient_tint: Color=state.ambient_color
	daylight_environment.ambient_light_color=ambient_tint.lerp(neutral,cloud*0.14)
	daylight_environment.ambient_light_energy=float(state.ambient_energy)*(1.0-cloud*0.15)
	# Subtle distance haze on clear days; retain the original weather fog when stronger.
	var haze: float=maxf(float(weather_state.fog),0.0008)
	daylight_environment.fog_enabled=true
	daylight_environment.fog_light_color=sky_horizon
	daylight_environment.fog_sun_scatter=0.0
	daylight_environment.fog_density=haze
	daylight_sun.light_color=state.sun_color
	daylight_sun.light_energy=float(state.sun_energy)*(1.0-cloud*0.65)
	daylight_sun.shadow_enabled=GRAPHICS.SUN_SHADOWS[graphics_quality] and float(state.sun_energy)>0.01
	daylight_sun.directional_shadow_max_distance=GRAPHICS.SUN_SHADOW_DISTANCE[graphics_quality]
	if is_instance_valid(daylight_clock):
		daylight_clock.text="%s | %s" % [DAY_CYCLE.clock_text(daylight_elapsed),weather_state.label]

func update_vegetation_wind() -> void:
	if network.dedicated: return
	var wind: Dictionary=VEGETATION_WIND.sample(map_seed,daylight_elapsed,weather_state)
	VEGETATION_WIND.apply(vegetation.wind_material(),wind,graphics_quality)
	if is_instance_valid(ground_cover):
		var material: ShaderMaterial=ground_cover.get_meta("wind_material",null)
		VEGETATION_WIND.apply(material,wind,graphics_quality)

func update_vegetation_contact(dt: float) -> void:
	if not is_instance_valid(ground_cover): return
	var material: ShaderMaterial=ground_cover.get_meta("wind_material",null)
	if not is_instance_valid(material): return
	if not is_instance_valid(player) or graphics_quality<=0:
		vegetation_contact.reset()
		vegetation_contact.apply(material,0)
		return
	var active: bool=player.is_on_floor() and not player.swimming and not player.aquatic.underwater and not is_instance_valid(player.car) and not rules.living("local").is_empty()
	var feet: Vector3=player.global_position-Vector3.UP*0.9
	# Only contact with the natural ground, never an elevated floor or deck.
	active=active and absf(feet.y-terrain.height_at(feet.x,feet.z))<0.4
	vegetation_contact.step(dt,feet,active,int(player.pose_epoch))
	vegetation_contact.apply(material,graphics_quality)

func settings_open() -> bool:
	return is_instance_valid(settings_menu) and settings_menu.opened

func inventory_open() -> bool:
	return is_instance_valid(inventory) and inventory.opened

func resting() -> bool:
	return rules.survival_mode and is_instance_valid(survival) and survival.rest_active()

func loot_results_open() -> bool:
	return is_instance_valid(loot_menu) and loot_menu.opened

func gameplay_ui_open() -> bool:
	return loot_results_open() or (is_instance_valid(structure_menu) and structure_menu.opened) or (is_instance_valid(build_menu) and build_menu.opened) or settings_open() or inventory_open() or (is_instance_valid(survival) and survival.market_open)

func open_settings() -> void:
	if inventory_open(): inventory.close()
	if is_instance_valid(settings_menu): settings_menu.open()

func commit_local_settings(values: Dictionary, quality: int) -> Error:
	local_settings=SETTINGS.normalize(values)
	SETTINGS.apply_audio(local_settings)
	SETTINGS.apply_window(local_settings)
	apply_reticle_settings()
	graphics_quality=GRAPHICS.normalized(quality)
	if is_instance_valid(network.quality_option): network.quality_option.select(graphics_quality)
	apply_graphics()
	var quality_error := GRAPHICS.save_quality(graphics_quality)
	var save_error := SETTINGS.save_values(local_settings)
	return save_error if save_error!=OK else quality_error

func apply_reticle_settings() -> void:
	if is_instance_valid(reticle):
		reticle.configure(SETTINGS.COLORS[int(local_settings.reticle_color)],int(local_settings.reticle_style),float(local_settings.reticle_scale))

func _input(event: InputEvent) -> void:
	if network.dedicated: return
	if is_instance_valid(survival) and survival.sleeping():
		var click: bool=event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]
		if click or (event is InputEventKey and event.pressed and not event.echo):
			player.suppress_attack_until_release=true
			player.suppress_support_until_release=true
			survival.stop_rest("Você acordou.")
		get_viewport().set_input_as_handled()
		return
	if loot_results_open():
		if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ESCAPE,KEY_T,KEY_E,KEY_TAB]:
			loot_menu.close()
			get_viewport().set_input_as_handled()
		return
	if is_instance_valid(structure_menu) and structure_menu.opened:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ESCAPE,KEY_E,KEY_TAB,KEY_B]:
			structure_menu.close()
			get_viewport().set_input_as_handled()
			if event.keycode in [KEY_E,KEY_TAB] and is_instance_valid(inventory): inventory.open()
			elif event.keycode==KEY_B and is_instance_valid(build_menu): build_menu.open()
		return
	if started and is_instance_valid(player) and is_instance_valid(build_menu) and rules.survival_mode and not client_mode and not furniture_placement_active():
		if inventory_open() and creative_mode and event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_B:
			inventory.open_catalog()
			get_viewport().set_input_as_handled()
			return
		if build_menu.opened:
			if build_menu.wheel.visible:
				if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_B,KEY_ESCAPE]:
					if event.keycode==KEY_B: build_menu.show_catalog()
					else: build_menu.close(false)
					get_viewport().set_input_as_handled()
					return
				if build_menu.wheel.handle(event):
					get_viewport().set_input_as_handled()
					return
			if event is InputEventKey and get_viewport().gui_get_focus_owner() is LineEdit and event.keycode not in [KEY_ESCAPE,KEY_TAB]: return
			if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ESCAPE,KEY_B,KEY_E,KEY_TAB]:
				build_menu.close(true)
				get_viewport().set_input_as_handled()
				if event.keycode in [KEY_E,KEY_TAB] and is_instance_valid(inventory): inventory.open()
				return
			return
		if not gameplay_ui_open():
			if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_B:
				build_menu.open()
				get_viewport().set_input_as_handled()
				return
			if player.build_mode:
				if event is InputEventMouseButton and build_menu.tools.handle(event):
					get_viewport().set_input_as_handled()
					return
				if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_ESCAPE:
					player.build_mode=false
					build_menu.tools.select("")
					hide_build_preview()
					get_viewport().set_input_as_handled()
					return
				if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT:
					build_menu.open_wheel()
					get_viewport().set_input_as_handled()
					return
	if furniture_placement_active():
		if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_B:
			survival.furniture.cancel_placement()
			build_menu.open()
			build_menu.catalog.select_page(1)
			get_viewport().set_input_as_handled()
			return
		if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			survival.furniture.placement_turn=posmod(survival.furniture.placement_turn+(1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else -1),4)
			get_viewport().set_input_as_handled()
			return
		if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_Q:
			survival.furniture.placement_turn=posmod(survival.furniture.placement_turn+(-1 if event.shift_pressed else 1),4)
			get_viewport().set_input_as_handled()
			return
		if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ESCAPE,KEY_TAB,KEY_E]:
			survival.furniture.cancel_placement()
			get_viewport().set_input_as_handled()
			return
		if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
			if event.button_index==MOUSE_BUTTON_RIGHT: survival.furniture.cancel_placement()
			else: survival.furniture.placement_commit=true
			player.suppress_attack_until_release=true
			player.suppress_support_until_release=true
			get_viewport().set_input_as_handled()
			return
	if started and event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_E,KEY_TAB] and not settings_open():
		if is_instance_valid(survival) and survival.market_open:
			if event.keycode==KEY_E and get_viewport().gui_get_focus_owner() is LineEdit: return
			survival.close_market()
			get_viewport().set_input_as_handled()
			return
		if inventory_open(): inventory.close()
		elif event.keycode==KEY_E and is_instance_valid(player) and is_instance_valid(player.car) and is_instance_valid(survival):
			survival.furniture.open_driver_storage()
		elif is_instance_valid(inventory) and is_instance_valid(player):
			player.build_mode=false
			hide_build_preview()
			inventory.open()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_ESCAPE:
		if is_instance_valid(survival) and survival.market_open:
			survival.close_market()
			get_viewport().set_input_as_handled()
		elif inventory_open():
			inventory.close()
			get_viewport().set_input_as_handled()
		elif settings_open():
			settings_menu.close()
			get_viewport().set_input_as_handled()
		elif started and is_instance_valid(settings_menu):
			open_settings()
			get_viewport().set_input_as_handled()

func set_graphics_quality(value: int) -> void:
	graphics_quality=GRAPHICS.normalized(value)
	var result := GRAPHICS.save_quality(graphics_quality)
	apply_graphics()
	if started and is_instance_valid(notice):
		message("Graficos: %s%s" % [GRAPHICS.NAMES[graphics_quality]," (nao salvo)" if result!=OK else ""])

func apply_graphics() -> void:
	GRAPHICS.apply_surface_detail(terrain_surface_material,daylight_sky,graphics_quality)
	GRAPHICS.apply_cover(ground_cover,graphics_quality)
	AQUATIC_COVER.apply_quality(aquatic_cover,graphics_quality)
	if is_instance_valid(underwater_particles): underwater_particles.set_quality(graphics_quality)
	update_vegetation_contact(0.0)
	for shrub in cosmetic_shrubs:
		GRAPHICS.apply_shrub(shrub,graphics_quality)
	if is_instance_valid(rain_particles):
		var budget: int=GRAPHICS.RAIN_COUNT[graphics_quality]
		rain_particles.set_budget(budget)
	if is_instance_valid(player) and is_instance_valid(player.flashlight):
		player.flashlight.shadow_enabled=GRAPHICS.FLASH_SHADOWS[graphics_quality]
	apply_daylight()

func update_rain(dt: float) -> void:
	if not is_instance_valid(rain_particles) or not is_instance_valid(player): return
	rain_particles.visible=not player.aquatic.underwater and player.camera.global_position.y>TERRAIN.WATER_Y
	if not rain_particles.visible:
		if not rain_particles.positions.is_empty(): rain_particles.clear_drops()
		return
	if DisplayServer.get_name()=="headless": return
	rain_particles.step(player.camera.global_position,get_world_3d().direct_space_state,float(weather_state.get("rain",0.0)),dt)

func furniture_placement_active() -> bool:
	return is_instance_valid(survival) and not survival.furniture.placement_kind.is_empty()

func _unhandled_input(event: InputEvent) -> void:
	if not gameplay_ui_open() and started and not network.dedicated and event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_F6:
		set_graphics_quality((graphics_quality+1)%GRAPHICS.NAMES.size())
		get_viewport().set_input_as_handled()

# The hotbar is a second CanvasLayer above the dashboard. Both must follow
# the same vehicle and menu state, even when the inventory did not change.
func sync_play_hud() -> void:
	if not is_instance_valid(survival_hud) or not is_instance_valid(player): return
	var playing: bool=not gameplay_ui_open()
	survival_hud.visible=rules.survival_mode and is_instance_valid(survival) and playing
	var building: bool=player.build_mode or furniture_placement_active()
	if survival_hud.building!=building:
		survival_hud.building=building
		survival_hud.queue_redraw()
	if is_instance_valid(inventory): inventory.quick.visible=playing and not building and not is_instance_valid(player.car)

func _process(dt: float) -> void:
	sync_play_hud()
	if is_instance_valid(inventory): inventory.update_view()
	if not started or not is_instance_valid(daylight_sun): return
	if is_instance_valid(survival_hud) and survival_hud.visible and is_instance_valid(player) and is_instance_valid(player.camera):
		var clock: String=daylight_clock.text
		if creative_mode: clock+="  •  CRIATIVO" if is_instance_valid(player.car) else "  •  CRIATIVO  [B]"
		survival_hud.update_heading(-player.camera.global_transform.basis.z,not evolution_panel.visible,clock)
	if is_instance_valid(survival_hud):
		survival_hud.update_rearview(player,dt)
	var age: float=network.last_packet_age if client_mode else 0.0
	daylight_elapsed=DAY_CYCLE.visual_time(rules.time,age,daylight_elapsed)
	# Sky and lighting change slowly; do not rebuild them at render frame rate.
	daylight_acc+=dt
	if daylight_acc>=0.25:
		daylight_acc=fmod(daylight_acc,0.25)
		apply_daylight()
	update_vegetation_contact(dt)
	update_underwater_particles(dt)
	update_fishing_line()
	update_night_lights()
	update_interior_view(dt)
	if is_instance_valid(ambient_audio) and is_instance_valid(player):
		ambient_audio.update_layers(dt,float(weather_state.get("rain",0.0)),ambient_sun_energy,float(local_settings.get("ambient_volume",1.0)),indoor_shelter)
		if is_instance_valid(survival):
			ambient_audio.update_fishing(survival.homestead.cast_left>0.0,survival.homestead.bite>0.0)
	if is_instance_valid(vehicle_audio):
		var current_car: Node3D=player.car if is_instance_valid(player) else null
		var engine_running: bool = vehicle_engine_running(current_car)
		vehicle_audio.update_ride(dt,current_car,engine_running)

# Only an unoccupied parked car can be dismantled. Pay out once, on the
# final strike. Inventory and permanent ground overflow share the same award.
func salvage_vehicle(id: String,car: Node3D) -> Dictionary:
	var state: Dictionary=rules.living(id)
	if state.is_empty() or not is_instance_valid(car) or car not in cars or car.is_queued_for_deletion(): return {"hit":false,"message":"Veículo indisponível"}
	if str(car.get_meta("driver",""))!="": return {"hit":false,"message":"Veículo ocupado"}
	if not car.get_meta("modules",{}).is_empty(): return {"hit":false,"message":"Retire os módulos antes de desmontar"}
	if not rules.usable_tool(id) or rules.tool_kind(id)!="pick" or rules.effective_tool_tier(id)<1:
		return {"hit":false,"message":"Use uma picareta de pedra ou superior para desmontar"}
	if not car.get_meta("cargo",{}).is_empty() and survival.furniture.total(car.get_meta("cargo"))>0:
		return {"hit":false,"message":"Esvazie o porta-malas antes de desmontar"}
	var kind: int=int(car.get_meta("car_index",0))
	var left: int=clampi(int(car.get_meta("salvage_left",VEHICLE_SURVIVAL.salvage_hits(kind))),1,VEHICLE_SURVIVAL.salvage_hits(kind))
	if left>1:
		car.set_meta("salvage_left",left-1)
		return {"hit":true,"message":"Desmontando veículo: %d golpes restantes" % (left-1)}
	var reward: Dictionary=VEHICLE_SURVIVAL.salvage_reward(kind,rules.skill_rank(id,"mining"))
	reward.merge(VEHICLE_SURVIVAL.spare_reward(car.get_meta("components",{})))
	var at: Vector3=car.global_position
	at.y=maxf(terrain.surface_height_at(at.x,at.z),TERRAIN.WATER_Y)
	var payout:=grant_salvage(state,preload("res://game/recycling.gd").raw(reward),at)
	if not payout.hit: return payout
	if not creative_mode: preload("res://game/hygiene.gd").soil(state,8.0)
	if interaction_highlight.focused==car: interaction_highlight.clear()
	var body: StaticBody3D=car.get_meta("parked_body")
	if is_instance_valid(body): body.collision_layer=0
	cars.erase(car)
	car.hide()
	car.queue_free()
	navigation_dirty=true
	structure_sound("break",car.global_position)
	return {"hit":true,"message":"Leve à fornalha • "+str(payout.message)}

# Keep the original object intact until both backpack and ground rewards fit.
func grant_salvage(state: Dictionary,reward: Dictionary,at: Vector3) -> Dictionary:
	var trial: Dictionary=state.duplicate(true)
	var overflow: Dictionary={}
	for key in reward:
		var fit: int=mini(int(reward[key]),RULES.CARRY.space_for(trial,str(key)))
		if fit>0:
			var change: Dictionary={}
			change[key]=fit
			if not RULES.CARRY.try_change(trial,change): return {"hit":false,"message":"Não foi possível guardar os materiais."}
		if fit<int(reward[key]): overflow[key]=int(reward[key])-fit
	if not overflow.is_empty():
		expire_loot()
		if loot_crates.size()>=LOOT.MAX_CRATES: return {"hit":false,"message":"Libere espaço ou recolha itens no chão antes de desmontar"}
		spawn_loot_crate(at,overflow,0.0)
	state.merge(trial,true)
	return {"hit":true,"message":LOOT.describe(reward)+(" | excedente no chão" if not overflow.is_empty() else "")}

func make_headlights(car: Node3D, size: Vector3) -> void:
	# Kenney car faces +Z, while a Godot spotlight faces -Z.
	var mount: Node3D=car.get_meta("visual",car)
	var lights: Array[SpotLight3D]=[]
	for side in [-1.0,1.0]:
		var light := NIGHT_LIGHT.spotlight(mount,Vector3(side*size.x*0.31,size.y*0.36,size.z*0.5+0.08),30.0,29.0,2.0,Color("fff1d5"))
		light.rotation_degrees=Vector3(-5.0,180.0,0.0)
		lights.append(light)
	car.set_meta("headlights",lights)

func handheld_light_ready() -> bool:
	if not rules.survival_mode or not is_instance_valid(player): return false
	var blocked: bool=is_instance_valid(player.car) or player.swimming or player.aquatic.underwater or player.build_mode or furniture_placement_active()
	return PORTABLE_LIGHT.ready(rules.living("local"),player.held_resource,blocked)

# Use the actual floor contact of the last completed character motion.
# Only natural terrain receives the water/road/authored visual floor policy.
func footstep_surface() -> String:
	if not is_instance_valid(player): return "dirt"
	var feet: Vector3=player.global_position-Vector3.UP*FOOTSTEPS.FOOT_OFFSET
	var body: Object
	for i in range(player.get_slide_collision_count()):
		var contact: KinematicCollision3D=player.get_slide_collision(i)
		if contact.get_normal().dot(Vector3.UP)<0.65: continue
		body=contact.get_collider()
		break
	if not is_instance_valid(body):
		var ray:=PhysicsRayQueryParameters3D.create(feet+Vector3.UP*0.20,feet-Vector3.UP*0.28,1,[player.get_rid()])
		var hit: Dictionary=get_world_3d().direct_space_state.intersect_ray(ray)
		body=hit.get("collider")
	if is_instance_valid(body) and not body.get_meta("natural_footstep_ground",false): return FOOTSTEPS.classify(body,"dirt")
	var wet: bool=terrain.movement_factor(player.global_position,FOOTSTEPS.FOOT_OFFSET)<0.95
	var road: bool=rural_paths.near(Vector2(feet.x,feet.z),0.0)
	var floor_kind: String=""
	if is_instance_valid(survival):
		floor_kind=FOOTSTEPS.site_floor(survival.settlement.sites,survival.settlement.planned_layout,feet)
	return FOOTSTEPS.natural_surface(wet,road,floor_kind)

func vehicle_engine_running(car: Node3D) -> bool:
	if not is_instance_valid(car) or int(car.get_meta("rolled",0))!=0: return false
	if int(car.get_meta("integrity",100))<=0 or VEHICLE_CONTACT.submerged(car,TERRAIN.WATER_Y): return false
	if not rules.survival_mode: return true
	return VEHICLE_SURVIVAL.running_after_start(car.get_meta("components",{}),float(car.get_meta("fuel",0.0)),bool(car.get_meta("engine_started",false)))

func vehicle_lights_on(car: Node3D) -> bool:
	if not is_instance_valid(car): return false
	return NIGHT_LIGHT.headlights_on(daylight_elapsed,not str(car.get_meta("driver","")).is_empty()) and (not rules.survival_mode or VEHICLE_SURVIVAL.electrical_available(car.get_meta("components",{})))

# Leaks advance once with the authoritative world, regardless of occupancy.
func tick_vehicle_leaks(dt: float) -> void:
	if client_mode or not rules.survival_mode or dt<=0.0: return
	for car in cars:
		if not is_instance_valid(car) or car.is_queued_for_deletion(): continue
		var condition: Dictionary=car.get_meta("components",{})
		var fuel: float=float(car.get_meta("fuel",0.0))
		if fuel<=0.0 or float(condition.get("tank",100.0))>=VEHICLE_SURVIVAL.LEAK_THRESHOLD: continue
		var remaining: float=VEHICLE_SURVIVAL.fuel_with_leak(fuel,condition,dt)
		car.set_meta("fuel",remaining)
		if remaining<=0.0:
			car.set_meta("engine_started",false)
			if is_instance_valid(player) and player.car==car: message("O tanque esvaziou pelo vazamento. Repare e abasteça.")

func update_night_lights() -> void:
	if not is_instance_valid(player): return
	var driving: bool = is_instance_valid(player.car)
	if is_instance_valid(player.flashlight):
		NIGHT_LIGHT.apply_handheld_profile(player.flashlight,handheld_light_ready())
		player.flashlight.visible=NIGHT_LIGHT.flashlight_on(player.flashlight_enabled,driving)
	var remote_candidates: Array=[]
	for a in remote_players.values():
		if not is_instance_valid(a) or not is_instance_valid(a.flashlight): continue
		if NIGHT_LIGHT.flashlight_on(a.flashlight_enabled,is_instance_valid(a.car)):
			remote_candidates.append(a)
	var selected: Array = NIGHT_LIGHT.nearby(remote_candidates,player.global_position,NIGHT_LIGHT.REMOTE_LIMIT)
	for a in remote_players.values():
		if not is_instance_valid(a) or not is_instance_valid(a.flashlight): continue
		a.flashlight.visible=a in selected
		a.flashlight.rotation.x=a.pitch
	var car_candidates: Array=[]
	for car in cars:
		if not is_instance_valid(car): continue
		if vehicle_lights_on(car):
			car_candidates.append(car)
	var selected_cars: Array = NIGHT_LIGHT.nearby(car_candidates,player.global_position,NIGHT_LIGHT.CAR_LIMIT)
	for car in cars:
		if not is_instance_valid(car): continue
		for light in car.get_meta("headlights",[]):
			if is_instance_valid(light): light.visible=car in selected_cars

func make_water_surface() -> void:
	# Water is non-solid. Natural terrain owns bottom collision; UV.x carries depth.
	var water := MeshInstance3D.new()
	water.name="WaterSurface"
	water.mesh=terrain.make_water_mesh()
	var material := ShaderMaterial.new()
	material.shader=preload("res://game/water.gdshader")
	water_surface_material=material
	WATER_APPEARANCE.bind_terrain(material,terrain)
	water.material_override=material
	water.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)
	water.position.y=TERRAIN.WATER_Y
	aquatic_cover=Node3D.new()
	aquatic_cover.name="AquaticCover"
	add_child(aquatic_cover)
	AQUATIC_COVER.populate(aquatic_cover,terrain,map_seed)
	AQUATIC_COVER.apply_quality(aquatic_cover,graphics_quality)
	underwater_particles=UNDERWATER_PARTICLES.new()
	underwater_particles.name="UnderwaterParticles"
	add_child(underwater_particles)
	underwater_particles.configure(terrain,map_seed)
	underwater_particles.set_quality(graphics_quality)
	update_water_appearance()

func update_water_appearance() -> void:
	if not is_instance_valid(water_surface_material): return
	var sky: Color=Color("b4c9d5")
	if is_instance_valid(daylight_sky):
		var value=daylight_sky.get_shader_parameter("horizon_color")
		if value is Color: sky=value
	var state: Dictionary=WATER_APPEARANCE.sample(map_seed,daylight_elapsed,weather_state,ambient_sun_energy,sky,graphics_quality)
	WATER_APPEARANCE.apply(water_surface_material,state)
	AQUATIC_COVER.apply_weather(aquatic_cover,state)
	update_underwater_lighting()

func update_underwater_lighting() -> void:
	var direction: Vector3=Vector3.UP
	if is_instance_valid(daylight_sun): direction=daylight_sun.transform.basis.z.normalized()
	var lighting: Dictionary=UNDERWATER_LIGHTING.sample(ambient_sun_energy,direction,weather_state,graphics_quality)
	UNDERWATER_LIGHTING.apply(terrain_surface_material,lighting)
	if is_instance_valid(aquatic_cover):
		var plants: ShaderMaterial=aquatic_cover.get_meta("plant_material",null)
		var stones: ShaderMaterial=aquatic_cover.get_meta("stone_material",null)
		UNDERWATER_LIGHTING.apply(plants,lighting)
		UNDERWATER_LIGHTING.apply(stones,lighting)

func mark_solid(center: Vector3, size: Vector3) -> void:
	building_bounds.append(Rect2(Vector2(center.x-size.x/2,center.z-size.z/2),Vector2(size.x,size.z)))

func solid_box(pos: Vector3, size: Vector3, tint: Color) -> void:
	box(self,pos,size,tint,true)
	mark_solid(pos,size)

func lot_point(r: Rect2, margin: float) -> Vector3:
	return terrain.grounded(Vector3(layout.rng.randf_range(r.position.x+margin,r.end.x-margin),0,layout.rng.randf_range(r.position.y+margin,r.end.y-margin)))

func make_woods(r: Rect2, dense: bool) -> void:
	var count := 24 if dense else 7
	var placed: Array[Vector3] = []
	for attempt in range(count*8):
		if placed.size() >= count: break
		var p := lot_point(r,1.5)
		var clear := p.length()>7.0 and landscape_open(p,1.0)
		for old in placed:
			if Vector2(old.x-p.x,old.z-p.z).length()<3.4: clear=false
		if not clear: continue
		placed.append(p)
		var h: float = layout.rng.randf_range(3.2,5.4)
		make_tree(p,h,layout.rng.randf()<0.55)
	for i in range(3 if dense else 1):
		var p := lot_point(r,1.2)
		if p.length()>7.0 and landscape_open(p,1.3): make_rock(p,layout.rng.randf_range(0.6,1.05))
	# Small visual-only shrubs create varied forest floor without blocking movement.
	for i in range(12 if dense else 3):
		var p := lot_point(r,0.7)
		if landscape_open(p,0.8): make_shrub(p,layout.rng.randf_range(0.32,0.7))

func make_shrub(p: Vector3, radius: float) -> void:
	# Keep the legacy RNG draw so decoration never shifts resource coordinates.
	var shade: float=layout.rng.randf_range(0.0,0.18)
	if network.dedicated: return
	var seed_value: int=hash(resource_key("shrub",p))+roundi(shade*100.0)
	var shrub := MeshInstance3D.new()
	shrub.mesh=vegetation.shrub(posmod(seed_value,VEGETATION.SHRUB_VARIANTS))
	shrub.material_override=vegetation.wind_material()
	shrub.extra_cull_margin=0.15
	shrub.scale=Vector3.ONE*radius
	cosmetic_shrubs.append(shrub)
	GRAPHICS.apply_shrub(shrub,graphics_quality)
	add_child(shrub)
	shrub.position=p
	shrub.rotation.y=deg_to_rad(float(posmod(seed_value,360)))

func make_tree(p: Vector3, height: float, pine: bool, renewing: bool=false) -> void:
	var root := Node3D.new()
	add_child(root)
	root.position=p
	var trunk_height: float=height*0.73
	var center := p+Vector3(0,trunk_height/2,0)
	var trunk_size := Vector3(0.54,trunk_height,0.54)
	var tree_body := collider(root,center-p,trunk_size)
	tree_body.set_meta("wood_source",true)
	mark_solid(center,trunk_size)
	root.set_meta("resource_shape",{"height":height,"pine":pine})
	register_resource("wood",root,tree_body,p,36,building_bounds.back())
	# The original generator consumed one palette draw per non-renewing tree.
	# Retain it even on dedicated hosts; the new art is keyed by position.
	if not renewing: layout.rng.randi_range(0,3)
	if network.dedicated: return
	var visual_seed: int=hash(resource_key("wood",p))
	var visual:=MeshInstance3D.new()
	visual.name="TreeVisual"
	visual.mesh=vegetation.tree(pine,posmod(visual_seed,VEGETATION.VARIANTS))
	visual.material_override=vegetation.wind_material()
	visual.extra_cull_margin=0.35
	visual.scale=Vector3.ONE*height
	visual.rotation.y=deg_to_rad(float(posmod(visual_seed,360)))
	root.add_child(visual)

func make_rock(p: Vector3, scale_value: float) -> void:
	var root := Node3D.new()
	add_child(root)
	root.position=p
	var stone_seed: int=hash(resource_key("stone",p))
	if not network.dedicated:
		var mesh:=MeshInstance3D.new()
		mesh.name="MineralVisual"
		mesh.mesh=mineral_visuals.rock("stone",posmod(stone_seed,MINERAL_VISUALS.VARIANTS))
		mesh.scale=Vector3.ONE*scale_value
		mesh.rotation.y=deg_to_rad(float(posmod(stone_seed,360)))
		root.add_child(mesh)
	var center:=Vector3(0,scale_value*0.37,0)
	var size := Vector3(scale_value,scale_value*0.7,scale_value)
	var rock_body := collider(root,center,size)
	rock_body.set_meta("stone_source",true)
	mark_solid(p+center,size)
	root.set_meta("resource_shape",{"scale":scale_value})
	register_resource("stone",root,rock_body,p,24,building_bounds.back())

func make_player() -> void:
	player=CharacterBody3D.new()
	player.set_script(PLAYER)
	player.world=self
	player.floor_snap_length=0.45
	player.floor_stop_on_slope=true
	player.floor_constant_speed=true
	player.collision_layer=4
	player.collision_mask=1 | 2 | 8
	var shape := CapsuleShape3D.new()
	shape.radius=0.42
	shape.height=1.8
	walking_shape=shape
	var col := CollisionShape3D.new()
	col.shape=shape
	col.name="BodyCollision"
	player.add_child(col)
	var cam := Camera3D.new()
	cam.position=Vector3(0,0.65,0)
	cam.fov=80
	player.add_child(cam)
	cam.current=true
	player.camera=cam
	if not network.dedicated:
		player.flashlight=NIGHT_LIGHT.spotlight(cam,Vector3(0.12,-0.10,-0.18),26.0,28.0,2.3,Color("fff4dc"))
		player.flashlight.shadow_enabled=GRAPHICS.FLASH_SHADOWS[graphics_quality]
	var aim_rig := Node3D.new()
	cam.add_child(aim_rig)
	player.aim_rig=aim_rig
	var motion_rig := Node3D.new()
	aim_rig.add_child(motion_rig)
	player.motion_rig=motion_rig
	var vm := Node3D.new()
	motion_rig.add_child(vm)
	vm.position=PLAYER.VIEWMODEL_REST
	player.viewmodel=vm
	add_child(player)
	player.position=spawn
func structure_sound(event: String, at: Vector3, attract: bool=true) -> void:
	if attract: queue_environment_noise(at,ACTOR.PERCEPTION.environment_radius(event))
	if is_instance_valid(structure_audio) and is_instance_valid(player):
		structure_audio.emit_sound(event,at,player.global_position)

# Audio playback never re-enters zombie perception. The authoritative break
# stimulus happens when collision is removed, even if landing art is skipped.
func play_structure_contact(material: String,at: Vector3,collapse: bool=false) -> void:
	structure_sound(STRUCTURE_AUDIO.structural_event(material,collapse),at,false)

func announce_structure_break(material: String,at: Vector3,playback: bool=true) -> void:
	queue_environment_noise(at,ACTOR.PERCEPTION.environment_radius("break"))
	if playback: play_structure_contact(material,at,true)

func play_structure_landing(material: String,at: Vector3) -> void:
	play_structure_contact(material,at,true)

func zombie_sound(event: String, kind: String, at: Vector3) -> void:
	if is_instance_valid(zombie_audio) and is_instance_valid(player):
		zombie_audio.emit_sound(event,kind,at,player.global_position)

func choose_zombie_type(raid_slot: int = -1) -> String:
	if not rules.survival_mode: return "common"
	var level: int=int(rules.players.get("local",{}).get("level",1))
	return ZOMBIE_TYPES.choose(level,randf(),raid_slot)

func spawn_mob(p: Vector3, is_boss: bool, kind: String = "common") -> CharacterBody3D:
	var a=CharacterBody3D.new()
	a.set_script(ACTOR)
	a.world=self
	a.boss=is_boss
	a.configure_type("boss" if is_boss else (kind if kind!="boss" else "common"))
	a.floor_snap_length=0.45
	a.collision_layer=2
	a.collision_mask=1 | 2 | 4 | 8
	if a.zombie_kind=="common": a.speed=randf_range(2.1,3.0)
	var sh := CapsuleShape3D.new()
	sh.height=3.2 if is_boss else 1.8
	sh.radius=0.85 if is_boss else 0.43
	a.body_height=sh.height
	var c := CollisionShape3D.new()
	c.shape=sh
	a.add_child(c)
	add_child(a)
	a.add_to_group("zombie_human")
	a.position=p+Vector3(0,sh.height/2,0)
	a.home=a.position
	a.wander_goal=a.position
	a.last_seen=a.position
	a.wander_time=randf_range(0.3,2.0)
	a.repath=randf_range(0,0.5)
	make_mob_health(a,sh.height/2+0.25)
	var art: Node3D
	var next_path: String=VISUAL_UPGRADE.zombie_path(a.zombie_kind,p)
	if ResourceLoader.exists(next_path):
		art=model(a,next_path,Vector3(0,-sh.height/2,0),sh.height)
		if is_instance_valid(art) and not VISUAL_UPGRADE.has_zombie_clips(art):
			a.remove_child(art)
			art.queue_free()
			art=null
	if is_instance_valid(art):
		a.set_meta("upgraded_art",true)
		if a.zombie_kind in ["brute","boss"]:
			art.scale.x*=1.12
			art.scale.z*=1.08
	else:
		art=model(a,"res://assets/characters/"+("Zombie_Chubby" if is_boss or a.zombie_kind=="brute" else "Zombie_Basic")+".gltf",Vector3(0,-sh.height/2,0),sh.height)
	if art!=null:
		zombie_art.apply(art,a.zombie_kind,ZOMBIE_ART.variant_at(a.zombie_kind,p))
		var anims=art.find_children("*","AnimationPlayer",true,false)
		if not anims.is_empty():
			a.bind_animation(anims[0])
	mobs.append(a)
	if is_boss: boss_actor=a
	return a
func make_mob_health(a, height: float) -> void:
	var back := MeshInstance3D.new()
	var front := MeshInstance3D.new()
	for item in [back, front]:
		var quad := QuadMesh.new()
		quad.size=Vector2(1.3 if a.boss else 0.75,0.10 if a.boss else 0.065)
		item.mesh=quad
		var material := StandardMaterial3D.new()
		material.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
		material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color=Color("252b30") if item==back else a.type_color
		item.material_override=material
		a.add_child(item)
		item.position=Vector3(0,height,0)
	front.position.y+=0.01
	front.material_override.render_priority=1
	back.scale=Vector3(1.08,1.5,1)
	a.hp_back=back
	a.hp_bar=front
	if a.zombie_kind not in ["common","boss"]:
		var tag := Label3D.new()
		tag.text=a.type_label
		tag.modulate=a.type_color
		tag.font_size=32
		tag.pixel_size=0.004
		tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		tag.position=Vector3(0,height+0.17,0)
		a.add_child(tag)
		a.type_tag=tag
func starter_resource_clear(at: Vector3) -> bool:
	return landscape_open(at,1.5)

func ensure_starter_resources() -> void:
	var existing: Array[Dictionary]=[]
	for item in resource_nodes.values():
		if is_instance_valid(item.node): existing.append({"kind":item.kind,"at":item.node.position})
	for item in RESOURCE_DISTRIBUTION.starter_plan(map_seed,terrain,existing,starter_resource_clear):
		spawn_resource_record(item)

func spawn_iron(p: Vector3, kind: String="ore") -> void:
	if kind not in ["ore","coal","copper"]: return
	var n := Node3D.new()
	add_child(n)
	n.position=p
	n.set_meta("mineral_kind",kind)
	var body := collider(n,Vector3(0,0.4,0),Vector3(1.3,0.8,1.3))
	body.set_meta("iron_node",n)
	# Stable cosmetic variation, no shared world RNG or extra geometry nodes.
	if not network.dedicated:
		var mineral_seed: int=hash(resource_key(kind,p))
		var rock:=MeshInstance3D.new()
		rock.name="MineralVisual"
		rock.mesh=mineral_visuals.rock(kind,posmod(mineral_seed,MINERAL_VISUALS.VARIANTS))
		rock.rotation.y=deg_to_rad(float(posmod(mineral_seed,360)))
		n.add_child(rock)
	deposits.append(n)
	register_resource(kind,n,body,p,30 if kind=="ore" else 24)
# Same authoritative ray and outcomes for solo, host and remote humans.
func attack(pick: bool) -> void:
	cancel_fixture_pickup()
	if fixture_search_active():
		cancel_fixture_search("Busca interrompida.")
		return
	if player.crawling: return
	if resting():
		survival.stop_rest("Descanso encerrado.")
		return
	if player.swimming or player.aquatic.underwater: return
	if player.empty_hand or (rules.survival_mode and (RULES.CARRY.selected_rod(rules.living("local"))>=0 or not RULES.CARRY.selected_stack_kind(rules.living("local")).is_empty())): return
	var origin: Vector3=player.camera.global_position
	var direction: Vector3=-player.camera.global_transform.basis.z
	var event := resolve_attack("local",player,origin,direction,pick)
	if event.is_empty():
		if not pick and not rules.gun_owned("local"): message("Fabrique uma arma na bancada (botão direito)")
		elif not pick and data.get("clip",0)==0 and not data.get("reloading",false): message("Sem balas no carregador | R recarregar")
		return
	var worn_out: bool=false
	if pick:
		animate_pick()
		worn_out=bool(event.get("hit",false)) and rules.wear_tool("local")
	else: player.kick_weapon()
	publish_attack(event)
	if worn_out: message("Ferramenta quebrada! Equipe outra na mochila ou repare na bancada (botão direito).")
	refresh()

func can_attack_support() -> bool:
	return rules.survival_mode and not client_mode and not resting() and not fixture_search_active() and is_instance_valid(player) and not player.swimming and not player.aquatic.underwater and HAND_SLOTS.support_tool_id(rules.living("local"))>=0

func attack_support() -> bool:
	if player.crawling: return false
	if furniture_placement_active() or not can_attack_support() or gameplay_ui_open() or Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED or player.build_mode or is_instance_valid(player.car) or player.switch_left>0.0 or is_instance_valid(player.consumption_node): return false
	var descriptor: Dictionary=HAND_SLOTS.support_item(rules.living("local"))
	if not rules.begin_support_tool("local"): return false
	# Use the normal authoritative ray, material checks and durability with the
	# actual secondary tool, without switching the selected inventory slot.
	var event: Dictionary=resolve_attack("local",player,player.camera.global_position,-player.camera.global_transform.basis.z,true)
	var worn_out: bool=not event.is_empty() and bool(event.get("hit",false)) and rules.wear_tool("local")
	rules.end_support_tool("local")
	if not event.is_empty():
		player.support_swing_left=0.42
		player.support_swing_key=str(descriptor.key)
		player.support_swing_epoch=player.pose_epoch
		publish_attack(event)
		if worn_out: message("Ferramenta da segunda mão quebrada! Repare na bancada (botão direito).")
		refresh()
	return true

func resolve_attack(id: String, source: CharacterBody3D, origin: Vector3, direction: Vector3, pick: bool) -> Dictionary:
	if client_mode or rules.living(id).is_empty() or is_instance_valid(source.get("car")): return {}
	if pick and not rules.usable_tool(id):
		if id=="local": message("Ferramenta quebrada. Equipe outra ou repare na bancada.")
		return {}
	var damage: int=rules.tool_damage(id) if pick else rules.fire(id)
	if damage<=0: return {}
	if not pick and rules.survival_mode: alert_zombies(source.global_position,ACTOR.PERCEPTION.SHOT_NOISE)
	var endpoint := origin+direction.normalized()*(3.5 if pick else 75.0)
	var query := PhysicsRayQueryParameters3D.create(origin,endpoint,15,[source.get_rid()])
	var result := get_world_3d().direct_space_state.intersect_ray(query)
	var event := {"id":id,"epoch":int(source.get("pose_epoch")),"origin":origin,"end":endpoint,"normal":Vector3.ZERO,"pick":pick,"contact":false,"hit":false,"critical":false,"mined":false,"ore_gain":0,"stone_gain":0,"wood_gain":0,"food_gain":0,"time":rules.time}
	if result.is_empty(): return event
	event.end=result.position
	event.normal=result.normal
	event.contact=true
	var target: Node3D=result.collider
	if not is_instance_valid(target): return event
	# Capture the surface before harvesting can remove an exhausted resource.
	# This also describes a bullet contact or a strike with an insufficient tool.
	event.impact_material=impact_material_for(target)
	if target in build_pieces: event.visual_material=structure_material(target)
	elif target.has_meta("site_door"): event.visual_material="wood"
	# A real contact makes noise even if the selected tool cannot harvest it.
	if pick:
		queue_environment_noise(result.position+Vector3(result.normal)*0.12,ACTOR.PERCEPTION.impact_radius(str(event.impact_material)))
	if pick and not rules.tool_matches(id,str(event.impact_material)):
		event.wrong_tool=event.impact_material
		return event
	if pick and rules.survival_mode and target.get_parent() in cars and target.get_parent().get_meta("parked_body",null)==target:
		var salvage: Dictionary=salvage_vehicle(id,target.get_parent())
		event.hit=bool(salvage.get("hit",false))
		event.salvage_message=str(salvage.get("message",""))
	elif pick and rules.survival_mode and target.has_meta("resource_key"):
		var gathered := take_resource(id,target)
		if gathered.get("inventory_full",false): event.inventory_full=true
		elif gathered.get("requires_stone",false): event.requires_stone=true
		elif not gathered.is_empty():
			event.hit=true
			event.resource_left=gathered.left
			event.resource_dropped=int(gathered.get("dropped",0))
			match str(gathered.kind):
				"wood": event.wood_gain=gathered.amount
				"stone": event.stone_gain=gathered.amount
				"ore","coal","copper":
					event.mineral_kind=gathered.kind
					event.mined=true
					event.ore_gain=gathered.amount
	elif pick and target.has_meta("stone_source"):
		event.hit=rules.gather_stone(id)
		if event.hit: event.stone_gain=rules.stone_amount(id)
	elif pick and target.has_meta("iron_node"):
		if rules.survival_mode and rules.effective_tool_tier(id)==0:
			event.hit=rules.gather_stone(id)
			if event.hit: event.stone_gain=rules.stone_amount(id)
		else:
			var deposit: Node3D=target.get_meta("iron_node")
			event.mined=collect_iron(id,deposit)
			event.hit=event.mined
			if event.mined: event.ore_gain=rules.mining_amount(id)
	elif pick and target.has_meta("wood_source"):
		event.hit=rules.gather_wood(id)
		if event.hit: event.wood_gain=rules.wood_amount(id)
	elif is_instance_valid(wildlife) and wildlife.animals.has(target) and not target.dead:
		target.receive_damage(target.hp,player)
	elif target==player or remote_players.values().has(target):
		var victim: String="local" if target==player else str(target.get("player_id"))
		var state: Dictionary=rules.living(victim)
		var protected: bool=safe>0 if target==player else float(target.get("invulnerable"))>0
		if not protected and not state.is_empty():
			hurt_competitor(victim,damage,id)
			event.hit=true
	elif target.is_in_group("wildlife") and not bool(target.get("dead")):
		target.call("receive_damage",damage,source)
		event.hit=true
	elif target.has_method("hit") and not target.is_queued_for_deletion():
		if target.has_method("pick_hit") and bool(target.get("dead")): return event
		if pick and target.has_method("pick_hit") and not rules.survival_mode:
			var food_before := int(rules.players[id].food)
			event.critical=bool(target.call("pick_hit",result.position,id))
			event.food_gain=maxi(0,int(rules.players[id].food)-food_before)
			event.hit=true
		elif target.has_method("hit"):
			if target in build_pieces and damage>=int(target.hp): event.structural_break=true
			target.call("hit",damage,id)
			event.hit=true
	return event

func impact_material_for(target: Node3D) -> String:
	if not is_instance_valid(target): return "generic"
	var resource_id: String=str(target.get_meta("resource_key",""))
	if resource_nodes.has(resource_id):
		return str(resource_nodes[resource_id].kind)
	if target.has_meta("wood_source"): return "wood"
	if target.has_meta("stone_source"): return "stone"
	if target.has_meta("iron_node"):
		var deposit: Node3D=target.get_meta("iron_node")
		if is_instance_valid(deposit): return str(deposit.get_meta("mineral_kind","ore"))
	if target.get_parent() in cars and target.get_parent().get_meta("parked_body",null)==target: return "vehicle"
	if target is ACTOR or target.is_in_group("wildlife") or target==player or remote_players.values().has(target):
		return "flesh"
	return "generic"

# F is contextual: use only a stone in the active physical quick slot.
func submit_distraction() -> void:
	if not started or client_mode or not rules.survival_mode or gameplay_ui_open() or Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED: return
	distraction_requested=DISTRACTION.selected_key(rules.living("local"))

func try_throw_stone(key: String) -> bool:
	if client_mode or network.dedicated or not rules.survival_mode or not is_instance_valid(player): return false
	if not is_instance_valid(player.camera) or is_instance_valid(player.car) or player.swimming or player.crawling or player.aquatic.underwater or player.build_mode or resting() or furniture_placement_active() or gameplay_ui_open(): return false
	if is_instance_valid(player.consumption_node) or (is_instance_valid(survival) and survival.medical_active()): return false
	if distraction_cooldown>0.0 or distraction_flights.size()>=DISTRACTION.MAX_ACTIVE: return false
	var own: Dictionary=rules.living("local")
	if own.is_empty() or key.is_empty() or DISTRACTION.selected_key(own)!=key: return false
	var flight: Dictionary=DISTRACTION.launch(player.camera.global_position,-player.camera.global_transform.basis.z,player.get_rid())
	if flight.is_empty() or not DISTRACTION.consume(own,key): return false
	var art: Node3D
	if DisplayServer.get_name()!="headless":
		art=HELD_RESOURCE.new()
		add_child(art)
		art.configure("stone")
		art.global_position=flight.at
	flight["art"]=art
	distraction_flights.append(flight)
	distraction_cooldown=DISTRACTION.COOLDOWN
	if is_instance_valid(inventory): inventory.apply_selected()
	if is_instance_valid(survival_hud): refresh()
	return true

func tick_distractions(dt: float) -> void:
	distraction_cooldown=maxf(0.0,distraction_cooldown-dt)
	for i in range(distraction_flights.size()-1,-1,-1):
		var flight: Dictionary=distraction_flights[i]
		var result: Dictionary=DISTRACTION.step(flight,get_world_3d().direct_space_state,dt)
		var art: Node3D=flight.get("art")
		if is_instance_valid(art):
			art.global_position=flight.at
			art.rotate_x(dt*7.0)
		if not result.done: continue
		if result.hit:
			queue_environment_noise(result.point,DISTRACTION.NOISE_RADIUS)
			if is_instance_valid(structure_audio) and is_instance_valid(player):
				structure_audio.emit_sound("stone_impact",result.point,player.global_position)
		if is_instance_valid(art):
			art.hide()
			art.queue_free()
		distraction_flights.remove_at(i)

# Machine noise is simulation state, independent of audio playback or volume.
func tick_machine_noise(dt: float) -> void:
	if not rules.survival_mode or client_mode: return
	machine_noise_clock+=maxf(dt,0.0)
	if machine_noise_clock<ACTOR.PERCEPTION.MACHINE_INTERVAL: return
	machine_noise_clock=fmod(machine_noise_clock,ACTOR.PERCEPTION.MACHINE_INTERVAL)
	var pieces: Array=survival.furniture.pieces if is_instance_valid(survival) and is_instance_valid(survival.furniture) else []
	ACTOR.PERCEPTION.collect_machine_noise(pending_environment_noise,cars,pieces)

func queue_environment_noise(at: Vector3,radius: float) -> bool:
	if not rules.survival_mode or client_mode: return false
	return ACTOR.PERCEPTION.enqueue_noise(pending_environment_noise,at,radius)

func flush_environment_noise() -> void:
	if pending_environment_noise.is_empty(): return
	if not rules.survival_mode or client_mode:
		pending_environment_noise.clear()
		return
	# Louder simultaneous events take precedence over quieter ones if both
	# reach the same actor. Hearing still checks real barriers and range.
	pending_environment_noise.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return float(a.radius)<float(b.radius))
	for stimulus in pending_environment_noise:
		alert_zombies(stimulus.point,float(stimulus.radius))
	pending_environment_noise.clear()

func alert_zombies(at: Vector3,radius: float) -> void:
	for mob in mobs:
		if is_instance_valid(mob) and not mob.is_queued_for_deletion() and not mob.dead: mob.hear_noise(at,radius)

func publish_attack(event: Dictionary) -> void:
	if not network.dedicated:
		if event.id=="local": confirm_attack(event)
		else: render_attack(event)
	if network.mode=="host": network.broadcast_attack(event)

func prune_visual_effects() -> void:
	for i in range(live_fx.size()-1,-1,-1):
		if not is_instance_valid(live_fx[i]) or live_fx[i].is_queued_for_deletion(): live_fx.remove_at(i)

func evict_visual_effect(index: int) -> void:
	var old: Node3D=live_fx[index]
	live_fx.remove_at(index)
	old.hide()
	old.queue_free()

func reserve_visual_effect(structural: bool=false) -> Node3D:
	prune_visual_effects()
	if structural:
		var total: int=0
		var oldest: int=-1
		for i in range(live_fx.size()):
			if live_fx[i].get_meta("structural",false):
				total+=1
				if oldest<0: oldest=i
		if total>=STRUCTURAL_FX_LIMIT: evict_visual_effect(oldest)
	if live_fx.size()>=96: evict_visual_effect(0)
	var effect:=COMBAT_FX.new()
	effect.set_meta("structural",structural)
	add_child(effect)
	live_fx.append(effect)
	return effect

func structure_material(piece: Node3D) -> String:
	if piece.kind in [7,8,BUILD.REINFORCED_DOOR]: return "metal"
	return ["wood","stone","metal"][clampi(int(piece.material_kind),0,2)]

func emit_structure_fx(bodies: Array,material: String,collapse: bool,contact: Vector3=Vector3.INF,normal: Vector3=Vector3.UP) -> void:
	if network.dedicated or DisplayServer.get_name()=="headless" or not is_instance_valid(player): return
	var near: bool=contact.is_finite() and player.global_position.distance_to(contact)<=STRUCTURAL_FX_DISTANCE
	if not near:
		for body in bodies:
			if is_instance_valid(body) and player.global_position.distance_to(body.global_position)<=STRUCTURAL_FX_DISTANCE:
				near=true
				break
	if not near: return
	var parts: Array[Dictionary]=COMBAT_FX.structure_parts(bodies) if collapse else []
	if parts.is_empty() and not contact.is_finite(): return
	var effect=reserve_visual_effect(true)
	effect.configure_structure(parts,material,collapse,graphics_quality,contact,normal)

# Falling art is local-only; the authoritative piece is discarded in the
# same physics step as before. Only nearby supported presentation is copied.
func emit_structure_fall(piece: Node3D,delay: float) -> bool:
	if network.dedicated or DisplayServer.get_name()=="headless" or not is_instance_valid(player): return false
	if player.global_position.distance_to(piece.global_position)>STRUCTURAL_FX_DISTANCE: return false
	var at: Vector3=piece.global_position
	var ground: float=terrain.surface_height_at(at.x,at.z)
	var effect=reserve_visual_effect(true)
	if effect.configure_fall(piece,ground,delay,structure_material(piece),graphics_quality):
		effect.structure_landed.connect(play_structure_landing)
		return true
	effect.hide()
	effect.queue_free()
	return false

func render_attack(event: Dictionary) -> void:
	if network.dedicated or DisplayServer.get_name()=="headless": return
	var material: String=str(event.get("visual_material",event.get("impact_material","")))
	var structural_contact: bool=bool(event.contact) and event.has("visual_material")
	if structural_contact and (client_mode or not bool(event.get("structural_break",false))):
		play_structure_contact(material,event.end)
	var effect=reserve_visual_effect()
	effect.configure(event.origin,event.end,event.normal,event.pick,event.contact,event.hit,event.critical,event.get("mined",false),int(event.get("wood_gain",0))>0,material,graphics_quality,structural_contact)

func confirm_attack(event: Dictionary) -> void:
	render_attack(event)
	if event.hit: show_hit(event.critical)
	if event.has("salvage_message"): message(str(event.salvage_message))
	elif event.has("wrong_tool"): message("Use um machado para madeira." if event.wrong_tool=="wood" else "Use uma picareta para minerar.")
	elif event.get("inventory_full",false): message("Sem espaço para este recurso. Libere um espaço ou fabrique uma mochila.")
	elif event.get("requires_stone",false): message("Minério: fabrique uma picareta de pedra (N)")
	elif event.has("resource_left"):
		var label: String = "madeira" if int(event.wood_gain)>0 else ("pedra" if int(event.stone_gain)>0 else ("carvao" if event.get("mineral_kind","")=="coal" else ("cobre bruto" if event.get("mineral_kind","")=="copper" else "minerio bruto")))
		var amount := int(event.wood_gain)+int(event.stone_gain)+int(event.ore_gain)
		message("+%d %s | %d no chão | %s" % [amount,label,int(event.get("resource_dropped",0)),"fonte esgotada" if int(event.resource_left)==0 else "%d restantes" % int(event.resource_left)])
	elif int(event.get("stone_gain",0))>0: message("+%d pedra | N: fabricar" % int(event.stone_gain))
	elif event.mined: message("+%d ferro | depósito permanente" % int(event.ore_gain))
	elif int(event.get("wood_gain",0))>0: message("+%d madeira | árvore permanente" % int(event.wood_gain))
	elif event.critical: message("ACERTO NA CABEÇA! +%d comida | +12 XP" % int(event.get("food_gain",1)))

func animate_pick() -> void:
	player.swing_tool()
func show_hit(critical: bool = false) -> void:
	hit_marker.modulate=Color("ff654d") if critical else Color("ffde8a")
	hit_time=0.28 if critical else 0.16
	hit_marker.show()
func mob_dead(a, killer: String) -> void:
	mobs.erase(a)
	if a.boss:
		boss_actor=null
		rules.boss_kill(killer)
		message("ARMA LENDÁRIA: " + display_name(killer))
	else:
		rules.zombie(killer, 0, int(a.reward_xp))
		if not a.get_meta("raid",false) and not a.has_meta("exploration_event_id"): pending.append({"type":"mob","time":ZOMBIE_RESPAWN})
		var cloth_dropped: bool=false
		if rules.survival_mode and not client_mode:
			var cloth_amount: int=int({"common":2,"runner":1,"hunter":2,"brute":3}.get(a.zombie_kind,0))
			if cloth_amount>0:
				register_zombie_corpse(a,cloth_amount,180.0)
				cloth_dropped=true
		if killer == "local":
			if is_instance_valid(survival): survival.objectives.kills+=1
			message("%s eliminado | +%d XP%s" % [a.type_label,a.reward_xp," | vasculhe o cadáver" if cloth_dropped else ""])
	refresh()
const MAX_ZOMBIE_CORPSES := 32
const CORPSE_LIFETIME := 180.0
const EMPTY_CORPSE_LIFETIME := 12.0

func zombie_corpses() -> Array:
	var result: Array=[]
	for corpse in get_tree().get_nodes_in_group("zombie_corpse"):
		if is_instance_valid(corpse) and corpse.get_parent()==self and not corpse.is_queued_for_deletion(): result.append(corpse)
	return result

func register_zombie_corpse(corpse: Node3D,cloth: int,remaining: float) -> void:
	expire_zombie_corpses()
	var bodies: Array=zombie_corpses()
	if bodies.size()>=MAX_ZOMBIE_CORPSES:
		bodies.sort_custom(func(x,y): return float(x.get_meta("corpse_expiry"))<float(y.get_meta("corpse_expiry")))
		bodies[0].hide()
		bodies[0].queue_free()
	corpse.set_meta("corpse_cloth",cloth)
	corpse.set_meta("corpse_expiry",rules.time+clampf(remaining,0.0,CORPSE_LIFETIME))
	corpse.add_to_group("zombie_corpse")
	corpse.remove_from_group("zombie_human")
	corpse.set_physics_process(false)

func expire_zombie_corpses() -> void:
	for corpse in zombie_corpses():
		if rules.time>=float(corpse.get_meta("corpse_expiry",0.0)):
			corpse.hide()
			corpse.queue_free()

func zombie_corpse_records() -> Array:
	var result: Array=[]
	for corpse in zombie_corpses():
		var remaining: float=clampf(float(corpse.get_meta("corpse_expiry"))-rules.time,0.0,CORPSE_LIFETIME)
		if remaining>0.0:
			result.append([corpse.global_position,corpse.rotation.y,corpse.get("zombie_kind"),int(corpse.get_meta("corpse_cloth")),remaining])
	return result

func restore_zombie_corpses(records: Array) -> void:
	for item in records:
		var corpse=spawn_mob(item[0]-Vector3.UP*0.9,false,str(item[2]))
		mobs.erase(corpse)
		corpse.rotation.y=float(item[1])
		corpse.dead=true
		corpse.hp=0
		corpse.collision_layer=0
		corpse.collision_mask=0
		if is_instance_valid(corpse.hp_bar): corpse.hp_bar.hide()
		if is_instance_valid(corpse.hp_back): corpse.hp_back.hide()
		if is_instance_valid(corpse.type_tag): corpse.type_tag.hide()
		corpse.play_anim("Death",true)
		if is_instance_valid(corpse.animation):
			corpse.animation.advance(0.0)
			var clip: StringName=corpse.animation_motion.find_clip("Death")
			if clip!=&"" and corpse.animation_motion.clips.has("Death"):
				corpse.animation.seek(corpse.animation.get_animation(clip).length,true)
				corpse.animation.pause()
		register_zombie_corpse(corpse,int(item[3]),float(item[4]))

func harvest_zombie_cloth(corpse: Node3D) -> String:
	if client_mode or not rules.survival_mode or not is_instance_valid(corpse) or not is_instance_valid(player): return "Coleta indisponível"
	if not corpse.is_in_group("zombie_corpse") or player.global_position.distance_to(corpse.global_position)>LOOT.REACH: return "Cadáver fora de alcance"
	var state: Dictionary=rules.living("local")
	if state.is_empty(): return "Coleta indisponível"
	var remaining: int=int(corpse.get_meta("corpse_cloth",0))
	var amount: int=mini(remaining,RULES.CARRY.space_for(state,"cloth"))
	if remaining<=0: return "Roupas já recuperadas"
	if amount<=0: return "Sem espaço para tecido"
	if not RULES.CARRY.try_change(state,{"cloth":amount}): return "Coleta indisponível"
	corpse.set_meta("corpse_cloth",remaining-amount)
	if remaining==amount:
		corpse.set_meta("corpse_expiry",minf(float(corpse.get_meta("corpse_expiry")),rules.time+EMPTY_CORPSE_LIFETIME))
	if is_instance_valid(inventory): inventory.apply_selected()
	return "+%d tecido | %d restantes" % [amount,remaining-amount]

func hurt_player(amount: int, killer: String = "", use_armor: bool=true,source: String="") -> void:
	if creative_mode or safe>0 or amount<=0: return
	# External attacks hit the vehicle. Existing wounds and needs remain personal.
	if rules.survival_mode and (use_armor or source=="melee") and is_instance_valid(player) and is_instance_valid(player.car):
		VEHICLE_CONTACT.damage(player.car,amount)
		VEHICLE_CONTACT.take_hit(self,player.car,ceili(amount*0.5))
		if not is_instance_valid(player.car): return
		var parts: Dictionary=player.car.get_meta("components")
		message("Veículo atingido • Motor %d%%" % ceili(parts.engine))
		return
	cancel_fixture_pickup()
	if fixture_search_active(): cancel_fixture_search("Busca interrompida pelo dano.")
	if loot_results_open():
		loot_menu.close()
		message("Coleta interrompida pelo dano.")
	if is_instance_valid(survival) and survival.active_shop=="sleep": survival.close_market()
	if amount>0 and resting(): survival.stop_rest("Descanso interrompido pelo dano.",false)
	if source!="bleeding" and is_instance_valid(survival) and survival.medical_active(): survival.cancel_medical("Tratamento interrompido pelo dano.",false)
	damage_flash=0.22
	var armor_before: int=rules.armor_remaining("local")
	var p: Dictionary=rules.living("local")
	var hp_before: int=int(p.get("hp",0))
	var died=rules.hurt("local", amount, killer,use_armor)
	if rules.survival_mode and not died and source=="melee" and not p.is_empty():
		var previous: int=WOUNDS.severity(p)
		var level: int=WOUNDS.add_contact(p,hp_before-int(p.hp))
		if level>previous: message(WOUNDS.description(p)+": use um curativo ou kit médico.")
	if armor_before>0 and rules.armor_remaining("local")==0: message("Proteção do torso danificada! Repare na bancada (botão direito).")
	if died==true:
		drop_death_loot("local",player.global_position)
		loot_requested=false
		release_car(false)
		# A propriedade permanece no mundo apos a morte.
		var previous_holder: String = rules.holder
		var old: Dictionary=rules.players["local"].duplicate(true)
		rules.join("local")
		for key in ["xp","level","evolution_stage","perks","weapon","tool_tier","owned_weapons","blueprints","mag_upgrades","skills","skill_points","tool_wear","armor_tier","armor_wear","armor_reserve","tools","next_tool_id","active_tool","item_hotbar","backpack","backpack_tier","carry_slots","carry_overflow","carry_selected","carry_stacks","next_stack_id","farm_slots","homestead_slots","rod_slots"]:
			if old.has(key): rules.players["local"][key]=old[key]
		# Crafted gear survives death; ammunition is not replenished.
		rules.players["local"].clip=0
		rules.players["local"].ammo=0
		rules.players["local"].hp=rules.max_health("local")
		if is_instance_valid(survival): survival.on_death()
		player.position=survival.furniture.respawn(spawn) if is_instance_valid(survival) else spawn
		player.pose_epoch+=1
		player.reset_aquatic()
		if is_instance_valid(build_menu): build_menu.close(true)
		if is_instance_valid(structure_menu): structure_menu.close()
		renovation_request.clear()
		player.tool_mode=true
		player.build_mode=false
		if is_instance_valid(inventory): inventory.apply_selected()
		build_request.clear()
		maintenance_request=""
		player.velocity=Vector3.ZERO
		safe=3
		message("Você morreu. Recursos deixados no local; construções preservadas. Progressão preservada." + (" Lendária: " + display_name(previous_holder) if previous_holder != "" else ""))
	refresh()
# The water surface has no collider. Intersect its plane and respect the
# first physical/loot obstruction, the true water depth and interaction reach.
func can_drink_at_aim(target: Dictionary) -> bool:
	if not is_instance_valid(player) or player.swimming or player.aquatic.underwater or is_instance_valid(player.car): return false
	var origin: Vector3=player.camera.global_position
	var direction: Vector3=-player.camera.global_transform.basis.z
	if direction.y>=-0.01 or origin.y<=TERRAIN.WATER_Y: return false
	var distance: float=(TERRAIN.WATER_Y-origin.y)/direction.y
	if distance<0.0 or distance>3.5 or distance>float(target.get("distance",6.0))+0.03: return false
	var point: Vector3=origin+direction*distance
	return terrain.water_depth(point.x,point.z)>0.02

func action(kind: String,from_hand: bool=false) -> void:
	if client_mode:
		network.request_action.rpc_id(1,kind)
		return
	if not kind in ["craft","reload","eat"]: return
	if kind=="craft" and rules.survival_mode:
		message("Use a bancada de trabalho (botão direito) para fabricar munição.")
		return
	var own: Dictionary=rules.living("local")
	var selected_key: String=""
	if kind=="eat" and from_hand:
		if RULES.CARRY.selected_stack_kind(own)!="food": return
		selected_key=str(own.carry_slots[int(own.carry_selected)])
	var ok=rules.call(kind, "local")
	if kind=="craft":
		message("Munição criada" if ok else "Obtenha ferro")
	if kind=="eat":
		if is_instance_valid(survival):
			if ok: survival.hunger=minf(100.0,survival.hunger+30.0)
			elif survival.hunger<100.0 and not rules.living("local").is_empty() and int(rules.players["local"].food)>0:
				rules.players["local"].food-=1
				survival.hunger=minf(100.0,survival.hunger+30.0)
				ok=true
		if ok and from_hand and not selected_key.is_empty():
			var stack: Dictionary=RULES.CARRY.stack(own,selected_key)
			if not stack.is_empty(): stack.count=maxi(0,int(stack.count)-1)
			RULES.CARRY.sync(own)
			if is_instance_valid(inventory): inventory.apply_selected()
		if ok and is_instance_valid(player) and not network.dedicated:
			player.play_consumption()
		message("Alimentado" if ok else "Sem comida ou vida e fome cheias")
	if kind=="reload" and ok:
		if is_instance_valid(player): player.cancel_consumption()
		message("Recarregando...")
	refresh()
func choose_evolution(index: int) -> void:
	var choices: Array=rules.next_evolution("local")
	if index<0 or index>=choices.size(): return
	var choice: String=choices[index]
	if rules.has_legend("local") and choice in ["rifle","heavy"]:
		message("Escolha a arma após o evento lendário")
		return
	if client_mode:
		network.request_action.rpc_id(1,choice)
		return
	var ok: bool=rules.upgrade("local",choice)
	message("Evolução escolhida" if ok else "Escolha indisponível")
	refresh()
# Authority-only vehicle occupancy. One physical body per occupied car.
func set_vehicle_wheels(car: Node3D, spin: float, steering: float) -> void:
	car.set_meta("wheel_spin",fposmod(spin,TAU))
	car.set_meta("steering",steering)
	for wheel in car.get_meta("wheels",[]):
		if is_instance_valid(wheel):
			var rest: Basis=wheel.get_meta("rest_basis",Basis.IDENTITY)
			var turn := -steering*0.35 if "front" in str(wheel.name).to_lower() else 0.0
			wheel.basis=Basis(Vector3.UP,turn)*rest*Basis(Vector3.RIGHT,spin)

func surface_height_at(x: float,z: float) -> float:
	var natural: float=terrain.surface_height_at(x,z)
	if drive_slabs.is_empty(): return natural
	var at:=Vector3(x,0,z)
	var cell:=BUILD.snap_cell(at,2,0)
	var slab=drive_slabs.get(cell)
	if not is_instance_valid(slab) or slab.is_queued_for_deletion(): return natural
	if slab.kind==BUILD.TRIANGLE and BUILD.triangle_distance(at-slab.position,slab.turn)>0.0: return natural
	return maxf(natural,slab.position.y+0.18)

func vehicle_contact(car: Node3D, origin: Vector3, yaw: float) -> Dictionary:
	var size: Vector3=car.get_meta("size")
	return VEHICLE_GROUND.contact(self,origin,yaw,float(car.get_meta("half_track",size.x*0.35)),float(car.get_meta("half_wheelbase",size.z*0.35)),size,float(car.get_meta("axle_offset",0.0)))

func update_vehicle_suspension(car: Node3D, dt: float, snap: bool=false) -> void:
	var pose := vehicle_contact(car,car.global_position,car.rotation.y)
	var tilt: Basis=pose.tilt
	var parked: bool=str(car.get_meta("driver","")).is_empty()
	if parked:
		car.position.y+=float(pose.lift)
		var body: StaticBody3D=car.get_meta("parked_body")
		body.transform=Transform3D(tilt,tilt.y*car.get_meta("size").y*0.5)
	if not car.has_meta("visual"): return
	var visual: Node3D=car.get_meta("visual")
	if not is_instance_valid(visual): return
	var roll: int=int(car.get_meta("rolled",0))
	if roll!=0:
		var size: Vector3=car.get_meta("size")
		visual.basis=tilt*Basis(Vector3.FORWARD,roll*PI/2.0)
		visual.position=tilt*Vector3(-roll*size.x*0.5,size.y*0.5,0.0)
		if not parked: visual.position.y+=float(pose.lift)
		return
	visual.position.x=0.0
	visual.position.z=0.0
	var blend := 1.0 if snap or parked or not pose.near else 1.0-exp(-36.0*dt)
	visual.basis=visual.basis.slerp(tilt,blend).orthonormalized()
	visual.position.y=0.0 if parked else float(pose.lift)
	var radius := float(car.get_meta("wheel_radius",0.3))
	for wheel in car.get_meta("wheels",[]):
		if not is_instance_valid(wheel): continue
		var rest: Vector3=wheel.get_meta("rest_position")
		var anchor: Vector3=wheel.get_meta("anchor")
		var contact: Vector3=visual.to_global(anchor-Vector3.UP*radius)
		var travel := 0.0
		if pose.near:
			travel=VEHICLE_GROUND.suspension_travel(surface_height_at(contact.x,contact.z),contact.y)
		# Convert world-up suspension travel to the scaled model parent's space.
		var parent_basis: Basis=wheel.get_parent().global_transform.basis
		var target: Vector3=rest+parent_basis.inverse()*Vector3(0,travel,0)
		wheel.position=target

func drive_vehicle(actor, x: float, z: float, dt: float, id: String) -> void:
	# Shared physics for solo, host and human network peers.
	var car: Node3D=actor.car
	if not is_instance_valid(car): return
	actor.steer=move_toward(actor.steer,x,dt*4.0)
	var car_size: Vector3=car.get_meta("size")
	var water_factor: float=terrain.movement_factor(actor.global_position,car_size.y/2.0,true)
	var origin: Vector3=actor.global_position-Vector3(0,car_size.y/2.0,0)
	var terrain_contact := vehicle_contact(car,origin,actor.rotation.y+PI)
	var throttle: float=-z
	var power: float=1.0
	var grip: float=1.0
	var pull: float=0.0
	if rules.survival_mode:
		var profile: Dictionary=VEHICLE_SURVIVAL.mechanical_profile(car.get_meta("components",{}))
		power=float(profile.power)
		grip=float(profile.grip)
		pull=float(profile.pull)
		var fuel: float=float(car.get_meta("fuel",0.0))
		if VEHICLE_CONTACT.submerged(car,TERRAIN.WATER_Y) and car.get_meta("engine_started",false):
			car.set_meta("engine_started",false)
			if actor==player: message("Motor alagado • Saia do veículo.")
		if not vehicle_engine_running(car): throttle=0.0
		car.set_meta("fuel",VEHICLE_SURVIVAL.fuel_after(fuel,throttle,dt))
		if fuel>0.0 and float(car.get_meta("fuel"))<=0.0:
			car.set_meta("engine_started",false)
			throttle=0.0
			if actor==player: message("Sem combustível! Saia e abasteça com F1.")
	var target_speed := VEHICLE_GROUND.speed_target(throttle,float(terrain_contact.grade),water_factor)*power*grip
	var braking: bool=absf(target_speed)>0.01 and actor.drive_speed*target_speed<0.0
	var accelerating: bool=not braking and absf(target_speed)>absf(actor.drive_speed)
	var acceleration := 24.0 if braking else (17.0 if absf(z)>0.01 else 9.0)
	if accelerating: acceleration*=power*grip
	actor.drive_speed=move_toward(actor.drive_speed,target_speed,dt*acceleration)
	if absf(actor.drive_speed)>0.4:
		var steering_factor := lerpf(1.0,0.62,smoothstep(5.0,13.0,absf(actor.drive_speed)))
		var direction_factor: float=clampf(actor.drive_speed/5.0,-1.0,1.0)
		actor.rotate_y((-actor.steer*1.8*steering_factor*grip+pull)*dt*direction_factor)
	var direction: Vector3=-actor.transform.basis.z*actor.drive_speed
	var drift: Vector3=car.get_meta("drift",Vector3.ZERO)
	actor.velocity.x=direction.x+drift.x
	actor.velocity.z=direction.z+drift.z
	if not actor.is_on_floor(): actor.velocity.y-=dt*20.0
	else: actor.velocity.y=-0.1
	var impact_speed: float=absf(actor.drive_speed)
	var impact_direction := direction.normalized()
	var old_pos: Vector3=actor.global_position
	var driving_body: CollisionShape3D=actor.get_node("BodyCollision")
	driving_body.transform=VEHICLE_GROUND.driver_shape(terrain_contact.tilt,car_size.y)
	if actor==player and not drive_slabs.is_empty() and actor.is_on_floor():
		if actor.step_onto_building(Vector3(actor.velocity.x,0,actor.velocity.z)*dt):
			# Clear the floor lip before applying downforce on the next tick.
			actor.global_position.y+=0.004
			actor.velocity.y=0.0
	actor.move_and_slide()
	var size: Vector3=car.get_meta("size")
	car.global_position=actor.global_position-Vector3(0,size.y/2,0)
	car.rotation.y=actor.rotation.y+PI
	var distance: float=(actor.global_position-old_pos).dot(-actor.transform.basis.z)
	var spin:=float(car.get_meta("wheel_spin",0.0))+distance/maxf(0.1,float(car.get_meta("wheel_radius",0.3)))
	set_vehicle_wheels(car,spin,actor.steer)
	update_vehicle_suspension(car,dt)
	var contacted := {}
	var component_normal:=Vector3.ZERO
	var component_contact: bool=false
	var solid_wall:=false
	var body_damage:=0
	var previous_contacts: Dictionary=car.get_meta("impact_contacts",{})
	var contacts: Dictionary={}
	for i in actor.get_slide_collision_count():
		var contact: KinematicCollision3D=actor.get_slide_collision(i)
		var obj=contact.get_collider()
		if not is_instance_valid(obj) or contacted.has(obj.get_instance_id()): continue
		var zombie: bool=mobs.has(obj) and not obj.dead
		var animal: bool=is_instance_valid(wildlife) and wildlife.animals.has(obj) and not obj.dead
		var living:=zombie or animal
		var closing: float=-direction.dot(contact.get_normal())
		if absf(contact.get_normal().y)<0.55 or living:
			var uid: int=obj.get_instance_id()
			var hit_damage:=VEHICLE_CONTACT.impact(closing,VEHICLE_CONTACT.weight(obj,animal,zombie))
			contacts[uid]=bool(previous_contacts.get(uid,false)) or hit_damage>0
			if not previous_contacts.get(uid,false) and not contacted.has(uid): body_damage+=hit_damage
			contacted[uid]=true
		if living and impact_speed>0.05 and impact_speed<RUNOVER_SPEED and impact_direction.dot(contact.get_normal())< -0.25:
			# At walking speed clear the bumper without passing through scenery.
			contacted[obj.get_instance_id()]=true
			obj.move_and_collide(impact_direction*minf(0.16,(impact_speed+1.6)*dt))
		if not living and absf(contact.get_normal().y)<0.5: solid_wall=true
		if obj is StaticBody3D and absf(contact.get_normal().y)<0.5 and impact_direction.dot(contact.get_normal())< -0.25:
			component_contact=true
			component_normal=actor.global_transform.basis.inverse()*contact.get_normal()
		# Only actual vehicle contact, not brushing the floor or a stationary car.
		if impact_speed<RUNOVER_SPEED or impact_direction.dot(contact.get_normal())> -0.25: continue
		contacted[obj.get_instance_id()]=true
		runover(car,obj,id,impact_speed)
	car.set_meta("impact_contacts",contacts)
	if rules.survival_mode and body_damage>0:
		VEHICLE_CONTACT.take_hit(self,car,body_damage)
		if not is_instance_valid(actor.car): return
	if solid_wall: actor.drive_speed*=0.55
	car.set_meta("speed",actor.drive_speed)
	car.set_meta("audio_speed",Vector2(actor.global_position.x-old_pos.x,actor.global_position.z-old_pos.z).length()/maxf(dt,0.001))
	car.set_meta("audio_throttle",throttle)
	var running: bool=vehicle_engine_running(car)
	var transmission: Dictionary=VEHICLE_SURVIVAL.transmission_step(car.get_meta("transmission",{}),distance/maxf(dt,0.001),throttle,running,dt)
	car.set_meta("transmission",transmission)
	if rules.survival_mode:
		var fresh_impact: float=impact_speed if component_contact and not bool(car.get_meta("component_wall_contact",false)) else 0.0
		var components: Dictionary=VEHICLE_SURVIVAL.component_step(car.get_meta("components",{}),distance,throttle,running,dt,fresh_impact,component_normal)
		car.set_meta("components",components)
		car.set_meta("component_wall_contact",component_contact)
		if running and not vehicle_engine_running(car):
			car.set_meta("engine_started",false)
			car.set_meta("transmission",VEHICLE_SURVIVAL.transmission_reset())
			if actor==player: message("Motor avariado. Estacione e repare o veículo.")

func runover(car: Node3D, target: Node3D, driver_id: String, speed_value: float) -> void:
	if client_mode or speed_value<RUNOVER_SPEED or rules.living(driver_id).is_empty(): return
	if not is_instance_valid(target) or target.is_queued_for_deletion(): return
	if mobs.has(target):
		if target.dead: return
		if target.boss:
			var until := float(car.get_meta("boss_impact_until",0.0))
			if rules.time<until: return
			car.set_meta("boss_impact_until",rules.time+0.8)
			target.hit(50,driver_id)
		else: target.hit(target.hp,driver_id)
	elif is_instance_valid(wildlife) and wildlife.animals.has(target) and not target.dead:
		target.receive_damage(target.hp,player)
	elif target==player or remote_players.values().has(target):
		var victim: String = "local" if target==player else str(target.get("player_id"))
		if victim==driver_id or is_instance_valid(target.get("car")): return
		var state: Dictionary=rules.living(victim)
		if not state.is_empty(): hurt_competitor(victim,int(state.hp),driver_id)

func release_vehicle(actor, find_exit: bool) -> bool:
	if not is_instance_valid(actor) or not is_instance_valid(actor.car): return false
	var car: Node3D=actor.car
	var parked: StaticBody3D=car.get_meta("parked_body")
	if find_exit:
		var exit_found:=false
		var size: Vector3=car.get_meta("size")
		var side:=size.x/2+0.95
		var end:=size.z/2+0.95
		for offset in [Vector3(side,0,0),Vector3(-side,0,0),Vector3(0,0,end),Vector3(0,0,-end)]:
			var candidate: Vector3=car.global_position+Vector3(0,1.0,0)+actor.transform.basis*offset
			candidate.y=maxf(candidate.y,surface_height_at(candidate.x,candidate.z)+1.0)
			var query:=PhysicsShapeQueryParameters3D.new()
			query.shape=walking_shape
			query.transform=Transform3D(Basis.IDENTITY,candidate)
			query.exclude=[actor.get_rid()]
			query.collision_mask=15
			if get_world_3d().direct_space_state.intersect_shape(query,1).is_empty():
				actor.global_position=candidate
				exit_found=true
				break
		if not exit_found: return false
	car.set_meta("driver","")
	car.set_meta("speed",0.0)
	car.set_meta("audio_speed",0.0)
	car.set_meta("audio_throttle",0.0)
	car.set_meta("transmission",VEHICLE_SURVIVAL.transmission_reset())
	car.set_meta("component_wall_contact",false)
	car.set_meta("engine_started",false)
	set_vehicle_wheels(car,float(car.get_meta("wheel_spin",0.0)),0.0)
	update_vehicle_suspension(car,0.0,true)
	parked.set_deferred("collision_layer",1)
	var body: CollisionShape3D=actor.get_node("BodyCollision")
	body.set_deferred("transform",Transform3D.IDENTITY)
	body.set_deferred("shape",walking_shape)
	actor.car=null
	actor.floor_snap_length=0.45
	actor.floor_constant_speed=false
	actor.velocity=Vector3.ZERO
	actor.drive_speed=0.0
	actor.steer=0.0
	actor.vehicle_transition=true
	if actor==player:
		actor.reset_driving_camera()
		refresh()
	else:
		actor.yaw=actor.rotation.y
		actor.firing=false
		actor.jump=false
		actor.show()
	return true

func release_car(find_exit: bool) -> bool:
	return release_vehicle(player,find_exit)

func toggle_vehicle(actor, id: String) -> String:
	if not is_instance_valid(actor) or rules.living(id).is_empty(): return "Jogador indisponível"
	if actor==player and actor.crawling: return "Levante-se antes de entrar no veículo"
	if is_instance_valid(actor.car):
		return "Você saiu do carro" if release_vehicle(actor,true) else "Sem espaço para sair do carro"
	var chosen: Node3D
	if actor==player and rules.survival_mode:
		chosen=aimed_vehicle(4.0)
	else:
		var best:=4.0
		for c in cars:
			if not is_instance_valid(c): continue
			var distance: float=actor.global_position.distance_to(c.global_position)
			if distance<best:
				best=distance
				chosen=c
	if not is_instance_valid(chosen): return "Mire em um carro ao alcance" if actor==player and rules.survival_mode else "Aproxime-se de um carro"
	if not str(chosen.get_meta("driver","")).is_empty(): return "Carro ocupado"
	if chosen.get_meta("burned",false): return "Carcaça • Recupere a carga e desmonte o veículo."
	if int(chosen.get_meta("integrity",100))<=0: return "Veículo quebrado • Shift + botão direito para reparar."
	if int(chosen.get_meta("rolled",0))!=0:
		return "Veículo desvirado" if VEHICLE_CONTACT.roll(self,chosen,0) else "Afaste-se e libere espaço para desvirar"
	if VEHICLE_CONTACT.submerged(chosen,TERRAIN.WATER_Y): return "Motor submerso"
	var parked: StaticBody3D=chosen.get_meta("parked_body")
	var size: Vector3=chosen.get_meta("size")
	var driving_shape:=BoxShape3D.new()
	driving_shape.size=size
	var query:=PhysicsShapeQueryParameters3D.new()
	query.shape=driving_shape
	var pose := vehicle_contact(chosen,chosen.global_position,chosen.rotation.y)
	var tilt: Basis=pose.tilt
	var rotation_basis := Basis(Vector3.UP,chosen.rotation.y)*tilt
	var base := chosen.global_position
	# Check the inclined box itself, including the center of the crest.
	for x in [-0.5,0.0,0.5]:
		for z in [-0.5,0.0,0.5]:
			var offset: Vector3=rotation_basis*Vector3(x*size.x,0,z*size.z)
			base.y=maxf(base.y,surface_height_at(base.x+offset.x,base.z+offset.z)-offset.y)
	base.y+=0.06
	var entry_position := base+Vector3.UP*size.y*0.5
	query.transform=Transform3D(rotation_basis,base+rotation_basis.y*size.y*0.5)
	query.exclude=[actor.get_rid(),parked.get_rid()]
	query.collision_mask=15
	if not get_world_3d().direct_space_state.intersect_shape(query,1).is_empty(): return "Carro bloqueado"
	# Reserve before deferred collision changes, including simultaneous requests.
	if actor==player and actor.crouching: actor.reset_crouch()
	chosen.set_meta("driver",id)
	chosen.set_meta("impact_contacts",{})
	chosen.set_meta("audio_speed",0.0)
	chosen.set_meta("audio_throttle",0.0)
	var condition: Dictionary=chosen.get_meta("components",{})
	var started_engine: bool=not rules.survival_mode or VEHICLE_SURVIVAL.can_start(condition,float(chosen.get_meta("fuel",0.0)))
	chosen.set_meta("engine_started",started_engine)
	chosen.set_meta("transmission",VEHICLE_SURVIVAL.transmission_step({},0.0,0.0,started_engine,0.0))
	chosen.set_meta("component_wall_contact",false)
	if rules.survival_mode and started_engine:
		chosen.set_meta("components",VEHICLE_SURVIVAL.component_start(condition))
	parked.set_deferred("collision_layer",0)
	var body: CollisionShape3D=actor.get_node("BodyCollision")
	body.set_deferred("shape",driving_shape)
	body.set_deferred("transform",VEHICLE_GROUND.driver_shape(tilt,size.y))
	actor.car=chosen
	actor.floor_snap_length=0.85
	actor.floor_constant_speed=true
	actor.vehicle_transition=true
	actor.rotation.y=chosen.rotation.y-PI
	actor.global_position=entry_position
	actor.velocity=Vector3.ZERO
	actor.drive_speed=0.0
	actor.steer=0.0
	if actor==player:
		actor.drive_camera_snap=true
		actor.camera.rotation.x=0.0
		interaction_highlight.clear()
		interaction_hint.text=""
		sync_hint_panel()
		refresh()
	else:
		actor.yaw=actor.rotation.y
		actor.firing=false
		actor.hide()
	if rules.survival_mode and not started_engine:
		var fault: String=VEHICLE_SURVIVAL.driving_warning(condition,float(chosen.get_meta("fuel",0.0)),false)
		return (fault if not fault.is_empty() else "Sem combustível")+" | Botão direito: sair"
	return "WASD dirige | C câmera | Botão direito sai" if rules.survival_mode else "WASD dirige | Botão direito sai"

# E is resolved on the physics tick using the same occlusion-aware aim query as hints.
func submit_interaction(alternate: bool=false) -> void:
	if gameplay_ui_open() or not is_instance_valid(player) or player.build_mode or furniture_placement_active(): return
	if Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED: return
	if client_mode:
		if network.client_ready: network.request_action.rpc_id(1,"vehicle")
		return
	interaction_requested=2 if alternate else 1

func interact_local(alternate: bool=false) -> void:
	if not is_instance_valid(player) or gameplay_ui_open() or player.build_mode or furniture_placement_active(): return
	if rules.living("local").is_empty() or Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED: return
	if execute_contextual_interaction(alternate):
		player.right_interaction_consumed=true
		player.suppress_support_until_release=true

# Returns true only when the click is reserved for an interaction.
# Empty aim leaves ADS / support-hand actions available.
func execute_contextual_interaction(alternate: bool=false) -> bool:
	if fixture_search_active():
		cancel_fixture_search("Busca interrompida.")
		return true
	if player.crawling: return false
	if resting():
		survival.stop_rest("Descanso encerrado.")
		return true
	if is_instance_valid(player.car):
		toggle_car()
		return true
	if not rules.survival_mode or not is_instance_valid(survival): return false
	if survival.medical_active(): return true
	if survival.homestead.bite>0.0 or survival.homestead.fishing>0.0:
		survival.homestead.start_fishing()
		return true
	var selected_item: String=RULES.CARRY.selected_stack_kind(rules.living("local"))
	if selected_item.begins_with("furniture_") and not alternate and not player.swimming and not player.aquatic.underwater:
		survival.furniture.begin_placement(selected_item.trim_prefix("furniture_"),true)
		return true
	var target := local_interaction_target()
	var kind: String=str(target.get("kind","none"))
	if kind=="milk_cow" and is_instance_valid(wildlife):
		var food: String=RULES.CARRY.selected_stack_kind(rules.living("local"))
		if alternate or food in ["greens","carrot","tomato"] or str(target.node.get("model_id"))=="Bull":
			message(str(wildlife.call("feed_or_guide",target.node)))
		else:
			message(str(wildlife.call("milk_cow",target.node)))
		refresh()
		return true
	if kind=="zombie_corpse":
		message(harvest_zombie_cloth(target.node))
		refresh()
		return true
	if kind=="animal_corpse" and is_instance_valid(wildlife):
		message(str(wildlife.call("harvest_corpse",target.node)))
		refresh()
		return true
	if kind=="loot":
		message(collect_loot(player,"local"))
		refresh()
		return true
	if kind=="site_note":
		var reading: String=survival.settlement.read_note(target.node)
		if not reading.is_empty(): message(reading,7.5)
		return true
	if kind=="site_fixture":
		if target.node.has_meta("house_key"):
			message(survival.settlement.salvage.hint(target.node,target.close))
		else:
			message("Nada para recolher neste móvel." if target.get("close",false) else "Aproxime-se do móvel.")
		return true
	if kind=="vehicle":
		if alternate: survival.furniture.open_vehicle()
		else: toggle_car()
		return true
	if kind=="site_door":
		if float(target.distance)>BUILD.MAINTENANCE_REACH: message("Aproxime-se: "+str(target.node.label))
		else:
			message(target.node.toggle())
			refresh()
		return true
	if kind=="furniture":
		if float(target.distance)>5.0:
			message("Aproxime-se do móvel")
		else:
			survival.furniture.interact_existing(survival.furniture.aimed_index(target.hit),alternate)
		return true
	var piece: Node3D
	if kind=="piece":
		piece=target.node
	elif kind in ["none","world"]:
		var origin: Vector3=player.camera.global_position
		var direction: Vector3=-player.camera.global_transform.basis.z
		piece=near_open_gate(player,origin,direction,float(target.get("distance",BUILD.MAINTENANCE_REACH)))
	if is_instance_valid(piece) and alternate and piece.builder_id=="local" and is_instance_valid(structure_menu):
		if float(target.get("distance",BUILD.MAINTENANCE_REACH))>BUILD.MAINTENANCE_REACH or not structure_menu.open(piece): message("Aproxime-se da estrutura")
		return true
	if is_instance_valid(piece) and (piece.kind==6 or BUILD.is_door(int(piece.kind))):
		if kind=="piece" and float(target.distance)>BUILD.MAINTENANCE_REACH:
			message("Aproxime-se da porta")
		else:
			message(maintain_piece(player,"local",piece,"edit_piece"))
			refresh()
		return true
	if kind=="piece" and is_instance_valid(piece) and piece.builder_id=="local" and not player.swimming and not player.aquatic.underwater and RULES.CARRY.selected_stack_kind(rules.living("local"))!="food" and is_instance_valid(structure_menu):
		if float(target.distance)>BUILD.MAINTENANCE_REACH or not structure_menu.open(piece): message("Aproxime-se da estrutura")
		return true
	# Actual aimed doors, furniture and loot take precedence. Empty aim or
	# ordinary terrain uses the item in the active hand, not an arbitrary stack.
	if not player.swimming and not player.aquatic.underwater:
		if MEDICAL.ITEMS.has(selected_item) and not alternate:
			survival.begin_medical(selected_item)
			return true
		if alternate and can_drink_at_aim(target):
			if RULES.CARRY.try_change(rules.living("local"),{"water":1}):
				message("+ 1 porção de água não tratada")
				if is_instance_valid(inventory): inventory.apply_selected()
			else: message("Sem espaço para a água")
			refresh()
			return true
		if selected_item in ["water","clean_water"]:
			survival.drink_stored_water(selected_item)
			refresh()
			return true
		if selected_item in ILLNESS.RAW_FOOD:
			if not alternate and not is_instance_valid(player.consumption_node): survival.eat_raw(selected_item)
			refresh()
			return true
		if RULES.CARRY.selected_stack_kind(rules.living("local"))=="food":
			if not is_instance_valid(player.consumption_node): action("eat",true)
			return true
		if can_drink_at_aim(target):
			if survival.thirst>=100.0: message("Sede já satisfeita")
			else: survival.drink(true)
			refresh()
			return true
	var plot: Dictionary=survival.nearest_plot()
	if not plot.is_empty():
		survival.farm()
		return true
	return false

func toggle_car() -> void:
	if player.crawling: return
	message(toggle_vehicle(player,"local"))
func _physics_process(dt: float) -> void:
	if not started or not is_instance_valid(player): return
	update_rain(dt)
	if is_instance_valid(ambient_audio):
		ambient_audio.update_steps(player.global_position,int(player.pose_epoch),player.is_on_floor() and not player.swimming,is_instance_valid(player.car),player.sprinting,false,player.posture(),footstep_surface)
	if client_mode:
		update_viewmodel(dt)
		update_minimap(dt)
		update_feedback(dt)
		update_interaction_hint(dt)
		update_build_preview()
		sync_hint_panel()
		return
	if rules.survival_mode: VEHICLE_CONTACT.step(self,dt)
	safe=maxf(0,safe-dt)
	if is_instance_valid(survival):
		survival.tick(dt)
		tick_regrowth(dt)
	if loot_requested:
		loot_requested=false
		message(collect_loot(player,"local"))
		refresh()
	tick_fixture_search(dt,Input.mouse_mode==Input.MOUSE_MODE_CAPTURED)
	if loot_results_open(): loot_menu.tick()
	for piece in build_pieces:
		if is_instance_valid(piece) and not piece.is_queued_for_deletion() and piece.door_moving: piece.tick_door(dt)
	if is_instance_valid(survival): survival.settlement.tick_doors(dt)
	update_interior_shelter(dt)
	if navigation_dirty: rebuild_navigation()
	cover_exclusion_clock+=dt
	if cover_exclusion_clock>=0.5:
		cover_exclusion_clock=0.0
		refresh_cover_exclusion()
	if interaction_requested!=0:
		var alternate: bool=interaction_requested==2
		interaction_requested=0
		interact_local(alternate)
	if car_requested:
		car_requested=false
		toggle_car()
	if not build_request.is_empty():
		var request := build_request.duplicate()
		build_request.clear()
		if request.size()>5 and request[5]:
			message(COTTAGE.build(self,request[0],request[2],request[4]))
		else:
			message(place_selected_piece(request))
		refresh()
	if not renovation_request.is_empty():
		var request: Array=renovation_request.duplicate()
		renovation_request.clear()
		if is_instance_valid(request[0]): message(maintain_piece(player,"local",request[0],str(request[1])))
		else: message("Peça indisponível")
		refresh()
	if is_instance_valid(structure_menu) and structure_menu.opened: structure_menu.tick(dt)
	if not maintenance_request.is_empty():
		var command := maintenance_request
		maintenance_request=""
		message(maintain_aimed_piece(player,"local",command))
		refresh()
	if not distraction_requested.is_empty():
		var throw_key: String=distraction_requested
		distraction_requested=""
		if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED: try_throw_stone(throw_key)
	tick_distractions(dt)
	tick_machine_noise(dt)
	flush_environment_noise()
	tick_acc+=dt
	if tick_acc>=0.05:
		tick_vehicle_leaks(tick_acc)
		rules.tick(tick_acc)
		expire_loot()
		expire_zombie_corpses()
		tick_acc=0
		refresh()
	for i in range(pending.size()-1,-1,-1):
		pending[i].time-=dt
		if pending[i].time<=0:
			var location := zombie_spawn_position()
			if location == Vector3.INF:
				pending[i].time=5.0
				continue
			pending.remove_at(i)
			spawn_mob(location,false,choose_zombie_type())
	update_feedback(dt)
	if not network.dedicated:
		update_viewmodel(dt)
		update_minimap(dt)
		update_interaction_hint(dt)
		update_build_preview()
		if furniture_placement_active(): survival.furniture.update_placement()
		if is_instance_valid(build_menu) and rules.survival_mode: build_menu.tools.tick(dt)
		sync_hint_panel()

func sync_hint_panel() -> void:
	if not is_instance_valid(interaction_panel): return
	var value: String=interaction_hint.text
	if value!=last_hint_text:
		last_hint_text=value
		interaction_panel.reset_size()
	interaction_panel.visible=not value.strip_edges().is_empty() and not (is_instance_valid(build_menu) and build_menu.tools.visible)

# One camera ray decides which local survival object owns the interaction.
# Crates have no physical collision: compare their virtual bounds with the first solid hit.
func local_interaction_target(reach: float=6.0) -> Dictionary:
	if not is_instance_valid(player) or is_instance_valid(player.car): return {}
	var origin: Vector3=player.camera.global_position
	var direction: Vector3=-player.camera.global_transform.basis.z
	var q := PhysicsRayQueryParameters3D.create(origin,origin+direction*reach,15,[player.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var best: float=reach if hit.is_empty() else origin.distance_to(hit.position)
	var loot: Node3D
	for crate in loot_crates:
		if not is_instance_valid(crate) or crate.is_queued_for_deletion(): continue
		if float(crate.get_meta("expiry"))>0 and rules.time>=float(crate.get_meta("expiry")): continue
		if is_instance_valid(SITE_SUPPLIES.linked_body(crate)): continue
		if player.global_position.distance_to(crate.global_position+Vector3.UP*(0.16 if loose_drop(crate) else 0.32))>LOOT.REACH: continue
		var pickup: AABB=INTERACTION.pickup_bounds(loose_drop(crate))
		var bounds := AABB(crate.global_position+pickup.position,pickup.size)
		var distance := INTERACTION.segment_distance(bounds,origin,direction,reach)
		if distance<best:
			best=distance
			loot=crate
	var aimed_zombie: Node3D
	for corpse_node in zombie_corpses():
		if rules.time>=float(corpse_node.get_meta("corpse_expiry")): continue
		if int(corpse_node.get_meta("corpse_cloth",0))<=0: continue
		if player.global_position.distance_to(corpse_node.global_position)>LOOT.REACH: continue
		var corpse_bounds := AABB(corpse_node.global_position+Vector3(-0.85,-0.90,-0.85),Vector3(1.7,0.75,1.7))
		var corpse_distance: float=INTERACTION.segment_distance(corpse_bounds,origin,direction,reach)
		if corpse_distance<best:
			best=corpse_distance
			aimed_zombie=corpse_node
	var note: Dictionary={}
	if rules.survival_mode and is_instance_valid(survival):
		note=SITE_NOTES.aimed(survival.settlement.notes,origin,direction,player.global_position,best,INTERACTION.segment_distance)
		if not note.is_empty(): best=float(note.distance)
	if is_instance_valid(wildlife):
		var corpse: Dictionary=wildlife.call("aimed_corpse",origin,direction,reach,best)
		if not corpse.is_empty(): return corpse
	if not note.is_empty(): return note
	if is_instance_valid(aimed_zombie): return {"kind":"zombie_corpse","node":aimed_zombie,"distance":best,"hit":{}}
	if is_instance_valid(loot): return {"kind":"loot","node":loot,"distance":best,"hit":{}}
	if hit.is_empty(): return {"kind":"none","distance":reach,"hit":{}}
	var body: Node3D=hit.collider
	if rules.survival_mode and body.has_meta("site_fixture_label"):
		var close: bool=player.global_position.distance_to(hit.position)<=LOOT.REACH
		var cache: Node3D=SITE_SUPPLIES.linked_cache(body,loot_crates)
		if close and is_instance_valid(cache):
			return {"kind":"loot","node":cache,"distance":best,"hit":hit,"highlight":body}
		return {"kind":"site_fixture","node":body,"distance":best,"hit":hit,"close":close}
	if body.is_in_group("wildlife") and not bool(body.get("dead")) and not bool(body.get("infected")) and not bool(body.get("juvenile")) and str(body.get("model_id")) in ["Cow","Bull"]:
		return {"kind":"milk_cow","node":body,"distance":best,"hit":hit}
	if body in build_pieces: return {"kind":"piece","node":body,"distance":best,"hit":hit}
	if body.has_meta("furniture_index"): return {"kind":"furniture","node":body,"distance":best,"hit":hit}
	if body.has_meta("site_door"): return {"kind":"site_door","node":body.get_meta("site_door"),"distance":best,"hit":hit}
	var parent := body.get_parent()
	if parent in cars and parent.get_meta("parked_body",null)==body:
		return {"kind":"vehicle","node":parent,"distance":best,"hit":hit}
	return {"kind":"world","node":body,"distance":best,"hit":hit}

func aimed_vehicle(reach: float) -> Node3D:
	var target := local_interaction_target(reach)
	if target.get("kind")!="vehicle": return null
	var car: Node3D=target.node
	return car if player.global_position.distance_to(car.global_position)<reach else null

func update_interaction_hint(dt: float) -> void:
	# Clear immediately on mode changes, even between hint ray updates.
	if player.build_mode or furniture_placement_active() or gameplay_ui_open() or rules.living("local").is_empty() or is_instance_valid(player.car) or Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:
		interaction_highlight.clear()
		interaction_hint.text=""
		sync_hint_panel()
		hint_acc=0.10
		return
	hint_acc+=dt
	if hint_acc<0.10: return
	hint_acc=0.0
	highlight_candidate=null
	refresh_interaction_hint()
	interaction_highlight.focus(highlight_candidate if rules.survival_mode else null)
	sync_hint_panel()

func refresh_interaction_hint() -> void:
	interaction_hint.text=""
	if fixture_search_active():
		if is_instance_valid(search_fixture): highlight_candidate=search_fixture
		interaction_hint.text="Vasculhando %d%% | T / Esc: cancelar" % roundi(fixture_search_progress()*100.0)
		return
	if player.crawling: return
	if resting():
		interaction_hint.text=survival.rest_detail()
		return
	if is_instance_valid(survival) and survival.medical_active():
		interaction_hint.text=survival.medical_detail()
		return
	var origin: Vector3=player.camera.global_position
	var direction: Vector3=-player.camera.global_transform.basis.z
	var target: Dictionary = local_interaction_target() if rules.survival_mode else {}
	var hit: Dictionary=target.get("hit",{})
	var nearby: Node3D=target.get("node") if target.get("kind")=="loot" else (nearest_loot(player) if not rules.survival_mode else null)
	if is_instance_valid(survival) and (survival.homestead.bite>0.0 or survival.homestead.fishing>0.0):
		interaction_hint.text=survival.hint()
		return
	if rules.survival_mode and not player.swimming and not player.aquatic.underwater and not is_instance_valid(player.car):
		var item: String=RULES.CARRY.selected_stack_kind(rules.living("local"))
		if item.begins_with("furniture_"):
			interaction_hint.text=LOOT.describe({item:1})+" | Botão direito: posicionar"
			return
	if target.get("kind")=="milk_cow" and is_instance_valid(wildlife):
		interaction_hint.text=str(wildlife.call("care_hint",target.node))
		return
	if target.get("kind")=="zombie_corpse":
		highlight_candidate=target.node
		interaction_hint.text="Cadáver de zumbi\nBotão direito • Recuperar roupas | %d tecido" % int(target.node.get_meta("corpse_cloth",0))
		return
	if target.get("kind")=="animal_corpse" and is_instance_valid(wildlife):
		interaction_hint.text=str(wildlife.call("corpse_hint",target.node))
		return
	if is_instance_valid(nearby):
		var fixture: StaticBody3D=SITE_SUPPLIES.linked_body(nearby)
		highlight_candidate=fixture if is_instance_valid(fixture) else nearby
		var heading: String="Item no chão" if loose_drop(nearby) else "Suprimentos"
		if nearby.has_meta("exploration_event_id"): heading="Esconderijo"
		if is_instance_valid(survival) and nearby.has_meta("site_id"):
			var index: int=int(nearby.get_meta("site_id"))
			if index>=0 and index<survival.SETTLEMENT.SITE_NAMES.size():
				heading=str(survival.SETTLEMENT.SITE_NAMES[index])
				if is_instance_valid(fixture): heading+=" • "+str(fixture.get_meta("site_fixture_label"))
				elif nearby.has_meta(SITE_SUPPLIES.META): heading+=" • "+SITE_SUPPLIES.label(str(nearby.get_meta(SITE_SUPPLIES.META)))
		interaction_hint.text=heading+"\n"+("Botão direito ou T • Vasculhar" if is_instance_valid(fixture) else "Botão direito • Recolher | "+LOOT.describe(nearby.get_meta("loot")))
		if is_instance_valid(survival) and nearby.has_meta("site_id"):
			var site_id: int=int(nearby.get_meta("site_id"))
			var keys: Array[String]=survival.site_blueprints(site_id)
			var caches: int=SITE_SUPPLIES.count_remaining(loot_crates,site_id)
			if caches>1: interaction_hint.text+=" | %d esconderijos restantes no local" % caches
			if not keys.is_empty() and site_id not in survival.recovered_sites: interaction_hint.text+=" | Projeto ao concluir o local"
		return
	if target.get("kind")=="site_note":
		var note: Node3D=target.node
		highlight_candidate=note
		var known: bool=int(note.get_meta("note_id",-1)) in survival.settlement.read_notes
		interaction_hint.text=str(note.get_meta("note_title","Bilhete"))+" | Botão direito: "+("reler" if known else "ler")
		return
	if target.get("kind")=="site_fixture":
		var body: Node3D=target.node
		if body.has_meta("house_key"):
			highlight_candidate=body
			interaction_hint.text=survival.settlement.salvage.hint(body,target.close)
			return
		interaction_hint.text=str(body.get_meta("site_fixture_label"))+" | "+("Vazio" if target.get("close",false) and not is_instance_valid(SITE_SUPPLIES.linked_cache(body,loot_crates)) else "Aproxime-se para vasculhar")
		return
	if target.get("kind")=="vehicle":
		var car: Node3D=target.node
		var distance: float=player.global_position.distance_to(car.global_position)
		if distance<4.5 and float(target.distance)<4.5:
			highlight_candidate=car
			interaction_hint.text="Veículo %d%% • Tanque %d%%\n" % [car.get_meta("integrity",100),ceili(float(car.get_meta("fuel",0.0)))]+("Botão direito: entrar | " if distance<4.0 and float(target.distance)<4.0 else "")+"Shift+botão direito: carga / manutenção"
			if car.get_meta("burned",false): interaction_hint.text="Carcaça • Shift+botão direito para acessar a carga"
			elif int(car.get_meta("integrity",100))==0: interaction_hint.text="Veículo quebrado • Shift+botão direito para reparar"
			if int(car.get_meta("rolled",0))!=0: interaction_hint.text="Veículo tombado • Botão direito para desvirar"
			var fault: String=VEHICLE_SURVIVAL.driving_warning(car.get_meta("components",{}),float(car.get_meta("fuel",0.0)),false)
			if not fault.is_empty(): interaction_hint.text+="\n"+fault
			if is_instance_valid(vehicle_rest_bed(car)): interaction_hint.text+="\nF3: dormir ou descansar na cama instalada"
			if float(target.distance)<=3.5 and player.tool_mode:
				interaction_hint.text+="\nDesmontar com picareta de pedra ou melhor (%d golpes) • Sucata para a fornalha" % int(car.get_meta("salvage_left",1))
		return
	if target.get("kind")=="site_door":
		if float(target.distance)<=BUILD.MAINTENANCE_REACH:
			highlight_candidate=target.node
			if target.node.moving:
				interaction_hint.text=str(target.node.label)+" | "+("Movimento bloqueado" if target.node.blocked else ("Abrindo..." if target.node.target_amount>0.5 else "Fechando..."))
			else:
				interaction_hint.text=str(target.node.label)+" | Botão direito: "+("fechar" if target.node.open else "abrir")
			if target.node.hp<target.node.MAX_HP: interaction_hint.text+=" • Integridade %d%%" % ceili(float(target.node.hp)*100.0/float(target.node.MAX_HP))
		return
	if target.get("kind")=="furniture" and is_instance_valid(survival):
		interaction_hint.text=survival.furniture.interaction_hint(hit) if float(target.distance)<=5.0 else "Aproxime-se do movel"
		if not interaction_hint.text.is_empty() and not interaction_hint.text.begins_with("Aproxime-se"):
			var index: int=survival.furniture.aimed_index(hit)
			if index>=0 and index<survival.furniture.pieces.size():
				var furniture: Dictionary=survival.furniture.pieces[index]
				if furniture.kind!="chest" or player.global_position.distance_to(furniture.at)<=5.5:
					highlight_candidate=furniture.node
		return
	if not rules.survival_mode:
		var q := PhysicsRayQueryParameters3D.create(origin,origin+direction*BUILD.MAINTENANCE_REACH,15,[player.get_rid()])
		hit=get_world_3d().direct_space_state.intersect_ray(q)
	var aimed: Node3D=hit.get("collider") if not hit.is_empty() and origin.distance_to(hit.position)<=BUILD.MAINTENANCE_REACH else null
	if not is_instance_valid(aimed) or aimed not in build_pieces: aimed=near_open_gate(player,origin,direction,float(target.get("distance",BUILD.MAINTENANCE_REACH)))
	if is_instance_valid(aimed) and aimed in build_pieces:
		var piece = aimed
		if maintenance_distance(player,piece)<=BUILD.MAINTENANCE_REACH: highlight_candidate=piece
		interaction_hint.text="%s | %d/%d HP" % [BUILD.display_name(piece.kind,piece.level)+" de "+BUILD.MATERIAL_NAMES[piece.material_kind].to_lower(),piece.hp,BUILD.max_health(piece.kind,piece.material_kind)]
		if STABILITY.overhead(piece.kind,piece.level):
			interaction_hint.text+="\n"+STABILITY.summary(STABILITY.rating(self,piece.cell,piece.kind,piece.turn,piece.builder_id,piece.level,piece.base_y))
		if piece.kind==8: interaction_hint.text+=" | ENERGIZADA" if piece.powered else " | SEM ENERGIA"
		if piece.builder_id=="local":
			var cost: int = BUILD.repair_cost(piece.kind,piece.hp,piece.material_kind)
			if cost>0:
				interaction_hint.text+=" | Reparar em B → Reformar"
				if not creative_mode: interaction_hint.text+=" (%d %s)" % [cost,BUILD.repair_label(piece.kind,piece.material_kind)]
			if (piece.kind==6 or BUILD.is_door(piece.kind)):
				if piece.door_moving: interaction_hint.text+=" | Porta bloqueada: libere o arco" if piece.door_blocked else " | Porta em movimento"
				elif piece.locked: interaction_hint.text+=" | TRANCADA | B → Reformar"
				elif piece.gate_open: interaction_hint.text+=" | Botão direito fechar"
				else: interaction_hint.text+=" | Botão direito abrir"
			if is_instance_valid(structure_menu):
				interaction_hint.text+="\nShift + botão direito: reformar" if (piece.kind==6 or BUILD.is_door(piece.kind) or RULES.CARRY.selected_stack_kind(rules.living("local"))=="food") else "\nBotão direito: reformar"
		else: interaction_hint.text+=" | Estrutura de outro jogador"
		return
	if rules.survival_mode and not player.swimming and not player.aquatic.underwater:
		var held_kind: String=RULES.CARRY.selected_stack_kind(rules.living("local"))
		if MEDICAL.ITEMS.has(held_kind):
			interaction_hint.text=str(MEDICAL.ITEMS[held_kind].name)+" • Botão direito: tratar ferimentos"
			return
		if held_kind in ["water","clean_water"]:
			interaction_hint.text="Água potável • Botão direito: beber" if held_kind=="clean_water" else "Água não tratada • Botão direito: beber (risco) | Ferva na fogueira"
			if can_drink_at_aim(target): interaction_hint.text+=" | Shift + botão direito: coletar"
			return
		if RULES.CARRY.selected_stack_kind(rules.living("local"))=="food":
			interaction_hint.text="Comida equipada • Botão direito: comer"
			return
		if RULES.CARRY.selected_stack_kind(rules.living("local")) in ILLNESS.RAW_FOOD:
			interaction_hint.text="Alimento cru • Botão direito: comer (risco de intoxicação) | Cozinhe na fogueira"
			return
		if can_drink_at_aim(target):
			interaction_hint.text="Água não tratada • Botão direito: beber (risco) | Shift + botão direito: coletar"
			return
	if is_instance_valid(survival):
		var tip: String=survival.hint()
		if not tip.is_empty():
			interaction_hint.text=tip
			return
	if not hit.is_empty() and origin.distance_to(hit.position)>3.5: return
	if not hit.is_empty() and hit.collider.has_meta("resource_key") and rules.survival_mode:
		var key := str(hit.collider.get_meta("resource_key"))
		if not resource_nodes.has(key): return
		var left := resource_left(key)
		if left>0: highlight_candidate=resource_nodes[key].node
		var kind := str(resource_nodes[key].kind)
		var label := "Madeira" if kind=="wood" else ("Pedra" if kind=="stone" else ("Carvao" if kind=="coal" else ("Cobre bruto" if kind=="copper" else "Minerio bruto")))
		var amount: int = rules.wood_amount("local") if kind=="wood" else (rules.stone_amount("local") if kind=="stone" else rules.mining_amount("local"))
		var resource_title: String="%s • %d restantes" % [label,left]
		if not player.tool_mode or not rules.tool_matches("local",kind):
			var support: Dictionary=HAND_SLOTS.support_item(rules.living("local"))
			var support_kind: String=str(support.get("kind",""))
			var matching: bool=can_attack_support() and (support_kind.begins_with("axe_") if kind=="wood" else support_kind.begins_with("pick_"))
			interaction_hint.text=resource_title+"\n"+("Botão direito: ferramenta de apoio" if matching else ("Machado necessário" if kind=="wood" else "Picareta necessária"))
		elif kind in ["ore","coal","copper"] and rules.effective_tool_tier("local")==0:
			interaction_hint.text=resource_title+"\nRequer picareta de pedra (E > Receitas)"
		elif player.tool_mode:
			interaction_hint.text=resource_title+"\nClique • coletar até %d" % mini(left,amount)
		else: interaction_hint.text="1: equipar ferramenta | %s" % label
		return
	if not hit.is_empty() and hit.collider.has_meta("wood_source"):
		interaction_hint.text="CLIQUE • +%d madeira" % rules.wood_amount("local") if player.tool_mode and rules.tool_matches("local","wood") else "Machado necessário"
		return
	if not hit.is_empty() and hit.collider.has_meta("stone_source"):
		interaction_hint.text="CLIQUE • +%d pedra" % rules.stone_amount("local") if player.tool_mode and rules.tool_matches("local","stone") else "Picareta necessária"
		return
	if not hit.is_empty() and hit.collider.has_meta("iron_node"):
		interaction_hint.text=("CLIQUE • +%d pedra | ferramenta de pedra libera ferro" % rules.stone_amount("local") if rules.effective_tool_tier("local")==0 else "CLIQUE • +%d ferro" % rules.mining_amount("local")) if player.tool_mode and rules.tool_matches("local","ore") else "Picareta necessária"
		return

# Camera-local environment, so weather, sunlight and the surface world
# are never overwritten by the underwater presentation.
func update_underwater_particles(dt: float) -> void:
	if not is_instance_valid(underwater_particles): return
	if not is_instance_valid(player) or not is_instance_valid(player.camera) or rules.living("local").is_empty():
		if underwater_particles.visible: underwater_particles.reset()
		return
	var eye: Vector3=player.camera.global_position
	var forward: Vector3=-player.camera.global_transform.basis.z
	var effort: float=clampf(player.velocity.length()/3.0,0.0,1.0)
	underwater_particles.step(dt,eye,forward,player.aquatic.underwater and not is_instance_valid(player.car),int(player.pose_epoch),effort)

# Physics owns the aperture probes; rendering reads one cached sample.
# No per-zombie ray fan and no extra active Light3D nodes.
func update_interior_shelter(dt: float) -> void:
	if not rules.survival_mode or not is_instance_valid(survival) or not is_instance_valid(player) or not is_instance_valid(player.camera) or player.aquatic.underwater or is_instance_valid(player.car):
		indoor_shelter=0.0
		indoor_probe_left=0.0
		indoor_probe_at=Vector3.INF
		return
	var eye: Vector3=player.camera.global_position
	indoor_probe_left-=maxf(0.0,dt)
	if indoor_probe_left>0.0 and indoor_probe_epoch==player.pose_epoch and eye.distance_squared_to(indoor_probe_at)<SITE_LIGHTING.PROBE_MOVE*SITE_LIGHTING.PROBE_MOVE: return
	indoor_probe_left=SITE_LIGHTING.PROBE_INTERVAL
	indoor_probe_at=eye
	indoor_probe_epoch=player.pose_epoch
	var room: Dictionary=SITE_LIGHTING.room_at(survival.settlement.sites,survival.settlement.planned_layout,eye)
	var excluded: Array[RID]=[player.get_rid()]
	indoor_shelter=SITE_LIGHTING.sample(room,eye,get_world_3d().direct_space_state,excluded)

func update_interior_view(dt: float) -> void:
	if network.dedicated or not is_instance_valid(player) or not is_instance_valid(player.camera) or not is_instance_valid(daylight_environment): return
	var camera: Camera3D=player.camera
	if player.aquatic.underwater or (is_instance_valid(underwater_environment) and camera.environment==underwater_environment):
		indoor_blend=0.0
		return
	indoor_blend=SITE_LIGHTING.blend(indoor_blend,indoor_shelter,dt)
	if indoor_blend<0.004 and indoor_shelter<=0.0:
		indoor_blend=0.0
		if is_instance_valid(indoor_environment) and camera.environment==indoor_environment:
			camera.environment=prior_indoor_environment
		prior_indoor_environment=null
		return
	if not is_instance_valid(indoor_environment):
		indoor_environment=daylight_environment.duplicate()
	if camera.environment!=indoor_environment:
		prior_indoor_environment=camera.environment
		camera.environment=indoor_environment
	SITE_LIGHTING.apply(indoor_environment,daylight_environment,indoor_blend,ambient_sun_energy)

func update_underwater_view(submerged: bool) -> void:
	if not submerged and is_instance_valid(underwater_particles) and underwater_particles.visible: underwater_particles.reset()
	if not is_instance_valid(player) or not is_instance_valid(player.camera): return
	if is_instance_valid(underwater_overlay): underwater_overlay.visible=submerged
	if not submerged:
		if is_instance_valid(underwater_environment) and player.camera.environment==underwater_environment:
			player.camera.environment=surface_camera_environment
		surface_camera_environment=null
		return
	if not is_instance_valid(daylight_environment): return
	if not is_instance_valid(underwater_environment):
		underwater_environment=daylight_environment.duplicate()
	if player.camera.environment!=underwater_environment:
		surface_camera_environment=player.camera.environment
	var eye: Vector3=player.camera.global_position
	var depth: float=maxf(0.0,TERRAIN.WATER_Y-eye.y)
	var river: float=terrain.river_influence(Vector2(eye.x,eye.z))
	var atmosphere: Dictionary=UNDERWATER_VISIBILITY.sample(depth,river,ambient_sun_energy,weather_state,daylight_environment)
	UNDERWATER_VISIBILITY.apply(underwater_environment,atmosphere)
	if is_instance_valid(underwater_overlay): underwater_overlay.color=atmosphere.overlay
	player.camera.environment=underwater_environment

func update_feedback(dt: float) -> void:
	if damage_flash>0:
		damage_flash=maxf(0,damage_flash-dt)
		damage_overlay.color=Color(0.95,0.08,0.06,damage_flash*0.75)
	if hit_time>0:
		hit_time-=dt
		if hit_time<=0: hit_marker.hide()
		else:
			var tint: Color = hit_marker.modulate
			tint.a=clampf(hit_time/0.09,0.0,1.0)
			hit_marker.modulate=tint
	if notice_time>0:
		notice_time-=dt
		if notice_time<=0: notice.text=""

const FIRST_PERSON_HANDS = preload("res://game/first_person_hands.gd")
const HELD_RESOURCE = preload("res://game/held_resource.gd")
const PACK_ART = preload("res://game/survival_models.gd")

func make_held_tool(parent: Node3D,key: String,tier: int,left: bool=false) -> Vector3:
	var imported:=PACK_ART.tool(parent,key.begins_with("axe_"),clampi(tier,0,3))
	if is_instance_valid(imported):
		imported.rotation_degrees=Vector3(-6,-150 if left else -30,14 if left else -14)
		imported.position=Vector3(0,-0.025,0)
		return imported.position
	# Retain a lightweight fallback for an incomplete project import.
	var tool:=Node3D.new()
	parent.add_child(tool)
	tool.rotation_degrees=Vector3(8,0,-28)
	tool.scale=Vector3.ONE*0.70
	var tool_grip: Vector3=tool.transform*Vector3(0,-0.055,0)
	# Tapered wooden shaft, separate wrap and tool-head collar.
	var shaft := MeshInstance3D.new()
	var shaft_mesh := CylinderMesh.new()
	shaft_mesh.height=0.72
	shaft_mesh.top_radius=0.026
	shaft_mesh.bottom_radius=0.035
	shaft_mesh.radial_segments=8
	shaft.mesh=shaft_mesh
	shaft.material_override=color_mat(Color("906444"))
	tool.add_child(shaft)
	shaft.position=Vector3(0,0.12,0)
	for i in range(5):
		var wrap := MeshInstance3D.new()
		var band := CylinderMesh.new()
		band.top_radius=0.037
		band.bottom_radius=0.037
		band.height=0.028
		band.radial_segments=8
		wrap.mesh=band
		wrap.material_override=color_mat(Color("4a4236"))
		tool.add_child(wrap)
		wrap.position=Vector3(0,-0.14+i*0.030,0)
	var tool_color: Color=[Color("936841"),Color("777d83"),Color("c6cbd0"),Color("7293a7")][clampi(tier,0,3)]
	var head:=MeshInstance3D.new()
	head.name="ToolHead"
	head.mesh=preload("res://game/tool_visual.gd").head_mesh(key.begins_with("axe_"),tier)
	var finish:=StandardMaterial3D.new()
	finish.albedo_color=tool_color
	finish.roughness=0.86 if tier<=1 else 0.48
	finish.metallic=0.0 if tier<=1 else 0.55
	finish.cull_mode=BaseMaterial3D.CULL_DISABLED
	head.material_override=finish
	tool.add_child(head)
	box(tool,Vector3(0,0.36,0),Vector3(0.09,0.15,0.09),Color("49515a"))
	return tool_grip

const HAND_SLOTS = preload("res://game/hand_slots.gd")

# Secondary tool poses are independent of the active viewmodel.
func update_support_hand(dt: float) -> void:
	var own: Dictionary=rules.living("local") if rules.survival_mode and not client_mode else {}
	var active: String=HAND_SLOTS.active_key(own)
	var descriptor: Dictionary=HAND_SLOTS.support_item(own)
	var visible: bool=not fixture_pickup_active() and not fixture_search_active() and not descriptor.is_empty() and HAND_SLOTS.support_allowed(own,active) and not player.swimming and not player.aquatic.underwater and not player.build_mode and not furniture_placement_active() and not is_instance_valid(player.car) and not is_instance_valid(player.consumption_node) and not gameplay_ui_open() and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED
	if not visible:
		player.support_swing_left=0.0
		if is_instance_valid(player.support_rig): player.support_rig.hide()
		return
	var key: String=str(descriptor.key)
	if not is_instance_valid(player.support_rig) or player.support_key!=key:
		if is_instance_valid(player.support_rig):
			player.support_rig.hide()
			player.support_rig.queue_free()
		var rig:=Node3D.new()
		player.camera.add_child(rig)
		player.support_rig=rig
		player.support_key=key
		var grip: Vector3=HELD_RESOURCE.GRIP
		if descriptor.kind=="resource":
			var prop:=HELD_RESOURCE.new()
			rig.add_child(prop)
			prop.configure(str(descriptor.resource))
		else:
			grip=make_held_tool(rig,str(descriptor.kind),int(descriptor.tier),true)
		var hands:=FIRST_PERSON_HANDS.new()
		rig.add_child(hands)
		hands.configure_support(grip)
		rig.position=Vector3(-0.36,-0.37,-0.64)
	var phase: float=player.motion_phase
	var stride: float=player.movement_blend
	var target:=Vector3(-0.36+sin(phase)*0.018*stride,-0.37+cos(phase*2.0)*0.012*stride,-0.64)
	if player.support_swing_key!=key or player.support_swing_epoch!=player.pose_epoch:
		player.support_swing_left=0.0
	var swing: float=sin(PI*clampf(player.support_swing_left/0.42,0.0,1.0))
	player.support_swing_left=maxf(0.0,player.support_swing_left-dt)
	target+=Vector3(0.10,-0.04,-0.19)*swing
	player.support_rig.rotation=Vector3(-0.85,0.10,-0.24)*swing
	player.support_rig.position=player.support_rig.position.lerp(target,1.0-exp(-dt*15.0))
	player.support_rig.show()

func make_fishing_rod(parent: Node3D,tier: int=0) -> Node3D:
	var profile: Dictionary=RULES.CARRY.RODS.profile(tier)
	var rod:=Node3D.new()
	rod.name="FishingRod"
	parent.add_child(rod)
	rod.rotation_degrees=Vector3(-35,0,-12)
	box(rod,Vector3(0,-0.08,0),Vector3(0.065,0.28,0.065),Color("51483b"))
	box(rod,Vector3(0,0.42,0),Vector3(0.033,0.80,0.033),profile.shaft)
	box(rod,Vector3(0,1.00,0),Vector3(0.018,0.38,0.018),profile.tip)
	box(rod,Vector3(0.075,0.05,0),Vector3(0.11,0.12,0.09),profile.reel)
	if tier>0:
		for height in [0.36,0.72,1.05]: box(rod,Vector3(0,float(height),0),Vector3(0.045,0.027,0.045),profile.reel)
	var tip:=Marker3D.new()
	tip.name="LineTip"
	rod.add_child(tip)
	tip.position=Vector3(0,1.19,0)
	return rod

func clear_fishing_presentation() -> void:
	if is_instance_valid(fishing_line): fishing_line.clear()
	if is_instance_valid(fish_population): fish_population.clear_fishing_visual()

func update_fishing_line() -> void:
	if network.dedicated or client_mode: return
	if not is_instance_valid(survival) or not is_instance_valid(player) or rules.living("local").is_empty():
		clear_fishing_presentation()
		return
	var fishing=survival.homestead
	if not is_instance_valid(player.viewmodel) or not player.current_model.begins_with("rod_") or not player.viewmodel.is_visible_in_tree() or player.swimming or player.aquatic.underwater or player.build_mode or is_instance_valid(player.car) or fishing.fishing_rod<0 or fishing.equipped_rod()!=fishing.fishing_rod or not fishing.cast_at.is_finite() or maxf(maxf(fishing.cast_left,fishing.fishing),maxf(fishing.bite,fishing.reel_left))<=0.0:
		clear_fishing_presentation()
		return
	var tip: Marker3D=player.viewmodel.get_node_or_null("FishingRod/LineTip")
	if not is_instance_valid(tip):
		clear_fishing_presentation()
		return
	if not is_instance_valid(fishing_line):
		fishing_line=FISHING_LINE.new()
		fishing_line.name="LocalFishingLine"
		add_child(fishing_line)
	var fish_id: int=-1
	var fish_at: Vector3=Vector3.INF
	var reeling: bool=fishing.reel_left>0.0
	if is_instance_valid(fish_population):
		if reeling and fishing.reel_fish>=0 and not fish_population.alive(fishing.reel_fish):
			fish_id=fishing.reel_fish
			fish_at=fishing.reel_fish_at
		elif fishing.bite>0.0 and fish_population.alive(fishing.hook_fish):
			fish_id=fishing.hook_fish
			fish_at=fish_population.position_for(fish_id)
	var profile: Dictionary=fishing.fishing_profile()
	fishing_line.update_line(tip.global_position,fishing.cast_at,fishing.cast_left,fishing.fishing,fishing.bite,fishing.reel_left,player.motion_phase,fish_at,float(profile.strength),float(profile.tempo))
	if is_instance_valid(fish_population):
		if fish_id>=0 and fishing_line.visible and fishing_line.fish_position.is_finite():
			fish_population.show_fishing_visual(fish_id,fishing_line.fish_position,player.motion_phase,reeling,float(profile.strength),float(profile.tempo))
		else: fish_population.clear_fishing_visual()

func update_fishing_viewmodel() -> void:
	if client_mode or not is_instance_valid(survival): return
	var pose: Dictionary=survival.homestead.fishing_pose(player.motion_phase)
	var offset: Vector3=pose.position
	player.viewmodel.position=PLAYER.VIEWMODEL_REST+offset
	player.viewmodel.rotation=pose.rotation
	if is_instance_valid(player.hand_rig): player.hand_rig.apply_fishing_reel(pose.crank)

func update_viewmodel(dt: float = 0.0166667) -> void:
	player.update_weapon_motion(dt)
	player.update_consumption(dt)
	player.update_search_visual()
	tick_fixture_pickup(dt)
	update_support_hand(dt)
	var resource: String=player.held_resource
	var reloading: bool=bool(data.get("reloading",false)) and not player.tool_mode and not player.build_mode and not player.empty_hand
	reticle.update_state(player.aim_blend,player.tool_mode or player.empty_hand,is_instance_valid(player.car),player.movement_blend,player.recoil,reloading,float(data.get("reload_progress",0.0)))
	var equipped_kind: String=rules.tool_kind("local")
	var visual_tier: int=int(rules.active_tool("local").get("tier",0)) if equipped_kind=="rod" else rules.effective_tool_tier("local")
	var key: String="%s_%d" % [equipped_kind,visual_tier] if player.tool_mode else str(data.get("weapon","pistol"))
	if not resource.is_empty(): key="resource:"+resource
	elif player.empty_hand: key="empty"
	if key==player.current_model:
		if is_instance_valid(player.hand_rig):
			player.hand_rig.apply_pose(float(data.get("reload_progress",0.0)),reloading,player.aim_blend)
		if key.begins_with("rod_"): update_fishing_viewmodel()
		return
	player.current_model=key
	player.hand_rig=null
	player.begin_equip()
	for child in player.viewmodel.get_children():
		player.viewmodel.remove_child(child)
		child.queue_free()
	var tool_grip: Vector3=Vector3.ZERO
	if key=="empty": return
	if key.begins_with("resource:"):
		var prop := HELD_RESOURCE.new()
		player.viewmodel.add_child(prop)
		prop.configure(resource)
		tool_grip=HELD_RESOURCE.GRIP
	elif key.begins_with("rod_"):
		var rod: Node3D=make_fishing_rod(player.viewmodel,visual_tier)
		tool_grip=rod.transform*Vector3(0,-0.08,0)
	elif key.begins_with("pick_") or key.begins_with("axe_"):
		tool_grip=make_held_tool(player.viewmodel,key,rules.effective_tool_tier("local"))
	else:
		var grips := {"pistol":Vector2(0.075,0.10),"rifle":Vector2(0.09,0.18),"heavy":Vector2(0.10,0.13),"legendary":Vector2(0.10,0.23)}
		var grip: Vector2=grips.get(key,Vector2(0.075,0.10))
		var weapon_model: Node3D=make_weapon_art(player.viewmodel,key,Vector3(0,-grip.x,-grip.y))
		if is_instance_valid(weapon_model):
			if weapon_model.has_meta("grip_anchor"):
				var anchor: Vector3=weapon_model.get_meta("grip_anchor")
				weapon_model.position=Vector3(0.015,-0.065,0.035)-anchor
			var dimensions: Vector3 = weapon_model.get_meta("model_size",Vector3(0,0.25,0))
			player.aim_offset=AIM_MOTION.aligned_offset(PLAYER.VIEWMODEL_REST,weapon_model.position.y+dimensions.y)
	var hands := FIRST_PERSON_HANDS.new()
	player.viewmodel.add_child(hands)
	hands.configure(key,tool_grip)
	hands.apply_pose(float(data.get("reload_progress",0.0)),reloading,player.aim_blend)
	player.hand_rig=hands
	if key.begins_with("rod_"): update_fishing_viewmodel()

func message(s: String,seconds: float=2.8) -> void:
	notice.text=s
	notice_time=seconds
func make_hud() -> void:
	var canvas:=CanvasLayer.new()
	add_child(canvas)
	var overlay:=Control.new()
	UI.apply(overlay)
	canvas.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
	underwater_overlay=ColorRect.new()
	overlay.add_child(underwater_overlay)
	underwater_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	underwater_overlay.color=Color(0.04,0.26,0.29,0.16)
	underwater_overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
	underwater_overlay.hide()
	damage_overlay=ColorRect.new()
	overlay.add_child(damage_overlay)
	damage_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	damage_overlay.color=Color(0.95,0.08,0.06,0.0)
	damage_overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
	status_panel=PanelContainer.new()
	overlay.add_child(status_panel)
	status_panel.position=Vector2(16,16)
	var panel_style:=StyleBoxFlat.new()
	panel_style.bg_color=Color(0.08,0.12,0.095,0.91)
	panel_style.border_color=UI.EDGE
	panel_style.set_border_width_all(1)
	panel_style.corner_radius_top_left=10
	panel_style.corner_radius_top_right=10
	panel_style.corner_radius_bottom_left=10
	panel_style.corner_radius_bottom_right=10
	panel_style.content_margin_left=14
	panel_style.content_margin_right=14
	panel_style.content_margin_top=10
	panel_style.content_margin_bottom=10
	status_panel.add_theme_stylebox_override("panel",panel_style)
	var stack:=VBoxContainer.new()
	status_panel.add_child(stack)
	daylight_clock=Label.new()
	stack.add_child(daylight_clock)
	daylight_clock.add_theme_color_override("font_color",UI.ACCENT)
	health_bar=make_bar(stack,Color("68c991"))
	hud=Label.new()
	stack.add_child(hud)
	hud.add_theme_font_size_override("font_size",14)
	xp_bar=make_bar(stack,Color("61a6ee"))
	xp_bar.hide()
	survival_hud=SURVIVAL_HUD.new()
	overlay.add_child(survival_hud)
	survival_hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	survival_hud.setup()
	survival_hud.hide()
	evolution_panel=PanelContainer.new()
	overlay.add_child(evolution_panel)
	evolution_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	evolution_panel.offset_left=-290
	evolution_panel.offset_right=290
	evolution_panel.offset_top=18
	evolution_panel.add_theme_stylebox_override("panel",panel_style)
	evolution_panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var choices_stack := VBoxContainer.new()
	evolution_panel.add_child(choices_stack)
	choices_stack.mouse_filter=Control.MOUSE_FILTER_IGNORE
	evolution_title=Label.new()
	choices_stack.add_child(evolution_title)
	evolution_title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	evolution_title.add_theme_color_override("font_color",Color("ffda83"))
	var cards := HBoxContainer.new()
	choices_stack.add_child(cards)
	cards.add_theme_constant_override("separation",10)
	cards.mouse_filter=Control.MOUSE_FILTER_IGNORE
	for i in range(2):
		var card := PanelContainer.new()
		cards.add_child(card)
		card.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		card.mouse_filter=Control.MOUSE_FILTER_IGNORE
		var style := StyleBoxFlat.new()
		style.bg_color=Color("233747")
		style.border_color=Color("7293ad")
		style.set_border_width_all(1)
		style.set_corner_radius_all(7)
		style.content_margin_left=12
		style.content_margin_right=12
		style.content_margin_top=9
		style.content_margin_bottom=9
		card.add_theme_stylebox_override("panel",style)
		var label := Label.new()
		card.add_child(label)
		label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		label.mouse_filter=Control.MOUSE_FILTER_IGNORE
		evolution_options.append(label)
	evolution_title.mouse_filter=Control.MOUSE_FILTER_IGNORE
	evolution_history=Label.new()
	stack.add_child(evolution_history)
	evolution_history.add_theme_font_size_override("font_size",14)
	evolution_history.add_theme_color_override("font_color",Color("c4d3df"))
	evolution_history.mouse_filter=Control.MOUSE_FILTER_IGNORE
	evolution_history.hide()
	evolution_panel.hide()
	reticle=RETICLE.new()
	overlay.add_child(reticle)
	reticle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	reticle.mouse_filter=Control.MOUSE_FILTER_IGNORE
	apply_reticle_settings()
	hit_marker=Label.new()
	overlay.add_child(hit_marker)
	hit_marker.text="×"
	hit_marker.add_theme_font_size_override("font_size",40)
	hit_marker.modulate=Color("ffde8a")
	hit_marker.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	hit_marker.offset_left=-30
	hit_marker.offset_right=30
	hit_marker.offset_top=-30
	hit_marker.offset_bottom=30
	hit_marker.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	hit_marker.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	hit_marker.hide()
	notice=Label.new()
	overlay.add_child(notice)
	notice.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	notice.offset_left=-360
	notice.offset_right=360
	notice.offset_top=-164
	notice.offset_bottom=-128
	notice.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	notice.add_theme_font_size_override("font_size",22)
	notice.add_theme_color_override("font_outline_color",Color("151b24"))
	notice.add_theme_constant_override("outline_size",6)
	interaction_panel=PanelContainer.new()
	overlay.add_child(interaction_panel)
	interaction_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	interaction_panel.offset_left=-220
	interaction_panel.offset_right=220
	interaction_panel.offset_top=40
	interaction_panel.offset_bottom=40
	interaction_panel.custom_minimum_size=Vector2(440,0)
	interaction_panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var hint_style: StyleBoxFlat=panel_style.duplicate()
	hint_style.bg_color=Color(0.07,0.10,0.08,0.9)
	hint_style.content_margin_top=7
	hint_style.content_margin_bottom=7
	interaction_panel.add_theme_stylebox_override("panel",hint_style)
	interaction_hint=Label.new()
	interaction_panel.add_child(interaction_hint)
	interaction_hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	interaction_hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	interaction_hint.add_theme_font_size_override("font_size",15)
	interaction_hint.add_theme_color_override("font_color",Color("f1e8d4"))
	interaction_hint.mouse_filter=Control.MOUSE_FILTER_IGNORE
	interaction_panel.hide()
	var controls:=Label.new()
	controls_hint=controls
	overlay.add_child(controls)
	controls.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	controls.offset_top=-44
	controls.offset_bottom=-12
	controls.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	controls.text="1–8 Equipar  •  E Mochila / receitas  •  Botão direito usar"
	controls.add_theme_color_override("font_outline_color",Color("151b24"))
	controls.add_theme_constant_override("outline_size",6)
	minimap=Control.new()
	overlay.add_child(minimap)
	minimap.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	minimap.offset_left=-190
	minimap.offset_right=-20
	minimap.offset_top=18
	minimap.offset_bottom=188
	minimap.draw.connect(draw_map)
	ranking=Label.new()
	overlay.add_child(ranking)
	ranking.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	ranking.offset_left=-250
	ranking.offset_right=-20
	ranking.offset_top=200
	ranking.offset_bottom=420
	ranking.add_theme_font_size_override("font_size",16)
	ranking.add_theme_color_override("font_outline_color",Color("151b24"))
	ranking.add_theme_constant_override("outline_size",7)
	ranking.mouse_filter=Control.MOUSE_FILTER_IGNORE
	make_starter_panel(overlay,panel_style)
	for node in [status_panel,stack,hud,health_bar,xp_bar,reticle,hit_marker,notice,controls,minimap]:
		node.mouse_filter=Control.MOUSE_FILTER_IGNORE
	if not network.dedicated:
		inventory=INVENTORY.new()
		inventory.world=self
		add_child(inventory)
		build_menu=BUILD_MENU.new()
		add_child(build_menu)
		build_menu.setup(self)
		structure_menu=STRUCTURE_MENU.new()
		add_child(structure_menu)
		structure_menu.setup(self)
		loot_menu=LOOT_RESULTS.new()
		add_child(loot_menu)
		loot_menu.setup(self)
func make_starter_panel(overlay: Control,style: StyleBoxFlat) -> void:
	starter_panel=PanelContainer.new()
	overlay.add_child(starter_panel)
	starter_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	starter_panel.offset_left=-280
	starter_panel.offset_right=-20
	starter_panel.offset_top=202
	starter_panel.offset_bottom=202
	starter_panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	starter_panel.add_theme_stylebox_override("panel",style)
	var stack := VBoxContainer.new()
	stack.mouse_filter=Control.MOUSE_FILTER_IGNORE
	starter_panel.add_child(stack)
	for i in range(3):
		var label := Label.new()
		label.mouse_filter=Control.MOUSE_FILTER_IGNORE
		label.custom_minimum_size.x=228
		label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_font_size_override("font_size",16 if i==0 else 13)
		label.add_theme_color_override("font_color",Color("ffda83") if i==0 else Color("d3dfdc"))
		stack.add_child(label)
		match i:
			0: starter_heading=label
			1: starter_progress=label
			2: starter_instruction=label
	starter_panel.hide()

func update_starter_panel() -> void:
	if not is_instance_valid(starter_panel): return
	starter_panel.offset_top=202.0 if minimap.visible else 18.0
	var active: bool=is_instance_valid(survival) and is_instance_valid(player) and bool(data.get("alive",false)) and not gameplay_ui_open() and not furniture_placement_active() and not is_instance_valid(player.car)
	if creative_mode or not active or survival.starter_guide.current.is_empty():
		starter_panel.hide()
		return
	var view: Dictionary=survival.starter_guide.current
	if player.build_mode and str(view.id)!="shelter":
		starter_panel.hide()
		return
	if view!=last_starter_view:
		last_starter_view=view.duplicate(true)
		starter_heading.text="PRIMEIROS PASSOS %d/%d\n%s" % [int(view.done)+1,int(view.total),view.title]
		starter_progress.text=str(view.progress)
		starter_instruction.text=str(view.hint)+"\nE: inventário | Botão direito: comer/beber"
		starter_panel.reset_size()
	starter_panel.show()

func make_bar(parent: Control, color: Color) -> ProgressBar:
	var bar:=ProgressBar.new()
	parent.add_child(bar)
	bar.custom_minimum_size=Vector2(205,10)
	bar.show_percentage=false
	var bg:=StyleBoxFlat.new()
	bg.bg_color=Color("354237")
	bg.set_corner_radius_all(3)
	var fill:=StyleBoxFlat.new()
	fill.bg_color=color
	fill.set_corner_radius_all(3)
	bar.add_theme_stylebox_override("background",bg)
	bar.add_theme_stylebox_override("fill",fill)
	return bar
func refresh() -> void:
	data=rules.snapshot("local")
	if data.is_empty(): return
	health_bar.max_value=data.max_hp
	health_bar.value=data.hp
	ranking.hide()
	var lv: int=data.level
	var thresholds: Array=rules.level_thresholds()
	var start: int=thresholds[lv-1]
	var finish: int=thresholds[lv] if lv<thresholds.size() else start+1
	xp_bar.value=100.0 if lv>=thresholds.size() else 100.0*float(data.xp-start)/float(finish-start)
	var legend_text = "\nLENDÁRIA | %ds restantes"%data.legend_left if data.legend else ""
	var choices: Array=rules.next_evolution("local")
	var driving: bool=is_instance_valid(player) and is_instance_valid(player.car)
	evolution_panel.visible=not choices.is_empty() and not network.dedicated and not driving
	# Clear the dials, including their two warning lines, even at maximum radius.
	notice.offset_top=-274 if driving else -164
	notice.offset_bottom=-238 if driving else -128
	if choices.size()==2:
		var stage := int(rules.players["local"].get("evolution_stage",1))+1
		evolution_title.text="EVOLUÇÃO • NÍVEL %d | escolha uma melhoria" % stage
		for i in range(2):
			var label: String=RULES.EVOLUTION_LABELS[choices[i]]
			evolution_options[i].text="[%d] %s" % [i+3,label.replace(" | ","\n")]
		if stage==2 and data.legend:
			evolution_title.text="EVOLUÇÃO • aguarde o fim da lendária"
	var perks: Array=rules.players["local"].get("perks",[])
	var chosen := PackedStringArray()
	for perk in perks:
		chosen.append(str(RULES.EVOLUTION_LABELS.get(perk,perk)).get_slice(" | ",0))
	evolution_history.visible=false
	evolution_history.text=""
	var upgrade_text := ""
	var weapon_text: String=RULES.item_name(rules.active_tool("local")) if player!=null and player.tool_mode else str(data.weapon).to_upper()
	var ammo_text: String="RECARREGANDO %d%%" % roundi(float(data.reload_progress)*100.0) if data.reloading else "%d / %s"%[data.clip,"INF" if data.legend else str(data.ammo)]
	if player!=null and player.tool_mode: ammo_text="%d usos" % rules.tool_remaining("local") if rules.effective_tool_tier("local")>0 else ""
	if player!=null and player.build_mode:
		weapon_text="CONSTRUÇÃO"
		ammo_text="Andar %d | Botão direito: peças | Q girar | Esc sair" % (player.build_level+1)
	if player!=null and is_instance_valid(player.car):
		weapon_text="DIRIGINDO"
		ammo_text="%d km/h | Botão direito: sair" % roundi(absf(player.drive_speed)*3.6)
		if rules.survival_mode: ammo_text+=" | Tanque %d%%" % ceili(float(player.car.get_meta("fuel",0.0)))
	if player!=null:
		if is_instance_valid(player.car):
			if vehicle_lights_on(player.car): ammo_text+=" | FAROIS"
		elif player.flashlight_enabled: ammo_text+=" | LANTERNA"
		var foot_offset := 0.9
		if is_instance_valid(player.car):
			var car_size: Vector3=player.car.get_meta("size")
			foot_offset=car_size.y/2.0
		if player.swimming:
			ammo_text+=" | NADANDO"
		elif terrain.movement_factor(player.global_position,foot_offset,is_instance_valid(player.car))<0.95:
			ammo_text+=" | AGUA: velocidade reduzida"
	var detailed: bool=rules.survival_mode and is_instance_valid(survival) and is_instance_valid(survival_hud)
	status_panel.visible=not detailed
	controls_hint.visible=not detailed
	minimap.visible=not detailed or (map_on_demand and not gameplay_ui_open())
	health_bar.visible=not detailed
	hud.visible=not detailed
	sync_play_hud()
	update_starter_panel()
	if detailed:
		var own: Dictionary=rules.players.get("local",{})
		var equipment: Dictionary={"name":"Mãos livres","detail":""}
		if is_instance_valid(player):
			if survival.medical_active():
				equipment={"name":"Tratando ferimentos","detail":survival.medical_detail()}
			elif resting():
				equipment={"name":"Dormindo" if survival.sleeping() else "Descansando","detail":survival.rest_detail()}
			elif is_instance_valid(player.car) or player.build_mode:
				equipment={"name":weapon_text,"detail":ammo_text}
			elif furniture_placement_active():
				equipment={"name":"Posicionando móvel","detail":"Clique confirma • Esc cancela"}
			elif not str(player.held_resource).is_empty():
				var resource: String=player.held_resource
				var slots: Array=own.get("carry_slots",[])
				var index: int=int(own.get("carry_selected",0))
				var stack: Dictionary=RULES.CARRY.stack(own,str(slots[index])) if index>=0 and index<slots.size() else {}
				var held: Dictionary={}
				held[resource]=int(stack.get("count",own.get(resource,0)))
				equipment={"name":"Na mão: "+LOOT.describe(held),"detail":"L: ligar/desligar • Feixe de 36 m" if resource==PORTABLE_LIGHT.ID else ("F: arremessar para distrair" if resource=="stone" else "")}
			elif not player.empty_hand and player.tool_mode:
				var item: Dictionary=rules.active_tool("local")
				var tier: int=clampi(int(item.get("tier",0)),0,3)
				equipment={"name":RULES.item_name(item),"detail":survival.homestead.rod_detail() if item.get("kind","")=="rod" else ("Ferramenta básica" if tier==0 else ""),"tool_max":0 if item.get("kind","")=="rod" else RULES.TOOL_LIFE[tier],"tool_left":rules.tool_remaining("local")}
			elif not player.empty_hand and bool(data.gun_owned):
				equipment={"name":str(INVENTORY.WEAPON_NAMES.get(data.weapon,data.weapon)),"detail":ammo_text}
			if player.swimming:
				equipment={"name":"Mergulho" if player.aquatic.underwater else "Natação","detail":"Ctrl: descer • Espaço: subir"}
			if player.crawling and not player.swimming: equipment={"name":"Rastejando","detail":"Z: levantar"}
			if is_instance_valid(player.car):
				var transmission: Dictionary=player.car.get_meta("transmission",{})
				var actual_speed: float=float(player.car.get_meta("audio_speed",absf(player.drive_speed))) if not client_mode else absf(player.drive_speed)
				equipment.vehicle={"integrity":player.car.get_meta("integrity",100),"speed":roundi(actual_speed*3.6),"fuel":float(player.car.get_meta("fuel",0.0)),"lights":vehicle_lights_on(player.car),"mode":player.drive_camera_mode,"mode_name":PLAYER.DRIVE_CAMERA_NAMES[player.drive_camera_mode],"gear":VEHICLE_SURVIVAL.gear_label(int(transmission.get("gear",0))),"rpm":roundi(float(transmission.get("rpm",0.0))),"component_warning":"Motor submerso" if VEHICLE_CONTACT.submerged(player.car,TERRAIN.WATER_Y) else "Tombado • saia para desvirar" if int(player.car.get_meta("rolled",0))!=0 else VEHICLE_SURVIVAL.driving_warning(player.car.get_meta("components",{}),float(player.car.get_meta("fuel",0.0)),bool(player.car.get_meta("engine_started",false)))}
			equipment.air=player.aquatic.air
			equipment.underwater=player.aquatic.underwater
			equipment.swimming=player.swimming
			if player.flashlight_enabled and not is_instance_valid(player.car) and not str(equipment.detail).contains("LANTERNA"):
				equipment.detail=str(equipment.detail)+(" | " if not str(equipment.detail).is_empty() else "")+("Lanterna de mão ligada" if handheld_light_ready() else "Lanterna ligada")
		survival_hud.update_view(data,own,Vector2(survival.hunger,survival.thirst),float(xp_bar.value),equipment)
		controls_hint.text=("1–8 Equipar" if own.get("backpack",false) else "1–2 Mãos")+"  •  E Inventário  •  B Construir  •  Botão direito usar"
	else:
		hud.text="Vida %d/%d" % [data.hp,data.max_hp]
		if is_instance_valid(player) and not player.empty_hand:
			hud.text+="\n%s %s" % [weapon_text,ammo_text]
func make_map_texture() -> void:
	var image := Image.create(120,120,false,Image.FORMAT_RGB8)
	var colors := {"forest":Color("365640"),"grove":Color("57734d"),"meadow":Color("82905d")}
	for z in range(120):
		for x in range(120):
			var point := Vector2((x+0.5)*2.0-MAP_EDGE,(z+0.5)*2.0-MAP_EDGE)
			var bx := clampi(floori(float(x)/20),0,5)
			var bz := clampi(floori(float(z)/20),0,5)
			var color: Color=colors[layout.lots[bx*6+bz].kind]
			var h := terrain.height_at(point.x,point.y)
			color=color.lightened(clampf(h/30.0,0,0.35))
			var depth := terrain.water_depth(point.x,point.y)
			if depth>0.0: color=Color("459aaa").lerp(Color("256784"),clampf(depth/4.0,0,1))
			elif h<0.0: color=Color("b8b08b")
			elif road_mask!=null:
				var road := road_mask.get_pixel(x*4+2,z*4+2).r
				color=color.lerp(Color("a98b61"),road)
			if not terrain.bridge.is_empty() and RURAL_BRIDGE.bounds(terrain.bridge).has_point(point): color=Color("c5a47a")
			if h>0.5 and fposmod(h,2.0)<0.20: color=color.darkened(0.18)
			image.set_pixel(x,z,color)
	map_texture=ImageTexture.create_from_image(image)

func toggle_survival_map() -> void:
	if not rules.survival_mode or not is_instance_valid(minimap): return
	map_on_demand=not map_on_demand
	minimap.visible=map_on_demand
	if map_on_demand: minimap.queue_redraw()
	update_starter_panel()

func update_minimap(dt: float) -> void:
	if is_instance_valid(minimap) and minimap.visible and minimap_cadence.due(dt):
		minimap.queue_redraw()

func draw_map() -> void:
	if not is_instance_valid(player): return
	minimap.draw_rect(Rect2(Vector2.ZERO,Vector2(170,170)),Color(0.07,0.11,0.14,0.86))
	if map_texture!=null: minimap.draw_texture_rect(map_texture,Rect2(Vector2.ZERO,Vector2(170,170)),false)
	for c in cars:
		if is_instance_valid(c): minimap.draw_circle(map_pos(c.position),3,Color("76b2ef"))
	for piece in build_pieces:
		if is_instance_valid(piece) and not piece.is_queued_for_deletion():
			minimap.draw_rect(Rect2(map_pos(piece.position)-Vector2(1,1),Vector2(2,2)),Color("d6a76e"))
	if is_instance_valid(boss_actor): minimap.draw_circle(map_pos(boss_actor.position),5,Color("ffb24a"))
	for id in remote_players:
		var other: Node3D = remote_players[id]
		if is_instance_valid(other) and rules.has_legend(id):
			var mark:=map_pos(other.position)
			minimap.draw_circle(mark,5,Color("ff4242"))
			minimap.draw_arc(mark,11,0,TAU,32,Color("ff4242"),2)
	if is_instance_valid(survival):
		for site in survival.settlement.sites:
			var mark:=map_pos(site.at)
			minimap.draw_circle(mark,4,Color("8a9999") if int(site.id) in survival.recovered_sites else Color("e9a15d"))
	# Discovered event caches remain visible until fully collected.
	for crate in loot_crates:
		if is_instance_valid(crate) and not crate.is_queued_for_deletion() and crate.has_meta("exploration_event_id"):
			var marker := map_pos(crate.position)
			minimap.draw_circle(marker,4,Color("a4e5a1"))
			minimap.draw_arc(marker,6,0,TAU,16,Color("f1e5b1"),1.0)
	var p=map_pos(player.position)
	minimap.draw_circle(p,5,Color("ff4242") if data.get("legend",false) else Color("73dcff"))
	if data.get("legend",false): minimap.draw_arc(p,11,0,TAU,32,Color("ff4242"),2)
	minimap.draw_rect(Rect2(Vector2.ZERO,Vector2(170,170)),UI.EDGE,false,2.0)
func map_pos(p: Vector3) -> Vector2:
	return Vector2(clampf((p.x+MAP_EDGE)/(MAP_EDGE*2),0,1),clampf((p.z+MAP_EDGE)/(MAP_EDGE*2),0,1))*170

func display_name(id: String) -> String:
	return "Você" if id == "local" else str(network.names.get(id,id))

func competitor_node(id: String) -> Node3D:
	return player if id == "local" else remote_players.get(id)

# Compute the local survivor's exposure once per physics frame, not per zombie.
# Authority time and furniture fuel determine the result, not visual settings.
func player_light_exposure() -> float:
	if not rules.survival_mode or not is_instance_valid(player): return 1.0
	var frame: int=Engine.get_physics_frames()
	if sight_sample_frame==frame: return sight_exposure
	sight_sample_frame=frame
	sight_exposure=ZOMBIE_VISIBILITY.ambient_exposure(rules.time,map_seed)*SITE_LIGHTING.sight_factor(indoor_shelter)
	if sight_exposure<0.999:
		sight_exposure=maxf(sight_exposure,ZOMBIE_VISIBILITY.personal_exposure(player.flashlight_enabled,is_instance_valid(player.car),rules.time))
	if sight_exposure<0.999 and is_instance_valid(survival) and is_instance_valid(survival.furniture):
		var target: Vector3=player.camera.global_position if is_instance_valid(player.camera) else player.global_position
		sight_exposure=maxf(sight_exposure,ZOMBIE_VISIBILITY.furniture_exposure(target,survival.furniture.pieces,get_world_3d().direct_space_state))
	return sight_exposure

func player_sight_range(base: float,kind: String,tracking: bool=false) -> float:
	return ZOMBIE_VISIBILITY.effective_range(base,kind,player_light_exposure(),tracking)

func clear_shot(source: Node3D, target: Node3D, sight: bool=false) -> bool:
	if not is_instance_valid(source) or not is_instance_valid(target) or target.is_queued_for_deletion(): return false
	var endpoint := combat_aim(target)
	if sight and target==player and is_instance_valid(player.camera) and not is_instance_valid(player.car):
		endpoint=player.camera.global_position
	var q := PhysicsRayQueryParameters3D.create(source.global_position+Vector3(0,0.45,0),endpoint,1 | 4 | 8,[source.get_rid()])
	var result := get_world_3d().direct_space_state.intersect_ray(q)
	return result.is_empty() or result.get("collider") == target

func clear_deposit(source: Node3D, deposit: Node3D) -> bool:
	var q := PhysicsRayQueryParameters3D.create(source.global_position,deposit.global_position+Vector3(0,0.4,0),1 | 2 | 4 | 8,[source.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return not hit.is_empty() and hit.collider.has_meta("iron_node") and hit.collider.get_meta("iron_node") == deposit

func collect_iron(id: String,n: Node3D) -> bool:
	if not is_instance_valid(n) or n.is_queued_for_deletion(): return false
	return rules.mine(id,rules.mining_amount(id))

func spawn_remote(id: String, at: Vector3, replica: bool) -> void:
	var a = CharacterBody3D.new()
	a.set_script(REMOTE)
	a.replica=replica
	a.floor_snap_length=0.45
	a.world=self
	a.player_id=id
	a.collision_layer=8
	a.collision_mask=1 | 2 | 4 | 8
	var shape:=CapsuleShape3D.new()
	shape.height=1.8
	shape.radius=0.42
	var col:=CollisionShape3D.new()
	col.shape=shape
	col.name="BodyCollision"
	a.add_child(col)
	add_child(a)
	a.position=at
	a.target_position=at
	if not network.dedicated:
		a.flashlight=NIGHT_LIGHT.spotlight(a,Vector3(0.18,0.48,-0.43),26.0,28.0,2.0,Color("fff4dc"))
	a.collision_layer=8
	if replica: a.collision_mask=0
	var art=model(a,"res://assets/characters/Characters_Sam.gltf",Vector3(0,-0.9,0),1.8)
	if art != null:
		art.rotation.y=PI
		var anims=art.find_children("*","AnimationPlayer",true,false)
		if not anims.is_empty():
			a.animation=anims[0]
			for key in a.animation.get_animation_list():
				if str(key).get_file() in ["Idle","Walk","Run","Idle_Gun","Run_Gun"]: a.animation.get_animation(key).loop_mode=Animation.LOOP_LINEAR
	else: box(a,Vector3.ZERO,Vector3(0.65,1.7,0.5),Color("648cbb"))
	a.tag=Label3D.new()
	a.add_child(a.tag)
	a.tag.position.y=1.25
	a.tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	a.tag.font_size=42
	a.tag.outline_size=10
	a.weapon_art=Node3D.new()
	a.add_child(a.weapon_art)
	a.weapon_art.position=Vector3(0.3,0.05,-0.35)
	# Imported props are authored as children of the left-hand finger bone.
	# Hide all props by default, then switch the matching original model.
	if art != null:
		for prop_name in ["Axe","Guitar","Knife","Pistol","Rifle","Shotgun","SMG","Spear","WoodenBat_Barbed","WoodenBat_Saw"]:
			var prop := art.find_child(prop_name,true,false) as Node3D
			if prop != null:
				prop.hide()
				a.weapon_props[prop_name]=prop
	remote_players[id]=a

func remote_weapon(a, key: String) -> void:
	for child in a.weapon_art.get_children():
		a.weapon_art.remove_child(child)
		child.queue_free()
	for prop in a.weapon_props.values():
		if is_instance_valid(prop): prop.hide()
	var names := {"pick":"Axe","pistol":"Pistol","rifle":"Rifle","heavy":"SMG","legendary":"Shotgun"}
	var original: Node3D=a.weapon_props.get(names.get(key,"Pistol"))
	if is_instance_valid(original):
		original.show()
		return
	# Fallback for an import that renames or strips the original weapon props.
	var paths={"pistol":"blaster-a","rifle":"blaster-e","heavy":"blaster-k","legendary":"blaster-r"}
	var art=model(a.weapon_art,"res://assets/blaster/"+paths.get(key,"blaster-a")+".glb",Vector3.ZERO,0.18 if key=="pistol" else 0.28)
	if art!=null: art.rotation.y=0.0

func remote_attack(a) -> void:
	var origin: Vector3=a.global_position+Vector3(0,0.65,0)
	var direction := Basis(Vector3.UP,a.yaw)*Vector3(0,sin(a.pitch),-cos(a.pitch))
	var event := resolve_attack(a.player_id,a,origin,direction,a.pick)
	if not event.is_empty(): publish_attack(event)

func hurt_competitor(id: String, amount: int, killer: String = "") -> void:
	if id=="local":
		hurt_player(amount,killer)
		return
	var a=remote_players.get(id)
	if not is_instance_valid(a) or a.invulnerable>0: return
	if rules.hurt(id,amount,killer):
		drop_death_loot(id,a.global_position)
		release_vehicle(a,false)
		remove_owner_pieces(id)
		rules.join(id)
		a.position=open_position()+Vector3(0,0.92,0)
		a.pose_epoch+=1
		a.velocity=Vector3.ZERO
		a.invulnerable=3.0
		a.firing=false
		a.tap_pending=false
		a.move_input=Vector2.ZERO
		if killer=="local": message("Você eliminou %s | +50 pontos" % display_name(id))
	refresh()

func rebuild_navigation() -> void:
	navigation_dirty=false
	var obstacles: Array=building_bounds.duplicate()
	if is_instance_valid(survival):
		obstacles.append_array(survival.furniture.bounds())
		obstacles.append_array(survival.settlement.door_bounds())
	for deposit in deposits:
		if is_instance_valid(deposit): obstacles.append(Rect2(Vector2(deposit.position.x-0.65,deposit.position.z-0.65),Vector2(1.3,1.3)))
	for piece in build_pieces:
		if is_instance_valid(piece) and not piece.is_queued_for_deletion(): obstacles.append_array(piece.nav_rects())
	navigation.configure(obstacles)
	boss_navigation.configure(obstacles+spawn_exclusions,0.9)
	refresh_cover_exclusion()
	refresh_forest_canopy()

func refresh_cover_exclusion() -> void:
	if not is_instance_valid(ground_cover): return
	var rectangles: Array=[]
	# Base obstacles and minerals also cover shrubs / grass added earlier.
	rectangles.append_array(building_bounds)
	for deposit in deposits:
		if is_instance_valid(deposit) and not deposit.is_queued_for_deletion():
			rectangles.append(COVER_EXCLUSION.centered(deposit.position,Vector2.ONE*1.3))
	for piece in build_pieces:
		var footprint: Rect2=COVER_EXCLUSION.structure_rect(piece)
		if footprint.has_area(): rectangles.append(footprint)
	if is_instance_valid(survival):
		for item in survival.furniture.pieces:
			if not is_instance_valid(item.node) or item.node.is_queued_for_deletion(): continue
			var at: Vector3=item.at
			if absf(at.y-terrain.height_at(at.x,at.z))<=0.65: rectangles.append(item.bounds)
		for plot in survival.plots:
			if is_instance_valid(plot.node) and not plot.node.is_queued_for_deletion(): rectangles.append(COVER_EXCLUSION.centered(plot.pos,Vector2.ONE*1.35))
		for camp in survival.camps:
			if is_instance_valid(camp) and not camp.is_queued_for_deletion(): rectangles.append(COVER_EXCLUSION.centered(camp.position,Vector2.ONE*1.15))
		for pen in survival.homestead.pens:
			if is_instance_valid(pen.node) and not pen.node.is_queued_for_deletion(): rectangles.append(COVER_EXCLUSION.centered(pen.pos,Vector2.ONE*1.4))
	if cover_exclusion.refresh(ground_cover,cosmetic_shrubs,rectangles):
		GRAPHICS.apply_cover(ground_cover,graphics_quality)

func combat_aim(target: Node3D) -> Vector3:
	if target in build_pieces: return target.global_position+Vector3(0,1.35,0)
	if target==player and player.crawling: return target.global_position+Vector3(0,PLAYER.MOVEMENT.CRAWL_OFFSET,0)
	if target==player and player.crouching: return target.global_position+Vector3(0,PLAYER.MOVEMENT.CROUCH_OFFSET,0)
	return target.global_position


# Shared construction rules: preview and authority use identical geometry.
func piece_at(key: String,excluded: Node3D=null) -> Node3D:
	for piece in build_pieces:
		if is_instance_valid(piece) and piece!=excluded and not piece.is_queued_for_deletion() and BUILD.key(piece.cell,piece.kind,piece.turn,piece.level)==key: return piece
	return null

func roof_supports(cell: Vector2i, owner: String, level: int=0,excluded: Node3D=null,base: float=INF) -> int:
	var total := 0
	var floor_piece=piece_at(BUILD.key(cell,2,0,level),excluded)
	for turn in range(4):
		if is_instance_valid(floor_piece) and floor_piece.kind==BUILD.TRIANGLE and not BUILD.solid_edge(floor_piece.turn,turn): continue
		var wall := piece_at(BUILD.key(cell,0,turn,level),excluded)
		if is_instance_valid(wall) and BUILD.is_wall(wall.kind) and wall.builder_id==owner:
			if base==INF or absf(wall.base_y-base)<0.005: total+=1
		else:
			var beam=piece_at(BUILD.key(cell,BUILD.BEAM,turn,level),excluded)
			if is_instance_valid(beam) and beam.builder_id==owner and (base==INF or absf(beam.base_y-base)<0.005):
				if FRAME.post_count(self,cell,turn,level,owner,beam.base_y,excluded)==2: total+=1
	var diagonal:=piece_at(BUILD.key(cell,BUILD.DIAGONAL,0,level),excluded)
	if is_instance_valid(diagonal) and diagonal.builder_id==owner:
		if base==INF or absf(diagonal.base_y-base)<0.005: total+=1
	return total

func has_owned_slab(cell: Vector2i, owner: String, level: int,excluded: Node3D=null) -> bool:
	var slab := piece_at(BUILD.key(cell,2,0,level),excluded)
	return is_instance_valid(slab) and int(slab.kind) in [2,3,BUILD.TRIANGLE] and slab.get("builder_id")==owner

func supported(cell: Vector2i, kind: int, turn: int, owner: String, level: int,excluded: Node3D=null,base: float=INF) -> bool:
	if kind in [BUILD.POST,BUILD.BEAM]:
		if base==INF:
			var existing=piece_at(BUILD.key(cell,kind,turn,level))
			if is_instance_valid(existing): base=existing.base_y
		if kind==BUILD.BEAM: return FRAME.post_count(self,cell,turn,level,owner,base,excluded)==2
		var site:=FRAME.post_site(self,cell,turn,level,owner,excluded)
		return site.error.is_empty() and (base==INF or absf(base-site.base)<0.005)
	if STABILITY.overhead(kind,level):
		if base==INF:
			var existing=piece_at(BUILD.key(cell,kind,turn,level))
			base=existing.base_y if is_instance_valid(existing) else SITE.profile(self,cell,kind,turn,level,owner).base
		return STABILITY.rating(self,cell,kind,turn,owner,level,base,excluded)>0
	if BUILD.is_floor(kind): return true
	if kind==BUILD.DIAGONAL:
		var footing=piece_at(BUILD.key(cell,2,0,level),excluded)
		return is_instance_valid(footing) and footing.kind==BUILD.TRIANGLE and footing.turn==turn and footing.builder_id==owner
	if level==0:
		# A wall originally standing on level ground stays independent. Elevated
		# walls must retain at least one supporting slab at their own height.
		var current=piece_at(BUILD.key(cell,kind,turn,level))
		if is_instance_valid(current) and is_zero_approx(current.base_y): return true
		if not is_instance_valid(current) and SITE.terrain_range(terrain,cell).y<=0.04: return true
	var slab=piece_at(BUILD.key(cell,2,0,level),excluded)
	if is_instance_valid(slab) and slab.builder_id==owner and (BUILD.is_floor(slab.kind) or slab.kind==3):
		if slab.kind!=BUILD.TRIANGLE or ((BUILD.is_wall(kind) or kind==BUILD.HALF_WALL) and BUILD.solid_edge(slab.turn,turn)): return true
	if BUILD.is_wall(kind) or kind==BUILD.HALF_WALL:
		var neighbor:=BUILD.edge(cell,turn)-cell
		var other=piece_at(BUILD.key(neighbor,2,0,level),excluded)
		return is_instance_valid(other) and other.builder_id==owner and (other.kind==3 or SITE.covers(other,(turn+2)%4))
	return false

func build_error(actor: Node3D, id: String, cell: Vector2i, kind: int, turn: int, level: int=0,material: int=0,cottage: bool=false) -> String:
	if not is_instance_valid(actor) or rules.living(id).is_empty(): return "Construção indisponível"
	if is_instance_valid(actor.get("car")): return "Saia do carro"
	if not BUILD.valid(cell,kind,turn,level): return "Fora do mapa ou altura máxima"
	var at := BUILD.location(cell,kind,turn,level)
	var pos := actor.global_position
	if kind in [5,6,7,8] and level!=0: return "Defesa apenas no solo"
	var site:=SITE.profile(self,cell,kind,turn,level,id,cottage)
	var low: float=site.base+level*BUILD.HEIGHT
	var high := low+BUILD.HEIGHT
	if kind==BUILD.BEAM: low=high-BUILD.BEAM_HEIGHT
	if kind==BUILD.HALF_WALL: high=low+BUILD.HEIGHT*0.5
	if kind==5: high=low+1.7
	if kind==6: high=low+4.5
	if kind in [7,8]: high=low+2.2
	if BUILD.is_floor(kind): high=low+0.18
	elif BUILD.is_roof(kind):
		low=high-0.08 if kind==BUILD.PITCHED_ROOF else high
		high+=BUILD.ROOF_RISE+0.18 if kind==BUILD.PITCHED_ROOF else 0.18
	var nearest_y := clampf(pos.y,low,high)
	if pos.distance_to(Vector3(at.x,nearest_y,at.z))>BUILD.REACH: return "Muito longe"
	if material!=BUILD.normalize_material(kind,material): return "Material incompatível"
	if material!=0 and (not rules.survival_mode or client_mode or network.dedicated): return "Material disponível no modo sobrevivência local"
	var pack: Dictionary=rules.living(id)
	var costs:=BUILD.payment(BUILD.material_costs(kind,material),pack)
	if not creative_mode and not BUILD.affords(costs,pack):
		if int(pack.get("wood",0))<int(costs.get("wood",0)):
			return "Materiais insuficientes • Madeira %d/%d" % [int(pack.get("wood",0)),costs.wood]
		for key in costs:
			if int(pack.get(key,0))<int(costs[key]): return "Precisa de "+BUILD.resource_text({key:costs[key]})
	var count := 0
	for piece in build_pieces:
		if is_instance_valid(piece) and not piece.is_queued_for_deletion() and piece.builder_id==id: count+=1
	if count>=BUILD.MAX_PIECES or build_pieces.size()>=512: return "Limite de peças"
	if is_instance_valid(piece_at(BUILD.key(cell,kind,turn,level))): return "Encaixe ocupado"
	if not site.error.is_empty(): return site.error
	if BUILD.is_edge(kind) and kind!=BUILD.BEAM:
		var beam=piece_at(BUILD.key(cell,BUILD.BEAM,turn,level))
		if is_instance_valid(beam) and (kind!=BUILD.HALF_WALL or beam.builder_id!=id or absf(beam.base_y-site.base)>0.005):
			return "Já existe uma viga. Use meia parede ou remova a viga"
	if not (cottage and level==0) and not supported(cell,kind,turn,id,level,null,site.base):
		if kind==BUILD.BEAM: return "Coloque um pilar em cada ponta, na mesma altura"
		if kind in [2,3]: return "Use duas paredes, duas vigas ou um piso vizinho com apoio direto"
		if kind==BUILD.DIAGONAL: return "Encaixe na diagonal da base triangular"
		return "Use duas paredes ou vigas de apoio" if BUILD.is_floor(kind) or BUILD.is_roof(kind) else "Precisa de piso ou teto seu neste andar"
	if kind in [4,BUILD.STAIRS] and level==BUILD.MAX_LEVEL: return "Você já está no último andar"
	# Keep the stairwell clear. A slab above a ramp blocks the exit.
	if kind in [4,BUILD.STAIRS] and is_instance_valid(piece_at(BUILD.key(cell,2,0,level+1))): return "Deixe livre a saída da escada" if kind==BUILD.STAIRS else "Rampa precisa de saída livre"
	if BUILD.is_roof(kind) or (BUILD.is_floor(kind) and level>0):
		var below=piece_at(BUILD.key(cell,4,0,level if BUILD.is_roof(kind) else level-1))
		if is_instance_valid(below): return "Deixe livre a saída da escada" if below.kind==BUILD.STAIRS else "Rampa precisa de saída livre"
	var area := BUILD.footprint(cell,kind,turn)
	if not terrain.bridge.is_empty() and RURAL_BRIDGE.bounds(terrain.bridge).grow(0.25).intersects(area): return "Nao construa na ponte"
	var cell_center := BUILD.center(cell)
	if not terrain.dry_area(Vector2(cell_center.x,cell_center.z),3.0): return "Nao construa na agua"
	if is_instance_valid(survival):
		for plot in survival.plots:
			if area.grow(0.65).has_point(Vector2(plot.pos.x,plot.pos.z)): return "Plantacao ocupa o terreno"
		for item in survival.furniture.pieces:
			if item.at.y>=high-0.01 or item.at.y+survival.furniture.piece_size(item.kind).y<=low+0.01: continue
			if area.grow(0.06).intersects(item.bounds): return "Um móvel ocupa esse espaço"
		if level==0:
			for pen in survival.homestead.pens:
				if area.grow(0.65).has_point(Vector2(pen.pos.x,pen.pos.z)): return "Galinha ocupa o terreno"
	if area.grow(1.2).has_point(Vector2(spawn.x,spawn.z)): return "Proteção do nascimento"
	for rect in building_bounds+spawn_exclusions:
		if area.grow(0.06).intersects(rect): return "Terreno ocupado"
	for node in deposits+cars+mobs+remote_players.values()+[player]:
		if not is_instance_valid(node) or node.is_queued_for_deletion(): continue
		if node==player and network.dedicated: continue
		var fixed: bool=node in deposits or node in cars
		var radius: float = 2.5 if node in cars else 0.75
		var bottom: float=node.global_position.y-(0.0 if fixed else 0.9)
		var top: float=node.global_position.y+(2.0 if fixed or node==boss_actor else 0.9)
		if BUILD.is_floor(kind) and not fixed and bottom>=low-0.10: continue
		if kind==BUILD.TRIANGLE and BUILD.triangle_distance(node.position-cell_center,turn)>radius: continue
		if kind==BUILD.DIAGONAL and absf(BUILD.triangle_distance(node.position-cell_center,turn))>radius+0.11: continue
		if top<=low-float(site.depth)+0.03 or bottom>=high-0.03: continue
		if area.grow(radius).has_point(Vector2(node.position.x,node.position.z)): return "Espaço ocupado"
	return ""

# Only a successful player placement advances the selection. Loading a save,
# scripted construction and clicking an occupied slot must not change floors.
func place_selected_piece(request: Array) -> String:
	var cell: Vector2i=request[0]
	var kind: int=request[1]
	var turn: int=request[2]
	var level: int=request[3]
	var material: int=int(request[4]) if request.size()>4 else 0
	var flight: bool=kind in [4,BUILD.STAIRS] and rules.survival_mode and player.build_mode and player.build_kind==kind
	var slot:=BUILD.key(cell,kind,turn,level)
	var follow: bool=flight and not is_instance_valid(piece_at(slot))
	var result:=try_build_piece(player,"local",cell,kind,turn,level,material,false)
	if follow and is_instance_valid(piece_at(slot)):
		player.build_level=level+1
		player.build_kind=2
		player.build_auto_snap=true
		return "Mire no topo da escada para encaixar o piso do %dº andar" % (level+2)
	return result

func try_build_piece(actor: Node3D, id: String, cell: Vector2i, kind: int, turn: int, level: int=0,material: int=0,align_roof: bool=true) -> String:
	if client_mode: return "Construção indisponível"
	if align_roof and kind==BUILD.PITCHED_ROOF and BUILD.valid(cell,kind,turn,level):
		var site:=SITE.profile(self,cell,kind,turn,level,id)
		turn=SITE.roof_turn(self,cell,level,site.base,turn)
	var error := build_error(actor,id,cell,kind,turn,level,material)
	if not error.is_empty(): return error
	var state: Dictionary=rules.living(id)
	var changes: Dictionary={}
	var bill:=BUILD.payment(BUILD.material_costs(kind,material),state)
	for key in bill: changes[key]=-int(bill[key])
	if not creative_mode and not RULES.CARRY.try_change(state,changes): return "Materiais insuficientes"
	var placed := spawn_build_piece(cell,kind,turn,id,level,material)
	if is_instance_valid(placed): structure_sound("place",placed.global_position+Vector3.UP*0.7)
	if rules.survival_mode and not creative_mode: rules.gain(rules.living(id),3,0)
	navigation_dirty=true
	if creative_mode: return BUILD.display_name(kind,level)+" construída"
	return "%s construída! -%s" % [BUILD.display_name(kind,level),BUILD.resource_text(bill)]

func spawn_build_piece(cell: Vector2i, kind: int, turn: int, owner: String, level: int=0,material: int=0,saved_base: float=INF) -> Node3D:
	if not BUILD.valid(cell,kind,turn,level): return null
	var piece = PIECE.new()
	piece.world=self
	piece.configure(cell,kind,turn,owner,false,level,material)
	var site:=SITE.profile(self,cell,kind,turn,level,owner)
	if saved_base!=INF:
		site.base=saved_base
		if BUILD.is_floor(kind) and level==0:
			site.depth=maxf(0,saved_base-SITE.terrain_range(terrain,cell,kind==BUILD.TRIANGLE,turn).x)
	piece.set_site(site.base,site.depth)
	add_child(piece)
	build_pieces.append(piece)
	if level==0 and BUILD.is_floor(kind): drive_slabs[cell]=piece
	if kind==BUILD.PITCHED_ROOF: refresh_roof_joint(cell,level)
	return piece

func refresh_roof_joint(cell: Vector2i,level: int) -> void:
	for offset in [Vector2i.ZERO,Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]:
		var roof=piece_at(BUILD.key(cell+offset,BUILD.PITCHED_ROOF,0,level))
		if is_instance_valid(roof) and roof.kind==BUILD.PITCHED_ROOF: roof.refresh_gables(self)

func discard_piece(piece: Node3D) -> void:
	if interaction_highlight.focused==piece: interaction_highlight.clear()
	build_pieces.erase(piece)
	if drive_slabs.get(piece.cell)==piece: drive_slabs.erase(piece.cell)
	if piece.kind==BUILD.PITCHED_ROOF: refresh_roof_joint(piece.cell,piece.level)
	piece.collision_layer=0
	piece.hide()
	piece.queue_free()
	navigation_dirty=true

func collapse_unsupported() -> void:
	# Supports always point to lower slabs/walls; iterate until all dependent pieces fall.
	# A small presentation delay staggers the collapse, without delaying gameplay.
	var changed := true
	var fall_index: int=0
	while changed:
		changed=false
		for piece in build_pieces.duplicate():
			if is_instance_valid(piece) and not supported(piece.cell,piece.kind,piece.turn,piece.builder_id,piece.level):
				var animated: bool=emit_structure_fall(piece,float(fall_index)*0.045)
				if not animated: emit_structure_fx([piece],structure_material(piece),true)
				fall_index+=1
				announce_structure_break(structure_material(piece),piece.global_position+Vector3.UP*0.7,not animated)
				discard_piece(piece)
				changed=true

func destroy_build_piece(piece: Node3D) -> void:
	if not is_instance_valid(piece) or not build_pieces.has(piece): return
	emit_structure_fx([piece],structure_material(piece),true)
	announce_structure_break(structure_material(piece),piece.global_position+Vector3.UP*0.7)
	discard_piece(piece)
	collapse_unsupported()

func remove_owner_pieces(id: String) -> void:
	for piece in build_pieces.duplicate():
		if is_instance_valid(piece) and piece.builder_id==id: discard_piece(piece)
	collapse_unsupported()

# Maintenance uses a server-side ray, never a client-supplied piece ID.
func submit_maintenance(command: String) -> void:
	if player.build_mode or is_instance_valid(player.car) or Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED: return
	if client_mode:
		if network.client_ready: network.request_action.rpc_id(1,command)
	else:
		maintenance_request=command

func maintain_aimed_piece(actor: CharacterBody3D, id: String, command: String) -> String:
	if client_mode or not is_instance_valid(actor) or rules.living(id).is_empty(): return "Manutenção indisponível"
	if is_instance_valid(actor.get("car")): return "Saia do carro"
	var origin: Vector3=actor.global_position+Vector3(0,0.65,0)
	var direction: Vector3
	if actor==player:
		origin=player.camera.global_position
		direction=-player.camera.global_transform.basis.z
	else:
		direction=Basis(Vector3.UP,actor.yaw)*Vector3(0,sin(actor.pitch),-cos(actor.pitch))
	if actor==player and rules.survival_mode:
		var target := local_interaction_target(BUILD.MAINTENANCE_REACH)
		if target.get("kind")=="piece": return maintain_piece(actor,id,target.node,command)
		if target.get("kind") in ["none","world"]:
			var gate := near_open_gate(actor,origin,direction,float(target.get("distance",BUILD.MAINTENANCE_REACH)))
			if is_instance_valid(gate): return maintain_piece(actor,id,gate,command)
		return "Mire em uma peça sua"
	var q := PhysicsRayQueryParameters3D.create(origin,origin+direction*BUILD.MAINTENANCE_REACH,15,[actor.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var aimed: Node3D=hit.get("collider") if not hit.is_empty() else null
	if not is_instance_valid(aimed) or aimed not in build_pieces:
		if command in ["edit_piece","lock_piece"]: aimed=near_open_gate(actor,origin,direction)
	if not is_instance_valid(aimed) or aimed not in build_pieces: return "Mire em uma peça sua"
	return maintain_piece(actor,id,aimed,command)

func near_open_gate(actor: Node3D, origin: Vector3, direction: Vector3, obstruction: float=BUILD.MAINTENANCE_REACH) -> Node3D:
	var best: Node3D
	var distance := BUILD.MAINTENANCE_REACH
	for piece in build_pieces:
		if not is_instance_valid(piece) or piece.is_queued_for_deletion() or (piece.kind!=6 and not BUILD.is_door(piece.kind)) or not piece.gate_open: continue
		if actor==player and rules.survival_mode:
			var aperture := AABB(Vector3(-1.65,0,-0.13),Vector3(3.3,2.1,0.26)) if piece.kind==6 else AABB(Vector3(-0.85,0,-0.13),Vector3(1.70,2.32,0.26))
			var local_origin: Vector3=piece.to_local(origin)
			var local_direction: Vector3=piece.global_transform.basis.inverse()*direction
			var crossing := INTERACTION.segment_distance(aperture,local_origin,local_direction,minf(distance,obstruction))
			if crossing>=minf(distance,obstruction): continue
			best=piece
			distance=crossing
			continue
		var delta: Vector3=piece.global_position+Vector3.UP*1.05-origin
		if delta.length()>distance or delta.normalized().dot(direction)<0.65: continue
		if not clear_shot(actor,piece): continue
		best=piece
		distance=delta.length()
	return best

func maintenance_distance(actor: Node3D, piece: Node3D) -> float:
	# Distance to the piece bounds, not its ground-level pivot.
	var at: Vector3=piece.to_local(actor.global_position+Vector3(0,0.65,0))
	if piece.kind==BUILD.TRIANGLE:
		var point:=Vector2(at.x,at.z)
		var distance:=INF
		var corners:=BUILD.triangle_vertices()
		for i in 3:
			var a:=corners[i]
			var b:=corners[(i+1)%3]
			distance=minf(distance,point.distance_to(Geometry2D.get_closest_point_to_segment(point,Vector2(a.x,a.z),Vector2(b.x,b.z))))
		if at.x>=-1.99 and at.z>=-1.99 and at.x+at.z<=0: distance=0
		return Vector2(distance,at.y-clampf(at.y,-piece.footing_depth,0.18)).length()
	var closest := INF
	for part in BUILD.parts(piece.kind):
		var basis := Basis(Vector3.RIGHT,float(part[2]))
		var local: Vector3=basis.inverse()*(at-part[0])
		var half: Vector3=part[1]*0.5
		var nearest := local.clamp(-half,half)
		closest=minf(closest,local.distance_to(nearest))
	return closest

func entrance_occupied(piece: Node3D) -> bool:
	# Closing adds wood in the opening. Ignore the existing frame and floor,
	# but never trap a player, zombie or vehicle intersecting the new wall.
	var shape := BoxShape3D.new()
	shape.size=Vector3(3.3,2.1,0.38) if piece.kind==6 else Vector3(1.70,2.32,0.28)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape=shape
	q.transform=Transform3D(piece.global_transform.basis,piece.to_global(Vector3(0,1.05 if piece.kind==6 else 1.16,0)))
	q.collision_mask=15
	q.exclude=[piece.get_rid()]
	q.margin=0.02
	for result in get_world_3d().direct_space_state.intersect_shape(q,64):
		var node: Node3D=result.collider
		if node==player or node in mobs or node in remote_players.values(): return true
		if node in cars or node.get_parent() in cars: return true
	return false

func door_sweep_occupied(piece: Node3D, from_angle: float=0.0, to_angle: float=PI/2.0) -> bool:
	# Sample the entire swing, with overlap between samples, not just its endpoints.
	var shape := BoxShape3D.new()
	shape.size=Vector3(BUILD.DOOR_SIZE.x+0.04,BUILD.DOOR_SIZE.y,0.46)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape=shape
	q.collision_mask=15
	q.exclude=[piece.get_rid()]
	var steps := maxi(1,ceili(absf(to_angle-from_angle)/(PI/24.0)))
	for step in range(steps+1):
		q.transform=piece.global_transform*BUILD.door_transform(lerpf(from_angle,to_angle,float(step)/steps))
		for result in get_world_3d().direct_space_state.intersect_shape(q,64):
			var node: Node3D=result.collider
			if node==player or node in mobs or node in remote_players.values(): return true
			if node in cars or node.get_parent() in cars: return true
			if node in build_pieces and node.kind not in [2,3,BUILD.TRIANGLE]: return true
			if node.has_meta("furniture_index") or node.has_meta("resource_key"): return true
			if node is CharacterBody3D: return true
	return false

# Check dependencies without deleting the real piece or triggering collapse.
func demolition_error(piece: Node3D) -> String:
	if not is_instance_valid(piece) or piece not in build_pieces or piece.is_queued_for_deletion(): return "Peça indisponível"
	if piece.door_moving: return "Aguarde a porta parar"
	if piece.locked: return "Destranque a porta primeiro"
	# A shared wall can anchor a deck one cell away plus its cantilever.
	if BUILD.is_wall(piece.kind) or piece.kind in [2,3,BUILD.TRIANGLE,BUILD.DIAGONAL,BUILD.POST,BUILD.BEAM]:
		for other in build_pieces:
			if not is_instance_valid(other) or other==piece or other.is_queued_for_deletion(): continue
			if absi(other.cell.x-piece.cell.x)+absi(other.cell.y-piece.cell.y)>2 or absi(other.level-piece.level)>1: continue
			if supported(other.cell,other.kind,other.turn,other.builder_id,other.level) and not supported(other.cell,other.kind,other.turn,other.builder_id,other.level,piece):
				return "Esta peça sustenta %s no andar %d. Reforce antes de desmontar." % [BUILD.display_name(other.kind,other.level).to_lower(),other.level+1]
	if piece.kind in [2,3,BUILD.TRIANGLE]:
		var top: float=piece.position.y+(BUILD.HEIGHT if piece.kind==3 else 0.0)+0.18
		var area: Rect2=BUILD.footprint(piece.cell,piece.kind,piece.turn)
		if is_instance_valid(survival):
			for furniture in survival.furniture.pieces:
				var at: Vector3=furniture.at
				if absf(at.y-top)<0.24 and area.intersects(furniture.bounds):
					return "Retire os móveis apoiados neste piso"
		for body in mobs+remote_players.values()+[player]:
			if not is_instance_valid(body) or body.is_queued_for_deletion(): continue
			var feet: Vector3=body.global_position-Vector3.UP*0.9
			if piece.kind==BUILD.TRIANGLE and BUILD.triangle_distance(feet-piece.position,piece.turn)>0.35: continue
			if absf(feet.y-top)<0.38 and area.grow(0.35).has_point(Vector2(feet.x,feet.z)):
				return "Há alguém sobre este piso"
	return ""

func dismantle_piece(actor: CharacterBody3D,id: String,piece: Node3D) -> String:
	var error: String=demolition_error(piece)
	if not error.is_empty(): return error
	var reward: Dictionary=BUILD.dismantle_yield(piece.kind,piece.material_kind,piece.hp)
	var state: Dictionary=rules.living(id)
	var receipt:=recover_build_materials(actor,state,reward)
	if not receipt.ok: return receipt.message
	structure_sound("break",piece.global_position+Vector3.UP*0.7)
	discard_piece(piece)
	return "Desmontada • "+str(receipt.message)

func recover_build_materials(actor: CharacterBody3D,state: Dictionary,reward: Dictionary) -> Dictionary:
	var trial: Dictionary=state.duplicate(true)
	var overflow: Dictionary={}
	for key in reward:
		var fit: int=mini(int(reward[key]),RULES.CARRY.space_for(trial,str(key)))
		if fit>0:
			var change: Dictionary={}
			change[key]=fit
			if not RULES.CARRY.try_change(trial,change): return {"ok":false,"message":"Inventário indisponível"}
		if fit<int(reward[key]): overflow[key]=int(reward[key])-fit
	if not overflow.is_empty():
		if actor!=player or not drop_crafted_output(overflow): return {"ok":false,"message":"Libere espaço ou recolha itens do chão"}
	state.merge(trial,true)
	return {"ok":true,"message":"recuperou "+BUILD.resource_text(reward)+(" • excedente no chão" if not overflow.is_empty() else "")}

# Replace a piece in its existing slot. Do not briefly remove its support,
# heal it for free or refund the old recipe during a material change.
func change_piece_material(actor: CharacterBody3D,id: String,piece: Node3D,material: int) -> String:
	if not BUILD.supports_material(piece.kind) or material!=BUILD.normalize_material(piece.kind,material): return "Material incompatível"
	if material==piece.material_kind: return "Já usa este material"
	if piece.door_moving: return "Aguarde a porta parar"
	var costs:=BUILD.payment(BUILD.material_costs(piece.kind,material),rules.living(id))
	var payment: Dictionary={}
	for key in costs: payment[key]=-int(costs[key])
	var state: Dictionary=rules.living(id)
	var trial: Dictionary=state.duplicate(true)
	if not creative_mode and not RULES.CARRY.try_change(trial,payment): return "Materiais insuficientes"
	var replacement: Node3D=spawn_build_piece(piece.cell,piece.kind,piece.turn,id,piece.level,material,piece.base_y)
	if not is_instance_valid(replacement): return "Não foi possível substituir a peça"
	replacement.set_health(BUILD.material_health(piece.kind,piece.material_kind,material,piece.hp))
	if BUILD.is_door(piece.kind):
		replacement.set_door_open(piece.gate_open)
		replacement.set_locked(piece.locked)
	state.merge(trial,true)
	discard_piece(piece)
	structure_sound("repair",replacement.global_position+Vector3.UP*0.7)
	return "Material alterado: "+BUILD.MATERIAL_NAMES[material]+("" if creative_mode else " • -"+BUILD.resource_text(costs))

func maintain_piece(actor: CharacterBody3D, id: String, piece: Node3D, command: String) -> String:
	if client_mode or not is_instance_valid(actor) or rules.living(id).is_empty(): return "Manutenção indisponível"
	if is_instance_valid(actor.get("car")): return "Saia do carro"
	if not is_instance_valid(piece) or not piece in build_pieces or piece.is_queued_for_deletion(): return "Peça indisponível"
	if piece.builder_id!=id: return "Esta estrutura não é sua"
	if maintenance_distance(actor,piece)>BUILD.MAINTENANCE_REACH: return "Muito longe"
	if command=="dismantle_piece" or command.begins_with("material_") or command.begins_with("shape_"):
		if actor!=player or not rules.survival_mode or client_mode or network.dedicated: return "Disponível apenas na sobrevivência local"
		if player.swimming or player.aquatic.underwater: return "Volte à margem"
		if command=="dismantle_piece": return dismantle_piece(actor,id,piece)
		if command.begins_with("shape_"):
			for form in BUILD.WALL_FORMS:
				if command=="shape_%d" % form: return reshape_wall(piece,form,id)
			return "Formato incompatível"
		var suffix: String=command.trim_prefix("material_")
		if suffix not in ["0","1","2"]: return "Material incompatível"
		return change_piece_material(actor,id,piece,int(suffix))
	if command=="repair_piece":
		var cost: int = BUILD.repair_cost(piece.kind,piece.hp,piece.material_kind)
		if cost==0: return "Estrutura intacta"
		var material: String = BUILD.repair_material(piece.kind,piece.material_kind)
		var state: Dictionary=rules.living(id)
		var payment: Dictionary={}
		payment[material]=-cost
		if not creative_mode and not RULES.CARRY.try_change(state,payment): return "%s insuficiente" % BUILD.repair_label(piece.kind,piece.material_kind).capitalize()
		piece.set_health(BUILD.max_health(piece.kind,piece.material_kind))
		structure_sound("repair",piece.global_position+Vector3.UP*0.7)
		if creative_mode: return "Estrutura reparada"
		return "Reparada! -%d %s" % [cost,BUILD.repair_label(piece.kind,piece.material_kind)]
	if command=="lock_piece":
		if piece.kind!=6 and not BUILD.is_door(piece.kind): return "Esta estrutura não possui trava"
		if piece.door_moving: return "Aguarde a porta parar"
		if piece.gate_open: return "Feche antes de trancar"
		if not piece.set_locked(not piece.locked): return "Trava indisponível"
		return "Trancada" if piece.locked else "Destrancada"
	if command=="edit_piece" and piece.locked: return "Trancada • B → Reformar → Destrancar"
	if command=="edit_piece" and BUILD.is_door(piece.kind):
		if piece.door_moving: return "Porta bloqueada: libere o arco" if piece.door_blocked else "Porta em movimento"
		if door_sweep_occupied(piece): return "Porta bloqueada"
		var opening: bool=not piece.gate_open
		piece.begin_door_motion(opening)
		structure_sound("gate_open" if opening else "gate_close",piece.global_position+Vector3.UP*1.05)
		return "Abrindo porta" if opening else "Fechando porta"
	if command=="edit_piece" and piece.kind==6:
		if piece.gate_open and entrance_occupied(piece): return "Portao ocupado"
		piece.set_gate_open(not piece.gate_open)
		structure_sound("gate_open" if piece.gate_open else "gate_close",piece.global_position+Vector3.UP*1.05)
		return "Portao aberto" if piece.gate_open else "Portao fechado"
	if command!="edit_piece" or piece.kind>1: return "Só paredes e entradas podem ser editadas"
	return reshape_wall(piece,1 if piece.kind==0 else 0,id)

func reshape_wall(piece: Node3D,next_kind: int,id: String) -> String:
	if piece.kind not in BUILD.WALL_FORMS or next_kind not in BUILD.WALL_FORMS or next_kind==piece.kind: return "Formato incompatível"
	if piece.locked or piece.gate_open or piece.door_moving: return "Feche e destranque a porta antes de reformar"
	if piece.kind in [1,BUILD.WINDOW] and entrance_occupied(piece): return "Entrada ocupada"
	var state: Dictionary=rules.living(id)
	var bill:=BUILD.payment(BUILD.reshape_cost(piece.kind,next_kind,piece.material_kind),state)
	var debit: Dictionary={}
	for key in bill: debit[key]=-int(bill[key])
	if not creative_mode and not RULES.CARRY.try_change(state,debit): return "Materiais insuficientes"
	# Same edge and supports throughout the edit. No intermediate collapse.
	var replacement:=spawn_build_piece(piece.cell,next_kind,piece.turn,id,piece.level,piece.material_kind,piece.base_y)
	replacement.set_health(BUILD.edited_health(piece.kind,next_kind,piece.hp,piece.material_kind))
	structure_sound("repair",replacement.global_position+Vector3.UP*0.7)
	discard_piece(piece)
	if creative_mode: return BUILD.NAMES[next_kind]+" editada"
	return "%s editada! -%s" % [BUILD.NAMES[next_kind],BUILD.resource_text(bill)]

# The ghost and the submitted piece share the same snapped rotation.
func aimed_build_cell(kind: int, turn: int, level: int) -> Vector2i:
	var cell:=aimed_site_cell(kind,turn,level)
	if player.build_auto_snap:
		if kind==BUILD.PITCHED_ROOF:
			var site:=SITE.profile(self,cell,kind,turn,level,"local")
			player.build_turn=SITE.roof_turn(self,cell,level,site.base,player.build_turn)
		if kind==BUILD.DIAGONAL or (kind==BUILD.TRIANGLE and level>0):
			var foundation=piece_at(BUILD.key(cell,2,0))
			if is_instance_valid(foundation) and foundation.kind==BUILD.TRIANGLE: player.build_turn=foundation.turn
	return cell

func aimed_site_cell(kind: int, turn: int, level: int) -> Vector2i:
	var origin: Vector3=player.camera.global_position
	var forward: Vector3=-player.camera.global_transform.basis.z
	var point := BUILD.aim_point(origin,forward,kind,level)
	var q := PhysicsRayQueryParameters3D.create(origin,origin+forward*BUILD.REACH,1,[player.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty() and hit.collider.name=="NaturalTerrain" and level==0 and not BUILD.is_roof(kind):
		point=hit.position
	if not hit.is_empty() and hit.collider in build_pieces:
		var piece = hit.collider
		if is_instance_valid(piece) and not piece.is_queued_for_deletion():
			point=hit.position
			if player.build_auto_snap and kind==BUILD.BEAM and piece.kind==BUILD.POST and piece.level==level:
				var span:=FRAME.beam_from_post(self,piece,point)
				if not span.is_empty():
					player.build_turn=span.turn
					return span.cell
			if player.build_auto_snap and piece.level==level and ((piece.kind==BUILD.BEAM and kind==BUILD.HALF_WALL) or (piece.kind==BUILD.HALF_WALL and kind==BUILD.BEAM)):
				player.build_turn=piece.turn
				return piece.cell
			# The upper landing is one cell forward. Keep the stairwell open.
			if player.build_auto_snap and piece.kind in [4,BUILD.STAIRS] and kind==2 and level==piece.level+1:
				if piece.to_local(point).z < 0.0:
					return BUILD.edge(piece.cell,piece.turn)-piece.cell
			if player.build_auto_snap and BUILD.is_wall(piece.kind) and piece.level==level:
				if BUILD.is_wall(kind):
					var joint:=BUILD_PLACEMENT.join_wall(self,piece,point,origin)
					if not joint.is_empty():
						player.build_turn=joint.turn
						return joint.cell
				elif BUILD.is_floor(kind) and not player.cottage_plan and point.y-piece.position.y<0.65:
					var sides:=BUILD_PLACEMENT.roof_candidates(piece.cell,piece.turn)
					for side in sides:
						if not is_instance_valid(piece_at(BUILD.key(side,2,0,level))): return side
			if player.build_auto_snap and kind==BUILD.TRIANGLE and level==piece.level+1:
				if piece.kind in [BUILD.DIAGONAL,BUILD.TRIANGLE]: return piece.cell
				if BUILD.is_wall(piece.kind):
					for side in BUILD_PLACEMENT.roof_candidates(piece.cell,piece.turn):
						var lower=piece_at(BUILD.key(side,2,0,level-1))
						if is_instance_valid(lower) and lower.kind==BUILD.TRIANGLE: return side
			if player.build_auto_snap and (BUILD.is_roof(kind) or (kind==2 and level==piece.level+1)):
				if (BUILD.is_wall(piece.kind) or piece.kind==BUILD.BEAM) and piece.level==(level if BUILD.is_roof(kind) else level-1) and hit.position.y>=piece.position.y+BUILD.HEIGHT*0.64:
					var best: Vector2i=piece.cell
					var score: float=-INF
					for candidate in BUILD_PLACEMENT.roof_candidates(piece.cell,piece.turn):
						var occupied: bool=is_instance_valid(piece_at(BUILD.key(candidate,kind,turn,level)))
						var value: float=BUILD_PLACEMENT.roof_snap_score(point,candidate,roof_supports(candidate,"local",piece.level),occupied)
						if value>score:
							best=candidate
							score=value
					return best
				if piece.kind==BUILD.PITCHED_ROOF and piece.level==level:
					if kind==BUILD.PITCHED_ROOF: player.build_turn=piece.turn
					return BUILD.slab_extension(point,piece.cell)
			if piece.kind in [2,3,BUILD.TRIANGLE]:
				if player.build_auto_snap and kind==BUILD.POST and level==BUILD_PLACEMENT.slab_height(piece.kind,piece.level):
					player.build_turn=FRAME.nearest_corner(point,piece)
					return piece.cell
				if player.build_auto_snap and kind==BUILD.TRIANGLE and level==0:
					var extension:=BUILD.slab_extension(point,piece.cell)
					if extension!=piece.cell:
						var back:=BUILD.nearest_edge_turn(BUILD.center(piece.cell),extension,turn)
						var offset: Vector3=(point-BUILD.center(piece.cell)).rotated(Vector3.UP,-back*PI/2)
						player.build_turn=back if offset.x<=0 else posmod(back-1,4)
					return extension
				if player.build_auto_snap and piece.kind==BUILD.TRIANGLE and (BUILD.is_wall(kind) or kind in [BUILD.BEAM,BUILD.HALF_WALL]):
					var local: Vector3=piece.to_local(point)
					player.build_turn=posmod(piece.turn+(1 if local.x<local.z else 0),4)
					return piece.cell
				if player.build_auto_snap and BUILD_PLACEMENT.is_edge(kind) and level==BUILD_PLACEMENT.slab_height(piece.kind,piece.level):
					player.build_turn=BUILD.nearest_edge_turn(point,piece.cell,turn) if kind==BUILD.BEAM else BUILD_PLACEMENT.free_edge(self,point,piece.cell,level,turn)
					return piece.cell
				return BUILD_PLACEMENT.snap_on_slab(point,kind,turn,level,piece.cell,piece.kind,piece.level)
	return BUILD.snap_cell(point,kind,turn)

func hide_build_preview() -> void:
	if is_instance_valid(build_preview): build_preview.hide()
	if is_instance_valid(build_guide): build_guide.hide()

func update_build_guide(cell: Vector2i,kind: int,turn: int,level: int,valid: bool,rating: int=-1) -> void:
	if not is_instance_valid(build_guide):
		build_guide=MeshInstance3D.new()
		build_guide.name="ConstructionGuide"
		build_guide.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		build_guide_material=StandardMaterial3D.new()
		build_guide_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		build_guide_material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		build_guide.material_override=build_guide_material
		add_child(build_guide)
		build_guide_signature=[]
	var signature: Array=[cell,kind,turn,level]
	if signature!=build_guide_signature:
		var mesh := ImmediateMesh.new()
		mesh.surface_begin(Mesh.PRIMITIVE_LINES)
		for vertex in BUILD_PLACEMENT.guide_lines(cell,kind,turn,level): mesh.surface_add_vertex(vertex)
		mesh.surface_end()
		build_guide.mesh=mesh
		build_guide_signature=signature
	var color:=BUILD_PLACEMENT.VALID_COLOR if valid else BUILD_PLACEMENT.INVALID_COLOR
	if valid and rating>=0: color=STABILITY.tint(rating)
	build_guide_material.albedo_color=color
	build_guide.position.y=build_preview.base_y if is_instance_valid(build_preview) else 0.0
	build_guide.show()

func update_build_preview() -> void:
	if not is_instance_valid(player): return
	build_stability_text=""
	if is_instance_valid(build_menu) and not build_menu.tools.mode.is_empty():
		hide_build_preview()
		return
	if not player.build_mode or gameplay_ui_open() or is_instance_valid(player.car) or Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED or rules.living("local").is_empty():
		hide_build_preview()
		return
	var kind: int=player.build_kind
	var turn: int=player.build_turn
	var level: int=player.build_level
	var cell := aimed_build_cell(kind,turn,level)
	turn=player.build_turn
	var material: int=BUILD.normalize_material(kind,player.build_material)
	var site:=SITE.profile(self,cell,kind,turn,level,"local",player.cottage_plan)
	var preview_key := level*BUILD.LEVEL_STRIDE+kind*4+turn+material*(BUILD.MAX_LEVEL+1)*BUILD.LEVEL_STRIDE
	if player.cottage_plan: preview_key+=COTTAGE.PREVIEW_OFFSET
	if not is_instance_valid(build_preview) or build_preview_key!=preview_key or not is_equal_approx(build_preview.footing_depth,site.depth):
		if is_instance_valid(build_preview):
			build_preview.hide()
			build_preview.queue_free()
		build_preview=PIECE.new()
		build_preview.configure(cell,kind,turn,"local",true,level,material)
		build_preview.set_site(site.base,site.depth)
		add_child(build_preview)
		if player.cottage_plan: COTTAGE.preview(build_preview,material)
		build_preview_key=preview_key
	build_preview.cell=cell
	build_preview.base_y=site.base
	build_preview.position=BUILD.location(cell,kind,turn,level)+Vector3.UP*site.base
	if kind==BUILD.PITCHED_ROOF: build_preview.refresh_gables(self)
	build_preview.show()
	if player.cottage_plan:
		build_preview_error=COTTAGE.error(self,cell,turn,material)
		var valid:=build_preview_error.is_empty()
		build_preview.set_valid(valid)
		build_preview.visible=not is_instance_valid(piece_at(BUILD.key(cell,2,0,0)))
		for part in build_preview.get_children():
			if not part.is_in_group("cottage_preview"): continue
			part.set_valid(valid)
			if part.kind==BUILD.PITCHED_ROOF:
				part.cell=cell
				part.base_y=site.base
				part.turn=COTTAGE.roof_direction(self,cell,turn)
				part.rotation.y=(part.turn-turn)*PI/2
				part.refresh_gables(self)
		update_build_guide(cell,kind,turn,level,valid)
		var price: String="Livre" if creative_mode else BUILD.resource_text(BUILD.payment(COTTAGE.cost(material),rules.living("local")))
		interaction_hint.text="Cabana • %s\n%s\nQ gira a entrada • Esc cancela" % [price,"Clique para construir" if valid else build_preview_error]
		return
	build_preview_error=build_error(player,"local",cell,kind,turn,level,material)
	# Keep the guide but never draw the same geometry over the placed piece.
	build_preview.visible=not is_instance_valid(piece_at(BUILD.key(cell,kind,turn,level)))
	var valid:=build_preview_error.is_empty()
	var rating: int=-1
	var stability: String=""
	if STABILITY.overhead(kind,level):
		rating=STABILITY.rating(self,cell,kind,turn,"local",level,site.base)
		stability=STABILITY.summary(rating)
	elif kind==BUILD.BEAM:
		stability="Pilares alinhados %d/2" % FRAME.post_count(self,cell,turn,level,"local",site.base)
	elif kind==BUILD.HALF_WALL:
		stability="Guarda-corpo de 1,40 m • Não sustenta o teto"
	elif level>0:
		stability=BUILD_PLACEMENT.support_text(kind,level,0,supported(cell,kind,turn,"local",level))
	build_preview.set_valid(valid)
	if valid and rating>=0:
		build_preview.ghost_material.albedo_color=Color(STABILITY.tint(rating),0.42)
	build_stability_text=stability
	update_build_guide(cell,kind,turn,level,valid,rating)
	interaction_hint.text=BUILD_PLACEMENT.preview_text(kind,level,rules.living("local"),0,true,build_preview_error,material,creative_mode,stability)
	if site.depth>0.04: interaction_hint.text+="\nFundação nivelada • %.2f m de desnível" % site.depth

func submit_build() -> void:
	if is_instance_valid(build_menu) and not build_menu.tools.mode.is_empty(): return
	if not player.build_mode or gameplay_ui_open() or is_instance_valid(player.car) or Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED: return
	# The displayed ghost is the placement contract. Never recalculate a different
	# target in an input callback; the authority still validates cost and collision.
	var level: int=player.build_level
	var material: int=BUILD.normalize_material(player.build_kind,player.build_material)
	var key: int=level*BUILD.LEVEL_STRIDE+player.build_kind*4+player.build_turn+material*(BUILD.MAX_LEVEL+1)*BUILD.LEVEL_STRIDE
	if player.cottage_plan: key+=COTTAGE.PREVIEW_OFFSET
	if not is_instance_valid(build_preview) or build_preview_key!=key: return
	if not build_preview.visible and build_preview_error.is_empty(): return
	var cell: Vector2i=build_preview.cell
	if not BUILD.valid(cell,player.build_kind,player.build_turn,level): return
	# A red preview never sends a request. The authority still revalidates green.
	if not build_preview_error.is_empty():
		message(build_preview_error)
		return
	if client_mode:
		if network.client_ready: network.request_action.rpc_id(1,"build",BUILD.encode(cell),key)
	else:
		build_request=[cell,player.build_kind,player.build_turn,level,material]
		if player.cottage_plan: build_request.append(true)

func barrier_attackable(piece: Node3D) -> bool:
	if not is_instance_valid(piece) or piece.is_queued_for_deletion(): return false
	if piece.has_meta("site_door"):
		var door: Variant=piece.get_meta("site_door")
		return is_instance_valid(door) and not door.is_queued_for_deletion() and piece in door.leaves and door.attackable()
	return piece in build_pieces and not ((piece.kind==6 or BUILD.is_door(piece.kind)) and piece.gate_open)

func strike_barrier(source: Node3D,piece: Node3D,reach: float,damage: int) -> bool:
	if not is_instance_valid(source) or not barrier_attackable(piece) or damage<=0: return false
	var offset: Vector3=piece.global_position-source.global_position
	if Vector2(offset.x,offset.z).length()>reach or absf(offset.y)>2.0 or not clear_shot(source,piece): return false
	var origin: Vector3=source.global_position+Vector3.UP*0.45
	var endpoint: Vector3=combat_aim(piece)
	var impact: Vector3=endpoint
	var normal: Vector3=(origin-endpoint).normalized()
	var ray:=PhysicsRayQueryParameters3D.create(origin,endpoint,1,[source.get_rid()])
	var hit: Dictionary=get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.get("collider")==piece:
		impact=hit.position
		normal=hit.normal
	if piece.has_meta("site_door"):
		var door=piece.get_meta("site_door")
		if damage<int(door.hp): emit_structure_fx([piece],"wood",false,impact,normal)
		return bool(door.hit(damage,impact))
	if damage<int(piece.hp):
		emit_structure_fx([piece],structure_material(piece),false,impact,normal)
		play_structure_contact(structure_material(piece),impact)
	piece.hit(damage)
	return true

func pursuit_barrier(source: Node3D, target: Vector3, reach: float) -> Node3D:
	var ray_origin := source.global_position+Vector3(0,0.35,0)
	var direction := target-ray_origin
	direction.y=0
	if direction.length_squared()<0.01: return null
	var q := PhysicsRayQueryParameters3D.create(ray_origin,ray_origin+direction.normalized()*reach,1,[source.get_rid()])
	var result := get_world_3d().direct_space_state.intersect_ray(q)
	if result.is_empty(): return null
	var piece: Node3D=result.collider
	if piece.has_meta("site_door") and barrier_attackable(piece): return piece
	if piece in build_pieces and barrier_attackable(piece) and (piece.get("kind")<=1 or piece.get("kind")>=5): return piece
	return null


# Crates are non-solid. The authority alone creates, expires and grants loot.
# Non-expiring crafted overflow uses the same persistent loot payload as dropped items.
# Refuse before spending ingredients if the world has reached the existing crate cap.
func drop_crafted_output(items: Dictionary) -> bool:
	if not is_instance_valid(player) or loot_crates.size()>=LOOT.MAX_CRATES: return false
	var clean: Dictionary=LOOT.ground_contents(items)
	if clean.is_empty(): return false
	# The player feet are a safe, reachable reference even on an upper floor.
	var angle: float=float(loot_crates.size()%8)*TAU/8.0
	var at: Vector3=player.global_position+Vector3(cos(angle),0,sin(angle))*0.24
	at.y=maxf(terrain.surface_height_at(at.x,at.z),player.global_position.y-0.9)
	var crate: Node3D=spawn_loot_crate(at,clean,0.0)
	return is_instance_valid(crate)

# Existing saves already distinguish permanent manual/crafted drops from
# supplies and timed death crates. No new save field is required.
func loose_drop(crate: Node3D) -> bool:
	return rules.survival_mode and not bool(crate.get_meta("supply",false)) and float(crate.get_meta("expiry",0.0))<=0.0

func refresh_loose_drop(crate: Node3D) -> void:
	var previous := crate.get_node_or_null("LooseDropArt")
	if is_instance_valid(previous):
		crate.remove_child(previous)
		previous.queue_free()
	var art := Node3D.new()
	art.name="LooseDropArt"
	crate.add_child(art)
	var payload: Dictionary=crate.get_meta("loot",{})
	var item: Dictionary=payload.get("equipment",{})
	var has_equipment: bool=not item.is_empty()
	if has_equipment:
		match str(item.kind):
			"axe","pick":
				if not PACK_ART.flat_tool(art,item.kind=="axe",int(item.tier),Vector3.UP*0.012,0.54):
					var pivot := Node3D.new()
					art.add_child(pivot)
					pivot.position.y=0.04
					pivot.rotation.x=PI/2.0
					make_held_tool(pivot,str(item.kind)+"_0",int(item.tier))
			"armor":
				var vest := VEST_MODEL.new()
				vest.name="VestDisplay"
				art.add_child(vest)
				vest.configure(int(item.tier),int(item.wear))
				vest.scale=Vector3.ONE*0.82
				vest.rotation.x=-PI/2.0
				vest.position=Vector3(0,0.15,0.22)
			"gun":
				var gun: Node3D=make_weapon_art(art,str(item.model),Vector3(0,0.04,0))
				if not is_instance_valid(gun):
					box(art,Vector3(0,0.09,0),Vector3(0.35,0.12,0.11),Color("41494a"))
			"rod":
				var profile: Dictionary=RULES.CARRY.RODS.profile(int(item.tier))
				box(art,Vector3(-0.22,0.08,0),Vector3(0.26,0.055,0.055),Color("51483b"))
				box(art,Vector3(0.04,0.08,0),Vector3(0.34,0.03,0.03),profile.shaft)
				box(art,Vector3(0.29,0.08,0),Vector3(0.18,0.018,0.018),profile.tip)
				box(art,Vector3(-0.1,0.095,0.055),Vector3(0.09,0.09,0.075),profile.reel)
	# Reuse the small resource props rather than rendering a box per stack.
	# Limit representation to two kinds; the prompt always describes all contents.
	var displayed: int=0
	for kind in payload:
		if kind=="equipment" or not HELD_RESOURCE.COLORS.has(kind): continue
		if displayed>=2: break
		var prop := HELD_RESOURCE.new()
		art.add_child(prop)
		prop.configure(str(kind))
		prop.position=Vector3((-0.25+displayed*0.5) if has_equipment or payload.size()>1 else 0.0,0.12,0.24 if has_equipment else 0.0)
		if str(kind).begins_with("scrap_") or PACK_ART.HELD.has(kind) or RULES.TOOL_PARTS.PARTS.has(kind) or kind in ["medkit","bandage"]:
			PACK_ART.rest_on_floor(prop)
		displayed+=1

func spawn_loot_crate(at: Vector3, items: Dictionary, expiry: float, supply: bool=false,cache_kind: String="",fixture: StaticBody3D=null) -> Node3D:
	var crate := Node3D.new()
	add_child(crate)
	crate.global_position=at
	if not terrain.bridge.is_empty() and RURAL_BRIDGE.bounds(terrain.bridge).has_point(Vector2(at.x,at.z)):
		crate.global_position.y=maxf(at.y,terrain.surface_height_at(at.x,at.z))
	crate.set_meta("loot",LOOT.ground_contents(items) if rules.survival_mode else LOOT.contents(items))
	crate.set_meta("expiry",expiry)
	crate.set_meta("supply",supply)
	if supply and SITE_SUPPLIES.valid_kind(cache_kind): crate.set_meta(SITE_SUPPLIES.META,cache_kind)
	loot_crates.append(crate)
	if supply and is_instance_valid(fixture) and fixture.has_meta("site_fixture_label") and not is_instance_valid(SITE_SUPPLIES.linked_cache(fixture,loot_crates)):
		crate.set_meta(SITE_SUPPLIES.FIXTURE_META,int(fixture.get_meta("site_fixture_index")))
		crate.set_meta("site_fixture_body",fixture)
		fixture.set_meta("site_fixture_cache",crate)
		# The crate remains data-only; any cosmetic stock belongs to the fixture.
		if not network.dedicated:
			var stock=FIXTURE_STOCK.ensure(fixture)
			if is_instance_valid(stock): stock.sync(crate.get_meta("loot",{}))
		return crate
	if not network.dedicated:
		if loose_drop(crate):
			refresh_loose_drop(crate)
			return crate
		var display: Node3D
		if crate.has_meta(SITE_SUPPLIES.META):
			display=model(crate,str(SITE_SUPPLIES.MODELS[cache_kind]),Vector3.ZERO,0.46,0.60)
			if is_instance_valid(display):
				display.name="SiteSupplyArt"
				display.set_meta("source_model",SITE_SUPPLIES.MODELS[cache_kind])
				var dimensions: Vector3=display.get_meta("model_size",Vector3(0.6,0.46,0.6))
				var shrink: float=minf(1.0,0.54/maxf(dimensions.y,0.001))
				display.scale*=shrink
				display.set_meta("model_size",dimensions*shrink)
		if not is_instance_valid(display) and model(crate,"res://assets/blaster/crate-small.glb",Vector3.ZERO,0.46)==null:
			box(crate,Vector3(0,0.23,0),Vector3(0.65,0.46,0.50),Color("a17c46"))
		refresh_loot_vest(crate)
		var label := Label3D.new()
		label.text=SITE_SUPPLIES.label(cache_kind).to_upper() if crate.has_meta(SITE_SUPPLIES.META) else ("SUPRIMENTOS" if supply else ("ITENS" if items.has("equipment") else "RECURSOS"))
		label.position=Vector3(0,0.78,0)
		label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		label.font_size=28
		label.pixel_size=0.004
		label.modulate=Color("f7d68b")
		crate.add_child(label)
	return crate

# The visual is derived from the sanitized loot payload, including after restore.
func refresh_loot_vest(crate: Node3D) -> void:
	if network.dedicated: return
	var fixture: StaticBody3D=SITE_SUPPLIES.linked_body(crate)
	if is_instance_valid(fixture):
		if interaction_highlight.focused==fixture: interaction_highlight.clear()
		var stock=FIXTURE_STOCK.ensure(fixture)
		if is_instance_valid(stock): stock.sync(crate.get_meta("loot",{}))
		return
	if interaction_highlight.focused==crate: interaction_highlight.clear()
	if loose_drop(crate):
		refresh_loose_drop(crate)
		return
	var previous := crate.get_node_or_null("VestDisplay")
	if is_instance_valid(previous):
		crate.remove_child(previous)
		previous.queue_free()
	var equipment: Dictionary=crate.get_meta("loot",{}).get("equipment",{})
	if equipment.get("kind","")!="armor": return
	var vest := VEST_MODEL.new()
	vest.name="VestDisplay"
	crate.add_child(vest)
	vest.configure(int(equipment.tier),int(equipment.wear))
	# Lay the vest on the crate, front facing up, without a collision body.
	vest.scale=Vector3.ONE*0.68
	vest.rotation.x=-PI/2.0
	vest.position=Vector3(0,0.56,0.19)

func discard_loot(crate: Node3D) -> void:
	var fixture: StaticBody3D=SITE_SUPPLIES.linked_body(crate)
	if interaction_highlight.focused==crate or (is_instance_valid(fixture) and interaction_highlight.focused==fixture): interaction_highlight.clear()
	if is_instance_valid(fixture) and fixture.has_meta("site_fixture_cache") and fixture.get_meta("site_fixture_cache")==crate:
		fixture.remove_meta("site_fixture_cache")
		var stock=FIXTURE_STOCK.for_fixture(fixture)
		if is_instance_valid(stock): stock.sync({})
	loot_crates.erase(crate)
	if is_instance_valid(crate):
		crate.hide()
		crate.queue_free()

func expire_loot() -> void:
	for crate in loot_crates.duplicate():
		if not is_instance_valid(crate):
			loot_crates.erase(crate)
		elif float(crate.get_meta("expiry"))>0 and rules.time>=float(crate.get_meta("expiry")):
			discard_loot(crate)

func drop_death_loot(id: String, at: Vector3) -> void:
	if client_mode: return
	var items := LOOT.extract_dead(rules.players.get(id,{}))
	if items.is_empty(): return
	expire_loot()
	if loot_crates.size()>=LOOT.MAX_CRATES:
		# Oldest death crate first; finite supply caches are not displaced.
		for crate in loot_crates:
			if not bool(crate.get_meta("supply")) and float(crate.get_meta("expiry"))>0:
				discard_loot(crate)
				break
	var point := terrain.grounded(Vector3(clampf(at.x,-MAP_EDGE+1,MAP_EDGE-1),0,clampf(at.z,-MAP_EDGE+1,MAP_EDGE-1)))
	# Keep the box above shallow water and on the terrain after owner pieces vanish.
	point.y=maxf(point.y,TERRAIN.WATER_Y)
	spawn_loot_crate(point,items,rules.time+LOOT.LIFETIME)

func spawn_supply_crates() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed=map_seed ^ 391713
	for attempt in range(500):
		if loot_crates.size()>=LOOT.SUPPLY_COUNT: break
		var point := Vector3(rng.randf_range(-MAP_EDGE+5,MAP_EDGE-5),0,rng.randf_range(-MAP_EDGE+5,MAP_EDGE-5))
		if point.length()<12 or not is_open(point,1.0) or not spawn_is_clear(point,1.0): continue
		var spaced := true
		for crate in loot_crates:
			if Vector2(crate.global_position.x-point.x,crate.global_position.z-point.z).length()<12.0: spaced=false
		if not spaced: continue
		var items := {"iron":8,"wood":12,"food":1}
		if rules.survival_mode: items.fuel=2
		spawn_loot_crate(terrain.grounded(point),items,0.0,true)

func nearest_loot(actor: CharacterBody3D) -> Node3D:
	if not is_instance_valid(actor) or is_instance_valid(actor.get("car")): return null
	var nearest: Node3D
	var best := LOOT.REACH
	for crate in loot_crates:
		if not is_instance_valid(crate) or crate.is_queued_for_deletion(): continue
		if float(crate.get_meta("expiry"))>0 and rules.time>=float(crate.get_meta("expiry")): continue
		if is_instance_valid(SITE_SUPPLIES.linked_body(crate)): continue
		var endpoint: Vector3 = crate.global_position+Vector3.UP*(0.16 if loose_drop(crate) else 0.32)
		var distance := actor.global_position.distance_to(endpoint)
		if distance>best: continue
		var origin := actor.global_position+Vector3(0,0.25,0)
		var query := PhysicsRayQueryParameters3D.create(origin,endpoint,1,[actor.get_rid()])
		if not get_world_3d().direct_space_state.intersect_ray(query).is_empty(): continue
		nearest=crate
		best=distance
	return nearest

func submit_loot() -> void:
	if gameplay_ui_open() or player.build_mode or is_instance_valid(player.car): return
	if Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED: return
	if client_mode:
		if network.client_ready: network.request_action.rpc_id(1,"loot")
	else: loot_requested=true

# Searching is a short local transaction, not an inventory or save record.
# Pin the actual crate/fixture pair and revalidate the ray before transferring.
func fixture_search_active() -> bool:
	return search_duration>0.0

func fixture_search_progress() -> float:
	return clampf(search_elapsed/search_duration,0.0,1.0) if fixture_search_active() else 0.0

func fixture_search_seconds(fixture: StaticBody3D) -> float:
	match str(fixture.get_meta("site_fixture_asset","")):
		"kitchenFridge.glb","kitchenCabinet.glb": return 1.65
		"bookcaseOpen.glb","desk.glb": return 1.35
		_: return 0.95

func fixture_search_allowed() -> bool:
	if client_mode or not rules.survival_mode or not is_instance_valid(player) or rules.living("local").is_empty(): return false
	if not is_instance_valid(survival) or resting() or survival.medical_active() or gameplay_ui_open(): return false
	if player.crawling or player.swimming or player.aquatic.underwater or is_instance_valid(player.car) or player.build_mode or furniture_placement_active(): return false
	if is_instance_valid(player.consumption_node) or survival.homestead.fishing>0.0 or survival.homestead.bite>0.0: return false
	return true

# Opening and closing are presentation transitions only. The original
# collider and finite cache remain the sole interaction authority.
# A single replaceable visual receipt follows a successful transfer. No
# gameplay input is blocked and no payload depends on animation completion.
func fixture_pickup_active() -> bool:
	return is_instance_valid(pickup_effect) and not pickup_effect.is_queued_for_deletion()

func cancel_fixture_pickup() -> void:
	if is_instance_valid(pickup_effect):
		pickup_effect.hide()
		pickup_effect.queue_free()
	pickup_effect=null
	pickup_epoch=-1

func begin_fixture_pickup(fixture: StaticBody3D,taken: Dictionary) -> void:
	if network.dedicated or not is_instance_valid(player) or not is_instance_valid(player.camera): return
	var stock=FIXTURE_STOCK.for_fixture(fixture)
	if not is_instance_valid(stock): return
	# Take one representative from the actual successful receipt, even if
	# the transaction granted several types or a compressed stack.
	var source: Node3D
	var kind: String=""
	for i in range(stock.props.size()-1,-1,-1):
		var candidate: Node3D=stock.props[i]
		if not is_instance_valid(candidate): continue
		var key: String=str(candidate.get_meta("stock_kind",""))
		if taken.has(key) and int(taken[key])>0:
			source=candidate
			kind=key
			break
	if not is_instance_valid(source): return
	cancel_fixture_pickup()
	var effect=FIXTURE_PICKUP.new()
	effect.name="FixturePickup"
	player.camera.add_child(effect)
	if not effect.configure(source,kind,taken):
		effect.queue_free()
		return
	pickup_effect=effect
	pickup_epoch=player.pose_epoch
	pickup_origin=player.global_position
	player.viewmodel.hide()

func tick_fixture_pickup(dt: float) -> void:
	if not fixture_pickup_active(): return
	if not is_instance_valid(player) or player.pose_epoch!=pickup_epoch or player.global_position.distance_to(pickup_origin)>0.65 or is_instance_valid(player.car) or player.swimming or player.aquatic.underwater or player.crawling or player.build_mode or fixture_search_active() or is_instance_valid(player.consumption_node) or (gameplay_ui_open() and not loot_results_open()):
		cancel_fixture_pickup()
		return
	if not pickup_effect.advance(dt):
		cancel_fixture_pickup()
		return
	player.viewmodel.hide()

func set_fixture_open(fixture: StaticBody3D,value: bool) -> void:
	var stock=FIXTURE_STOCK.for_fixture(fixture)
	if is_instance_valid(stock): stock.set_open(value)
	var motion=FIXTURE_MOTION.for_fixture(fixture)
	if not is_instance_valid(motion) or not motion.set_open(value): return
	var cue: String=STRUCTURE_AUDIO.fixture_event(motion.asset,value)
	if not cue.is_empty(): structure_sound(cue,fixture.global_position,false)

func begin_fixture_search(crate: Node3D,fixture: StaticBody3D) -> String:
	if fixture_search_active():
		cancel_fixture_search()
		return "Busca interrompida."
	if not fixture_search_allowed() or not is_instance_valid(crate) or not is_instance_valid(fixture): return "Não é possível vasculhar agora."
	if SITE_SUPPLIES.linked_cache(fixture,loot_crates)!=crate: return "Nada para recolher neste móvel."
	cancel_fixture_pickup()
	search_cache=crate
	search_fixture=fixture
	search_origin=player.global_position
	search_epoch=player.pose_epoch
	search_elapsed=0.0
	search_duration=fixture_search_seconds(fixture)
	set_fixture_open(fixture,true)
	player.suppress_attack_until_release=true
	player.suppress_support_until_release=true
	player.right_interaction_consumed=true
	return "Vasculhando "+str(fixture.get_meta("site_fixture_label","móvel"))+"..."

func cancel_fixture_search(reason: String="",keep_open: bool=false) -> void:
	if not keep_open: set_fixture_open(search_fixture,false)
	search_duration=0.0
	search_elapsed=0.0
	search_cache=null
	search_fixture=null
	search_epoch=-1
	if is_instance_valid(player):
		player.update_search_visual()
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): player.suppress_attack_until_release=true
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT): player.suppress_support_until_release=true
	if not reason.is_empty(): message(reason)

func tick_fixture_search(dt: float,captured: bool) -> void:
	if not fixture_search_active(): return
	if not captured or not fixture_search_allowed() or player.pose_epoch!=search_epoch or player.global_position.distance_to(search_origin)>0.35:
		cancel_fixture_search("Busca interrompida.")
		return
	if not is_instance_valid(search_cache) or not is_instance_valid(search_fixture) or SITE_SUPPLIES.linked_cache(search_fixture,loot_crates)!=search_cache:
		cancel_fixture_search("Móvel indisponível.")
		return
	var aimed: Dictionary=local_interaction_target()
	if aimed.get("kind")!="loot" or aimed.get("node")!=search_cache or aimed.get("highlight")!=search_fixture:
		cancel_fixture_search("Busca interrompida: mantenha a mira no móvel.")
		return
	search_elapsed+=maxf(0.0,dt)
	if search_elapsed+0.00001<search_duration: return
	var pinned: Node3D=search_cache
	var body: StaticBody3D=search_fixture
	cancel_fixture_search("",true)
	if not is_instance_valid(loot_menu) or not loot_menu.open(pinned,body):
		set_fixture_open(body,false)
		message("Não foi possível abrir os suprimentos.")
	refresh()

# A revealed fixture remains accessible only while its exact physical ray,
# proximity and the player's life/pose are valid. GUI never bypasses this.
func fixture_loot_access(crate: Node3D,body: StaticBody3D,at: Vector3,epoch: int) -> bool:
	if client_mode or not rules.survival_mode or not is_instance_valid(player) or rules.living("local").is_empty(): return false
	if not is_instance_valid(crate) or crate.is_queued_for_deletion() or not is_instance_valid(body): return false
	if SITE_SUPPLIES.linked_cache(body,loot_crates)!=crate: return false
	if player.pose_epoch!=epoch or player.global_position.distance_to(at)>0.45: return false
	if player.swimming or player.aquatic.underwater or player.crawling or is_instance_valid(player.car) or player.build_mode or resting(): return false
	if not is_instance_valid(survival) or survival.medical_active() or furniture_placement_active(): return false
	var aimed: Dictionary=local_interaction_target()
	return aimed.get("kind")=="loot" and aimed.get("node")==crate and aimed.get("highlight")==body

func take_searched_loot(crate: Node3D,key: String,count: int) -> String:
	if not loot_results_open() or loot_menu.target!=crate or not loot_menu.valid_target(): return "Coleta interrompida."
	return transfer_loot(crate,"local",key,count)

func collect_loot(actor: CharacterBody3D, id: String) -> String:
	if client_mode or rules.living(id).is_empty(): return "Coleta indisponível"
	if actor==player and loot_results_open(): return "Escolha os itens na janela de suprimentos."
	if actor==player and fixture_search_active():
		cancel_fixture_search()
		return "Busca interrompida."
	var crate: Node3D
	if actor==player and rules.survival_mode:
		var target := local_interaction_target()
		if target.get("kind")=="loot": crate=target.node
	else: crate=nearest_loot(actor)
	if not is_instance_valid(crate): return "Nenhum suprimento na mira e ao alcance"
	if actor==player and rules.survival_mode:
		var linked: StaticBody3D=SITE_SUPPLIES.linked_body(crate)
		if is_instance_valid(linked): return begin_fixture_search(crate,linked)
	return transfer_loot(crate,id)

# The existing single transfer authority handles both immediate ground pickup
# and the filtered, quantity-limited results menu.
func transfer_loot(crate: Node3D,id: String,only_key: String="",count: int=0) -> String:
	if client_mode or not is_instance_valid(crate) or crate.is_queued_for_deletion() or crate not in loot_crates: return "Suprimentos indisponíveis."
	var items: Dictionary=crate.get_meta("loot",{})
	var state: Dictionary=rules.living(id)
	if state.is_empty() or (not only_key.is_empty() and (not items.has(only_key) or count<=0)): return "Item indisponível."
	var taken: Dictionary={}
	var remaining: Dictionary=items.duplicate(true)
	if rules.survival_mode and (only_key.is_empty() or only_key=="equipment") and items.has("equipment") and RULES.CARRY.receive_equipment(state,items.equipment):
		taken.equipment=items.equipment
		remaining.erase("equipment")
	for key in items:
		if key=="equipment" or (not only_key.is_empty() and key!=only_key): continue
		var requested: int=int(items[key]) if only_key.is_empty() else mini(int(items[key]),count)
		var amount: int=mini(requested,RULES.CARRY.space_for(state,str(key))) if rules.survival_mode else requested
		if amount<=0: continue
		state[key]=int(state.get(key,0))+amount
		taken[key]=amount
		remaining[key]-=amount
		if int(remaining[key])==0: remaining.erase(key)
	if taken.is_empty():
		if (only_key.is_empty() or only_key=="equipment") and items.has("equipment") and items.equipment.kind=="gun" and items.equipment.model in state.get("owned_weapons",[]): return "Você já possui esta arma"
		return "Sem espaço para recolher"
	if rules.survival_mode and id=="local" and is_instance_valid(inventory): inventory.apply_selected()
	var fixture: StaticBody3D=SITE_SUPPLIES.linked_body(crate)
	if is_instance_valid(fixture):
		# Snapshot before sync/discard removes or rebuilds the original art.
		if id=="local": begin_fixture_pickup(fixture,taken)
		structure_sound("chest",fixture.global_position)
	if not remaining.is_empty():
		crate.set_meta("loot",remaining)
		refresh_loot_vest(crate)
		return "+ " + LOOT.describe(taken)+(" | restante no móvel" if is_instance_valid(fixture) else (" | restante no chão" if loose_drop(crate) else " | restante na caixa"))
	# All caches belonging to a site share the original single reward and XP.
	# Generic supply/death crates retain their existing independent bonus.
	var site_feedback: String=""
	if is_instance_valid(survival) and crate.has_meta("site_id"):
		var site_id: int=int(crate.get_meta("site_id"))
		var remaining_caches: int=SITE_SUPPLIES.count_remaining(loot_crates,site_id,crate)
		if remaining_caches>0:
			site_feedback=" | Restam %d esconderijo(s) no local" % remaining_caches
		elif site_id>=0 and site_id<survival.settlement.sites.size() and site_id not in survival.recovered_sites:
			rules.gain(state,5,0)
			site_feedback=survival.on_site_recovered(site_id)
	elif rules.survival_mode and (bool(crate.get_meta("supply")) or float(crate.get_meta("expiry"))>0):
		rules.gain(state,5,0)
	# Remove synchronously from the authority list before another request runs.
	discard_loot(crate)
	return "+ " + LOOT.describe(taken)+site_feedback

func drop_harvest_overflow(point: Vector3,kind: String,amount: int) -> bool:
	if amount<=0: return true
	var at: Vector3=point
	at.y=terrain.surface_height_at(at.x,at.z)
	for crate in loot_crates:
		if not is_instance_valid(crate) or crate.is_queued_for_deletion() or not loose_drop(crate): continue
		var payload: Dictionary=crate.get_meta("loot",{})
		if crate.global_position.distance_to(at)<=3.0 and payload.has(kind) and not payload.has("equipment"):
			payload[kind]=int(payload[kind])+amount
			crate.set_meta("loot",payload)
			if not network.dedicated: refresh_loose_drop(crate)
			return true
	if loot_crates.size()>=LOOT.MAX_CRATES: return false
	return is_instance_valid(spawn_loot_crate(at,{kind:amount},0.0))
