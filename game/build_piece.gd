extends StaticBody3D
const LAYOUT = preload("res://game/build_layout.gd")
const VISUAL = preload("res://game/build_visual.gd")
const WEAR = preload("res://game/build_wear.gd")
const WOOD_TEXTURE = preload("res://assets/construction/wood_grain.png")
const METAL_TEXTURE = preload("res://assets/construction/weathered_metal.png")
const WOOD_COLORS := [Color("b88955"),Color("c49a68"),Color("a47a50")]
var world
var cell := Vector2i.ZERO
var kind := 0
var turn := 0
var level := 0
var base_y:=0.0
var footing_depth:=0.0
var gable_ends: Dictionary={}
var material_kind: int=0
var palette: Array[Color]=[]
var builder_id := ""
var hp := 0
var gate_open := false
var locked := false
var gate_panel: Node3D
var gate_collision: CollisionShape3D
var door_panel: Node3D
var door_collision: CollisionShape3D
const DOOR_SECONDS := 0.45
var door_angle := 0.0
var door_target := 0.0
var door_moving := false
var door_blocked := false
var preview := false
var ghost_material: StandardMaterial3D
var timber_material: StandardMaterial3D
var trim_material: StandardMaterial3D
var wood_variants: Array[StandardMaterial3D]=[]
var powered := false
var wire_material: StandardMaterial3D
var wear_stage: int=0
var wear_sources: Array[Dictionary]=[]
var wear_nodes: Array[MeshInstance3D]=[]

