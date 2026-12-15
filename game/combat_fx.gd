extends Node3D
signal structure_landed(material: String, at: Vector3)
## Local-only cosmetic effect. Never performs raycasts or applies damage.
var remaining := 0.0
var chips: Array[MeshInstance3D] = []
var chip_velocities: Array[Vector3] = []
var chip_lifetime := 0.0
var chip_scales: Array[float]=[]
var dust_parts: Array[MeshInstance3D]=[]
var dust_velocities: Array[Vector3]=[]
var dust_sizes: Array[float]=[]
var dust_material: StandardMaterial3D
var dust_age: float=0.0
const DUST_LIFE: float=0.42
var visual_parts: Array[MeshInstance3D] = []
var visual_lifetimes: Array[float] = []
var sounds: Array[AudioStreamPlayer3D] = []
var cosmetic_rng := RandomNumberGenerator.new()
# Temporary render-only copy of a structure whose support was removed.
const FALL_MESH_LIMIT: int=48
var falling_art: Node3D
var fall_start: Transform3D
var fall_bounds: AABB
var fall_parts: Array[Dictionary]=[]
var fall_elapsed: float=0.0
var fall_delay: float=0.0
var fall_duration: float=0.0
var fall_floor: float=0.0
var fall_tilt: float=0.0
var fall_drift: float=0.0
var fall_material: String="wood"
var fall_quality: int=1
const MATERIALS = preload("res://game/impact_profile.gd")
const SOUNDS := {
	"mine":preload("res://assets/sounds/mine.wav"),
	"shot":preload("res://assets/sounds/shot.wav"),
	"swing":preload("res://assets/sounds/swing.wav"),
	"impact":preload("res://assets/sounds/impact.wav"),
}

func play_sound(kind: String, at: Vector3, volume: float) -> void:
	var audio := AudioStreamPlayer3D.new()
	audio.stream=SOUNDS[kind]
	audio.volume_db=volume
	audio.max_distance=32.0
	audio.unit_size=3.0
	audio.pitch_scale=cosmetic_rng.randf_range(0.92,1.08)
	add_child(audio)
	audio.global_position=at
	sounds.append(audio)
	audio.play()

func add_mesh(mesh: Mesh, tint: Color, at: Vector3, lifetime: float = 0.12, shared: StandardMaterial3D=null) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh=mesh
	var mat: StandardMaterial3D=shared
	if mat==null:
		mat=StandardMaterial3D.new()
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color=tint
	part.material_override=mat
	part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)
	part.position=at
	visual_parts.append(part)
	visual_lifetimes.append(lifetime)
	remaining=maxf(remaining,lifetime)
	return part

