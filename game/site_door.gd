extends Node3D
## Existing houses retain their opening and geometry. Two physical leaves
## default open, can be closed, and persist independently of generated sites.
var world
var opening_width: float=2.0
var door_height: float=2.12
var label: String="Porta"
var closed_label: String="Porta fechada"
var opened_label: String="Porta aberta"
var broken_label: String="Porta destruída"
const MAX_HP: int=72
const MOTION_SECONDS: float=0.55
var amount: float=1.0
var target_amount: float=1.0
var moving: bool=false
var blocked: bool=false
var planks: Array[MeshInstance3D]=[]
var plank_colors: Array[Color]=[]
var wear_marks: Array[Node3D]=[]
var hp: int=MAX_HP
var open: bool=true
var leaves: Array[StaticBody3D]=[]
var leaf_size: Vector3

func configure(w,width: float,height: float=2.12,wardrobe: bool=false) -> void:
	world=w
	opening_width=width
	door_height=height
	if wardrobe:
		label="Armário"
		closed_label="Armário fechado"
		opened_label="Armário aberto"
		broken_label="Armário destruído"
	# Overlapping center edges on a wardrobe block the straight sight ray.
	leaf_size=Vector3(width*0.5+(0.015 if wardrobe else -0.045),door_height,0.12)
	var plank := Color("77614b")
	var trim := Color("4d514c")
	for side in [-1.0,1.0]:
		world.box(self,Vector3(side*(width*0.5+0.055),door_height*0.5,0),Vector3(0.11,door_height+0.10,0.25),trim)
		var leaf: StaticBody3D=world.collider(self,Vector3.ZERO,leaf_size)
		leaf.set_meta("site_door",self)
		leaves.append(leaf)
		for i in range(4):
			var tint: Color=plank.lightened(0.035*(i%2))
			var board: Node3D=world.box(leaf,Vector3(-leaf_size.x*0.5+(i+0.5)*leaf_size.x/4.0,0,0),Vector3(leaf_size.x/4.0-0.006,door_height,0.12),tint)
			planks.append(board.get_child(0) as MeshInstance3D)
			plank_colors.append(tint)
		for y in [-0.77,0.77]:
			for z in [-0.075,0.075]:
				world.box(leaf,Vector3(0,y,z),Vector3(leaf_size.x,0.12,0.03),trim)
		for z in [-0.09,0.09]:
			world.box(leaf,Vector3(-side*(leaf_size.x/2.0-0.13),-0.08,z),Vector3(0.09,0.06,0.08),Color("a59b7a"))
		make_wear_marks(leaf)
	world.box(self,Vector3(0,door_height+0.055,0),Vector3(width+0.22,0.11,0.25),trim)
	apply_open(true)

func leaf_transform(index: int,amount: float) -> Transform3D:
	var side: float=-1.0 if index==0 else 1.0
	var hinge := Vector3(side*(opening_width/2.0-0.025),door_height/2.0,0)
	var basis := Basis(Vector3.UP,side*amount*PI/2.0)
	return Transform3D(basis,hinge+basis*Vector3(-side*leaf_size.x/2.0,0,0))

func make_wear_marks(leaf: StaticBody3D) -> void:
	# Purely visual cracks on both faces. They share the leaf transform and
	# cannot block sight or movement independently of the real door.
	for tier in range(2):
		var marks:=Node3D.new()
		marks.name="Wear%d" % (tier+1)
		leaf.add_child(marks)
		marks.set_meta("threshold",2.0/3.0 if tier==0 else 1.0/3.0)
		for face in [-1.0,1.0]:
			var start:=Vector2((-0.19 if tier==0 else 0.18)*leaf_size.x,door_height*(0.20 if tier==0 else -0.04))
			for i in range(4):
				var end:=start+Vector2(leaf_size.x*(0.075 if i%2==0 else -0.055),-door_height*0.075)
				var middle:=start.lerp(end,0.5)
				var crack: Node3D=world.box(marks,Vector3(middle.x,middle.y,face*0.063),Vector3(0.017,start.distance_to(end),0.005),Color("332b24"))
				crack.rotation.z=atan2(-(end.x-start.x),end.y-start.y)
				start=end
		wear_marks.append(marks)

func update_wear() -> void:
	var fraction: float=float(hp)/float(MAX_HP)
	for i in range(planks.size()):
		var mat: StandardMaterial3D=planks[i].material_override as StandardMaterial3D
		if mat!=null: mat.albedo_color=plank_colors[i].darkened((1.0-fraction)*0.36)
	for marks in wear_marks:
		marks.visible=hp>0 and fraction<=float(marks.get_meta("threshold"))

func set_pose(value: float) -> void:
	amount=clampf(value,0.0,1.0)
	for i in range(leaves.size()):
		leaves[i].transform=leaf_transform(i,amount)
		leaves[i].visible=hp>0
		leaves[i].collision_layer=1 if hp>0 else 0