func configure(c: Vector2i, k: int, r: int, id: String, ghost: bool=false, floor_level: int=0,material: int=0) -> void:
	cell=c
	kind=k
	turn=r
	level=floor_level
	material_kind=LAYOUT.normalize_material(kind,material)
	set_meta("step_surface","metal" if kind in [7,8,LAYOUT.REINFORCED_DOOR] else ["wood","stone","metal"][material_kind])
	palette.assign(WOOD_COLORS if material_kind==0 else ([Color("a8a39a"),Color("b7b1a4"),Color("88867f")] if material_kind==1 else [Color("73818a"),Color("86949a"),Color("5b696e")]))
	builder_id=id
	preview=ghost
	hp=LAYOUT.max_health(kind,material_kind)
	position=LAYOUT.location(cell,kind,turn,level)
	rotation.y=turn*PI/2.0+(PI/4 if kind==LAYOUT.DIAGONAL else 0.0)
	collision_layer=0 if ghost else 1
	collision_mask=0
	timber_material=StandardMaterial3D.new()
	timber_material.albedo_color=palette[0]
	timber_material.roughness=0.95
	timber_material.albedo_texture=WOOD_TEXTURE if material_kind==0 else (METAL_TEXTURE if material_kind==2 else null)
	timber_material.metallic=0.38 if material_kind==2 else 0.0
	wood_variants=[timber_material]
	for i in range(1,palette.size()):
		var variant := StandardMaterial3D.new()
		variant.albedo_color=palette[i]
		variant.roughness=0.95
		variant.albedo_texture=timber_material.albedo_texture
		variant.metallic=timber_material.metallic
		wood_variants.append(variant)
	trim_material=StandardMaterial3D.new()
	trim_material.albedo_color=Color("515955") if kind in [7,8,LAYOUT.REINFORCED_DOOR] else Color("755033")
	trim_material.roughness=0.9
	trim_material.albedo_texture=METAL_TEXTURE if kind in [7,8,LAYOUT.REINFORCED_DOOR] else WOOD_TEXTURE
	if kind in [7,8,LAYOUT.REINFORCED_DOOR]: trim_material.metallic=0.55
	if material_kind>0:
		trim_material.albedo_color=Color("55544e") if material_kind==1 else Color("414d55")
		trim_material.albedo_texture=METAL_TEXTURE if material_kind==2 else null
		trim_material.metallic=0.4 if material_kind==2 else 0.0
	if ghost:
		ghost_material=StandardMaterial3D.new()
		ghost_material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		ghost_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		set_valid(true)
	for p in LAYOUT.parts(kind):
		var pivot := Node3D.new()
		add_child(pivot)
		pivot.position=p[0]
		pivot.rotation.x=p[2]
		var size: Vector3=p[1]
		if not ghost:
			# Collision shape must be a direct child of the body.
			var col := CollisionShape3D.new()
			var shape := BoxShape3D.new()
			shape.size=size
			col.shape=shape
			add_child(col)
			col.position=p[0]
			col.rotation.x=p[2]
		if kind==6 and is_zero_approx(p[0].x):
			gate_panel=pivot
			if not ghost: gate_collision=get_child(get_child_count()-1) as CollisionShape3D
		var meshes: Array=VISUAL.meshes_for(kind,p[0],size,material_kind)
		for material_index in range(4):
			var combined: ArrayMesh=meshes[material_index]
			if combined==null: continue
			var mesh := MeshInstance3D.new()
			mesh.mesh=combined
			var surface_material: StandardMaterial3D=trim_material if material_index==VISUAL.TRIM else wood_variants[material_index]
			mesh.material_override=ghost_material if ghost else surface_material
			pivot.add_child(mesh)
			if ghost: mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if not ghost and WEAR.supports(kind):
			wear_sources.append({"parent":pivot,"center":p[0],"size":size,"material":material_kind,"leaf":false})

	if kind==LAYOUT.TRIANGLE:
		triangle_prism(0.0,0.18,timber_material)
		var rim:=Node3D.new()
		add_child(rim)
		rim.rotation.y=PI/4
		board(rim,Vector3(0,0.085,0),Vector3(5.55,0.17,0.045),trim_material)
	if kind==LAYOUT.STAIRS:
		make_steps()
	if kind==LAYOUT.PITCHED_ROOF:
		make_gables()
	if kind==LAYOUT.WINDOW:
		make_window_trim()
	if LAYOUT.is_door(kind):
		make_door()

	if kind==8:
		wire_material=StandardMaterial3D.new()
		wire_material.albedo_color=Color("60717c")
		wire_material.metallic=0.7
		wire_material.emission=Color("76d9ff")
		for y in [0.42,0.92,1.42,1.92]:
			for z in [-0.20,0.20]:
				board(self,Vector3(0,y,z),Vector3(3.75,0.055,0.055),wire_material)

# Gables close both ends of the roof module using the same convex shape
# as the visible triangular prism. The roof never acts as a flat floor.
func make_gables() -> void:
	for side in [-1.0,1.0]:
		var points: PackedVector3Array=LAYOUT.gable_points(side)
		var art := MeshInstance3D.new()
		gable_ends[int(side)]=[art]
		art.mesh=VISUAL.gable_mesh(points)
		art.material_override=ghost_material if preview else wood_variants[1]
		add_child(art)
		if preview:
			art.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:
			var col := CollisionShape3D.new()
			var hull := ConvexPolygonShape3D.new()
			gable_ends[int(side)].append(col)
			hull.points=points
			col.shape=hull
			add_child(col)

# Framed opening, with a projecting sill. The existing window opening
# remains physically open; this is not an invented supply of glass.
func make_window_trim() -> void:
	var frame := StandardMaterial3D.new()
	frame.albedo_color=Color("d3bd97") if material_kind==0 else (Color("d7d0bd") if material_kind==1 else Color("a8b3b6"))
	frame.roughness=0.87
	if material_kind!=2: frame.albedo_texture=WOOD_TEXTURE
	else: frame.metallic=0.35
	for x in [-0.855,0.855]:
		board(self,Vector3(x,1.61,0),Vector3(0.07,1.30,0.28),frame)
	board(self,Vector3(0,2.295,0),Vector3(1.78,0.07,0.28),frame)
	board(self,Vector3(0,0.95,0),Vector3(1.88,0.08,0.36),frame)