func configure(origin: Vector3, endpoint: Vector3, normal: Vector3, pick: bool, contact: bool, confirmed: bool, critical: bool, mined: bool = false, wood: bool = false, material: String = "", quality: int=1, external_contact_audio: bool=false) -> void:
	var surface := MATERIALS.resolve(material,mined,wood)
	var stone_contact := contact and surface in ["stone","ore","coal","copper"]
	if pick and contact and external_contact_audio:
		pass # Structural voice pool owns this contact sound.
	elif pick and stone_contact:
		play_sound("mine",endpoint,-7.0)
	elif pick:
		play_sound("impact" if contact else "swing",endpoint if contact else origin,-10.0)
	else:
		play_sound("shot",origin,-9.0)
	var delta := endpoint-origin
	var length := delta.length()
	if not pick and length>0.08:
		var direction := delta/length
		var start := origin+direction*minf(0.55,length*0.3)
		var tracer := BoxMesh.new()
		tracer.size=Vector3(0.025,0.025,start.distance_to(endpoint))
		var beam := add_mesh(tracer,Color("ffdb74"),(start+endpoint)*0.5,0.055)
		var up := Vector3.RIGHT if absf(direction.dot(Vector3.UP))>0.98 else Vector3.UP
		beam.look_at(endpoint,up)
		var flash := SphereMesh.new()
		flash.radius=0.075
		flash.height=0.15
		add_mesh(flash,Color("fff1a6"),start,0.045)
	if contact:
		var outward := normal.normalized() if normal.length_squared()>0.001 else Vector3.UP
		var profile := MATERIALS.for_material(surface)
		var spark := SphereMesh.new()
		spark.radius=0.065 if pick else 0.045
		spark.height=spark.radius*2.0
		var tint: Color=profile.tint
		if critical: tint=tint.lightened(0.2)
		elif confirmed: tint=tint.lightened(0.08)
		add_mesh(spark,tint,endpoint+outward*0.035)
		chip_lifetime=float(profile.life)
		var mesh := BoxMesh.new()
		mesh.size=profile.size
		var chip_material := StandardMaterial3D.new()
		chip_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		chip_material.albedo_color=profile.tint
		for i in range(chip_budget(int(profile.count),quality)):
			var chip := add_mesh(mesh,profile.tint,endpoint+outward*0.07,chip_lifetime,chip_material)
			var chip_size: float=cosmetic_rng.randf_range(0.65,1.25)
			chip_scales.append(chip_size)
			chip.scale=Vector3.ONE*chip_size
			chip.rotation=Vector3(cosmetic_rng.randf()*TAU,cosmetic_rng.randf()*TAU,cosmetic_rng.randf()*TAU)
			chips.append(chip)
			var scatter := Vector3(cosmetic_rng.randf_range(-0.9,0.9),cosmetic_rng.randf_range(0.8,1.9),cosmetic_rng.randf_range(-0.9,0.9))
			# Keep the initial burst on the exposed side of the surface.
			scatter-=outward*minf(0.0,scatter.dot(outward))
			chip_velocities.append((outward*cosmetic_rng.randf_range(0.7,1.7)+scatter)*float(profile.speed))
		spawn_dust(surface,endpoint,outward,profile.tint,quality)

# Collapse fragments originate from the current physical parts, including
# raised gates, rotated leaves and roof slopes, before the structure vanishes.
static func structure_parts(bodies: Array) -> Array[Dictionary]:
	var parts: Array[Dictionary]=[]
	for body in bodies:
		if not is_instance_valid(body) or not body is CollisionObject3D: continue
		for child in body.get_children():
			if child is CollisionShape3D and not child.disabled and child.shape is BoxShape3D:
				parts.append({"pose":child.global_transform,"size":child.shape.size})
	return parts

# Snapshot only visible render meshes. Shared mesh/material resources retain
# the original material, damage, rotated panels and gable geometry; no scripts,
# collision objects or children from the authoritative piece are duplicated.
func configure_fall(piece: Node3D,floor_y: float,delay: float,material: String,quality: int) -> bool:
	if not is_instance_valid(piece) or not piece.is_inside_tree() or not is_finite(floor_y): return false
	var renderers: Array[MeshInstance3D]=[]
	var bounds:=AABB()
	var inverse: Transform3D=piece.global_transform.affine_inverse()
	for candidate in piece.find_children("*","MeshInstance3D",true,false):
		var original: MeshInstance3D=candidate
		if original.mesh==null or not original.is_visible_in_tree(): continue
		var box: AABB=(inverse*original.global_transform)*original.get_aabb()
		bounds=box if renderers.is_empty() else bounds.merge(box)
		renderers.append(original)
		if renderers.size()>=FALL_MESH_LIMIT: break
	if renderers.is_empty() or not bounds.size.is_finite(): return false
	var pivot: Vector3=bounds.get_center()
	fall_start=Transform3D(piece.global_transform.basis.orthonormalized(),piece.to_global(pivot))
	fall_bounds=AABB(bounds.position-pivot,bounds.size)
	fall_floor=minf(floor_y,fall_start.origin.y)
	fall_delay=clampf(delay,0.0,0.28)
	fall_elapsed=0.0
	fall_material=material
	fall_quality=clampi(quality,0,2)
	var upright: bool=bounds.size.y>bounds.size.z*1.4 and bounds.size.y>0.6
	var sign_value: float=-1.0 if int(piece.get("turn"))%2==1 else 1.0
	fall_tilt=sign_value*(1.40 if upright else 0.23)
	fall_drift=minf(bounds.size.y*0.42,1.35) if upright else 0.22
	var initial_bottom: float=(fall_start*fall_bounds).position.y
	fall_duration=clampf(0.56+sqrt(2.0*maxf(0.0,initial_bottom-fall_floor)/9.8),0.56,1.85)
	falling_art=Node3D.new()
	falling_art.name="FallingStructureArt"
	add_child(falling_art)
	falling_art.global_transform=fall_start
	for original in renderers:
		var copy:=MeshInstance3D.new()
		copy.mesh=original.mesh
		copy.material_override=original.material_override
		for surface in range(original.mesh.get_surface_count()):
			var override: Material=original.get_surface_override_material(surface)
			if override!=null: copy.set_surface_override_material(surface,override)
		copy.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		falling_art.add_child(copy)
		copy.global_transform=original.global_transform
	for part in structure_parts([piece]):
		fall_parts.append({"pose":fall_start.affine_inverse()*Transform3D(part.pose),"size":part.size})
	return true