# Immediate setter for generation, destruction and restore, not interaction.
func apply_open(value: bool) -> void:
	open=value or hp<=0
	target_amount=1.0 if open else 0.0
	moving=false
	blocked=false
	set_pose(target_amount)
	update_wear()
	world.navigation_dirty=true

func tick_motion(dt: float) -> void:
	if not moving or hp<=0 or dt<=0.0: return
	var next: float=move_toward(amount,target_amount,minf(dt,0.05)/MOTION_SECONDS)
	blocked=not sweep_clear(amount,next,2)
	if blocked: return
	set_pose(next)
	if is_equal_approx(amount,target_amount): apply_open(target_amount>0.5)

func attackable() -> bool:
	return hp>0 and amount<0.98

func hit(amount: int,impact: Vector3=Vector3.INF) -> bool:
	if not attackable() or amount<=0: return false
	hp=maxi(0,hp-amount)
	update_wear()
	if hp==0:
		world.emit_structure_fx(leaves,"wood",true)
		apply_open(true)
		world.announce_structure_break("wood",global_position+Vector3.UP)
	else:
		world.play_structure_contact("wood",impact if impact.is_finite() else global_position+Vector3.UP)
	return true

# Keep the legacy boolean representation for intact doors.
func record() -> Variant:
	if moving: return {"open":open,"hp":hp,"motion":[amount,target_amount]}
	return open if hp==MAX_HP else {"open":open,"hp":hp}

static func valid_record(value: Variant) -> bool:
	if value is bool: return true
	if not value is Dictionary or not value.get("open") is bool or not value.get("hp") is int: return false
	if value.hp<0 or value.hp>MAX_HP or (value.hp==0 and not value.open): return false
	if value.has("motion"):
		var motion: Variant=value.motion
		if value.hp<=0 or not motion is Array or motion.size()!=2: return false
		for v in motion:
			if not (v is float or v is int) or not is_finite(float(v)): return false
		if float(motion[0])<0.0 or float(motion[0])>1.0 or float(motion[1])!=(0.0 if value.open else 1.0): return false
	return true

func restore(value: Variant) -> void:
	if not valid_record(value): value=true
	hp=int(value.hp) if value is Dictionary else MAX_HP
	apply_open(bool(value.open) if value is Dictionary else bool(value))
	if value is Dictionary and value.has("motion"):
		target_amount=float(value.motion[1])
		set_pose(float(value.motion[0]))
		moving=not is_equal_approx(amount,target_amount)
		if not moving: apply_open(target_amount>0.5)

func sweep_clear(from_amount: float=0.0,to_amount: float=1.0,steps: int=8) -> bool:
	var shape := BoxShape3D.new()
	shape.size=leaf_size+Vector3(0.04,0,0.20)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape=shape
	query.collision_mask=15
	var excluded: Array[RID]=[]
	for leaf in leaves: excluded.append(leaf.get_rid())
	query.exclude=excluded
	for i in range(leaves.size()):
		for step in range(steps+1):
			query.transform=global_transform*leaf_transform(i,lerpf(from_amount,to_amount,float(step)/float(steps)))
			for hit in get_world_3d().direct_space_state.intersect_shape(query,32):
				var body: Node3D=hit.collider
				if body is CharacterBody3D or body.has_meta("furniture_index") or body.has_meta("resource_key") or body.get_parent() in world.cars:
					return false
				if body in world.build_pieces and int(body.get("kind")) not in [2,3]: return false
	return true

func toggle() -> String:
	if hp<=0: return broken_label
	if moving: return "Passagem bloqueada. Libere o espaço." if blocked else "Em movimento"
	var destination: float=0.0 if open else 1.0
	if not sweep_clear(amount,destination): return "Porta bloqueada. Libere o espaço."
	target_amount=destination
	moving=true
	blocked=false
	world.navigation_dirty=true
	world.structure_sound("gate_open" if destination>0.5 else "gate_close",global_position+Vector3.UP)
	return "Abrindo: "+label if destination>0.5 else "Fechando: "+label

func nav_rects() -> Array:
	var result: Array=[]
	if hp<=0: return result
	for i in range(leaves.size()):
		# Reserve the complete swing envelope until movement finishes.
		var envelope:=Rect2()
		var samples: int=13 if moving else 1
		for j in range(samples):
			var sample: float=float(j)/12.0 if moving else amount
			var pose: Transform3D=global_transform*leaf_transform(i,sample)
			var bounds: AABB=pose*AABB(-leaf_size/2.0,leaf_size)
			var rect:=Rect2(Vector2(bounds.position.x,bounds.position.z),Vector2(bounds.size.x,bounds.size.z))
			envelope=rect if j==0 else envelope.merge(rect)
		result.append(envelope)
	return result
