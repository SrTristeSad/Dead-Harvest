extends Node3D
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

func configure(origin: Vector3, endpoint: Vector3, normal: Vector3, pick: bool, contact: bool, confirmed: bool, critical: bool, mined: bool = false, wood: bool = false, material: String = "", quality: int=1) -> void:
	var surface := MATERIALS.resolve(material,mined,wood)
	var stone_contact := contact and surface in ["stone","ore","coal","copper"]
	if pick and stone_contact:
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
