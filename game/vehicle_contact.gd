extends RefCounted
## Arcade contact model. Resolve actual bodies, not a radius around the driver.
const PARTS=preload("res://game/vehicle_survival.gd")
const MIN_GROUP:=5
const SHOVE_SPEED:=1.35

static func gap(car: Node3D,point: Vector3) -> float:
	var p:=car.to_local(point)
	var size: Vector3=car.get_meta("size")
	if p.y< -0.35 or p.y>size.y+0.75: return INF
	return Vector2(maxf(0,absf(p.x)-size.x*0.5),maxf(0,absf(p.z)-size.z*0.5)).length()

static func pressure(car: Node3D,mobs: Array) -> Vector3:
	var force:=Vector3.ZERO
	var count:=0
	for mob in mobs:
		if not is_instance_valid(mob) or mob.is_queued_for_deletion() or mob.dead: continue
		var away: Vector3=car.global_position-mob.global_position
		if away.length_squared()>20.0 or gap(car,mob.global_position)>(1.0 if mob.boss else 0.58): continue
		away.y=0.0
		force+=away.normalized()
		count+=1
	if count<MIN_GROUP: return Vector3.ZERO
	return (force/float(MIN_GROUP)).limit_length(1.0)*SHOVE_SPEED

static func damage(car: Node3D,amount: int) -> void:
	var parts:=PARTS.clean_components(car.get_meta("components",{}))
	PARTS.degrade(parts,"engine",float(amount)*0.35)
	PARTS.degrade(parts,"battery",float(amount)*0.12)
	if parts.engine<=0: car.set_meta("engine_started",false)
	car.set_meta("components",parts)

static func bull_impact(world,car: Node3D,source: Node3D) -> void:
	if source.get("species")!="bull" or source.get("juvenile") or source.get("dead"): return
	if float(car.get_meta("bull_until",-1.0))>world.rules.time: return
	var away:=car.global_position-source.global_position
	away.y=0.0
	away=away.normalized()
	car.set_meta("bull_until",world.rules.time+1.1)
	car.set_meta("push_velocity",away*4.8)
	var side: float=away.dot(car.global_basis.x)
	if absf(side)<0.72 or absf(float(car.get_meta("speed",0)))>=3.5:
		car.set_meta("tip_until",-1.0)
		return
	if int(car.get_meta("rolled",0))!=0: return
	# Two consecutive flank hits overturn a slow car. A frontal hit only pushes.
	if float(car.get_meta("tip_until",-1.0))>=world.rules.time:
		if roll(world,car,1 if side>0 else -1):
			if is_instance_valid(world.player) and world.player.car==car: world.message("Carro tombado! Saia e use o botão direito para desvirar.")
	else: car.set_meta("tip_until",world.rules.time+4.0)

static func roll(world,car: Node3D,side: int,restoring: bool=false) -> bool:
	var parked: StaticBody3D=car.get_meta("parked_body")
	var driver=world.player if is_instance_valid(world.player) and world.player.car==car else null
	var original: Vector3=car.get_meta("upright_size")
	var size:=original if side==0 else Vector3(original.y,original.x,original.z)
	var shape:=BoxShape3D.new()
	shape.size=size
	if not restoring:
		var query:=PhysicsShapeQueryParameters3D.new()
		query.shape=shape
		var exclude: Array[RID]=[parked.get_rid()]
		if is_instance_valid(driver): exclude.append(driver.get_rid())
		query.exclude=exclude
		query.collision_mask=15
		var tilt: Basis=world.vehicle_contact(car,car.global_position,car.rotation.y).tilt
		var basis:=car.global_basis*tilt
		query.transform=Transform3D(basis,car.global_position+basis.y*(size.y*0.5+0.07))
		if not world.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty(): return false
	car.set_meta("size",size)
	car.set_meta("rolled",side)
	car.set_meta("engine_started",false)
	car.set_meta("speed",0.0)
	car.set_meta("transmission",PARTS.transmission_reset())
	car.set_meta("tip_until",-1.0)
	parked.get_child(0).shape=shape
	if is_instance_valid(driver):
		driver.drive_speed=0.0
		driver.global_position=car.global_position+Vector3.UP*size.y*0.5
		driver.get_node("BodyCollision").shape=shape
	world.update_vehicle_suspension(car,0.0,true)
	return true