func make_door() -> void:
	door_panel=Node3D.new()
	add_child(door_panel)
	door_panel.transform=LAYOUT.door_transform(0.0)
	var size: Vector3=LAYOUT.DOOR_SIZE
	var leaf_material: StandardMaterial3D=timber_material
	if material_kind==1:
		leaf_material=StandardMaterial3D.new()
		leaf_material.albedo_color=WOOD_COLORS[0]
		leaf_material.albedo_texture=WOOD_TEXTURE
		leaf_material.roughness=0.95
	for i in range(6):
		board(door_panel,Vector3(-size.x/2.0+(i+0.5)*size.x/6.0,0,0),Vector3(size.x/6.0-0.008,size.y,size.z),leaf_material)
	for y in [-0.72,0.72]:
		board(door_panel,Vector3(0,y,0),Vector3(size.x,0.14,0.22),trim_material)
	make_door_hardware()
	if kind==LAYOUT.REINFORCED_DOOR:
		var steel := StandardMaterial3D.new()
		steel.albedo_color=Color("626b70")
		steel.metallic=0.65
		steel.roughness=0.78
		steel.albedo_texture=METAL_TEXTURE
		for z in [-0.095,0.095]:
			for y in [-0.49,0.49]:
				board(door_panel,Vector3(0,y,z),Vector3(size.x-0.05,0.94,0.025),steel)
			for x in [-0.70,0.70]:
				for y in [-0.86,-0.12,0.12,0.86]:
					board(door_panel,Vector3(x,y,z*1.15),Vector3(0.07,0.07,0.025),trim_material)
	if not preview:
		door_collision=CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size=Vector3(size.x,size.y,0.24)
		door_collision.shape=shape
		add_child(door_collision)
		door_collision.transform=door_panel.transform
		var leaf_wear_material: int=2 if kind==LAYOUT.REINFORCED_DOOR or material_kind==2 else 0
		wear_sources.append({"parent":door_panel,"material":leaf_wear_material,"leaf":true})

# Cosmetic latch plates, lever and hinge straps move with the existing leaf.
# Keep the hardware inside its 0.24 m collision thickness.
func make_door_hardware() -> void:
	var hardware:=Node3D.new()
	hardware.name="DoorHardware"
	door_panel.add_child(hardware)
	var metal:=StandardMaterial3D.new()
	metal.albedo_color=Color("737b7b")
	metal.metallic=0.65
	metal.roughness=0.62
	var entries: Array=[]
	for side in [-1.0,1.0]:
		entries.append([Vector3(0.63,-0.10,side*0.09),Vector3(0.12,0.20,0.02),VISUAL.TRIM])
		entries.append([Vector3(0.58,-0.065,side*0.111),Vector3(0.19,0.035,0.018),VISUAL.TRIM])
		entries.append([Vector3(0.63,-0.15,side*0.109),Vector3(0.034,0.034,0.016),VISUAL.TRIM])
		for y in [-0.72,0.72]:
			entries.append([Vector3(-0.69,y,side*0.113),Vector3(0.18,0.075,0.014),VISUAL.TRIM])
	var art:=MeshInstance3D.new()
	art.mesh=VISUAL.mesh_for(entries,VISUAL.TRIM)
	art.material_override=ghost_material if preview else metal
	hardware.add_child(art)
	if preview: art.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func apply_door_angle(angle: float) -> void:
	door_angle=clampf(angle,0.0,PI/2.0)
	door_panel.transform=LAYOUT.door_transform(door_angle)
	if is_instance_valid(door_collision): door_collision.transform=door_panel.transform

func can_lock() -> bool:
	return not preview and (kind==6 or LAYOUT.is_door(kind)) and not gate_open and not door_moving

func set_locked(value: bool) -> bool:
	if preview or (kind!=6 and not LAYOUT.is_door(kind)): return false
	if value and not can_lock(): return false
	locked=value
	return true