func tick_fall(dt: float) -> void:
	if not is_instance_valid(falling_art): return
	var elapsed: float=maxf(dt,0.0)
	if fall_delay>0.0:
		var hold: float=minf(fall_delay,elapsed)
		fall_delay-=hold
		elapsed-=hold
		if elapsed<=0.0: return
	fall_elapsed=minf(fall_duration,fall_elapsed+elapsed)
	var t: float=clampf(fall_elapsed/maxf(0.001,fall_duration),0.0,1.0)
	var angle: float=fall_tilt*t*t
	var basis: Basis=fall_start.basis*Basis(Vector3.RIGHT,angle)
	var rotated: AABB=Transform3D(basis,Vector3.ZERO)*fall_bounds
	var floor_center: float=fall_floor-rotated.position.y
	var origin: Vector3=fall_start.origin+fall_start.basis.z*(sin(angle)*fall_drift)
	origin.y=maxf(floor_center,lerpf(fall_start.origin.y,floor_center,t*t))
	falling_art.global_transform=Transform3D(basis,origin)
	if t<1.0: return
	var landed: Array[Dictionary]=[]
	for part in fall_parts:
		landed.append({"pose":falling_art.global_transform*Transform3D(part.pose),"size":part.size})
	var contact:=Vector3(origin.x,fall_floor,origin.z)
	falling_art.hide()
	falling_art.queue_free()
	falling_art=null
	fall_parts.clear()
	configure_structure(landed,fall_material,true,fall_quality,contact)
	structure_landed.emit(fall_material,contact)

static func structure_budget(collapse: bool,quality: int) -> int:
	return ([6,12,18] if collapse else [3,5,7])[clampi(quality,0,2)]

# Reuse the existing chip/dust lifetime and gravity update without adding
# another sound, combat tracer, collider or persistent gameplay entity.
func configure_structure(parts: Array[Dictionary],material: String,collapse: bool,quality: int,contact: Vector3=Vector3.INF,normal: Vector3=Vector3.UP) -> void:
	if parts.is_empty() and not contact.is_finite(): return
	var profile: Dictionary=MATERIALS.for_material(material)
	chip_lifetime=0.95 if collapse else float(profile.life)
	var mesh:=BoxMesh.new()
	mesh.size=Vector3(profile.size)*(2.4 if collapse else 1.0)
	var chip_mat:=StandardMaterial3D.new()
	chip_mat.albedo_color=profile.tint
	chip_mat.roughness=0.90
	chip_mat.metallic=0.5 if material=="metal" else 0.0
	var outward: Vector3=normal.normalized() if normal.is_finite() and normal.length_squared()>0.001 else Vector3.UP
	for i in range(structure_budget(collapse,quality)):
		var at: Vector3=contact+outward*0.06 if contact.is_finite() else Vector3.ZERO
		if collapse and not parts.is_empty():
			var part: Dictionary=parts[i%parts.size()]
			var size: Vector3=part.size
			var local:=Vector3(cosmetic_rng.randf_range(-0.45,0.45)*size.x,cosmetic_rng.randf_range(-0.45,0.45)*size.y,cosmetic_rng.randf_range(-0.45,0.45)*size.z)
			var pose: Transform3D=part.pose
			at=pose*local
		var chip:=add_mesh(mesh,profile.tint,at,chip_lifetime,chip_mat)
		var scale_factor: float=cosmetic_rng.randf_range(0.65,1.35)
		chip_scales.append(scale_factor)
		chip.scale=Vector3.ONE*scale_factor
		chip.rotation=Vector3(cosmetic_rng.randf()*TAU,cosmetic_rng.randf()*TAU,cosmetic_rng.randf()*TAU)
		chips.append(chip)
		var scatter:=Vector3(cosmetic_rng.randf_range(-1.2,1.2),cosmetic_rng.randf_range(0.4,1.6),cosmetic_rng.randf_range(-1.2,1.2))
		if not collapse: scatter-=outward*minf(0.0,scatter.dot(outward))
		chip_velocities.append(scatter*(1.45 if collapse else float(profile.speed))+(Vector3.UP if collapse else outward))
	if not chips.is_empty():
		var dust_at: Vector3=contact if contact.is_finite() else chips[0].position
		spawn_dust(material,dust_at,outward,profile.tint,quality)

