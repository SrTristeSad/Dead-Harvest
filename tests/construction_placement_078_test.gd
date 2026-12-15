extends SceneTree
const BUILD = preload("res://game/build_layout.gd")
const GUIDE = preload("res://game/build_placement.gd")
var checks: int=0
var failures: int=0
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",label)
func _initialize() -> void:
	call_deferred("run")
func roof_score_check() -> bool:
	var a:=Vector2i(2,3)
	var b:=Vector2i(2,2)
	var at:=Vector3(8,2.7,10)
	return GUIDE.roof_candidates(a,0)==[a,b] and GUIDE.roof_snap_score(at,a,2,false)>GUIDE.roof_snap_score(at,b,1,false) and GUIDE.roof_snap_score(at,a,2,true)<GUIDE.roof_snap_score(at,b,1,false)

func run() -> void:
	var cell := Vector2i(3,3)
	var center: Vector3=BUILD.center(cell)
	for turn in range(4):
		var normal: Vector2i=BUILD.edge(Vector2i.ZERO,turn)
		var delta:=Vector3(normal.x,0,normal.y)
		check(GUIDE.snap_on_slab(center,0,turn,0,cell,2,0)==cell,"center chooses selected edge")
		check(GUIDE.snap_on_slab(center+delta*1.8,9,turn,0,cell,2,0)==cell,"near selected edge")
		var other: Vector2i=GUIDE.snap_on_slab(center-delta*1.8,9,turn,0,cell,2,0)
		check(other==cell-normal,"opposite edge chooses adjacent cell")
		check(BUILD.key(other,9,turn,0)==BUILD.key(cell,9,posmod(turn+2,4),0),"opposite edge shared key")
		check(GUIDE.snap_on_slab(center,0,turn,1,cell,3,0)==cell,"roof supports upper wall snap")
		check(GUIDE.snap_on_slab(center+delta*1.8,2,turn,1,cell,3,0)==cell+normal,"extend upper slab")
		check(GUIDE.snap_on_slab(center+delta*1.8,4,turn,0,cell,2,0)==cell,"ramp stays on aimed slab")
		for kind in range(BUILD.NAMES.size()):
			var lines: PackedVector3Array=GUIDE.guide_lines(cell,kind,turn,0)
			check(lines.size()>=8 and lines.size()%2==0,"guide line pairs")
			for point in lines: check(point.is_finite(),"finite guide vertex")
	check(BUILD.nearest_edge_turn(center+Vector3(1.8,0,0),cell,0)==3,"auto snaps east edge")
	check(BUILD.nearest_edge_turn(center+Vector3(0,0,-1.8),cell,2)==0,"auto snaps north edge")
	check(BUILD.nearest_edge_turn(center,cell,1)==1,"center preserves rotation")
	check(BUILD.is_wall(BUILD.WINDOW) and BUILD.valid(cell,BUILD.WINDOW,0,1),"window supports upper storeys")
	check(GUIDE.costs(0,1)=={"stone":12,"wood":2},"stone costs differ from wood")
	check(GUIDE.costs(0,2)=={"iron":8,"wood":2},"metal costs differ from wood")
	check(GUIDE.costs(0,0)=={"wood":8},"old wood costs retained")
	check(GUIDE.costs(8)=={"wood":10,"iron":6,"copper":4},"electric fence exact costs")
	check(GUIDE.costs(BUILD.REINFORCED_DOOR)=={"wood":18,"iron":10},"reinforced door exact costs")
	check(GUIDE.material_text(8,{"wood":2,"iron":3})=="madeira 2/10 | ferro 3/6 | cobre 0/4","all material quantities displayed")
	check(GUIDE.support_text(3,0,1,false).contains("1/2"),"roof support counter")
	check(GUIDE.support_text(0,1,0,true).contains("presente"),"upper wall support status")
	check(GUIDE.preview_text(0,0,{"wood":8},0,true,"Encaixe ocupado").contains("Não pode construir: Encaixe ocupado"),"invalid explanation")
	var world=load("res://game/main.tscn").instantiate()
	root.add_child(world)
	current_scene=world
	world.set_physics_process(false)
	world.rules.survival_mode=true
	var p: Dictionary=world.rules.join("local")
	world.make_hud()
	world.make_player()
	world.player.set_physics_process(false)
	world.player.position=Vector3(12,0.9,6)
	await physics_frame
	await physics_frame
	p.wood=80
	check(world.build_error(world.player,"local",cell,3,0,0).contains("duas paredes"),"unsupported roof rejected")
	var before: int=int(p.wood)
	check(not world.try_build_piece(world.player,"local",cell,3,0,0).contains("construída"),"invalid placement rejected by authority")
	check(p.wood==before and world.build_pieces.is_empty(),"invalid placement free")
	check(world.try_build_piece(world.player,"local",cell,0,0,0).contains("construída"),"first actual wall")
	check(world.roof_supports(cell,"local",0)==1,"one wall supports count")
	check(world.try_build_piece(world.player,"local",cell,0,1,0).contains("construída"),"second actual wall")
	check(world.roof_supports(cell,"local",0)==2,"two wall supports count")
	check(world.try_build_piece(world.player,"local",cell,3,0,0).contains("construída"),"supported actual roof")
	check(world.build_pieces.size()==3 and p.wood==56,"each piece charged once")
	check(world.build_error(world.player,"local",cell,2,0,1)=="Encaixe ocupado","upper floor shares roof slab")
	check(world.supported(cell,0,2,"local",1),"upper wall supported by roof")
	var roof=world.piece_at(BUILD.key(cell,3,0,0))
	check(is_instance_valid(roof) and roof.save_record().slice(0,4)==[cell,3,0,0],"existing save record preserved")
	world.update_build_guide(cell,3,0,0,true)
	var mesh: Mesh=world.build_guide.mesh
	check(world.build_guide.visible and mesh.get_surface_count()==1,"actual guide rendered as mesh")
	world.update_build_guide(cell,3,0,0,false)
	check(world.build_guide.mesh==mesh and world.build_guide_material.albedo_color==GUIDE.INVALID_COLOR,"guide recolors without rebuild")
	world.update_build_guide(cell+Vector2i(1,0),3,0,0,true)
	check(world.build_guide.mesh!=mesh and world.build_guide_material.albedo_color==GUIDE.VALID_COLOR,"guide moves when cell changes")
	world.hide_build_preview()
	check(not world.build_guide.visible,"guide hides with preview")
	world.destroy_build_piece(world.piece_at(BUILD.key(cell,0,0,0)))
	check(world.build_pieces.size()==1 and not is_instance_valid(world.piece_at(BUILD.key(cell,3,0,0))),"unsupported roof collapses as before")
	# A masonry window can replace the removed wall in the same edge slot.
	p.stone=30
	p.iron=30
	var wood_before: int=int(p.wood)
	check(world.try_build_piece(world.player,"local",cell,BUILD.WINDOW,0,0,1).contains("construída"),"stone window placed")
	var window=world.piece_at(BUILD.key(cell,BUILD.WINDOW,0))
	check(window.material_kind==1 and window.hp==BUILD.max_health(BUILD.WINDOW,1),"masonry strength")
	check(p.stone==15 and p.wood==wood_before-2,"stone window paid exact materials")
	check(window.save_record().size()==9 and window.save_record()[8]==1,"material in compatible optional save field")
	var duplicate_cost: int=int(p.stone)
	check(not world.try_build_piece(world.player,"local",cell,BUILD.WINDOW,0,0,1).contains("construída") and p.stone==duplicate_cost,"occupied slot does not charge")
	check(world.roof_supports(cell,"local",0)==2,"window supports roof like a wall")
	# Both roof slopes cover the entire cell, with convex end caps.
	var pitched: int=BUILD.PITCHED_ROOF
	check(BUILD.key(cell,pitched,0)==BUILD.key(cell,3,0),"pitched and flat roof share slot")
	check(BUILD.key(cell,pitched,1)==BUILD.key(cell,2,0,1),"pitched roof reserves upper floor slot")
	check(BUILD.valid(cell,pitched,1,2),"roof works on upper storeys")
	check(not BUILD.is_edge(pitched) and BUILD.location(cell,pitched,1)==BUILD.center(cell),"pitched roof centered")
	check(roof_score_check(),"assisted roof selects supported empty room")
	var iron_before: int=int(p.iron)
	check(world.try_build_piece(world.player,"local",cell,pitched,1,0,2).contains("construída"),"metal pitched roof constructed")
	var sloped=world.piece_at(BUILD.key(cell,pitched,1))
	check(is_instance_valid(sloped) and sloped.kind==pitched and sloped.material_kind==2,"correct roof orientation and material")
	check(p.iron==iron_before-12,"pitched roof exact metal cost")
	check(not world.has_owned_slab(cell,"local",1),"pitched roof is not an upper floor")
	check(world.build_error(world.player,"local",cell,3,0,0)=="Encaixe ocupado","flat ceiling cannot overlap pitched roof")
	check(sloped.nav_rects().is_empty(),"overhead roof does not block ground navigation")
	var caps: int=0
	for child in sloped.get_children():
		if child is CollisionShape3D and child.shape is ConvexPolygonShape3D: caps+=1
	check(caps==2,"two physical gables")
	await physics_frame
	await physics_frame
	var space: PhysicsDirectSpaceState3D=world.get_world_3d().direct_space_state
	for x in [-1.8,-0.9,0.0,0.9,1.8]:
		for z in [-1.8,0.0,1.8]:
			var at: Vector3=center+Vector3(x,0,z)
			var ray:=PhysicsRayQueryParameters3D.create(at+Vector3.UP*8.0,at+Vector3.UP*2.65,1)
			var hit: Dictionary=space.intersect_ray(ray)
			check(not hit.is_empty() and hit.collider==sloped,"rain ray stopped by actual roof slopes")
	check(sloped.save_record()[8]==2,"metal roof saves material")
	# Safe renovation keeps supports and condition in the same slot.
	check(BUILD.dismantle_yield(0,0,150)=={"wood":4},"intact dismantling recovers half")
	check(BUILD.dismantle_yield(0,0,75)=={"wood":2},"damaged dismantling recovers less")
	check(BUILD.dismantle_yield(0,0,1).is_empty(),"almost destroyed yields nothing")
	check(world.demolition_error(window).contains("sustenta"),"structural dependency blocks dismantling")
	var refund_before: int=int(p.stone)
	check(world.maintain_piece(world.player,"local",window,"dismantle_piece").contains("sustenta"),"authority blocks unsafe removal")
	check(int(p.stone)==refund_before and is_instance_valid(sloped),"blocked removal neither refunds nor collapses")
	window.set_health(112)
	var old_wood: int=int(p.wood)
	var old_iron: int=int(p.iron)
	p.iron=0
	check(world.maintain_piece(world.player,"local",window,"material_2")=="Materiais insuficientes","material change validates payment")
	check(window.hp==112 and window in world.build_pieces and p.wood==old_wood,"failed renovation has no side effects")
	p.iron=old_iron
	var old_count: int=world.build_pieces.size()
	check(world.maintain_piece(world.player,"local",window,"material_2").contains("Material alterado"),"supported window renovated")
	var renovated=world.piece_at(BUILD.key(cell,BUILD.WINDOW,0))
	check(renovated!=window and renovated.material_kind==2 and renovated.hp==140,"same position and damage fraction preserved")
	check(world.build_pieces.size()==old_count and is_instance_valid(sloped) and world.supported(cell,pitched,1,"local",0),"renovation preserves roof support")
	check(p.iron==old_iron-10 and p.wood==old_wood-2 and p.stone==refund_before,"full replacement cost paid with no old-material refund")
	check(world.maintain_piece(world.player,"local",renovated,"material_2")=="Já usa este material","same material rejected")
	var panel=world.structure_menu
	check(panel.open(renovated) and world.gameplay_ui_open(),"renovation menu captures input")
	check(panel.demolition.disabled and panel.status.text.contains("sustenta"),"menu explains blocked removal")
	panel.close()
	check(not panel.opened,"menu closes")
	# Removing the roof first is safe. Two clicks are required and the
	# request pins the selected node, never whatever the camera aims at later.
	check(panel.open(sloped) and not panel.demolition.disabled,"roof can be dismantled")
	panel.request("dismantle_piece")
	check(world.renovation_request.is_empty() and panel.opened,"no unconfirmed demolition")
	panel.ask_demolition()
	check(panel.confirm_pending,"explicit demolition confirmation")
	panel.confirm_demolition()
	check(not panel.opened and world.renovation_request.size()==2 and world.renovation_request[0]==sloped,"confirmed request pins roof")
	world.renovation_request.clear()
	var iron_refund: int=int(p.iron)
	check(world.maintain_piece(world.player,"local",sloped,"dismantle_piece").contains("Desmontada"),"safe roof removal")
	check(p.iron==iron_refund+6 and not is_instance_valid(world.piece_at(BUILD.key(cell,pitched,1))),"recover half of roof iron")
	check(world.maintain_piece(world.player,"local",sloped,"dismantle_piece")=="Peça indisponível" and p.iron==iron_refund+6,"no duplicate refund")
	# A previously supported wall is now removable.
	check(world.demolition_error(renovated).is_empty(),"wall free after roof removed")
	var refund_iron: int=int(p.iron)
	check(world.maintain_piece(world.player,"local",renovated,"dismantle_piece").contains("Desmontada"),"remove renovated wall")
	check(p.iron==refund_iron+2,"half-condition metal refund")
	# Doors preserve physical open/closed and lock state when their material changes.
	var door=world.spawn_build_piece(cell,BUILD.DOOR,0,"local",0,0)
	check(door.set_locked(true),"owned closed door can lock")
	check(world.demolition_error(door).contains("Destranque"),"locked door cannot dismantle")
	p.stone=40
	check(world.maintain_piece(world.player,"local",door,"material_1").contains("Material alterado"),"closed door material change")
	var stone_door=world.piece_at(BUILD.key(cell,BUILD.DOOR,0))
	check(stone_door.locked and not stone_door.gate_open,"door lock preserved")
	stone_door.set_locked(false)
	stone_door.set_door_open(true)
	check(world.maintain_piece(world.player,"local",stone_door,"material_0").contains("Material alterado"),"open door material change")
	var wood_door=world.piece_at(BUILD.key(cell,BUILD.DOOR,0))
	check(wood_door.gate_open and not wood_door.locked,"door opening preserved")
	# Do not remove a flat floor while the player stands on it.
	var floor_piece=world.spawn_build_piece(cell,2,0,"local",0)
	var before_position: Vector3=world.player.global_position
	world.player.global_position=center+Vector3.UP*1.08
	check(world.demolition_error(floor_piece).contains("alguém"),"occupied floor cannot be removed")
	world.player.global_position=before_position
	world.discard_piece(floor_piece)
	var menu=world.build_menu
	menu.open()
	check(menu.opened and world.gameplay_ui_open(),"construction palette owns mouse input")
	menu.select_material(2)
	menu.select_level(0)
	check(menu.piece_buttons[0].text.contains("ferro") and menu.piece_buttons[8].disabled,"metal costs and special-defense restrictions")
	menu.choose(BUILD.DOOR)
	check(not menu.opened and world.player.build_mode and world.player.build_material==2 and world.player.build_kind==BUILD.DOOR,"one click selects exact piece and material")
	world.player.build_mode=false
	# Structural damage changes presentation only; geometry is cached and
	# actual HP, collision, navigation and material costs remain authoritative.
	var wear=preload("res://game/build_wear.gd")
	var piece_script=preload("res://game/build_piece.gd")
	check(wear.stage(101,150)==0 and wear.stage(100,150)==1 and wear.stage(50,150)==2,"exact wear tier boundaries")
	for material in range(3):
		var first=piece_script.new()
		first.configure(Vector2i(-12,material),0,0,"local",false,0,material)
		world.add_child(first)
		var second=piece_script.new()
		second.configure(Vector2i(-11,material),0,0,"local",false,0,material)
		world.add_child(second)
		var max_hp: int=BUILD.max_health(0,material)
		var nav_before: Array=first.nav_rects()
		var collision_before: Array=first.find_children("*","CollisionShape3D",true,false)
		check(first.wear_nodes.is_empty() and first.wear_stage==0,"intact wall allocates no wear overlays")
		first.set_health(floori(float(max_hp)*0.60))
		check(first.wear_stage==1 and first.wear_nodes.size()==2 and first.wear_nodes[0].visible and not first.wear_nodes[1].visible,"moderate damage reveals only first tier")
		check(int(first.wear_nodes[0].get_meta("wear_material"))==material,"wear uses wall material")
		first.set_health(floori(float(max_hp)*0.25))
		check(first.wear_stage==2 and first.wear_nodes[0].visible and first.wear_nodes[1].visible,"severe damage reveals both tiers")
		check(first.find_children("*","CollisionShape3D",true,false)==collision_before and first.nav_rects()==nav_before,"wear does not alter physical or navigation geometry")
		second.set_health(floori(float(max_hp)*0.25))
		check(first.wear_nodes[0].mesh==second.wear_nodes[0].mesh and first.wear_nodes[1].mesh==second.wear_nodes[1].mesh,"identical materials share cached wear meshes")
		var saved_nodes: Array=first.wear_nodes.duplicate()
		first.set_health(max_hp)
		check(first.wear_stage==0 and not first.wear_nodes[0].visible and not first.wear_nodes[1].visible and second.wear_nodes[0].visible,"repair clears marks only on repaired wall")
		first.set_health(floori(float(max_hp)*0.25))
		check(first.wear_nodes==saved_nodes and first.wear_nodes[1].visible,"redamage reuses existing overlays")
		check(first.save_record()[4]==first.hp,"wear is derived from saved HP, no additional state")
		first.free()
		second.free()
	for kind in [1,5,6,7,8,BUILD.DOOR,BUILD.REINFORCED_DOOR,BUILD.WINDOW]:
		var sample=piece_script.new()
		sample.configure(Vector2i(-13,kind),kind,0,"local",false,0,1)
		world.add_child(sample)
		var before_nav: Array=sample.nav_rects()
		sample.set_health(1)
		check(sample.wear_stage==2 and not sample.wear_nodes.is_empty() and sample.nav_rects()==before_nav,"barrier wear preserves shape and footprint")
		if kind==6 or BUILD.is_door(kind):
			var moving_panel: Node3D=sample.gate_panel if kind==6 else sample.door_panel
			var moving_mark: MeshInstance3D
			for mark in sample.wear_nodes:
				if mark.get_parent()==moving_panel: moving_mark=mark
			check(is_instance_valid(moving_mark),"wear is parented to moving panel")
			if is_instance_valid(moving_mark):
				var initial: Transform3D=moving_mark.global_transform
				if kind==6: sample.set_gate_open(true)
				else: sample.set_door_open(true)
				check(moving_mark.global_transform!=initial,"wear follows opening motion")
		sample.free()
	var ghost=piece_script.new()
	ghost.configure(Vector2i.ZERO,0,0,"local",true)
	world.add_child(ghost)
	ghost.set_health(1)
	check(ghost.wear_sources.is_empty() and ghost.wear_nodes.is_empty(),"placement ghost never receives damage overlays")
	ghost.free()
	# Cosmetic destruction uses actual transformed collision parts. These
	# isolated effects can be exercised headlessly without audio or gameplay.
	var fx_script=preload("res://game/combat_fx.gd")
	check(fx_script.MATERIALS.resolve("metal")=="metal","metal impact has explicit cosmetic profile")
	check(fx_script.structure_budget(true,0)==6 and fx_script.structure_budget(true,1)==12 and fx_script.structure_budget(true,2)==18,"collapse budgets follow graphical quality")
	check(fx_script.structure_budget(false,0)==3 and fx_script.structure_budget(false,2)==7,"impact bursts are separately bounded")
	var fragment_gate=piece_script.new()
	fragment_gate.configure(Vector2i(-18,1),6,1,"local")
	world.add_child(fragment_gate)
	fragment_gate.set_gate_open(true)
	var fragment_parts: Array[Dictionary]=fx_script.structure_parts([fragment_gate])
	check(fragment_parts.size()==3,"gate fragment source includes posts and current raised panel")
	var raised_found: bool=false
	for part in fragment_parts:
		if is_equal_approx(Vector3(part.pose.origin).y,fragment_gate.gate_collision.global_position.y): raised_found=true
	check(raised_found,"collapse captures actual raised gate collision transform")
	var burst=fx_script.new()
	world.add_child(burst)
	burst.configure_structure(fragment_parts,"wood",true,2)
	check(burst.chips.size()==18 and burst.dust_parts.size()==3 and burst.sounds.is_empty(),"wood collapse emits bounded chips and dust without duplicate audio")
	var within: bool=true
	for i in range(burst.chips.size()):
		var part: Dictionary=fragment_parts[i%fragment_parts.size()]
		var pose: Transform3D=part.pose
		var local: Vector3=pose.affine_inverse()*burst.chips[i].global_position
		var half: Vector3=Vector3(part.size)*0.5
		if absf(local.x)>half.x or absf(local.y)>half.y or absf(local.z)>half.z: within=false
	check(within,"fragments start inside transformed source boxes")
	var chip_at: Vector3=burst.chips[0].position
	var hp_before: int=fragment_gate.hp
	burst._process(0.1)
	check(burst.chips[0].position!=chip_at and fragment_gate.hp==hp_before,"cosmetic debris moves without applying damage")
	check(burst.find_children("*","CollisionShape3D",true,false).is_empty(),"debris cannot obstruct characters or navigation")
	burst._process(1.0)
	check(burst.is_queued_for_deletion(),"expired collapse effects are removed")
	fragment_gate.free()
	var impact=fx_script.new()
	world.add_child(impact)
	var contact: Vector3=Vector3(-50,1,4)
	impact.configure_structure([],"metal",false,1,contact,Vector3.RIGHT)
	check(impact.chips.size()==5 and impact.dust_parts.is_empty() and impact.sounds.is_empty(),"metal barrier contact emits only short metallic fragments")
	var exposed: bool=true
	for i in range(impact.chips.size()):
		if impact.chips[i].position.x<=contact.x or impact.chip_velocities[i].x<0.0: exposed=false
	check(exposed,"impact particles emerge on exposed side")
	impact.free()
	# A render-only snapshot preserves actual roof slopes, colors and damage.
	var falling_roof=piece_script.new()
	falling_roof.configure(Vector2i(-16,4),BUILD.PITCHED_ROOF,1,"local",1,2)
	world.add_child(falling_roof)
	falling_roof.set_health(90)
	var original_meshes: Array[MeshInstance3D]=[]
	for candidate in falling_roof.find_children("*","MeshInstance3D",true,false):
		if candidate.mesh!=null and candidate.is_visible_in_tree(): original_meshes.append(candidate)
	var falling=fx_script.new()
	world.add_child(falling)
	check(falling.configure_fall(falling_roof,0.0,0.15,"metal",1),"unsupported roof captures visual geometry")
	var landings: Array[Dictionary]=[]
	falling.structure_landed.connect(func(material: String,at: Vector3) -> void:
		landings.append({"material":material,"at":at})
	)
	falling.structure_landed.connect(world.play_structure_landing)
	world.pending_environment_noise.clear()
	world.announce_structure_break("metal",falling_roof.global_position,false)
	check(world.pending_environment_noise.size()==1 and world.pending_environment_noise[0].radius==18.0,"authority emits break stimulus even with delayed playback")
	world.pending_environment_noise.clear()
	check(is_instance_valid(falling.falling_art) and falling.falling_art.get_child_count()==original_meshes.size(),"fall snapshot includes original roof and both gables")
	var copies_match: bool=true
	for i in range(original_meshes.size()):
		var original: MeshInstance3D=original_meshes[i]
		var copy: MeshInstance3D=falling.falling_art.get_child(i)
		if copy.mesh!=original.mesh or copy.material_override!=original.material_override or not copy.global_transform.is_equal_approx(original.global_transform): copies_match=false
	check(copies_match,"fall snapshot shares immutable mesh resources and preserves initial poses")
	check(falling.find_children("*","CollisionObject3D",true,false).is_empty() and falling.find_children("*","CollisionShape3D",true,false).is_empty(),"falling visual has no physics or gameplay bodies")
	var initial_fall_pose: Transform3D=falling.falling_art.global_transform
	falling_roof.free()
	falling.tick_fall(0.10)
	check(falling.falling_art.global_transform.is_equal_approx(initial_fall_pose),"small cascade delay keeps initial pose")
	falling.tick_fall(0.30)
	check(falling.falling_art.global_position.y<initial_fall_pose.origin.y and not falling.falling_art.global_basis.is_equal_approx(initial_fall_pose.basis),"unsupported roof descends and tilts")
	check(falling.chips.is_empty(),"landing debris does not emit prematurely")
	check(landings.is_empty(),"fall sound waits for actual landing")
	falling.tick_fall(3.0)
	check(not is_instance_valid(falling.falling_art) and falling.chips.size()==12 and falling.sounds.is_empty(),"landing emits one bounded debris burst without extra audio")
	var landed_count: int=falling.chips.size()
	falling.tick_fall(1.0)
	check(falling.chips.size()==landed_count,"landing effect cannot emit twice")
	check(landings.size()==1 and landings[0].material=="metal" and is_zero_approx(Vector3(landings[0].at).y),"one material-specific landing cue at ground contact")
	check(world.pending_environment_noise.is_empty(),"cosmetic landing never emits a second zombie stimulus")
	var contact_fx=fx_script.new()
	world.add_child(contact_fx)
	contact_fx.configure(Vector3.ZERO,Vector3.RIGHT,Vector3.LEFT,true,true,true,false,false,false,"wood",0,true)
	check(contact_fx.sounds.is_empty() and not contact_fx.chips.is_empty(),"external structural audio suppresses duplicate tool playback but keeps particles")
	contact_fx.free()
	falling._process(1.1)
	check(falling.is_queued_for_deletion(),"landing debris expires normally")
	# Vertical walls topple rather than sinking below the sampled floor.
	var falling_wall=piece_script.new()
	falling_wall.configure(Vector2i(-16,5),0,0,"local")
	world.add_child(falling_wall)
	falling_wall.set_health(30)
	var wall_fx=fx_script.new()
	world.add_child(wall_fx)
	check(wall_fx.configure_fall(falling_wall,0.0,0.0,"wood",0),"damaged wall can be copied")
	var wall_visible_marks: int=0
	for copy in wall_fx.falling_art.get_children():
		for mark in falling_wall.wear_nodes:
			if mark.visible and copy.mesh==mark.mesh: wall_visible_marks+=1
	check(wall_visible_marks>0,"falling wall retains damage overlays")
	var wall_pose: Transform3D=wall_fx.falling_art.global_transform
	wall_fx.tick_fall(wall_fx.fall_duration*0.9)
	var moving_bounds: AABB=wall_fx.falling_art.global_transform*wall_fx.fall_bounds
	check(moving_bounds.position.y>=-0.001 and absf(wall_fx.falling_art.global_position.z-wall_pose.origin.z)>0.1,"wall topples sideways without sinking below floor")
	wall_fx.tick_fall(1.0)
	check(wall_fx.chips.size()==6,"low quality limits landing fragments")
	falling_wall.free()
	# Exercise the same local pool used in gameplay; normal shots have their
	# own global limit and structural bursts cannot accumulate indefinitely.
	for i in range(world.STRUCTURAL_FX_LIMIT+3):
		world.reserve_visual_effect(true)
	var active_bursts: int=0
	for effect in world.live_fx:
		if effect.get_meta("structural",false): active_bursts+=1
	check(active_bursts==world.STRUCTURAL_FX_LIMIT,"simultaneous destruction effects remain bounded")
	var ordinary=world.reserve_visual_effect()
	check(not ordinary.get_meta("structural",false) and world.live_fx.size()==world.STRUCTURAL_FX_LIMIT+1,"normal impacts share pool without consuming structural allocation")
	# Actual contact with all three construction materials at a raised
	# level must win over natural soil and shallow-water classification.
	world.player.reset_crouch()
	for material in range(3):
		var step_floor=piece_script.new()
		step_floor.configure(Vector2i(-27,-27),2,0,"local",false,2,material)
		world.add_child(step_floor)
		world.player.global_position=step_floor.global_position+Vector3.UP*1.09
		await physics_frame
		await physics_frame
		for tick in range(4):
			world.player.velocity=Vector3.DOWN*2.0
			world.player.move_and_slide()
			await physics_frame
		check(world.player.is_on_floor(),"raised material floor supports real survivor contact")
		check(world.footstep_surface()==["wood","stone","metal"][material],"actual elevated floor determines step material")
		step_floor.free()
		await physics_frame
	world.free()
	await process_frame
	print("Construction placement 0.78 checks: ",checks,"; failures: ",failures)
	quit(1 if failures else 0)