func save_record() -> Array:
	var entry: Array=[cell,kind,turn,level,hp,gate_open]
	if LAYOUT.is_door(kind) and door_moving: entry.append(door_motion_record())
	if locked:
		if entry.size()==6: entry.append([])
		entry.append(true)
	if material_kind>0 or base_y!=0.0:
		while entry.size()<8: entry.append([] if entry.size()==6 else false)
		entry.append(material_kind)
	if base_y!=0.0: entry.append(base_y)
	return entry

# Legacy saves have no lock field. Reject inconsistent open/locked records.
func restore_lock(record: Array) -> void:
	locked=false
	if record.size()>7 and record[7] is bool and record[7]:
		set_locked(true)

# Immediate setter is reserved for restore and existing scripted callers.
func set_door_open(value: bool) -> void:
	if not LAYOUT.is_door(kind) or preview or not is_instance_valid(door_panel): return
	gate_open=value
	if value: locked=false
	door_target=PI/2.0 if value else 0.0
	door_moving=false
	door_blocked=false
	apply_door_angle(door_target)
	if is_instance_valid(world): world.navigation_dirty=true

func begin_door_motion(value: bool) -> void:
	if not LAYOUT.is_door(kind) or preview or door_moving or (value and locked): return
	door_target=PI/2.0 if value else 0.0
	door_moving=not is_equal_approx(door_angle,door_target)
	door_blocked=false
	if is_instance_valid(world): world.navigation_dirty=true

func tick_door(dt: float) -> void:
	if not door_moving or not is_instance_valid(world) or dt<=0.0: return
	var next_angle := move_toward(door_angle,door_target,PI/2.0*minf(dt,0.05)/DOOR_SECONDS)
	door_blocked=world.door_sweep_occupied(self,door_angle,next_angle)
	if door_blocked: return
	apply_door_angle(next_angle)
	if is_equal_approx(door_angle,door_target): set_door_open(door_target>0.0)

func door_motion_record() -> Array:
	return [door_angle,door_target] if door_moving else []

func restore_door_motion(record: Array) -> void:
	if not LAYOUT.is_door(kind) or record.size()!=2: return
	var angle := float(record[0])
	var target := float(record[1])
	if not is_finite(angle) or not is_finite(target): return
	door_target=PI/2.0 if target>PI/4.0 else 0.0
	apply_door_angle(angle)
	door_moving=not is_equal_approx(door_angle,door_target)
	if not door_moving: set_door_open(door_target>0.0)
	if is_instance_valid(world): world.navigation_dirty=true

func set_powered(value: bool) -> void:
	if kind!=8 or powered==value: return
	powered=value
	if wire_material!=null:
		wire_material.emission_enabled=value
		wire_material.emission_energy_multiplier=0.8 if value else 0.0

func set_gate_open(value: bool) -> void:
	if kind!=6 or preview or not is_instance_valid(gate_panel): return
	gate_open=value
	if value: locked=false
	gate_panel.position.y=3.35 if value else 1.05
	if is_instance_valid(gate_collision): gate_collision.position.y=gate_panel.position.y
	if is_instance_valid(world): world.navigation_dirty=true

# Horizontal treads and vertical risers batched by finish, no collision seams.
func make_steps() -> void:
	var entries: Array=[]
	var rise:=LAYOUT.HEIGHT/14.0
	var run:=LAYOUT.CELL/14.0
	for i in range(14):
		var z:=LAYOUT.CELL*0.5-i*run
		var top:=0.18+(i+1)*rise
		entries.append([Vector3(0,top-0.03,z-run/2.0),Vector3(2.1,0.06,run-0.002),i%3])
		entries.append([Vector3(0,top-0.03-rise/2.0,z-0.05),Vector3(1.87,rise-0.06,0.06),VISUAL.TRIM])
	for i in range(4):
		var art:=MeshInstance3D.new()
		art.mesh=VISUAL.mesh_for(entries,i)
		art.material_override=ghost_material if preview else (trim_material if i==VISUAL.TRIM else wood_variants[i])
		add_child(art)