static func step(world,dt: float) -> void:
	for car in world.cars:
		if not is_instance_valid(car) or car.is_queued_for_deletion(): continue
		var impulse: Vector3=car.get_meta("push_velocity",Vector3.ZERO)
		var crowd:=pressure(car,world.mobs) if world.mobs.size()>=MIN_GROUP and absf(float(car.get_meta("speed",0)))<3.0 else Vector3.ZERO
		car.set_meta("push_velocity",impulse.move_toward(Vector3.ZERO,dt*8.0))
		var drift:=impulse+crowd
		if not str(car.get_meta("driver","")).is_empty():
			car.set_meta("drift",drift)
			continue
		if drift.is_zero_approx(): continue
		var body: StaticBody3D=car.get_meta("parked_body")
		var motion:=drift*dt
		var next: Vector3=car.global_position+motion
		next.y=world.terrain.surface_height_at(next.x,next.z)
		if absf(next.y-car.global_position.y)>0.4 or maxf(absf(next.x),absf(next.z))>world.MAP_EDGE-2.5: continue
		var start:=body.global_transform
		start.origin.y+=0.045
		var previous_mask:=body.collision_mask
		body.collision_mask=15
		var blocked:=body.test_move(start,next-car.global_position)
		body.collision_mask=previous_mask
		if blocked: continue
		car.global_position=next
		world.update_vehicle_suspension(car,dt,true)

# Engine height follows the vehicle's actual base, including elevated bridges.
static func submerged(car: Node3D,water: float) -> bool:
	var size: Vector3=car.get_meta("upright_size",Vector3(2,1.5,4))
	var point:=Vector3(0,clampf(size.y*0.46,0.60,0.90),size.z*0.31)
	var visual: Node3D=car.get_meta("visual",car)
	return visual.to_global(point).y<=water

# Relative arcade weights. Only the speed into the obstacle counts.
const ANIMAL_WEIGHT:={"fox":0.12,"dog":0.22,"wolf":0.38,"deer":0.65,"alpaca":0.56,
	"donkey":0.83,"horse":1.12,"cow":1.21,"bull":1.46}

static func weight(body: Node3D,animal: bool,zombie: bool) -> float:
	if animal:
		return float(ANIMAL_WEIGHT.get(body.get("species"),0.5))*(0.45 if body.get("juvenile") else 1.0)
	if zombie: return 1.05 if body.get("boss") else 0.48
	if body.has_meta("wood_source"): return 1.55
	if body.has_meta("stone_source"):
		var rock: Dictionary=body.get_parent().get_meta("resource_shape",{})
		return clampf(float(rock.get("scale",1.0))*1.7,1.25,2.35)
	if body.has_meta("parked_car"): return 1.6
	return 1.9

static func impact(speed: float,coefficient: float) -> int:
	if speed<1.0: return 0
	return clampi(ceili(speed*coefficient*(0.55+0.045*speed)),1,55)

static func char_wreck(car: Node3D) -> void:
	car.set_meta("engine_started",false)
	car.set_meta("fuel",0.0)
	car.set_meta("integrity",0)
	car.set_meta("burned",true)
	var finish:=StandardMaterial3D.new()
	finish.albedo_color=Color("382e29")
	finish.roughness=1.0
	for mesh in car.get_meta("visual",car).find_children("*","MeshInstance3D",true,false):
		mesh.material_override=finish

static func disable_vehicle(world,car: Node3D) -> void:
	car.set_meta("engine_started",false)
	if is_instance_valid(world.player) and world.player.car==car:
		if world.survival and world.survival.market_open: world.survival.close_market()
		if not world.release_car(true):
			world.release_car(false)
			world.player.global_position=world.spawn
	world.structure_sound("break",car.global_position)
	if float(car.get_meta("fuel",0.0))<=0:
		world.message("Veículo quebrado • Sem gasolina. Shift + botão direito para reparar.")
		return
	char_wreck(car)
	world.message("Veículo destruído • Recupere a carga e desmonte a carcaça.")
	var effect:=Node3D.new()
	car.add_child(effect)
	var light:=OmniLight3D.new()
	effect.add_child(light)
	light.position.y=1.5
	light.light_color=Color("ff9844")
	light.light_energy=5
	light.omni_range=7.0
	var tween:=effect.create_tween().set_parallel()
	tween.tween_property(light,"light_energy",0.0,0.42)
	var sphere:=SphereMesh.new()
	sphere.radial_segments=10
	sphere.rings=5
	for i in range(14):
		var puff:=MeshInstance3D.new()
		effect.add_child(puff)
		puff.mesh=sphere
		var fire:=i<7
		var angle:=float(i)*2.4
		puff.position=Vector3(sin(angle)*0.42,0.85,cos(angle)*1.15)
		puff.scale=Vector3.ONE*0.01
		var mat:=StandardMaterial3D.new()
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color=(Color("ffb537") if i%2 else Color("ed5920")) if fire else Color("49403b")
		puff.material_override=mat
		var duration:=0.52 if fire else 1.75
		tween.tween_property(puff,"position",puff.position*1.6+Vector3.UP*(0.6 if fire else 3.1),duration)
		tween.tween_property(puff,"scale",Vector3.ONE*(2.5 if fire else 1.9),duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(mat,"albedo_color:a",0.0,duration*0.72).set_delay(duration*0.28)
	tween.chain().tween_callback(effect.queue_free)

static func take_hit(world,car: Node3D,amount: int) -> void:
	var hp:=int(car.get_meta("integrity",100))
	if amount<=0 or hp<=0: return
	car.set_meta("integrity",maxi(0,hp-amount))
	if hp<=amount: disable_vehicle(world,car)
