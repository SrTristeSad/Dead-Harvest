extends MultiMeshInstance3D
## Compatibility-renderer rain: each vertical drop stops at the first solid surface.
## Only spawn/recycle rays, no ray per drop per frame. No gameplay collision bodies.
const WATER_Y := preload("res://game/terrain.gd").WATER_Y
const HALF_WIDTH := 11.0
const HALF_DROP := 0.17
const MIN_HEIGHT := -4.0
const MAX_BUDGET := 850
var amount: int=420
var emitting: bool=false
var positions := PackedVector3Array()
var floors := PackedFloat32Array()
var speeds := PackedFloat32Array()
var rng := RandomNumberGenerator.new()
var spawn_credit: float=0.0
var tint: StandardMaterial3D

func _ready() -> void:
	var drop := BoxMesh.new()
	drop.size=Vector3(0.018,HALF_DROP*2.0,0.018)
	tint=StandardMaterial3D.new()
	tint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	tint.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	tint.albedo_color=Color(0.68,0.78,0.88,0.47)
	material_override=tint
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	multimesh=MultiMesh.new()
	multimesh.transform_format=MultiMesh.TRANSFORM_3D
	multimesh.mesh=drop
	multimesh.custom_aabb=AABB(Vector3(-155,-6,-155),Vector3(310,50,310))
	multimesh.instance_count=amount
	multimesh.visible_instance_count=0
	rng.randomize()

func clear_drops() -> void:
	positions.clear()
	floors.clear()
	speeds.clear()
	spawn_credit=0.0
	if multimesh!=null: multimesh.visible_instance_count=0

func set_budget(value: int) -> void:
	value=clampi(value,0,MAX_BUDGET)
	if amount==value: return
	amount=value
	clear_drops()
	if multimesh!=null: multimesh.instance_count=amount

static func surface_y(space: PhysicsDirectSpaceState3D, point: Vector2, top: float) -> float:
	var query := PhysicsRayQueryParameters3D.create(Vector3(point.x,top,point.y),Vector3(point.x,MIN_HEIGHT,point.y),1)
	var hit := space.intersect_ray(query)
	# Water is rendered without a solid collider. A bridge or roof still wins.
	return maxf(WATER_Y,float(hit.position.y)) if not hit.is_empty() else WATER_Y

func new_drop(camera_at: Vector3, space: PhysicsDirectSpaceState3D) -> Dictionary:
	var p := Vector2(camera_at.x+rng.randf_range(-HALF_WIDTH,HALF_WIDTH),camera_at.z+rng.randf_range(-HALF_WIDTH,HALF_WIDTH))
	# Always cast from above roofs, including when standing inside or upstairs.
	var top: float=maxf(camera_at.y+10.0,16.0)
	var floor_y: float=surface_y(space,p,top)
	if floor_y>=top-HALF_DROP*2.0: return {}
	return {"at":Vector3(p.x,rng.randf_range(maxf(floor_y+HALF_DROP,top-12.0),top),p.y),"floor":floor_y,"speed":rng.randf_range(14.0,17.0)}

func remove_drop(i: int) -> void:
	var last: int=positions.size()-1
	if i!=last:
		positions[i]=positions[last]
		floors[i]=floors[last]
		speeds[i]=speeds[last]
	positions.resize(last)
	floors.resize(last)
	speeds.resize(last)

func step(camera_at: Vector3,space: PhysicsDirectSpaceState3D,intensity: float,dt: float) -> void:
	emitting=amount>0 and intensity>0.08
	if not emitting:
		if not positions.is_empty(): clear_drops()
		return
	var color: Color=tint.albedo_color
	color.a=0.47*clampf(intensity,0.0,1.0)
	tint.albedo_color=color
	for i in range(positions.size()-1,-1,-1):
		var p: Vector3=positions[i]
		p.y-=speeds[i]*dt
		if p.y-HALF_DROP<=floors[i] or absf(p.x-camera_at.x)>HALF_WIDTH+2.0 or absf(p.z-camera_at.z)>HALF_WIDTH+2.0:
			remove_drop(i)
		else: positions[i]=p
	# Limit the number of physics queries even after teleport or a quality change.
	spawn_credit=minf(32.0,spawn_credit+float(amount)*dt*2.0)
	var attempts: int=mini(floori(spawn_credit),amount-positions.size())
	spawn_credit-=float(attempts)
	for i in range(attempts):
		var drop: Dictionary=new_drop(camera_at,space)
		if drop.is_empty(): continue
		positions.append(drop.at)
		floors.append(float(drop.floor))
		speeds.append(float(drop.speed))
	for i in range(positions.size()):
		multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY,positions[i]))
	multimesh.visible_instance_count=positions.size()
