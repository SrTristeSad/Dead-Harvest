extends SceneTree
## Full offline world and save roundtrip. Must run with an isolated XDG_DATA_HOME.
## Example: XDG_DATA_HOME=/tmp/dead_harvest_checks/smoke godot --headless --path . -s tests/world_smoke_026_test.gd -- --seed=26026
var failures: int = 0
var checks: int = 0

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ", label)

func _initialize() -> void:
	var data_root: String = OS.get_environment("XDG_DATA_HOME").replace("\\", "/")
	var user_path: String = OS.get_user_data_dir().replace("\\", "/")
	if not data_root.is_absolute_path() or not data_root.contains("/dead_harvest_checks/") or not user_path.begins_with(data_root + "/"):
		printerr("REFUSED: set XDG_DATA_HOME to an isolated absolute directory containing /dead_harvest_checks/.")
		quit(2)
		return
	call_deferred("run")

func new_world(resume: bool):
	var world = load("res://game/main.tscn").instantiate()
	root.add_child(world)
	current_scene = world
	world.resume_requested = resume
	if is_instance_valid(world.network.lobby):
		world.network.lobby.queue_free()
	world.start_match(false)
	return world

func run() -> void:
	var world = new_world(false)
	check(world.started and world.rules.survival_mode and not world.client_mode, "offline survival started")
	check(is_instance_valid(world.player) and is_instance_valid(world.player.camera), "player and camera generated")
	check(is_instance_valid(world.survival_hud) and world.survival_hud.visible,"survival HUD active")
	check(world.survival_hud.last_view.equipment.contains("Machado"),"initial equipped axe visible")
	check(world.survival_hud.last_view.capacity==2,"initial physical hand capacity shown")
	check(world.starter_panel.visible and world.survival.starter_guide.current.id=="pack","new world shows first starter step")
	var old_needs: Vector2=Vector2(world.survival.hunger,world.survival.thirst)
	world.survival.hunger=19.0
	world.survival.thirst=8.0
	world.refresh()
	check(world.survival_hud.last_view.rings[1].pct==19.0 and world.survival_hud.last_view.rings[2].pct==8.0,"HUD uses actual needs")
	check(world.survival_hud.last_view.warning.contains("Sede crítica"),"HUD critical warning")
	world.survival.hunger=old_needs.x
	world.survival.thirst=old_needs.y
	world.refresh()
	world.interaction_hint.text="Teste de interação"
	world.sync_hint_panel()
	check(world.interaction_panel.visible,"interaction panel follows hint")
	world.interaction_hint.text=""
	world.sync_hint_panel()
	check(not world.interaction_panel.visible,"interaction panel clears")
	check(world.resource_nodes.size() > 0 and world.deposits.is_empty(), "only natural wood and stone sources generated")
	var nature_instances: int=0
	var mesh_ids: Dictionary={}
	var mineral_instances: int=0
	var mineral_ids: Dictionary={}
	var missing_visuals: int=0
	for item in world.resource_nodes.values():
		var visual: MeshInstance3D=item.node.get_node_or_null("TreeVisual" if item.kind=="wood" else "MineralVisual")
		if not is_instance_valid(visual) or visual.mesh==null:
			missing_visuals+=1
			continue
		if item.kind=="wood" and visual.mesh in world.vegetation.meshes.values():
			nature_instances+=1
			mesh_ids[visual.mesh.get_instance_id()]=true
		elif item.kind!="wood" and visual.mesh in world.mineral_visuals.meshes.values():
			mineral_instances+=1
			mineral_ids[visual.mesh.get_instance_id()]=true
		else: missing_visuals+=1
	check(missing_visuals==0,"all natural resources use shared current visual meshes")
	check(nature_instances>50 and mesh_ids.size()<=6 and nature_instances>mesh_ids.size(),"tree meshes reused in actual world")
	check(mineral_instances>0 and mineral_ids.size()<=world.MINERAL_VISUALS.VARIANTS and mineral_instances>mineral_ids.size(),"ordinary stone meshes reused in actual world")
	check(world.vegetation.meshes.size()<=10 and world.mineral_visuals.meshes.size()<=48,"bounded shared mesh catalogues")
	check(world.resource_layout==world.RESOURCE_DISTRIBUTION.CURRENT_LAYOUT,"new resource layout enabled")
	var mineral_totals: Dictionary={"ore":0,"coal":0,"copper":0}
	var starter_totals: Dictionary={"wood":0,"stone":0}
	for item in world.resource_nodes.values():
		var kind: String=str(item.kind)
		if mineral_totals.has(kind): mineral_totals[kind]+=1
		if starter_totals.has(kind):
			var at: Vector3=item.node.position
			var distance: float=Vector2(at.x,at.z).length()
			if distance>=world.RESOURCE_DISTRIBUTION.STARTER_MIN and distance<=world.RESOURCE_DISTRIBUTION.STARTER_MAX: starter_totals[kind]+=1
	check(mineral_totals=={"ore":0,"coal":0,"copper":0},"no exposed mineral deposits")
	check(starter_totals.wood>=3 and starter_totals.stone>=2,"starter wood and stone in walking range")
	check(world.cars.size() == world.CAR_COUNT, "vehicle population generated")
	check(world.mobs.size() + world.pending.size() == world.ZOMBIE_COUNT, "zombie population generated or queued")
	var animated_count: int=0
	for mob in world.mobs:
		if is_instance_valid(mob.animation) and mob.animation_motion.clips.has("Idle") and mob.animation_motion.clips.has("Death"): animated_count+=1
	check(animated_count==world.mobs.size() and animated_count>0,"all spawned zombies bind imported animations")
	check(not world.minimap.visible and not world.status_panel.visible and not world.controls_hint.visible,"hardcore layout hides old panels by default")
	check(world.survival_hud.get_parent()!=world.status_panel,"hardcore HUD independent of old status panel")
	var initial_map_updates: int=world.minimap_cadence.updates
	world.toggle_survival_map()
	check(world.minimap.visible,"on-demand minimap opens")
	var initial_time: float = world.rules.time
	for frame in range(30):
		await physics_frame
	await process_frame
	check(world.rules.time > initial_time, "world simulation advanced")
	check(world.minimap_cadence.updates>initial_map_updates and world.minimap_cadence.updates-initial_map_updates<30,"minimap redraws are capped independently of physics")
	world.toggle_survival_map()
	check(not world.minimap.visible,"on-demand minimap closes")
	var hidden_updates: int=world.minimap_cadence.updates
	world.update_minimap(1.0)
	check(world.minimap_cadence.updates==hidden_updates,"hidden minimap skips redraws")
	check(world.inventory.sync_cache.runs>0,"inventory reconciliation cache used in world")
	check(world.player.global_position.is_finite(), "player transform remains finite")
	# Exercise the real local CharacterBody3D, including the submerged floor collision.
	var before_swim: Vector3=world.player.global_position
	var lake: Vector2=world.terrain.lake_center
	world.player.global_position=Vector3(lake.x,world.terrain.height_at(lake.x,lake.y)+0.92,lake.y)
	world.player.velocity=Vector3.ZERO
	for frame in range(150):
		await physics_frame
	check(world.player.swimming,"player actually swims in the deep lake")
	check(absf(world.player.global_position.y-world.TERRAIN.SWIM_CENTER)<0.15,"player rises to water surface with real collision")
	check(world.player.camera.global_position.y>world.TERRAIN.WATER_Y,"surface swimming keeps camera above water")
	# Drive the same dive state as Ctrl, hold beneath the surface, then ascend.
	world.player.aquatic.diving=true
	world.player.global_position.y=world.TERRAIN.WATER_Y-1.2
	world.player.velocity=Vector3.ZERO
	for frame in range(15): await physics_frame
	check(world.player.aquatic.underwater and world.player.aquatic.air<30.0,"real submerged camera consumes oxygen")
	check(world.underwater_overlay.visible and world.player.camera.environment==world.underwater_environment,"underwater atmosphere only on diving camera")
	check(is_instance_valid(world.player.swim_rig) and world.player.swim_rig.visible and not world.player.viewmodel.visible,"swim arms replace held equipment")
	var old_hp: int=int(world.rules.players["local"].hp)
	var old_armor_wear: int=int(world.rules.players["local"].get("armor_wear",0))
	world.safe=0.0
	# Headless input has no captured mouse; automatic menu ascent may have
	# reached the surface during the earlier frames. Pin the submerged pose
	# for this isolated breath step and let the next real frames resurface.
	world.player.global_position.y=world.TERRAIN.WATER_Y-1.45
	world.player.velocity=Vector3.ZERO
	check(world.player.camera.global_position.y<world.TERRAIN.WATER_Y-0.5,"drowning fixture camera actually submerged")
	world.player.aquatic.air=0.0
	world.player.aquatic.drown_clock=0.99
	# Call the real player's breath step in isolation: concurrent zombie hits
	# and the order of physics_frame signals must not affect exact HP assertions.
	world.player.update_aquatic(0.02,false)
	print("Drown fixture: HP ",old_hp," -> ",world.rules.players["local"].hp,", air=",world.player.aquatic.air,", clock=",world.player.aquatic.drown_clock,", underwater=",world.player.aquatic.underwater,", safe=",world.safe)
	check(int(world.rules.players["local"].hp)==old_hp-5,"oxygen exhaustion damages actual player")
	check(int(world.rules.players["local"].get("armor_wear",0))==old_armor_wear,"drowning ignores armor")
	world.rules.players["local"].hp=old_hp
	world.player.aquatic.diving=false
	for frame in range(120): await physics_frame
	check(not world.player.aquatic.underwater and world.player.aquatic.air>0.0,"ascent restores breathing")
	check(not world.underwater_overlay.visible and world.player.camera.environment==null,"surface atmosphere restored")
	world.player.aquatic.reset()
	world.player.global_position=before_swim
	world.player.velocity=Vector3.ZERO
	for frame in range(2):
		await physics_frame
	check(not world.player.swimming,"player resumes walking out of water")
	check(world.survival.exploration_layout==world.survival.SETTLEMENT.COMMUNITY_LAYOUT,"new community layout enabled")
	var grain: Texture2D=world.terrain_surface_material.get_shader_parameter("surface_grain")
	check(is_instance_valid(grain) and grain.get_width()==256 and grain.get_height()==256,"terrain uses shared seamless grain")
	check(grain==world.TERRAIN.ground_grain(),"ground grain texture reused")
	for site in world.survival.settlement.sites:
		var site_root: Node3D=world.get_node_or_null("ExplorationSite_%d" % int(site.id))
		check(is_instance_valid(site_root),"site root exists")
		if is_instance_valid(site_root):
			check(site_root.find_children("*","Label3D",true,false).is_empty(),"no floating site names")
	var community_count: int=0
	var space: PhysicsDirectSpaceState3D=world.get_world_3d().direct_space_state
	for site in world.survival.settlement.sites:
		if int(site.id) not in world.survival.SETTLEMENT.COMMUNITY.IDS: continue
		community_count+=1
		var at: Vector3=site.at
		var query := PhysicsRayQueryParameters3D.create(at+Vector3(0,12,-2.75),at+Vector3(0,1,-2.75),1)
		var hit: Dictionary=space.intersect_ray(query)
		check(not hit.is_empty() and float(hit.get("position",Vector3.ZERO).y)>2.6,"community roof physically blocks rain: "+str(site.id))
		var cache_count: int=0
		for crate in world.loot_crates:
			if int(crate.get_meta("site_id",-1))==int(site.id):
				cache_count+=1
				var planned: Array[Dictionary]=world.survival.SETTLEMENT.cache_plan(int(site.id))
				var slot: Dictionary={}
				for cache in planned:
					if cache.kind==crate.get_meta(world.SITE_SUPPLIES.META,""): slot=cache
				check(not slot.is_empty() and crate.position.distance_to(at+slot.get("at",Vector3.INF))<0.1,"themed community cache accessible position")
		check(cache_count==3,"three distinct finite caches per community site")
	check(community_count==2,"both community buildings present on smoke seed")
	check(world.survival.settlement.notes.size()==9,"nine authored interior discoveries in expanded world")
	var trace_records: Dictionary={}
	for id in world.survival.settlement.ATMOSPHERE.PROFILES:
		var art: MeshInstance3D=world.get_node_or_null("ExplorationSite_%d/AbandonmentTraces" % id)
		check(is_instance_valid(art) and art.mesh.get_surface_count()==1,"interior contains a single combined abandonment mesh")
		if not is_instance_valid(art): continue
		trace_records[id]=art.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		check(int(art.get_meta("trace_count",0))<=world.survival.settlement.ATMOSPHERE.LIMIT and art.get_child_count()==0,"ambient traces add no collision or gameplay entity")
	
	for note in world.survival.settlement.notes.values():
		check(note.find_children("*","MeshInstance3D",true,false).size()>0 and note.find_children("*","CollisionShape3D",true,false).is_empty(),"notes are visible paper without movement obstruction")
	for site in world.survival.settlement.sites:
		var budget: Dictionary={}
		var cache_count: int=0
		for crate in world.loot_crates:
			if int(crate.get_meta("site_id",-1))!=int(site.id): continue
			cache_count+=1
			var fixture: StaticBody3D=world.SITE_SUPPLIES.linked_body(crate)
			if is_instance_valid(fixture):
				check(fixture.find_children("*","MeshInstance3D",true,false).size()>0 and crate.get_child_count()==0,"cache uses existing fixture art without a duplicate model")
				check(world.SITE_SUPPLIES.linked_cache(fixture,world.loot_crates)==crate,"fixture points to single authoritative cache")
				var stock=world.FIXTURE_STOCK.for_fixture(fixture)
				check(is_instance_valid(stock),"linked cache has its own cosmetic stock")
				if is_instance_valid(stock):
					var visual_total: Dictionary={}
					for prop in stock.props:
						var kind: String=str(prop.get_meta("stock_kind"))
						visual_total[kind]=int(visual_total.get(kind,0))+int(prop.get_meta("stock_amount"))
						check(prop.find_children("*","CollisionShape3D",true,false).is_empty(),"stock props add no collisions")
						var placement: Dictionary=prop.get_meta("stock_slot")
						var bounds:=AABB()
						var found: bool=false
						for mesh in prop.find_children("*","MeshInstance3D",true,false):
							var local: AABB=(stock.props_root.global_transform.affine_inverse()*mesh.global_transform)*mesh.get_aabb()
							bounds=bounds.merge(local) if found else local
							found=true
						var fit: Vector3=placement.fit
						var at: Vector3=placement.at
						var cell_bounds:=AABB(at-Vector3(fit.x*0.5,0,fit.z*0.5),fit).grow(0.002)
						check(found and cell_bounds.encloses(bounds),"resource art fits native furniture compartment")
					check(visual_total==crate.get_meta("loot") and stock.props.size()<=world.FIXTURE_STOCK.MAX_PROPS,"stock represents exactly the authored finite payload")
					if fixture.has_meta("fixture_stock_decoration"):
						check(not fixture.get_meta("fixture_stock_decoration").visible,"static supplies do not duplicate real stock")
			else: check(is_instance_valid(crate.get_node_or_null("SiteSupplyArt")),"ground site cache uses original model")
			for key in crate.get_meta("loot",{}):
				budget[key]=int(budget.get(key,0))+int(crate.get_meta("loot")[key])
		var expected_count: int=3 if world.SITE_SUPPLIES.EXTRA_FIXTURES.has(int(site.id)) else 2
		check(cache_count==expected_count and budget==world.survival.SETTLEMENT.reward_for(int(site.id)),"world site cache budget is unchanged")
	check(world.loot_crates.size()<world.LOOT.MAX_CRATES,"finite caches leave space for player drops")
	check(is_instance_valid(world.player.hand_rig), "first-person hand rig created during gameplay")
	check(not world.player.hand_rig.left_hand.visible, "initial tool uses one-hand pose")

	# Use real station UI authorization and recipes, with fixture materials.
	var player_state: Dictionary = world.rules.players["local"]
	var original_player: Dictionary=player_state.duplicate(true)
	# Right-click uses the selected meal, with one consumption per action.
	var before_food_camera: Vector3=world.player.camera.rotation
	var before_food_position: Vector3=world.player.global_position
	var before_food_hunger: float=world.survival.hunger
	var before_food_thirst: float=world.survival.thirst
	player_state.food=2
	world.RULES.CARRY.sync(player_state)
	var food_slot: int=-1
	for i in range(world.RULES.CARRY.quick_count(player_state)):
		if world.RULES.CARRY.stack(player_state,str(player_state.carry_slots[i])).get("kind","")=="food": food_slot=i
	check(food_slot>=0,"meal fits second hand without backpack")
	if food_slot>=0:
		# Headless tests cannot capture the physical mouse. Set the same active
		# slot and apply it without bypassing the production consumption logic.
		player_state.carry_selected=food_slot
		world.inventory.apply_selected()
		check(world.RULES.CARRY.selected_stack_kind(player_state)=="food","meal is equipped before contextual use")
		world.survival.hunger=40.0
		world.player.camera.look_at(world.player.camera.global_position+Vector3(0,1,-0.1))
		check(world.execute_contextual_interaction(),"right mouse consumes selected food")
		check(int(player_state.food)==1 and world.survival.hunger==70.0,"one meal restores satiety")
		check(world.execute_contextual_interaction() and int(player_state.food)==1,"consumption animation prevents repeated meal")
		world.player.cancel_consumption()
	# Healing is a completed transaction, not a cosmetic animation callback.
	player_state.clear()
	player_state.merge(original_player,true)
	player_state.bandage=2
	player_state.hp=world.rules.max_health("local")-40
	world.RULES.CARRY.sync(player_state)
	var bandage_slot: int=-1
	for i in range(world.RULES.CARRY.quick_count(player_state)):
		if world.RULES.CARRY.stack(player_state,str(player_state.carry_slots[i])).get("kind","")=="bandage": bandage_slot=i
	check(bandage_slot>=0,"curatives are physical quick-slot stacks")
	if bandage_slot>=0:
		player_state.carry_selected=bandage_slot
		world.inventory.apply_selected()
		world.player.camera.look_at(world.player.camera.global_position+Vector3(0,1,-0.1))
		var health_before: int=int(player_state.hp)
		check(world.execute_contextual_interaction() and world.survival.medical_active(),"right click starts treatment")
		world.survival.tick_medical(1.0)
		check(player_state.bandage==2 and int(player_state.hp)==health_before,"no premature consumption or healing")
		world.execute_contextual_interaction()
		world.survival.tick_medical(0.9)
		check(not world.survival.medical_active() and player_state.bandage==1 and int(player_state.hp)==health_before+18,"completed treatment charges and heals exactly once")
		world.survival.tick_medical(30.0)
		check(player_state.bandage==1 and int(player_state.hp)==health_before+18,"completed treatment cannot duplicate")
		world.execute_contextual_interaction()
		world.survival.cancel_medical("Tratamento interrompido.")
		check(player_state.bandage==1 and int(player_state.hp)==health_before+18,"interrupted treatment consumes nothing")
		world.execute_contextual_interaction()
		world.player.cancel_consumption()
		world.survival.tick_medical(5.0)
		check(not world.survival.medical_active() and player_state.bandage==1,"cancelled rig prevents healing")
		var safe_before_wound: float=world.safe
		world.safe=0.0
		world.hurt_player(3,"",false)
		check(world.WOUNDS.severity(player_state)==0,"ordinary need damage does not bleed")
		world.hurt_player(8,"",false,"melee")
		check(world.WOUNDS.severity(player_state)==1 and world.survival_hud.last_view.warning.contains("Sangramento leve"),"real contact creates visible wound")
		world.execute_contextual_interaction()
		check(world.survival.medical_active(),"wounded player can treat")
		var before_pulse: int=int(player_state.hp)
		world.survival.tick_wounds(6.0)
		check(world.survival.medical_active() and int(player_state.hp)==before_pulse-1,"bleeding pulse never cancels its own treatment")
		world.survival.tick_medical(1.9)
		check(world.WOUNDS.severity(player_state)==0 and player_state.bandage==0 and int(player_state.hp)==before_pulse+17,"curative stops bleeding and heals once")
		world.safe=safe_before_wound
	# Water surface plane must be within reach and not behind geometry.
	var water_point: Vector2=world.terrain.lake_center
	world.player.global_position=Vector3(water_point.x,world.TERRAIN.WATER_Y+1.0,water_point.y)
	world.player.camera.look_at(Vector3(water_point.x+0.2,world.TERRAIN.WATER_Y,water_point.y),Vector3.UP)
	world.player.swimming=false
	world.player.aquatic.underwater=false
	check(world.can_drink_at_aim({"distance":3.0}),"aim intersects actual water")
	check(not world.can_drink_at_aim({"distance":0.2}),"solid object blocks drinking")
	world.player.swimming=true
	check(not world.can_drink_at_aim({"distance":3.0}),"cannot drink while swimming")
	world.player.swimming=false
	world.player.global_position=before_food_position
	world.player.camera.rotation=before_food_camera
	world.survival.hunger=before_food_hunger
	world.survival.thirst=before_food_thirst
	player_state.clear()
	player_state.merge(original_player,true)
	world.inventory.apply_selected()
	player_state.wood=8
	world.RULES.CARRY.sync(player_state)
	world.refresh()
	var inventory_key := InputEventKey.new()
	inventory_key.keycode=KEY_E
	inventory_key.pressed=true
	world._input(inventory_key)
	check(world.inventory.opened and not world.survival.market_open,"E opens integrated inventory without backpack")
	var craft_panel=world.inventory.inventory_craft
	check(craft_panel.free_grid.visible and craft_panel.free_grid.side==2,"E shows free crafting first")
	world.inventory.open_basic_craft()
	check(is_instance_valid(craft_panel) and craft_panel.ingredients.size()==4,"actual 2x2 fabrication area")
	check(craft_panel.picker.get_combined_minimum_size().y<=48,"recipe picker stays compact with selected item")
	check(craft_panel.picker.get_item_icon(0)==null,"full-size source icons cannot inflate selector")
	check(world.RULES.CARRY.capacity(player_state)==2 and world.RULES.CARRY.pack_tier(player_state)==0,"fabrication does not require backpack")
	var material_slot: int=-1
	for i in range(player_state.carry_slots.size()):
		if world.RULES.CARRY.stack(player_state,str(player_state.carry_slots[i])).get("kind","")=="wood": material_slot=i
	check(material_slot>=0,"wood stack available for drag")
	if material_slot>=0:
		check(craft_panel.ingredients[0]._can_drop_data(Vector2.ZERO,{"carry_slot":material_slot}),"ingredient accepts correct inventory stack")
		check(not craft_panel.ingredients[2]._can_drop_data(Vector2.ZERO,{"carry_slot":material_slot}),"empty component rejects stack")
		craft_panel.ingredients[0]._drop_data(Vector2.ZERO,{"carry_slot":material_slot})
		check(int(craft_panel.reserved.get(0,0))==2 and craft_panel.action.disabled,"partial material reservation not enough")
		craft_panel.clear_cell(0)
		check(craft_panel.reserved.is_empty() and player_state.wood==8,"clear cell returns reservation without consumption")
	craft_panel.fill_ingredients()
	check(not craft_panel.action.disabled,"wooden pick recipe ready despite full hands")
	check(craft_panel.status.text.contains("no chão"),"full inventory previews ground result")
	var before_wood: int=int(player_state.wood)
	world.inventory.close()
	check(player_state.wood==before_wood and craft_panel.reserved.is_empty(),"closing fabrication releases virtual ingredients without loss")
	world.inventory.open()
	world.inventory.open_basic_craft()
	craft_panel.fill_ingredients()
	var original_crates: int=world.loot_crates.size()
	var original_tools: int=world.rules.tool_items("local").size()
	craft_panel.execute_selected()
	check(player_state.wood==4,"craft consumes exact four wood")
	check(world.rules.tool_items("local").size()==original_tools,"full hands do not grant invisible equipment")
	check(world.loot_crates.size()==original_crates+1,"crafted overflow creates collectible ground item")
	if world.loot_crates.size()>original_crates:
		var crafted_crate: Node3D=world.loot_crates.back()
		var crafted_payload: Dictionary=crafted_crate.get_meta("loot")
		check(crafted_payload.get("equipment",{})=={"kind":"pick","tier":0,"wear":0},"ground item contains exact crafted pickaxe")
		check(float(crafted_crate.get_meta("expiry"))==0.0,"crafted overflow does not expire")
		check(world.loose_drop(crafted_crate) and is_instance_valid(crafted_crate.get_node_or_null("LooseDropArt")),"crafted overflow uses loose tool art")
		world.discard_loot(crafted_crate)
	world.inventory.close()
	player_state.clear()
	player_state.merge(original_player,true)
	world.refresh()
	world.rules.gain(player_state, 500, 0)
	# Current survival begins with one axe and two physical slots. Prepare
	# a legitimately expanded inventory before injecting advanced fixtures.
	player_state.wood=world.RULES.CARRY.PACK_WOOD
	check(world.RULES.CARRY.upgrade_pack(player_state), "basic backpack crafted for fixture")
	check(world.RULES.CARRY.capacity(player_state)>2, "backpack provides physical slots")
	world.survival.refresh_objectives()
	world.refresh()
	check(world.survival.starter_guide.current.id=="pick","actual backpack advances guide")
	var pick_uid: int=world.rules.add_tool("local","pick",0)
	check(pick_uid>0, "pickaxe added to fixture")
	player_state.iron = 30
	player_state.wood = 48
	player_state.raw_iron = 5
	player_state.owned_weapons = ["pistol"]
	player_state.weapon = "pistol"
	player_state.clip = 3
	player_state.ammo = 0
	world.RULES.CARRY.sync(player_state)
	check(world.RULES.CARRY.space_for(player_state,"ammo")>=world.RULES.SURVIVAL_AMMO_BATCH,"room for ammunition fixture")
	world.rules.BLUEPRINTS.learn(player_state, ["rifle"])
	world.rules.spend_skill("local", "reload")
	world.player.camera.look_at(world.player.camera.global_position+Vector3(0,1,-0.1),Vector3.UP)
	check(not world.execute_contextual_interaction(),"right click without target leaves aim available")
	world._input(inventory_key)
	check(world.inventory.opened and world.inventory.buttons.basic_craft.visible,"E opens inventory with recipes")
	world.inventory.open_basic_craft()
	check(world.inventory.opened and not world.survival.market_open,"recipes stay in inventory")
	var bench_recipe: int=-1
	for i in range(craft_panel.recipes.size()):
		if craft_panel.recipes[i].id=="place_bench": bench_recipe=i
	check(bench_recipe>=0,"bench available in basic craft")
	craft_panel.choose_recipe(bench_recipe)
	craft_panel.fill_ingredients()
	craft_panel.execute_selected()
	check(world.inventory.opened and not world.furniture_placement_active() and player_state.wood==36 and int(player_state.get("furniture_bench",0))==1,"craft bench as portable item")
	var bench_slot: int=-1
	for i in range(player_state.carry_slots.size()):
		if world.RULES.CARRY.stack(player_state,player_state.carry_slots[i]).get("kind","")=="furniture_bench": bench_slot=i
	check(bench_slot>=0,"crafted bench occupies physical slot")
	if bench_slot>=0:
		world.RULES.CARRY.swap(player_state,bench_slot,0)
		player_state.carry_selected=0
	world.inventory.apply_selected()
	world.inventory.close()
	check(world.execute_contextual_interaction() and world.furniture_placement_active(),"selected bench begins placement with contextual action")
	check(world.survival.furniture.placement_precrafted and player_state.wood==36,"placement preview does not spend again")
	var rotate_key := InputEventKey.new()
	rotate_key.keycode=KEY_Q
	rotate_key.pressed=true
	world._input(rotate_key)
	check(world.survival.furniture.placement_turn==1,"Q rotates furniture placement")
	world.survival.furniture.cancel_placement()
	check(not world.furniture_placement_active() and player_state.wood==36 and int(player_state.get("furniture_bench",0))==1,"cancel retains the crafted bench")
	var ground: Node3D=world.get_node("NaturalTerrain")
	# The old world-generation reservation rejected every point inside these houses.
	var house_room_found: bool=false
	for site in world.survival.settlement.sites:
		if int(site.id) not in [9,10]: continue
		for x in [-1.2,-0.8,0.0,0.8,1.2]:
			for z in [-1.6,-0.9,0.9,1.6]:
				var point: Vector3=site.at+Vector3(x,0,z)
				if world.survival.furniture.placement({"collider":ground,"position":point,"normal":Vector3.UP},"bench",1)!=Vector3.INF:
					house_room_found=true
	check(house_room_found,"a real abandoned house has a valid interior bench position")
	var bench_hit: Dictionary={"collider":ground,"position":Vector3(3,0,0),"normal":Vector3.UP}
	var chest_hit: Dictionary={"collider":ground,"position":Vector3(-3,0,0),"normal":Vector3.UP}
	check(not world.survival.furniture.place_piece("bench",{},0,true) and player_state.wood==36 and int(player_state.get("furniture_bench",0))==1,"invalid installation retains item")
	check(world.survival.furniture.place_piece("bench",bench_hit,1,true) and player_state.wood==36 and int(player_state.get("furniture_bench",0))==0,"bench installed from item without duplicate material charge")
	check(world.survival.furniture.pieces[0].turn==1 and is_equal_approx(world.survival.furniture.pieces[0].node.rotation.y,PI/2.0),"placed bench rotated")
	check(world.survival.fabricate("place_chest").contains("inventário") and int(player_state.get("furniture_chest",0))==1 and player_state.wood==24,"chest crafted as portable item")
	check(world.survival.furniture.place_piece("chest",chest_hit,0,true) and player_state.wood==24 and int(player_state.get("furniture_chest",0))==0,"chest installed and consumed once")
	world.inventory.apply_selected()
	world.survival.furniture.pieces[1].stock={"ammo":9,"steel":2}
	world.player.position=Vector3(0,0.95,0)
	var storage=world.survival.furniture
	await physics_frame
	await physics_frame
	world.player.camera.look_at(storage.pieces[1].at+Vector3.UP*0.4,Vector3.UP)
	check(world.local_interaction_target().get("kind")=="furniture","chest aimed before E")
	check(world.execute_contextual_interaction(),"right click consumed by chest")
	check(world.survival.active_shop=="storage" and is_instance_valid(storage.storage_search),"real chest opens organized interface")
	var chest_fx=storage.storage_fx
	check(is_instance_valid(chest_fx) and chest_fx.mouse_filter==Control.MOUSE_FILTER_IGNORE and chest_fx.flights.is_empty(),"storage overlay begins empty and never consumes input")
	storage.storage_search.text="aço"
	storage.update_ui()
	check(storage.storage_grid.get_child_count()==1 and storage.storage_grid.get_child(0).card.key=="steel","real chest search filters cards")
	storage.move_resources(false)
	check(int(player_state.steel)==2 and int(storage.pieces[1].stock.steel)==0 and int(storage.pieces[1].stock.ammo)==9,"filtered bulk withdrawal preserves other stock")
	check(chest_fx.total_receipts==1 and not chest_fx.last_receipt.deposit and chest_fx.last_receipt.count==2 and chest_fx.last_receipt.from.x>chest_fx.last_receipt.to.x,"filtered withdrawal creates correct right-to-left receipt")
	check(storage.storage_notice.text.contains("Baú → Mochila"),"withdrawal names actual destination")
	var steel_cards: Array[Dictionary]=storage.player_cards(player_state)
	var steel_card: Dictionary={}
	for card in steel_cards:
		if card.get("key","")=="steel": steel_card=card
	check(not steel_card.is_empty(),"withdrawn steel has physical slot")
	storage.transfer_amount.select(3)
	storage.exact_amount.value=1
	storage.move_card(steel_card,true)
	check(int(player_state.steel)==1 and int(storage.pieces[1].stock.steel)==1,"custom quantity moved")
	check(chest_fx.total_receipts==2 and chest_fx.last_receipt.deposit and chest_fx.last_receipt.count==1 and chest_fx.last_receipt.icon=="metal" and chest_fx.last_receipt.from.x<chest_fx.last_receipt.to.x,"exact deposit shows actual amount and original icon left-to-right")
	for card in storage.player_cards(player_state):
		if card.get("key","")=="steel": steel_card=card
	storage.move_card(steel_card,true)
	check(int(player_state.steel)==0 and int(storage.pieces[1].stock.steel)==2,"original stock restored")
	check(chest_fx.total_receipts==3 and storage.storage_notice.text.contains("Mochila → Baú"),"consecutive clicks retain exact direction")
	storage.move_card(steel_card,true)
	check(chest_fx.total_receipts==3 and int(storage.pieces[1].stock.steel)==2,"stale card cannot create a fake receipt")
	world.survival.close_market()
	check(not is_instance_valid(storage.storage_fx) and chest_fx.is_queued_for_deletion() and chest_fx.flights.is_empty(),"closing chest clears transient effects")
	world.survival.furniture.add_piece("furnace", Vector3(0, 0, 3))
	check(world.rules.start_smelting("local", world.survival.furniture.pieces[2]), "furnace starts a real batch")
	world.player.position = Vector3(0, 0.95, 0)
	world.player.velocity = Vector3.ZERO
	world.survival.open_market(true, false)
	world.survival.trade("ammo")
	check(player_state.ammo == 0 and player_state.iron == 30, "basic crafting menu cannot make ammunition")
	world.survival.close_market()
	world.survival.open_market(true, true)
	check(world.survival.bench_access(), "physical nearby bench grants access")
	check(world.survival.craft_panel.free_grid.visible and world.survival.craft_panel.free_grid.side==3,"bench opens 3x3")
	world.survival.craft_panel.free_grid.toggle.pressed.emit()
	for component_label in world.survival.craft_panel.component_labels:
		check(component_label.autowrap_mode==TextServer.AUTOWRAP_OFF,"recipe component text never wraps letter by letter")
	world.survival.craft_panel.select_category("tools")
	world.survival.craft_panel.select_recipe("gear_wood_pick")
	world.survival.craft_panel.quantity.value=2
	world.survival.craft_panel.refresh()
	check(world.survival.craft_panel.detail.text.contains("Madeira: %d / 8" % int(player_state.wood)),"bench quantity displays full material cost")
	var workbench=world.survival.craft_panel
	check(is_instance_valid(world.survival.furniture.pieces[0].node.get_node_or_null("WorkbenchTools")),"installed workbench has visible tabletop equipment")
	workbench.select_category("parts")
	workbench.select_recipe("part_plank")
	var wood_before_assembly: int=int(player_state.wood)
	var planks_before_assembly: int=int(player_state.get("part_plank",0))
	workbench.execute_selected()
	check(workbench.pending_recipe=="part_plank" and workbench.assembly_progress.visible and player_state.wood==wood_before_assembly,"animated assembly reserves no materials")
	check(is_instance_valid(workbench.item_preview.assembly_root) and not workbench.item_preview.assembly_props.is_empty(),"preview shows physical materials")
	check(is_instance_valid(workbench.item_preview.assembly_mallet),"assembly displays a transient tool")
	workbench.item_preview.update_assembly(0.32)
	check(workbench.item_preview.assembly_mallet.rotation.z>0.15,"mallet moves to impact at contact time")
	workbench.execute_selected()
	check(workbench.pending_recipe.is_empty() and player_state.wood==wood_before_assembly,"cancel leaves stock untouched")
	check(not is_instance_valid(workbench.item_preview.assembly_mallet),"cancel releases temporary mallet reference")
	workbench.execute_selected()
	workbench._process(workbench.assembly_duration*0.4)
	check(player_state.wood==wood_before_assembly and workbench.assembly_progress.value>0.0,"animation progresses before transaction")
	workbench._process(workbench.assembly_duration)
	check(workbench.pending_recipe.is_empty() and player_state.wood==wood_before_assembly-2 and int(player_state.get("part_plank",0))==planks_before_assembly+1,"completed sequence fabricates exactly once")
	workbench._process(10.0)
	check(player_state.wood==wood_before_assembly-2,"completed animation cannot pay twice")
	workbench.execute_selected()
	world.player.position=Vector3(12,0.95,0)
	workbench._process(10.0)
	check(workbench.pending_recipe.is_empty() and player_state.wood==wood_before_assembly-2,"leaving bench range cancels without payment")
	world.player.position=Vector3(0,0.95,0)
	workbench.select_category("weapons")
	world.survival.trade("ammo")
	check(player_state.ammo == 24 and player_state.iron == 25, "bench recipe produces ammunition and charges materials")
	world.player.position = Vector3(12, 0.95, 0)
	world.survival.trade("ammo")
	check(not world.survival.bench_access() and player_state.ammo == 24 and player_state.iron == 25, "leaving bench range immediately blocks crafting")
	world.survival.close_market()
	world.player.position = Vector3(0, 0.95, 0)
	world.player.velocity = Vector3.ZERO
	var gun_slot: int=player_state.carry_slots.find("gun:pistol")
	check(gun_slot>=0 and gun_slot<world.RULES.CARRY.quick_count(player_state), "firearm in quick slots")
	if gun_slot>=0: player_state.carry_selected=gun_slot
	world.inventory.apply_selected()
	world.refresh()
	world.update_viewmodel()
	check(is_instance_valid(world.player.hand_rig) and world.player.hand_rig.left_hand.visible, "equipped firearm uses support hand")

	var pick_slot: int=player_state.carry_slots.find("item:%d" % pick_uid)
	check(pick_slot>=0 and pick_slot<world.RULES.CARRY.quick_count(player_state), "pickaxe in quick slots")
	if pick_slot>=0: player_state.carry_selected=pick_slot
	world.inventory.apply_selected()
	check(world.player.tool_mode and world.rules.tool_kind("local")=="pick", "owned pickaxe equipped through physical selection")
	check(world.RULES.CARRY.space_for(player_state,"stone")>0, "room for mined stone")
	var source_key: String = ""
	for key in world.resource_nodes:
		if world.resource_nodes[key].kind == "stone":
			source_key = str(key)
			var collected: Dictionary = world.take_resource("local", world.resource_nodes[key].body)
			check(int(collected.get("amount", 0)) > 0, "resource source can be harvested")
			break
	check(not source_key.is_empty(), "stone source available")
	world.RULES.CARRY.sync(player_state)
	# Dismantling is finite; it requires the correct tool and never deletes cargo.
	var salvage_state: Dictionary=player_state.duplicate(true)
	var initial_car_count: int=world.cars.size()
	var test_car: Node3D=world.spawn_car(world.cars[0].global_position+Vector3(6,0,0),0)
	check(not world.salvage_vehicle("local",test_car).hit,"wooden pick cannot salvage metal")
	world.rules.add_tool("local","pick",1)
	test_car.set_meta("cargo",{"wood":1})
	check(not world.salvage_vehicle("local",test_car).hit and int(test_car.get_meta("salvage_left"))==6,"loaded cargo blocks dismantling")
	test_car.set_meta("cargo",{})
	var before_glass: int=int(player_state.glass)
	var before_salvage_iron: int=int(player_state.iron)
	var before_salvage_steel: int=int(player_state.steel)
	var before_salvage_copper: int=int(player_state.get("copper",0))
	for hit_number in range(5):
		check(world.salvage_vehicle("local",test_car).hit,"stone pick advances finite salvage")
	check(test_car in world.cars and int(test_car.get_meta("salvage_left"))==1,"car remains before last hit")
	check(int(player_state.iron)==before_salvage_iron,"no premature reward")
	check(world.salvage_vehicle("local",test_car).hit and test_car not in world.cars,"final strike removes vehicle")
	check(int(player_state.iron)==before_salvage_iron and int(player_state.get("scrap_iron",0))==12,"car pays unprocessed scrap")
	var recycled: Dictionary=world.survival.furniture.RECYCLING.process_batch(world,player_state,world.player.position)
	check(recycled.hit and int(player_state.iron)==before_salvage_iron,"separation leaves metals untouched")
	var furnace_fixture: Dictionary={"kind":"furnace","at":world.player.position,"node":world.player,"smelt_left":0.0,"smelt_output":0}
	var mold_fixture: Dictionary={"kind":"recycler","at":world.player.position}
	player_state.wood+=6
	for metal in ["iron","steel","copper"]:
		world.survival.furniture.RECYCLING.start(player_state,furnace_fixture,metal)
		furnace_fixture.smelt_left=0.0
		for unit in furnace_fixture.smelt_output:
			world.survival.furniture.RECYCLING.cast(player_state,mold_fixture,[furnace_fixture],metal)
	check(int(player_state.iron)==before_salvage_iron+12 and int(player_state.steel)==before_salvage_steel+2 and int(player_state.copper)==before_salvage_copper+1,"finite salvage awards exact metals")
	var recovered_glass: int=int(player_state.glass)-before_glass
	for drop in world.loot_crates:
		recovered_glass+=int(drop.get_meta("loot",{}).get("glass",0))+int(drop.get_meta("loot",{}).get("scrap_glass",0))
	check(recovered_glass==4,"sedan glass conserved in inventory or overflow")
	check(not world.salvage_vehicle("local",test_car).hit and world.cars.size()==initial_car_count,"cannot salvage the same car twice")
	check(world.RULES.CARRY.LIMITS.part_vehicle_engine==1 and world.RULES.CARRY.LIMITS.part_vehicle_tire==1,"vehicle spares occupy individual carry slots")
	var original_salvage_left: int=int(world.cars[0].get_meta("salvage_left"))
	# Generated roadside vehicles may already contain supplies; this fixture
	# explicitly empties the cargo before testing a partial salvage strike.
	world.cars[0].set_meta("cargo",{})
	check(world.salvage_vehicle("local",world.cars[0]).hit,"partially dismantled vehicle remains")
	var expected_salvage_left: int=original_salvage_left-1
	player_state.clear()
	player_state.merge(salvage_state,true)
	world.refresh()
	var component_fixture: Dictionary=world.VEHICLE_SURVIVAL.clean_components({"engine":72.5,"battery":81.0,"tank":59.0,"tire_fl":41.0})
	var parked_fixture: Node3D=world.cars[0]
	parked_fixture.set_meta("components",world.VEHICLE_SURVIVAL.clean_components({"tank":0.0,"battery":0.0}))
	parked_fixture.set_meta("fuel",10.0)
	world.tick_vehicle_leaks(10.0)
	check(is_equal_approx(float(parked_fixture.get_meta("fuel")),7.6),"parked damaged tank leaks through authoritative world tick")
	check(not world.vehicle_engine_running(parked_fixture) and not world.vehicle_lights_on(parked_fixture),"parked vehicle with dead battery has no engine or lights")
	world.cars[0].set_meta("components",component_fixture.duplicate(true))
	world.cars[0].set_meta("fuel", 57.0)
	world.cars[0].set_meta("cargo", {"iron": 4, "ammo": 2})
	# Exercise the same real storage view against a parked vehicle, preserving
	# the save fixture after a confirmed partial withdrawal.
	var before_trunk: Dictionary=player_state.duplicate(true)
	var before_trunk_at: Vector3=world.player.global_position
	world.player.global_position=world.cars[0].global_position+Vector3(0,0.95,2.0)
	storage.selected_car=world.cars[0]
	storage.selected_chest=-1
	storage.selected_chest_node=null
	check(storage.vehicle_access(),"parked vehicle cargo access valid")
	storage.open_storage(true)
	check(is_instance_valid(storage.component_status) and storage.component_status.text.contains("Motor 73%") and storage.component_status.text.contains("Pneu DE 41%"),"vehicle inspection shows actual individual component condition")
	var trunk_fx=storage.storage_fx
	check(is_instance_valid(trunk_fx) and trunk_fx.total_receipts==0 and storage.storage_target_name=="Porta-malas","new trunk opens independent transfer animation session")
	var trunk_cards: Array[Dictionary]=storage.stock_cards(world.cars[0].get_meta("cargo"))
	var iron_before_trunk: int=int(player_state.iron)
	storage.transfer_amount.select(0)
	storage.move_card(trunk_cards[0],false)
	check(int(player_state.iron)==iron_before_trunk+1 and int(world.cars[0].get_meta("cargo").iron)==3,"actual trunk withdrawal transfers one iron")
	check(trunk_fx.total_receipts==1 and trunk_fx.last_receipt.count==1 and not trunk_fx.last_receipt.deposit and storage.storage_notice.text.contains("Porta-malas → Mochila"),"trunk withdrawal has its own confirmed feedback")
	# Repair through the real parked-vehicle interface, independent of cargo.
	player_state.iron=2
	player_state.steel=1
	world.RULES.CARRY.sync(player_state)
	storage.repair_component_choice.select(0)
	storage.update_ui()
	check(not storage.repair_component_button.disabled and storage.repair_component_detail.text.contains("97.5%"),"mechanical repair preview available")
	storage.repair_selected_component()
	component_fixture.engine=97.5
	check(world.cars[0].get_meta("components")==component_fixture and player_state.iron==0 and player_state.steel==0,"vehicle repair consumes materials and changes only selected component")
	storage.repair_selected_component()
	check(world.cars[0].get_meta("components")==component_fixture and storage.repair_component_button.disabled,"repeated repair without materials rejected")
	player_state.part_vehicle_tire=1
	world.RULES.CARRY.sync(player_state)
	storage.repair_component_choice.select(3)
	storage.update_ui()
	check(not storage.replace_component_button.disabled,"compatible tire replacement available")
	storage.replace_selected_component()
	component_fixture.tire_fl=90.0
	check(world.cars[0].get_meta("components")==component_fixture and player_state.part_vehicle_tire==0,"replacement through real UI consumes tire and persists condition")
	storage.replace_selected_component()
	check(world.cars[0].get_meta("components")==component_fixture and storage.replace_component_button.disabled,"repeated replacement rejected")
	world.survival.close_market()
	storage.repair_selected_component()
	check(world.cars[0].get_meta("components")==component_fixture,"closed inspection cannot repair")
	check(trunk_fx.is_queued_for_deletion() and trunk_fx.flights.is_empty(),"closing trunk clears transfer overlay")
	player_state.clear()
	player_state.merge(before_trunk,true)
	world.cars[0].set_meta("cargo",{"iron":4,"ammo":2})
	world.player.global_position=before_trunk_at
	world.inventory.apply_selected()
	world.refresh()
	# Mounted furniture uses the existing physical items and follows the pickup.
	var module_pickup_index: int=-1
	for car_index in range(world.cars.size()):
		if int(world.cars[car_index].get_meta("car_index",0))==2:
			module_pickup_index=car_index
			break
	check(module_pickup_index>=0,"world includes a modular pickup")
	if module_pickup_index>=0:
		var pickup: Node3D=world.cars[module_pickup_index]
		var module_pack: Dictionary=player_state.duplicate(true)
		var module_player_at: Vector3=world.player.global_position
		player_state.backpack=true
		player_state.backpack_tier=3
		player_state.furniture_chest=int(player_state.get("furniture_chest",0))+1
		world.RULES.CARRY.sync(player_state)
		world.player.global_position=pickup.global_position+Vector3(0,0.95,2.0)
		storage.selected_car=pickup
		storage.open_storage(true)
		check(is_instance_valid(storage.module_install_button) and not storage.module_install_button.disabled,"pickup inspection offers installation")
		storage.install_vehicle_module()
		check(pickup.get_meta("modules")=={"front":"chest"} and int(player_state.get("furniture_chest",0))==int(module_pack.get("furniture_chest",0)),"mount consumes one crafted chest")
		check(storage.capacity_bar.max_value==440.0,"mounted chest increases real cargo limit")
		var visual: Node3D=pickup.get_meta("visual",pickup)
		var module_node: Node3D=visual.get_node_or_null("VehicleModules/Front")
		check(is_instance_valid(module_node) and module_node.get_meta("module_kind","")=="chest","installed chest is actual vehicle child geometry")
		if is_instance_valid(module_node):
			var old_local: Vector3=module_node.position
			var old_global: Vector3=module_node.global_position
			pickup.position+=Vector3(1,0,0)
			check(module_node.position==old_local and module_node.global_position.is_equal_approx(old_global+Vector3(1,0,0)),"module follows vehicle translation")
			pickup.position-=Vector3(1,0,0)
		storage.install_vehicle_module()
		check(pickup.get_meta("modules")=={"front":"chest"},"duplicate installation rejected")
		check(not world.salvage_vehicle("local",pickup).hit,"mounted furniture protects pickup from dismantling")
		world.survival.close_market()
		storage.remove_vehicle_module()
		check(pickup.get_meta("modules")=={"front":"chest"},"closed inspection cannot unmount")
		player_state.clear()
		player_state.merge(module_pack,true)
		world.player.global_position=module_player_at
		world.inventory.apply_selected()
		world.refresh()
	# Generated entrances have real collision leaves, default open and save
	# a changed state without replacing the underlying site layout.
	var site_door_id: int=-1
	for id in world.survival.settlement.doors:
		site_door_id=int(id)
		break
	check(site_door_id>=0,"abandoned buildings have interactive physical doors")
	if site_door_id>=0:
		var site_door=world.survival.settlement.doors[site_door_id]
		check(site_door.open and site_door.leaves.size()==2,"entry has two open leaves")
		var door_open_position: Vector3=site_door.leaves[0].global_position
		check(site_door.toggle()=="Fechando: Porta" and site_door.moving,"free generated entry begins closing")
		for step in range(12): site_door.tick_motion(0.05)
		check(not site_door.moving and not site_door.open,"generated entry completes physical closing")
		check(not site_door.open and site_door.leaves[0].global_position.distance_to(door_open_position)>0.3,"door collision moves with leaf")
		check(site_door.nav_rects().size()==2,"entry contributes door navigation obstacles")
		check(site_door.hit(9) and site_door.hp==63,"partial door damage recorded before save")
	check(world.survival.settlement.wardrobes.size()==2,"residential ruins include two walk-in wardrobes")
	if world.survival.settlement.wardrobes.has(9):
		var wardrobe_door=world.survival.settlement.wardrobes[9]
		check(not wardrobe_door.open and wardrobe_door.hit(18),"wardrobe damage prepared for save")
		check(wardrobe_door.hp==54,"wardrobe shares physical door durability")

	# Material appearance and durability survive the actual save/recovery path.
	var saved_window=world.spawn_build_piece(Vector2i(5,5),world.BUILD.WINDOW,0,"local",0,1)
	saved_window.set_health(111)
	world.spawn_build_piece(Vector2i(5,5),0,1,"local",0,0)
	var saved_roof=world.spawn_build_piece(Vector2i(5,5),world.BUILD.PITCHED_ROOF,1,"local",0,2)
	saved_roof.set_health(203)
	var saved_drop_payload: Dictionary={"equipment":{"kind":"axe","tier":1,"wear":17}}
	var saved_drop_at := Vector3(0.2,0,0.4)
	world.spawn_loot_crate(saved_drop_at,saved_drop_payload,0.0)
	var saved_furniture_payload: Dictionary={"furniture_bench":1}
	world.spawn_loot_crate(Vector3(1.2,0,0.4),saved_furniture_payload,0.0)
	var saved_light_payload: Dictionary={"hand_lantern":1}
	world.spawn_loot_crate(Vector3(1.7,0,0.4),saved_light_payload,0.0)
	var decor=world.survival.furniture
	var shelf_at: Vector3=world.player.global_position+Vector3(1.5,-0.9,0)
	decor.add_piece("shelf",shelf_at,{"wood":120},2)
	decor.open(3)
	check(world.survival.active_shop=="storage" and decor.capacity_bar.max_value==120 and decor.capacity_bar.value==120,"original shelf opens a functional smaller storage")
	var wood_before_full_shelf: int=int(player_state.wood)
	decor.move_resources(true)
	check(player_state.wood==wood_before_full_shelf and decor.total(decor.pieces[3].stock)==120,"full shelf refuses excess deposit")
	check(decor.storage_fx.total_receipts==0 and decor.storage_fx.flights.is_empty(),"full shelf shows no successful transfer animation")
	world.survival.close_market()
	decor.add_piece("table",Vector3(20,0.2,20),{"food":3},1)
	decor.add_piece("chair",Vector3(22,0.2,20),{},3)
	decor.add_piece("sofa",Vector3(24,0.2,20),{},2)
	for index in range(3,7):
		check(is_instance_valid(decor.pieces[index].node.get_node_or_null("OriginalFurniture")),"installed decor uses original mesh")
	decor.add_piece("torch",world.player.global_position+Vector3(-1.2,-0.9,0),{},1)
	var torch: Dictionary=decor.pieces[7]
	var flame: Node3D=torch.node.get_node("TorchFlame")
	check(not flame.visible and is_instance_valid(torch.node.get_node_or_null("OriginalFurniture")),"installed torch begins unlit and uses original art")
	var before_torch_wood: int=int(player_state.wood)
	decor.interact_existing(7)
	check(decor.TORCH.burning(torch) and flame.visible and int(player_state.wood)==before_torch_wood-1,"real interaction lights torch and consumes one wood")
	decor.TORCH.advance(torch,17.0)
	decor.TORCH.update_visual(torch,17.0)
	check(is_equal_approx(float(torch.fuel_left),103.0),"installed torch burns during simulation")
	decor.interact_existing(7)
	check(not flame.visible and not torch.enabled,"extinguishing switches off the real light")
	decor.TORCH.advance(torch,60.0)
	decor.TORCH.update_visual(torch,77.0)
	check(is_equal_approx(float(torch.fuel_left),103.0),"extinguished torch retains fuel")
	decor.interact_existing(7)
	check(flame.visible and int(player_state.wood)==before_torch_wood-1,"relighting uses retained fuel")
	# Rest is an interruptible live session, not a saved condition.
	var resting_at: Vector3=world.player.position
	var old_hp_before_rest: int=int(player_state.hp)
	var max_rest_hp: int=world.rules.max_health("local")
	var old_needs_before_rest:=Vector2(world.survival.hunger,world.survival.thirst)
	var old_safe: float=world.safe
	world.player.position=Vector3(22,1.1,21.1)
	world.player.velocity=Vector3.ZERO
	player_state.hp=max_rest_hp-20
	world.survival.hunger=60.0
	world.survival.thirst=60.0
	decor.interact_existing(5)
	check(world.survival.rest_active() and world.survival.rest_session.kind=="chair" and world.survival_hud.last_view.equipment=="Descansando","chair starts real rest and updates HUD")
	world.survival.tick_rest(5.9)
	check(int(player_state.hp)==max_rest_hp-20,"chair does not heal early")
	world.survival.tick_rest(0.2)
	check(int(player_state.hp)==max_rest_hp-19 and is_equal_approx(world.survival.hunger,59.6) and is_equal_approx(world.survival.thirst,59.4),"rest heals gradually and consumes needs")
	check(world.execute_contextual_interaction() and not world.survival.rest_active(),"right-click cancels rest")
	world.player.position=Vector3(24,1.1,21.1)
	decor.interact_existing(6)
	world.survival.tick_rest(4.1)
	check(world.survival.rest_active() and int(player_state.hp)==max_rest_hp-18,"sofa heals faster than chair")
	world.safe=0.0
	world.hurt_player(1,"",false)
	check(not world.survival.rest_active() and int(player_state.hp)==max_rest_hp-19,"damage interrupts rest without immunity")
	world.safe=old_safe
	decor.add_piece("bed",Vector3(26,0.2,20),{},1)
	world.player.position=Vector3(26,1.1,21.2)
	decor.interact_existing(8)
	check(decor.active_bed==8 and not world.survival.rest_active(),"normal bed interaction preserves respawn selection")
	decor.interact_existing(8,true)
	check(world.survival.rest_active() and world.survival.rest_session.kind=="bed","alternate bed interaction begins rest")
	world.survival.tick_rest(3.1)
	check(int(player_state.hp)==max_rest_hp-18,"bed heals faster than sofa")
	world.player.position+=Vector3(0.6,0,0)
	world.survival.tick_rest(3.1)
	check(not world.survival.rest_active() and int(player_state.hp)==max_rest_hp-18,"movement cancels before further healing")
	world.player.position=Vector3(26,1.1,21.2)
	world.survival.thirst=10.0
	decor.interact_existing(8,true)
	check(not world.survival.rest_active(),"critical thirst prevents rest healing")
	# A mounted bed shares recovery rules without registering a mobile respawn.
	if module_pickup_index>=0:
		var rest_pickup: Node3D=world.cars[module_pickup_index]
		var before_mobile_pack: Dictionary=player_state.duplicate(true)
		var before_mobile_modules: Dictionary=rest_pickup.get_meta("modules",{}).duplicate(true)
		var dimensions: Vector3=rest_pickup.get_meta("size")
		world.player.global_position=rest_pickup.to_global(Vector3(0,1.0,-dimensions.z*0.5-0.45))
		world.player.velocity=Vector3.ZERO
		world.survival.hunger=60.0
		world.survival.thirst=60.0
		player_state.hp=max_rest_hp-20
		player_state.backpack=true
		player_state.backpack_tier=3
		player_state.furniture_bed=int(player_state.get("furniture_bed",0))+1
		world.RULES.CARRY.sync(player_state)
		storage.selected_car=rest_pickup
		storage.open_storage(true)
		check(storage.module_rest_button.disabled,"pickup without bed cannot rest")
		storage.remove_vehicle_module()
		storage.module_item_choice.select(2)
		storage.install_vehicle_module()
		check(rest_pickup.get_meta("modules")=={"front":"bed"} and not storage.module_rest_button.disabled,"installed mobile bed enables rest")
		storage.rest_in_vehicle()
		check(not world.survival.market_open and world.survival.rest_active() and world.survival.rest_session.get("vehicle")==rest_pickup and decor.active_bed==8,"mobile bed starts real recovery without changing respawn")
		check(world.survival.rest_detail().contains("Cama da caminhonete"),"mobile rest has distinct contextual HUD")
		world.survival.tick_rest(3.1)
		check(int(player_state.hp)==max_rest_hp-19 and is_equal_approx(world.survival.hunger,59.6) and is_equal_approx(world.survival.thirst,59.4),"mobile rest consumes needs and heals at bed rate")
		rest_pickup.position+=Vector3(0.1,0,0)
		world.survival.tick_rest(3.1)
		check(not world.survival.rest_active() and int(player_state.hp)==max_rest_hp-19,"moving parked vehicle interrupts recovery before healing")
		rest_pickup.position-=Vector3(0.1,0,0)
		check(world.survival.begin_vehicle_rest(rest_pickup),"mobile rest can resume while parked")
		rest_pickup.set_meta("driver","test_driver")
		world.survival.tick_rest(3.1)
		check(not world.survival.rest_active() and int(player_state.hp)==max_rest_hp-19 and not world.survival.begin_vehicle_rest(rest_pickup),"occupied vehicle cannot heal or start rest")
		rest_pickup.set_meta("driver","")
		check(world.survival.begin_vehicle_rest(rest_pickup),"rest starts again once unoccupied")
		rest_pickup.set_meta("modules",{})
		world.refresh_vehicle_modules(rest_pickup)
		world.survival.tick_rest(3.1)
		check(not world.survival.rest_active() and int(player_state.hp)==max_rest_hp-19,"removed bed ends recovery before another heal")
		rest_pickup.set_meta("modules",before_mobile_modules)
		world.refresh_vehicle_modules(rest_pickup)
		player_state.clear()
		player_state.merge(before_mobile_pack,true)
	world.survival.hunger=old_needs_before_rest.x
	world.survival.thirst=old_needs_before_rest.y
	player_state.hp=old_hp_before_rest
	world.player.position=resting_at
	world.player.velocity=Vector3.ZERO
	world.refresh()
	# Read history is independent of XP, supply rewards and building geometry.
	var first_note: Node3D=world.survival.settlement.notes.get(0)
	check(is_instance_valid(first_note),"workshop note exists before save")
	var note_xp: int=int(player_state.xp)
	var before_notes: int=world.loot_crates.size()
	var first_read: String=world.survival.settlement.read_note(first_note)
	check(first_read.contains("Combustível") and world.survival.settlement.read_notes==[0],"first note records a discovery")
	check(world.survival.settlement.read_note(first_note)==first_read and world.survival.settlement.read_notes==[0],"rereading never duplicates discovery history")
	check(int(player_state.xp)==note_xp and world.loot_crates.size()==before_notes,"notes grant no artificial XP or supplies")
	# Record a partially looted themed container; recovery must keep the exact remainder.
	var partial_cache: Dictionary={}
	for crate in world.loot_crates:
		if int(crate.get_meta("site_id",-1))!=0 or crate.get_meta(world.SITE_SUPPLIES.META,"")!="fuel": continue
		partial_cache={"at":crate.position,"kind":"fuel","loot":{"fuel":1},"fixture":int(crate.get_meta(world.SITE_SUPPLIES.FIXTURE_META,-1))}
		crate.set_meta("loot",partial_cache.loot)
		break
	check(not partial_cache.is_empty(),"partially collected cache fixture exists")
	var extra_cache: Dictionary={}
	for crate in world.loot_crates:
		if int(crate.get_meta("site_id",-1))!=0 or crate.get_meta(world.SITE_SUPPLIES.META,"")!="wood": continue
		extra_cache={"at":crate.position,"loot":{"wood":1},"fixture":int(crate.get_meta(world.SITE_SUPPLIES.FIXTURE_META,-1))}
		crate.set_meta("loot",extra_cache.loot)
		break
	check(not extra_cache.is_empty() and extra_cache.get("fixture",-1)==2,"new workshop box has its own finite cache")
	player_state.furniture_bed=1
	player_state.bandage=2
	player_state.medkit=1
	player_state.cloth=3
	player_state.glass=3
	world.WOUNDS.add_contact(player_state,16)
	world.WOUNDS.advance(player_state,2.25)
	player_state.part_plank=3
	player_state.part_axe_steel=1
	world.RULES.CARRY.sync(player_state)
	world.restore_zombie_corpses([[world.player.position+Vector3(2,0,0),0.75,"brute",1,80.0]])
	var expected_corpses: Array=world.zombie_corpse_records()
	check(not expected_corpses.is_empty(),"partially looted zombie corpse prepared")
	world.player.restore_posture("crawl")
	check(world.player.posture()=="crawl","crawl posture prepared for save")
	var camp_at: Vector3=world.terrain.grounded(Vector3(3,0,4))
	world.survival.add_camp(camp_at)
	# A complete tower exercises upper-storey restoration on an existing save schema.
	var tower:=Vector2i(11,11)
	for storey in range(6):
		world.spawn_build_piece(tower,2,0,"local",storey,0,1.0)
		if storey<5:
			for side in [1,3]: world.spawn_build_piece(tower,0,side,"local",storey,0,1.0)
	check(world.survival.save_world(false), "world save succeeds")
	var saved: Dictionary = world.survival.read_save()
	check(not saved.is_empty() and int(saved.get("version", 0)) == 21, "save can be read with current schema")
	check(saved.get("posture","")=="crawl","crawl posture saved")
	check(int(saved.get("save_revision",0))>0 and world.survival.SAVE_STORE.inspect().best.checked,"save checksum and revision verified")
	check(world.survival.save_world(false) and FileAccess.file_exists("user://harvest_survival.backup"), "second save preserves backup")
	# Capture the second save; objective updates are included by the production saver.
	check(world.survival.SAVE_STORE.read_candidate(world.survival.BACKUP).revision==int(saved.save_revision),"backup contains previous revision")
	saved = world.survival.read_save()
	var expected_player: Dictionary = saved.player.duplicate(true)
	var expected_remaining: Dictionary = saved.resource_remaining.duplicate(true)
	var expected_seed: int = int(saved.seed)
	var expected_sites: int = world.survival.settlement.sites.size()
	var expected_site_records: Array=world.survival.settlement.sites.duplicate(true)
	check(int(saved.exploration_layout)==world.survival.SETTLEMENT.COMMUNITY_LAYOUT,"community layout recorded")
	var expected_resources: Array=world.resource_nodes.keys()
	expected_resources.sort()
	check(int(saved.get("resource_layout",0))==world.RESOURCE_DISTRIBUTION.CURRENT_LAYOUT,"resource layout recorded")
	var expected_guide: Dictionary=saved.get("starter_guide",{})
	check("pack" in expected_guide.get("completed",[]) and "bench" in expected_guide.get("completed",[]) and "chest" in expected_guide.get("completed",[]),"starter achievements saved")
	# Simulate interruption after a complete temporary write; recover the actual world.
	var pending: Dictionary=saved.duplicate(true)
	check(pending.ores.is_empty(),"no deposits persisted")
	# Both historic formats, including a depleted vein and a pending respawn.
	pending.ores=[Vector3(22,0,22),[Vector3(25,0,21),"copper"]]
	pending.erase("minerals_011")
	pending.erase("minerals_013")
	pending.resource_remaining["ore:22000:22000"]=0
	pending.resource_remaining["copper:25000:21000"]=7
	pending.dormant_resources["coal:14000:12000"]={"kind":"coal","at":Vector3(14,0,12),"ready":0.0}
	pending.save_revision=int(saved.save_revision)+1
	check(world.survival.SAVE_STORE.write_candidate(world.survival.TEMP,pending)==OK,"complete world staged for recovery")
	var file := FileAccess.open(world.survival.SAVE,FileAccess.WRITE)
	file.store_32(500)
	file.close()
	check(world.survival.SAVE_STORE.inspect().best.path==world.survival.TEMP,"real slot recovers verified temporary")
	world.free()
	await process_frame
	world = new_world(true)
	check(world.player.crawling and world.player.posture()=="crawl" and is_equal_approx(world.player.get_node("BodyCollision").shape.height,0.5),"low posture recovered with physical capsule")
	world.player.restore_posture("stand")
	check(world.zombie_corpse_records()==saved.zombie_corpses,"zombie corpses and remaining cloth/time restored exactly")
	check(world.map_seed == expected_seed, "saved map seed restored")
	check(world.resource_layout==world.RESOURCE_DISTRIBUTION.CURRENT_LAYOUT,"resource layout restored")
	check(world.survival.starter_guide.record()==expected_guide,"starter milestones restored after recovery")
	var loaded_resources: Array=world.resource_nodes.keys()
	loaded_resources.sort()
	check(world.deposits.is_empty() and not world.dormant_resources.has("coal:14000:12000"),"legacy active and dormant veins retired")
	check(loaded_resources==expected_resources,"resource coordinates preserved on reload")
	check(world.survival.settlement.sites.size() == expected_sites, "exploration layout preserved")
	check(world.survival.settlement.sites==expected_site_records,"community coordinates preserved after reload")
	check(world.survival.settlement.notes.size()==9 and world.survival.settlement.read_notes==[0],"discovery history and original notes restored without duplication")
	for id in trace_records:
		var art: MeshInstance3D=world.get_node_or_null("ExplorationSite_%d/AbandonmentTraces" % id)
		check(is_instance_valid(art) and art.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]==trace_records[id],"identical deterministic ambient detail regenerated on load")
	
	var restored_cache_count: int=0
	for crate in world.loot_crates:
		if int(crate.get_meta("site_id",-1))!=0 or crate.get_meta(world.SITE_SUPPLIES.META,"")!=partial_cache.get("kind",""): continue
		restored_cache_count+=1
		check(crate.position.is_equal_approx(partial_cache.at) and crate.get_meta("loot")==partial_cache.loot,"partially emptied themed cache restored exactly")
		var fixture: StaticBody3D=world.SITE_SUPPLIES.linked_body(crate)
		check(is_instance_valid(fixture) and int(fixture.get_meta("site_fixture_index",-1))==int(partial_cache.fixture),"partially looted cache restored on original fixture")
	check(restored_cache_count==1,"no regenerated or duplicated cache on reload")
	var restored_extra_count: int=0
	for crate in world.loot_crates:
		if int(crate.get_meta("site_id",-1))!=0 or crate.get_meta(world.SITE_SUPPLIES.META,"")!="wood": continue
		restored_extra_count+=1
		check(crate.position.is_equal_approx(extra_cache.at) and crate.get_meta("loot")==extra_cache.loot,"additional cache retains exact saved remainder")
		var box_fixture: StaticBody3D=world.SITE_SUPPLIES.linked_body(crate)
		check(is_instance_valid(box_fixture) and int(box_fixture.get_meta("site_fixture_index",-1))==2,"additional cache remains attached to its original box")
	check(restored_extra_count==1,"additional cache restored only once")
	if site_door_id>=0:
		check(not world.survival.settlement.doors[site_door_id].open,"closed abandoned entry restored")
		check(world.survival.settlement.doors[site_door_id].hp==63,"abandoned entry durability restored")
		check(world.survival.settlement.door_record()==saved.get("site_doors",{}),"site door states preserved")
	check(world.survival.settlement.wardrobes.size()==2,"wardrobes generated at same sites after reload")
	if world.survival.settlement.wardrobes.has(9):
		var wardrobe_door=world.survival.settlement.wardrobes[9]
		check(not wardrobe_door.open and wardrobe_door.hp==54,"wardrobe condition recovered with existing site door save")

	var restored_window=world.piece_at(world.BUILD.key(Vector2i(5,5),world.BUILD.WINDOW,0))
	check(is_instance_valid(restored_window) and restored_window.material_kind==1 and restored_window.hp==111,"stone window retains material and condition after reload")
	if is_instance_valid(restored_window):
		check(restored_window.wear_stage==1 and not restored_window.wear_nodes.is_empty(),"saved HP reconstructs masonry damage overlays after recovery")
		for mark in restored_window.wear_nodes:
			check(mark.visible==(int(mark.get_meta("wear_tier"))==1) and int(mark.get_meta("wear_material"))==1,"restored window displays correct stone wear tier")
	var restored_roof=world.piece_at(world.BUILD.key(Vector2i(5,5),world.BUILD.PITCHED_ROOF,1))
	check(is_instance_valid(restored_roof) and restored_roof.kind==world.BUILD.PITCHED_ROOF and restored_roof.material_kind==2 and restored_roof.turn==1 and restored_roof.hp==203,"pitched roof retains orientation, material and health")
	var loaded: Dictionary = world.rules.players["local"]
	for key in ["xp", "level", "skill_points", "skills", "owned_weapons", "blueprints", "ammo", "clip", "iron", "glass", "wood", "tool_wear", "armor_wear", "tools", "next_tool_id", "active_tool", "item_hotbar", "backpack", "backpack_tier", "carry_slots", "carry_stacks", "carry_selected"]:
		check(loaded.get(key) == expected_player.get(key), "saved player field restored: " + key)
	check(world.player.tool_mode and world.rules.tool_kind("local")=="pick", "selected pickaxe restored through physical inventory")
	check(world.resource_remaining == expected_remaining, "harvested source balance restored")
	var top_floor=world.piece_at(world.BUILD.key(tower,2,0,5))
	check(is_instance_valid(top_floor) and is_equal_approx(top_floor.position.y,15.0) and world.supported(tower,2,0,"local",5),"sixth floor restored with supports")
	check(world.survival.furniture.pieces[4].kind=="table" and world.survival.furniture.pieces[4].stock.get("food")==3,"table storage restored")
	check(world.survival.furniture.pieces.size() == 9, "station, storage and decorative furniture count restored")
	check(world.survival.furniture.pieces[3].kind=="shelf" and world.survival.furniture.pieces[3].stock.wood==120 and world.survival.furniture.pieces[3].turn==2,"shelf contents and orientation restored")
	for index in range(3,7):
		check(is_instance_valid(world.survival.furniture.pieces[index].node.get_node_or_null("OriginalFurniture")),"restored decor retains original model")
	check(not world.survival.rest_active() and world.survival.furniture.active_bed==8 and world.survival.furniture.pieces[8].kind=="bed","bed respawn persists but rest sessions never resume offline")
	var restored_torch: Dictionary=world.survival.furniture.pieces[7]
	check(restored_torch.kind=="torch" and restored_torch.enabled and restored_torch.node.get_node("TorchFlame").visible and is_equal_approx(float(restored_torch.fuel_left),float(saved.furniture.pieces[7][6])),"lit torch and remaining fuel restored without offline consumption")
	check(world.survival.camps.size()==1 and world.survival.camps[0].position.is_equal_approx(camp_at),"camp restored once")
	if not world.survival.camps.is_empty():
		var camp_art: Array=[]
		for prop in world.survival.camps[0].get_children():
			if prop.has_meta("source_model"): camp_art.append(str(prop.get_meta("source_model")).get_file())
		camp_art.sort()
		check(camp_art==["Matchbox.fbx","Pan_Small.fbx","Pot_Small.fbx"],"cooking props restored exactly once")
	check(world.survival.furniture.pieces[0].kind == "bench", "bench restored")
	var bench_head: Node=world.survival.furniture.pieces[0].node.get_node_or_null("HarvestTool/ToolHead")
	check(is_instance_valid(bench_head) and bench_head.get_meta("source_model","")=="res://assets/survival/Axe.fbx","workbench retains the imported axe")
	check(world.survival.furniture.pieces[0].turn==1 and is_equal_approx(world.survival.furniture.pieces[0].node.rotation.y,PI/2.0),"rotated bench restored")
	check(world.survival.furniture.pieces[1].stock.ammo == 9 and world.survival.furniture.pieces[1].stock.steel == 2, "chest contents restored")
	check(is_equal_approx(float(world.survival.furniture.pieces[2].smelt_left), float(saved.furniture.pieces[2][3])), "furnace remaining processing time restored")
	check(is_equal_approx(float(world.cars[0].get_meta("fuel")), 57.0), "vehicle fuel restored")
	check(world.cars[0].get_meta("cargo") == {"iron": 4, "ammo": 2}, "vehicle cargo restored")
	check(world.cars[0].get_meta("components")==component_fixture,"individual component condition restored exactly")
	check(int(world.cars[0].get_meta("salvage_left"))==expected_salvage_left,"partial salvage restored")
	check(world.cars.size() == world.CAR_COUNT, "vehicles not duplicated during restore")
	if module_pickup_index>=0:
		var restored_pickup: Node3D=world.cars[module_pickup_index]
		var restored_visual: Node3D=restored_pickup.get_meta("visual",restored_pickup)
		check(restored_pickup.get_meta("modules")=={"front":"chest"} and is_instance_valid(restored_visual.get_node_or_null("VehicleModules/Front")),"mounted furniture and its geometry restored without duplication")
	var loaded_drops: int=0
	for crate in world.loot_crates:
		if crate.get_meta("loot",{})!=saved_drop_payload: continue
		loaded_drops+=1
		check(crate.position.distance_to(saved_drop_at)<0.01,"loose item position restored")
		check(world.loose_drop(crate) and is_instance_valid(crate.get_node_or_null("LooseDropArt")),"loose appearance reconstructed after restore")
	check(loaded_drops==1,"exactly one saved loose item restored")
	check(int(loaded.get("furniture_bed",0))==1,"uninstalled furniture remains in saved inventory")
	check(int(loaded.get("part_plank",0))==3 and int(loaded.get("part_axe_steel",0))==1,"wood and metal components survive save recovery")
	check(int(loaded.get("bandage",0))==2 and int(loaded.get("medkit",0))==1 and int(loaded.get("cloth",0))==3 and not world.survival.medical_active(),"medical supplies persist without an offline treatment")
	check(loaded.get("wounds",{})==expected_player.get("wounds",{}) and world.WOUNDS.severity(loaded)==2,"remaining bleeding duration and tick phase survive reload")
	loaded.erase("wounds")
	var furniture_drops: int=0
	for crate in world.loot_crates:
		if crate.get_meta("loot",{})==saved_furniture_payload: furniture_drops+=1
	check(furniture_drops==1,"uninstalled furniture remains collectible after reload")
	var lantern_drops: int=0
	for crate in world.loot_crates:
		if crate.get_meta("loot",{})!=saved_light_payload: continue
		lantern_drops+=1
		check(is_instance_valid(crate.get_node_or_null("LooseDropArt")),"dropped flashlight original art rebuilt")
	check(lantern_drops==1,"physical flashlight survives save recovery")
	for frame in range(12):
		await physics_frame
	await process_frame
	check(world.player.global_position.is_finite() and world.rules.living("local").size() > 0, "restored world continues simulating")
	# Real ray, actual inventory transfer, empty fixture and one-time award.
	var fixture: StaticBody3D=world.survival.settlement.fixture_body(0,int(partial_cache.fixture))
	check(is_instance_valid(fixture),"restored original workshop desk exists")
	if is_instance_valid(fixture):
		world.player.set_physics_process(false)
		var state: Dictionary=world.rules.living("local")
		# Free one physical slot; leave all other saved checks above unaffected.
		for key in world.RULES.CARRY.LIMITS: state[key]=0
		state.tools=[]
		state.owned_weapons=[]
		state.carry_slots=[]
		state.carry_stacks={}
		world.RULES.CARRY.sync(state)
		var site_at: Vector3=world.survival.settlement.sites[0].at
		world.player.global_position=site_at+Vector3(-0.28,0.9,-1.65)
		world.player.rotation=Vector3.ZERO
		world.player.camera.look_at(fixture.global_position,Vector3.UP)
		var aimed: Dictionary=world.local_interaction_target()
		check(aimed.get("kind")=="loot" and aimed.get("highlight")==fixture,"aiming at actual solid desk resolves its finite cache")
		var desk_stock=world.FIXTURE_STOCK.for_fixture(fixture)
		check(is_instance_valid(desk_stock) and desk_stock.payload=={"fuel":1} and desk_stock.props.size()==1,"saved fuel remainder restores exactly one visual representative")
		var desk_motion=world.FIXTURE_MOTION.for_fixture(fixture)
		check(is_instance_valid(desk_motion) and desk_motion.parts.size()==1,"original imported desk has independent drawer")
		var desk_collision: Transform3D=fixture.get_child(0).transform
		var drawer_closed: Transform3D=desk_motion.parts[0].closed
		var xp_before: int=int(state.xp)
		world.set_physics_process(false)
		var picked: String=world.collect_loot(world.player,"local")
		check(picked.begins_with("Vasculhando") and world.fixture_search_active() and int(state.get("fuel",0))==0,"desk search starts without granting items")
		check(desk_motion.target==1.0 and desk_motion.amount==0.0,"search starts opening drawer without teleporting it")
		desk_motion.advance(0.12)
		var drawer_part: Node3D=desk_motion.parts[0].node
		check(desk_motion.amount>0.0 and desk_motion.amount<1.0 and drawer_part.transform.origin.z>drawer_closed.origin.z,"drawer slides forward using imported local coordinates")
		check(fixture.get_child(0).transform==desk_collision,"opening never changes authoritative fixture collider")
		var pinned_cache: Node3D=world.search_cache
		var search_duration: float=world.search_duration
		world.tick_fixture_search(search_duration*0.5,true)
		check(world.fixture_search_active() and is_equal_approx(world.fixture_search_progress(),0.5) and pinned_cache.get_meta("loot")=={"fuel":1},"half-completed search preserves saved payload")
		world.player.update_search_visual()
		check(is_instance_valid(world.player.search_rig) and world.player.search_rig.visible and not world.player.viewmodel.visible,"search animation uses independent hands and hides equipment")
		world.tick_fixture_search(0.1,false)
		check(not world.fixture_search_active() and not world.player.search_rig.visible and int(state.get("fuel",0))==0,"loss of capture cancels without transfer")
		check(desk_motion.target==0.0 and desk_motion.amount>0.0,"cancellation reverses opening without snapping")
		desk_motion.advance(0.4)
		check(desk_motion.amount==0.0 and drawer_part.transform.is_equal_approx(drawer_closed) and not desk_motion.is_processing(),"drawer closes exactly and stops processing")
		world.collect_loot(world.player,"local")
		var original_aim: Transform3D=world.player.camera.transform
		world.player.camera.rotation.y+=PI
		world.tick_fixture_search(search_duration,true)
		check(not world.fixture_search_active() and int(state.get("fuel",0))==0,"looking away interrupts pinned fixture")
		world.player.camera.transform=original_aim
		world.collect_loot(world.player,"local")
		var before_search: Vector3=world.player.global_position
		world.player.global_position+=Vector3(0.4,0,0)
		world.tick_fixture_search(search_duration,true)
		check(not world.fixture_search_active() and int(state.get("fuel",0))==0,"moving interrupts search without granting items")
		world.player.global_position=before_search
		world.collect_loot(world.player,"local")
		world.tick_fixture_search(search_duration,true)
		check(not world.fixture_search_active() and world.loot_results_open() and world.loot_menu.target==pinned_cache and int(state.get("fuel",0))==0,"completed search reveals pinned supplies without automatic transfer")
		desk_motion.advance(1.0)
		check(desk_motion.amount==1.0 and desk_motion.target==1.0,"successful search keeps original drawer open during selection")
		var before_redundant_open: int=desk_motion.transitions
		world.set_fixture_open(fixture,true)
		check(desk_motion.transitions==before_redundant_open,"repeated open request does not replay movement or audio")
		check(world.loot_menu.rows.get_child_count()==1,"results display the saved fuel type")
		var fuel_art: Node3D=desk_stock.props[0]
		var original_fuel_mesh: Mesh= fuel_art.find_children("*","MeshInstance3D",true,false)[0].mesh
		world.loot_menu.request("fuel")
		check(int(state.get("fuel",0))==0 and not world.loot_menu.pending.is_empty() and not world.fixture_pickup_active(),"UI request waits for authority tick and cannot play an unconfirmed pickup")
		world.loot_menu.tick()
		check(not world.loot_results_open() and int(state.get("fuel",0))==1,"selected fuel transferred once and empty menu closed")
		check(desk_motion.target==0.0,"exhausted loot window closes drawer")
		check(world.fixture_pickup_active(),"confirmed transfer starts independent pickup effect")
		if world.fixture_pickup_active():
			var effect=world.pickup_effect
			check(effect.resource=="fuel" and effect.receipt=={"fuel":1} and effect.get_parent()==world.player.camera,"pickup represents only confirmed receipt")
			check(effect.art.get_child(0).mesh==original_fuel_mesh and effect.find_children("*","CollisionShape3D",true,false).is_empty(),"snapshot reuses real stock mesh without collider")
			check(effect.art.position.is_equal_approx(effect.source_at) and effect.elapsed==0.0,"pickup begins at original resource position")
			world.tick_fixture_pickup(world.FIXTURE_PICKUP.DURATION*0.60)
			check(world.fixture_pickup_active() and effect.art.position.is_equal_approx(world.FIXTURE_PICKUP.HOLD),"object arrives beside first-person hand")
			check(effect.hands.right_hand.visible and not effect.hands.left_hand.visible and not world.player.viewmodel.visible,"pickup uses one hand without overlapping weapon")
			world.tick_fixture_pickup(world.FIXTURE_PICKUP.DURATION)
			check(not world.fixture_pickup_active() and effect.is_queued_for_deletion() and int(state.get("fuel",0))==1,"finishing visual never grants additional fuel")
		check(desk_stock.payload.is_empty() and desk_stock.props.is_empty() and desk_stock.props_root.get_child_count()==0,"empty desk has no remaining physical supplies")
		if fixture.has_meta("fixture_stock_decoration"): check(not fixture.get_meta("fixture_stock_decoration").visible,"empty desk never regrows a static fuel can")
		desk_motion.advance(0.5)
		check(drawer_part.transform.is_equal_approx(drawer_closed),"closing restores original drawer transform")
		check(int(state.xp)==xp_before and 0 not in world.survival.recovered_sites,"secondary cache alone cannot award site completion")
		check(is_instance_valid(fixture) and world.local_interaction_target().get("kind")=="site_fixture","empty desk remains physically present")
		check(not world.collect_loot(world.player,"local").begins_with("+") and int(state.get("fuel",0))==1,"empty desk cannot duplicate loot")
		var box_fixture: StaticBody3D=world.survival.settlement.fixture_body(0,int(extra_cache.get("fixture",-1)))
		check(is_instance_valid(box_fixture),"additional cache has a real searchable fixture")
		if is_instance_valid(box_fixture):
			world.player.global_position=site_at+Vector3(0.45,0.9,0.5)
			world.player.camera.look_at(box_fixture.global_position,Vector3.UP)
			var aimed_box: Dictionary=world.local_interaction_target()
			check(aimed_box.get("kind")=="loot" and aimed_box.get("highlight")==box_fixture,"actual box ray resolves new finite cache")
			var carton=world.FIXTURE_STOCK.for_fixture(box_fixture)
			check(is_instance_valid(carton) and carton.payload=={"wood":1} and not carton.open_box.visible and carton.main.visible,"restored carton contains saved wood and begins closed")
			var picked_box: String=world.collect_loot(world.player,"local")
			check(carton.open_box.visible and not carton.main.visible and carton.props_root.visible,"search reveals open carton and actual contents")
			check(picked_box.begins_with("Vasculhando") and world.fixture_search_active() and world.search_duration<search_duration,"box search is shorter than desk search")
			world.tick_fixture_search(world.search_duration,true)
			check(not world.fixture_search_active() and world.loot_results_open() and int(state.get("wood",0))==0,"additional box reveals only saved remainder")
			world.loot_menu.request("")
			world.loot_menu.tick()
			check(not world.loot_results_open() and int(state.get("wood",0))==1,"take all transfers saved box payload")
			check(carton.props.is_empty() and not carton.open_box.visible and carton.main.visible,"exhausted carton closes and removes visual contents")
			check(int(state.xp)==xp_before and world.SITE_SUPPLIES.count_remaining(world.loot_crates,0)==1,"site completion waits for final remaining cache")
			check(not world.collect_loot(world.player,"local").begins_with("+") and int(state.get("wood",0))==1,"empty additional box cannot duplicate loot")
			# Exercise a mixed test payload on the emptied authored box.
			var mixed: Node3D=world.spawn_loot_crate(box_fixture.global_position,{"wood":3,"food":2},0.0,true,"materials",box_fixture)
			world.collect_loot(world.player,"local")
			world.tick_fixture_search(world.search_duration,true)
			check(world.loot_results_open() and world.loot_menu.rows.get_child_count()==2,"mixed fixture reveals individual resource rows")
			check(carton.props.size()==5 and carton.payload=={"wood":3,"food":2},"mixed stock shows five resource representatives")
			var same_stock_rebuilds: int=carton.rebuilds
			carton.sync(carton.payload)
			check(carton.rebuilds==same_stock_rebuilds,"unchanged stock avoids rebuilding art")
			var wood_row: PanelContainer
			var food_row: PanelContainer
			for row in world.loot_menu.rows.get_children():
				if row.get_meta("loot_key","")=="wood": wood_row=row
				elif row.get_meta("loot_key","")=="food": food_row=row
			check(is_instance_valid(wood_row) and is_instance_valid(food_row),"visible loot rows retain their resource identity")
			var wood_icon: TextureRect=wood_row.find_child("ItemIcon",true,false)
			var food_icon: TextureRect=food_row.find_child("ItemIcon",true,false)
			check(wood_icon.texture==world.inventory.item_texture("wood") and food_icon.texture==world.inventory.item_texture("eat"),"loot rows reuse the original inventory textures")
			check(wood_row.find_child("ItemName",true,false).text=="Madeira ×3" and food_row.find_child("ItemName",true,false).text=="Refeições ×2","loot labels match inventory catalog")
			var wood_button: Button=wood_row.find_child("TakeItem",true,false)
			world.loot_menu.amount_mode.select(1)
			world.loot_menu.update_row_amounts()
			check(wood_button.text=="Recolher 2","half mode previews rounded transfer amount")
			world.loot_menu.amount_mode.select(3)
			world.loot_menu.exact.value=99
			world.loot_menu.update_row_amounts()
			check(wood_button.text=="Recolher 3" and world.loot_menu.rows.get_child_count()==2,"exact mode previews clamped quantity without rebuilding rows")
			world.loot_menu.amount_mode.select(0)
			world.loot_menu.request("wood")
			world.loot_menu.tick()
			check(world.loot_results_open() and int(state.wood)==2 and int(state.food)==0 and mixed.get_meta("loot")=={"wood":2,"food":2},"taking one selected resource leaves other contents untouched")
			check(carton.props.size()==4 and carton.payload==mixed.get_meta("loot"),"one collected resource removes one visual representative")
			var wood_effect=world.pickup_effect
			check(world.fixture_pickup_active() and wood_effect.receipt=={"wood":1},"partial transfer shows only the selected collected resource")
			world.loot_menu.amount_mode.select(3)
			world.loot_menu.exact.value=2
			world.loot_menu.request("food")
			world.loot_menu.tick()
			check(int(state.food)==2 and mixed.get_meta("loot")=={"wood":2},"exact amount transfers only selected food")
			check(carton.props.size()==2 and carton.payload=={"wood":2},"taking food removes its art without changing remaining wood")
			check(world.fixture_pickup_active() and world.pickup_effect.receipt=={"food":2} and world.pickup_effect!=wood_effect and wood_effect.is_queued_for_deletion(),"rapid transfer replaces prior cosmetic effect without queuing more objects")
			world.loot_menu.request("wood")
			world.loot_menu.close()
			check(world.loot_menu.pending.is_empty() and mixed.get_meta("loot")=={"wood":2},"closing clears pending transfer and preserves remaining contents")
			check(carton.props.size()==2 and not carton.props_root.visible and carton.main.visible,"cancel closes carton without removing stock")
			world.collect_loot(world.player,"local")
			check(not world.fixture_pickup_active(),"starting a new search clears previous pickup visual")
			world.tick_fixture_search(world.search_duration,true)
			world.loot_menu.request("")
			var previous_position: Vector3=world.player.global_position
			world.player.global_position+=Vector3(0.6,0,0)
			world.loot_menu.tick()
			check(not world.loot_results_open() and mixed.get_meta("loot")=={"wood":2},"moving outside access cancels queued transfer")
			world.player.global_position=previous_position
			world.collect_loot(world.player,"local")
			world.tick_fixture_search(world.search_duration,true)
			world.loot_menu.request("")
			world.loot_menu.tick()
			check(not world.loot_results_open() and int(state.wood)==4 and mixed.is_queued_for_deletion(),"take all collects exact remainder and removes exhausted fixture payload")
			check(carton.props.is_empty() and carton.payload.is_empty(),"complete collection removes all cosmetic stock")
			check(world.fixture_pickup_active() and world.pickup_effect.receipt=={"wood":2},"final stack pickup survives emptied fixture and closed menu")
			var pickup_before_move: Vector3=world.player.global_position
			world.player.global_position+=Vector3(0.7,0,0)
			world.tick_fixture_pickup(0.01)
			check(not world.fixture_pickup_active() and int(state.wood)==4,"moving cancels presentation but preserves confirmed transfer")
			world.player.global_position=pickup_before_move
	# Test actual imported cabinet/fridge pivots after save recovery. The motion
	# is transient and neither alters geometry ownership nor queues AI noise.
	var tested_fixture_types: Array[String]=[]
	for controller in world.find_children("FixtureMotion","Node",true,false):
		var asset: String=controller.asset
		if asset in tested_fixture_types or asset=="desk.glb": continue
		tested_fixture_types.append(asset)
		var body: StaticBody3D=controller.get_parent()
		var original_collision: Transform3D=body.get_child(0).transform
		var noise_count: int=world.pending_environment_noise.size()
		check(controller.parts.size()==world.FIXTURE_MOTION.PARTS[asset].size() and controller.target==0.0,"restored articulated furniture begins closed")
		world.set_fixture_open(body,true)
		controller.advance(0.17)
		for part in controller.parts:
			var closed: Transform3D=part.closed
			var animated: Node3D=part.node
			check(animated.transform.origin.is_equal_approx(closed.origin) and not animated.transform.basis.is_equal_approx(closed.basis),"original hinge rotates around its own pivot")
		check(body.get_child(0).transform==original_collision and world.pending_environment_noise.size()==noise_count,"cosmetic hinges and sound preserve physical and AI state")
		world.set_fixture_open(body,false)
		controller.advance(0.5)
		for part in controller.parts:
			check(part.node.transform.is_equal_approx(part.closed),"closing restores original imported hinge pose")
	check("kitchenCabinet.glb" in tested_fixture_types and "kitchenFridge.glb" in tested_fixture_types,"both original cabinet and fridge models are articulated")
	# Real sight ray: inside the workshop the note is readable; from behind
	# the exterior wall the very same note must be occluded.
	var read_note: Node3D=world.survival.settlement.notes.get(0)
	if is_instance_valid(read_note):
		var note_center: Vector3=read_note.global_position
		world.player.global_position=Vector3(note_center.x,0.9,note_center.z+1.25)
		world.player.camera.look_at(note_center,Vector3.UP)
		var note_target: Dictionary=world.local_interaction_target()
		check(note_target.get("kind")=="site_note" and note_target.get("node")==read_note,"actual camera ray resolves environmental note")
		var prior_history: Array=world.survival.settlement.read_notes.duplicate()
		check(world.execute_contextual_interaction() and world.notice.text.contains("Lista da oficina"),"contextual interaction reads the actual note")
		check(world.survival.settlement.read_notes==prior_history,"revisiting saved note does not duplicate discovery")
		world.player.global_position=Vector3(note_center.x,0.9,note_center.z-1.25)
		world.player.camera.look_at(note_center,Vector3.UP)
		check(world.local_interaction_target().get("kind")!="site_note","solid exterior wall prevents reading note through wall")
	# Local ambient adaptation uses the actual generated room without changing
	# the shared sky, the exterior environment or the underwater override.
	var workshop: Vector3=world.survival.settlement.sites[0].at
	var previous_environment: Environment=world.player.camera.environment
	var exterior_energy: float=world.daylight_environment.ambient_light_energy
	var previous_time: float=world.rules.time
	var previous_flash: bool=world.player.flashlight_enabled
	world.player.global_position=workshop+Vector3(0.35,0.9,0)
	world.player.flashlight_enabled=false
	world.rules.time=0.0
	world.update_interior_shelter(1.0)
	check(world.indoor_shelter>0.2,"actual workshop roof and walls reduce sky exposure")
	world.update_interior_view(0.1)
	check(world.indoor_blend>0.0 and world.indoor_blend<world.indoor_shelter,"camera ambient transitions instead of snapping")
	world.update_interior_view(1.0)
	check(world.player.camera.environment==world.indoor_environment and world.indoor_environment.ambient_light_energy<exterior_energy,"interior uses reduced camera-local ambient fill")
	check(world.daylight_environment.ambient_light_energy==exterior_energy and world.indoor_environment.sky==world.daylight_environment.sky,"outdoor environment and sky remain authoritative")
	world.sight_sample_frame=-1
	var daylight_exposure: float=world.ZOMBIE_VISIBILITY.ambient_exposure(world.rules.time,world.map_seed)
	check(world.player_light_exposure()<daylight_exposure,"shelter also reduces ambient zombie acquisition")
	world.player.flashlight_enabled=true
	world.sight_sample_frame=-1
	check(world.player_light_exposure()==1.0,"active flashlight remains visible inside shelter")
	world.update_underwater_view(true)
	world.update_interior_view(0.1)
	check(world.player.camera.environment==world.underwater_environment,"underwater environment retains precedence")
	world.update_underwater_view(false)
	world.player.global_position=workshop+Vector3(0,0.9,6.0)
	world.update_interior_shelter(1.0)
	world.update_interior_view(2.0)
	check(world.indoor_shelter==0.0 and world.indoor_blend==0.0 and world.player.camera.environment==previous_environment,"leaving building restores the original camera atmosphere")
	world.rules.time=previous_time
	world.player.flashlight_enabled=previous_flash

	world.free()
	await process_frame
	print("World smoke 0.26 checks: ", checks, "; failures: ", failures)
	quit(1 if failures else 0)
