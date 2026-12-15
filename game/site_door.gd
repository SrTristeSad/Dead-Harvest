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
			world.box(leaf,Vector3(-leaf_size.x*0.5+(i+0.5)*leaf_size.x/4.0,0,0),Vector3(leaf_size.x/4.0-0.006,door_height,0.12),plank.lightened(0.035*(i%2)))
		for y in [-0.77,0.77]:
			for z in [-0.075,0.075]:
				world.box(leaf,Vector3(0,y,z),Vector3(leaf_size.x,0.12,0.03),trim)
		for z in [-0.09,0.09]:
			world.box(leaf,Vector3(-side*(leaf_size.x/2.0-0.13),-0.08,z),Vector3(0.09,0.06,0.08),Color("a59b7a"))
	world.box(self,Vector3(0,door_height+0.055,0),Vector3(width+0.22,0.11,0.25),trim)
	apply_open(true)

func leaf_transform(index: int,amount: float) -> Transform3D:
	var side: float=-1.0 if index==0 else 1.0
	var hinge := Vector3(side*(opening_width/2.0-0.025),door_height/2.0,0)
	var basis := Basis(Vector3.UP,side*amount*PI/2.0)
	return Transform3D(basis,hinge+basis*Vector3(-side*leaf_size.x/2.0,0,0))

func apply_open(value: bool) -> void:
	open=value or hp<=0
	for i in range(leaves.size()):
		leaves[i].transform=leaf_transform(i,1.0 if open else 0.0)
		leaves[i].visible=hp>0
		leaves[i].collision_layer=1 if hp>0 else 0
	world.navigation_dirty=true

func attackable() -> bool:
	return hp>0 and not open

func hit(amount: int) -> bool:
	if not attackable() or amount<=0: return false
	hp=maxi(0,hp-amount)
	if hp==0:
		apply_open(true)
		world.structure_sound("break",global_position+Vector3.UP)
	else:
		world.structure_sound("repair",global_position+Vector3.UP,false)
	return true

# Keep the legacy boolean representation for intact doors.
func record() -> Variant:
	return open if hp==MAX_HP else {"open":open,"hp":hp}

static func valid_record(value: Variant) -> bool:
	if value is bool: return true
	if not value is Dictionary or not value.get("open") is bool or not value.get("hp") is int: return false
	return value.hp>=0 and value.hp<=MAX_HP and (value.hp>0 or value.open)

func restore(value: Variant) -> void:
	if not valid_record(value): value=true
	hp=int(value.hp) if value is Dictionary else MAX_HP
	apply_open(bool(value.open) if value is Dictionary else bool(value))

func sweep_clear() -> bool:
	var shape := BoxShape3D.new()
	shape.size=leaf_size+Vector3(0.04,0,0.20)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape=shape
	query.collision_mask=15
	var excluded: Array[RID]=[]
	for leaf in leaves: excluded.append(leaf.get_rid())
	query.exclude=excluded
	for i in range(leaves.size()):
		for step in range(9):
			query.transform=global_transform*leaf_transform(i,float(step)/8.0)
			for hit in get_world_3d().direct_space_state.intersect_shape(query,32):
				var body: Node3D=hit.collider
				if body is CharacterBody3D or body.has_meta("furniture_index") or body.has_meta("resource_key") or body.get_parent() in world.cars:
					return false
				if body in world.build_pieces and int(body.get("kind")) not in [2,3]: return false
	return true

func toggle() -> String:
	if hp<=0: return broken_label
	if not sweep_clear(): return "Porta bloqueada. Libere o espaço."
	apply_open(not open)
	world.structure_sound("gate_open" if open else "gate_close",global_position+Vector3.UP)
	return opened_label if open else closed_label

func nav_rects() -> Array:
	var result: Array=[]
	if hp<=0: return result
	for i in range(leaves.size()):
		var transform: Transform3D=global_transform*leaf_transform(i,1.0 if open else 0.0)
		var bounds: AABB=transform*AABB(-leaf_size/2.0,leaf_size)
		result.append(Rect2(Vector2(bounds.position.x,bounds.position.z),Vector2(bounds.size.x,bounds.size.z)))
	return result
