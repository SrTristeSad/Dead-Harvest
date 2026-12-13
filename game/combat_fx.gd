extends Node3D
## Local-only cosmetic effect. Never performs raycasts or applies damage.
var remaining := 0.16
var chips: Array[MeshInstance3D] = []
var chip_velocities: Array[Vector3] = []
var cosmetic_rng := RandomNumberGenerator.new()
const SOUNDS := {
	"mine":preload("res://assets/sounds/mine.wav"),
	"shot":preload("res://assets/sounds/shot.wav"),
	"swing":preload("res://assets/sounds/swing.wav"),
	"impact":preload("res://assets/sounds/impact.wav"),
}

func play_sound(kind: String, at: Vector3, volume: float) -> void:
	if DisplayServer.get_name()=="headless": return
	var audio := AudioStreamPlayer3D.new()
	audio.stream=SOUNDS[kind]
	audio.volume_db=volume
	audio.max_distance=32.0
	audio.unit_size=3.0
	audio.pitch_scale=cosmetic_rng.randf_range(0.92,1.08)
	add_child(audio)
	audio.global_position=at
	audio.play()

func add_mesh(mesh: Mesh, tint: Color, at: Vector3) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh=mesh
	var mat := StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color=tint
	part.material_override=mat
	part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)
	part.position=at
	return part

func configure(origin: Vector3, endpoint: Vector3, normal: Vector3, pick: bool, contact: bool, confirmed: bool, critical: bool, mined: bool = false, wood: bool = false) -> void:
	if mined:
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
		var beam := add_mesh(tracer,Color("ffdb74"),(start+endpoint)*0.5)
		var up := Vector3.RIGHT if absf(direction.dot(Vector3.UP))>0.98 else Vector3.UP
		beam.look_at(endpoint,up)
		var flash := SphereMesh.new()
		flash.radius=0.075
		flash.height=0.15
		add_mesh(flash,Color("fff1a6"),start)
	if contact:
		var spark := SphereMesh.new()
		spark.radius=0.09 if pick else 0.065
		spark.height=spark.radius*2.0
		var tint := Color("ff654d") if critical else Color("ffde8a") if confirmed else Color("c1c8cc")
		add_mesh(spark,tint,endpoint+normal*0.035)
		remaining=0.19
	if mined or wood:
		remaining=0.34
		for i in range(7):
			var mesh := BoxMesh.new()
			mesh.size=Vector3(0.055,0.04,0.055)
			var chip := add_mesh(mesh,Color("b88756") if wood else Color("aab8c6"),endpoint+normal*0.07)
			chips.append(chip)
			chip_velocities.append(normal*cosmetic_rng.randf_range(0.7,1.7)+Vector3(cosmetic_rng.randf_range(-0.9,0.9),cosmetic_rng.randf_range(0.8,1.9),cosmetic_rng.randf_range(-0.9,0.9)))

func _process(dt: float) -> void:
	for i in range(chips.size()):
		var velocity := chip_velocities[i]
		velocity.y-=dt*8.0
		chip_velocities[i]=velocity
		chips[i].position+=velocity*dt
		chips[i].rotate_y(dt*8.0)

	remaining-=dt
	if remaining<=0.0: queue_free()