func board(parent: Node3D, at: Vector3, size: Vector3, mat: StandardMaterial3D) -> void:
	var mesh := MeshInstance3D.new()
	mesh.mesh=VISUAL.textured_box(size)
	mesh.material_override=ghost_material if preview else mat
	parent.add_child(mesh)
	mesh.position=at
	if preview: mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func set_valid(ok: bool) -> void:
	if ghost_material!=null: ghost_material.albedo_color=Color(0.12,0.85,0.95,0.42) if ok else Color(1.0,0.19,0.17,0.48)

# Create detail meshes only when damage crosses the first visible threshold.
# Gate and door overlays inherit the existing moving panel transforms.
func make_wear_nodes() -> void:
	for source in wear_sources:
		var entries: Array=[]
		var key: String
		if source.leaf:
			var reinforced: bool=kind==LAYOUT.REINFORCED_DOOR
			entries=WEAR.door_entries(reinforced)
			key="door_leaf:%s" % str(reinforced)
		else:
			entries=VISUAL.boards(kind,source.center,source.size,material_kind)
			key="%d:%s:%s" % [kind,str(source.center),str(source.size)]
		for tier in [1,2]:
			var combined: ArrayMesh=WEAR.mesh_for(key,entries,int(source.material),tier)
			if combined==null: continue
			var mark:=MeshInstance3D.new()
			mark.name="StructuralWear%d" % tier
			mark.mesh=combined
			mark.material_override=WEAR.surface_material(int(source.material),tier)
			mark.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mark.set_meta("wear_tier",tier)
			mark.set_meta("wear_material",int(source.material))
			source.parent.add_child(mark)
			wear_nodes.append(mark)

func update_structural_wear() -> void:
	if preview or wear_sources.is_empty(): return
	var next: int=WEAR.stage(hp,LAYOUT.max_health(kind,material_kind))
	if next==wear_stage: return
	wear_stage=next
	if wear_stage>0 and wear_nodes.is_empty(): make_wear_nodes()
	for mark in wear_nodes:
		mark.visible=int(mark.get_meta("wear_tier"))<=wear_stage

func set_health(value: int) -> void:
	hp=clampi(value,0,LAYOUT.max_health(kind,material_kind))
	for i in range(wood_variants.size()):
		wood_variants[i].albedo_color=palette[i].darkened(0.40*(1.0-float(hp)/LAYOUT.max_health(kind,material_kind)))
	update_structural_wear()

func hit(amount: int, _attacker: String="") -> void:
	if preview or world==null or world.client_mode or is_queued_for_deletion() or amount<=0: return
	set_health(hp-amount)
	if hp<=0: world.destroy_build_piece(self)