static func chip_budget(count: int, quality: int) -> int:
	if quality<=0: return mini(count,3)
	if quality>=2: return mini(count+2,9)
	return count

static func dust_budget(surface: String, quality: int) -> int:
	if quality<=0 or surface not in ["wood","stone","ore","coal","copper"]: return 0
	return 3 if quality>=2 else 2

static func dust_alpha(age: float) -> float:
	var t: float=clampf(age/DUST_LIFE,0.0,1.0)
	return 0.24*(1.0-t)*(1.0-t)

func spawn_dust(surface: String, endpoint: Vector3, outward: Vector3, tint: Color, quality: int) -> void:
	var count: int=dust_budget(surface,quality)
	if count==0: return
	var mesh := SphereMesh.new()
	mesh.radius=0.5
	mesh.height=1.0
	mesh.radial_segments=7
	mesh.rings=3
	dust_material=StandardMaterial3D.new()
	dust_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	dust_material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	var color: Color=tint.lerp(Color("9b9280"),0.35)
	color.a=dust_alpha(0.0)
	dust_material.albedo_color=color
	for i in range(count):
		var part := add_mesh(mesh,color,endpoint+outward*0.09,DUST_LIFE,dust_material)
		var size: float=cosmetic_rng.randf_range(0.10,0.17)
		part.scale=Vector3.ONE*size
		dust_parts.append(part)
		dust_sizes.append(size)
		dust_velocities.append(outward*cosmetic_rng.randf_range(0.16,0.35)+Vector3(cosmetic_rng.randf_range(-0.12,0.12),cosmetic_rng.randf_range(0.12,0.34),cosmetic_rng.randf_range(-0.12,0.12)))

func has_playing_sound() -> bool:
	for audio in sounds:
		if is_instance_valid(audio) and audio.playing: return true
	return false

func _process(dt: float) -> void:
	if is_instance_valid(falling_art):
		tick_fall(dt)
		return
	for i in range(visual_parts.size()):
		visual_lifetimes[i]-=dt
		visual_parts[i].visible=visual_lifetimes[i]>0.0
	chip_lifetime-=dt
	for i in range(chips.size()):
		if not chips[i].visible: continue
		var velocity := chip_velocities[i]
		velocity.y-=dt*8.0
		chip_velocities[i]=velocity
		chips[i].position+=velocity*dt
		chips[i].rotate_y(dt*8.0)
		chips[i].scale=Vector3.ONE*chip_scales[i]*clampf(chip_lifetime/0.10,0.0,1.0)
	if dust_material!=null:
		dust_age+=dt
		var color: Color=dust_material.albedo_color
		color.a=dust_alpha(dust_age)
		dust_material.albedo_color=color
		for i in range(dust_parts.size()):
			if not dust_parts[i].visible: continue
			dust_parts[i].position+=dust_velocities[i]*dt
			dust_parts[i].scale=Vector3.ONE*(dust_sizes[i]+dust_age*0.48)

	remaining-=dt
	# Short traces disappear immediately; the node stays until its sound ends.
	if remaining<=0.0 and not has_playing_sound(): queue_free()