func nav_rects() -> Array:
	if level>0: return [] # Ground navigation does not project upper floors onto terrain.
	if kind in [4,LAYOUT.STAIRS]: return [LAYOUT.footprint(cell,kind,turn)]
	if kind==LAYOUT.DIAGONAL:
		var blocks: Array=[]
		for i in 14:
			var at:=to_global(Vector3((i-6.5)*0.38,0,0))
			blocks.append(Rect2(Vector2(at.x,at.z)-Vector2.ONE*0.2,Vector2.ONE*0.4))
		return blocks
	if kind==LAYOUT.TRIANGLE or (kind>1 and kind<5) or LAYOUT.is_roof(kind): return []
	var result: Array=[]
	for p in LAYOUT.parts(kind):
		if kind==6 and gate_open and is_zero_approx(p[0].x): continue
		if p[0].y>2.2 and kind!=6: continue
		var point: Vector3=to_global(p[0])
		var sz: Vector3=p[1]
		var size := Vector2(sz.x,sz.z) if turn%2==0 else Vector2(sz.z,sz.x)
		result.append(Rect2(Vector2(point.x,point.z)-size/2,size))
	if LAYOUT.is_door(kind) and is_instance_valid(door_panel):
		# Reserve the swing envelope while moving (including a blocked pause).
		# Rebuild navigation only at start/end, not on every animation frame.
		var angles: Array[float]=[door_angle]
		if door_moving:
			angles.clear()
			for i in range(13): angles.append(float(i)*PI/24.0)
		var envelope := Rect2()
		var first := true
		for angle in angles:
			var pose: Transform3D=global_transform*LAYOUT.door_transform(angle)
			var half := Vector2(absf(pose.basis.x.x)*LAYOUT.DOOR_SIZE.x+absf(pose.basis.z.x)*0.24,absf(pose.basis.x.z)*LAYOUT.DOOR_SIZE.x+absf(pose.basis.z.z)*0.24)*0.5
			var center := Vector2(pose.origin.x,pose.origin.z)
			var rect := Rect2(center-half,half*2.0)
			envelope=rect if first else envelope.merge(rect)
			first=false
		result.append(envelope)
	return result

# The same six corners define the visible prism and the convex collider.
func triangle_prism(bottom: float,top: float,mat: StandardMaterial3D) -> void:
	var vertices:=PackedVector3Array()
	for y in [bottom,top]:
		for corner in LAYOUT.triangle_vertices():
			vertices.append(corner+Vector3.UP*y)
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for face in [[0,2,1],[3,4,5],[0,1,4,0,4,3],[1,2,5,1,5,4],[2,0,3,2,3,5]]:
		for index in face:
			var v:=vertices[index]
			var uv:=Vector2(v.x,v.z) if face.size()==3 else Vector2(v.distance_to(Vector3(vertices[face[0]].x,v.y,vertices[face[0]].z)),v.y)
			st.set_uv(uv/Vector2(1.2,0.42))
			st.add_vertex(v)
	st.generate_normals()
	var art:=MeshInstance3D.new()
	art.mesh=st.commit()
	art.material_override=ghost_material if preview else mat
	add_child(art)
	if preview:
		art.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return
	var shape:=ConvexPolygonShape3D.new()
	shape.points=vertices
	var col:=CollisionShape3D.new()
	col.shape=shape
	add_child(col)

func set_site(elevation: float,depth: float) -> void:
	base_y=elevation
	position.y=base_y+level*LAYOUT.HEIGHT
	if level!=0 or not LAYOUT.is_floor(kind): return
	footing_depth=depth
	if depth<0.005: return
	var drop:=depth+0.04
	if kind==LAYOUT.TRIANGLE:
		triangle_prism(-drop,0.0,trim_material)
	else:
		var dims:=Vector3(3.94,drop,3.94)
		var at:=Vector3.DOWN*drop*0.5
		board(self,at,dims,trim_material)
		if not preview:
			var box:=BoxShape3D.new()
			box.size=dims
			var col:=CollisionShape3D.new()
			col.shape=box
			col.position=at
			add_child(col)
		for x in [-1.87,1.87]:
			for z in [-1.87,1.87]:
				board(self,Vector3(x,-drop*0.5,z),Vector3(0.232,drop,0.232),timber_material)

func refresh_gables(host) -> void:
	for side in gable_ends:
		var direction:=posmod(turn+(3 if side==1 else 1),4)
		var neighbor:=LAYOUT.edge(cell,direction)-cell
		var roof=host.piece_at(LAYOUT.key(neighbor,LAYOUT.PITCHED_ROOF,0,level))
		var joined: bool=is_instance_valid(roof) and roof.kind==LAYOUT.PITCHED_ROOF and roof.turn%2==turn%2 and absf(roof.base_y-base_y)<0.005
		gable_ends[side][0].visible=not joined
		if not preview: gable_ends[side][1].disabled=joined
