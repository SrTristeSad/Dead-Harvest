extends RefCounted
const POWER=preload("res://game/power.gd")
const TONES:=[Color("ffd79e"),Color("ddf3ff"),Color("ffb976")]
const MODES:=["Quente","Fria","Suave"]

static func light_fixture(node: Node3D,kind: String) -> void:
	var light: Light3D
	if kind=="lamp":
		var bulb:=OmniLight3D.new()
		bulb.omni_range=8
		light=bulb
		light.position=Vector3(0,2.08,0)
	else:
		var spot:=SpotLight3D.new()
		spot.spot_range=16
		spot.spot_angle=38
		spot.rotation.x=-0.28
		light=spot
		light.position=Vector3(0,1.83,-0.24)
	light.name="ElectricLight"
	light.visible=false
	light.shadow_enabled=false
	node.add_child(light)
	var lens:=MeshInstance3D.new()
	lens.name="Lens"
	var mesh:=BoxMesh.new()
	mesh.size=Vector3(0.33,0.23,0.33) if kind=="lamp" else Vector3(0.64,0.31,0.05)
	lens.mesh=mesh
	lens.material_override=StandardMaterial3D.new()
	lens.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(lens)
	lens.position=light.position
	lens.rotation=light.rotation

static func update_light(item: Dictionary,lit: bool) -> void:
	var light:=item.node.get_node_or_null("ElectricLight") as Light3D
	if light==null: return
	var mode: int=item.get("tone",0)
	if light.visible==lit and light.get_meta("mode",-1)==mode: return
	light.set_meta("mode",mode)
	light.visible=lit
	light.light_color=TONES[mode]
	light.light_energy=(3.2 if item.kind=="floodlight" else 1.65)*(0.42 if mode==2 else 1.0)
	var glass: StandardMaterial3D=item.node.get_node("Lens").material_override
	glass.albedo_color=TONES[mode] if lit else Color("656f70")
	glass.emission_enabled=lit
	glass.emission=TONES[mode]
	glass.emission_energy_multiplier=1.8

static func line(root: Node3D,a: Vector3,b: Vector3,material: StandardMaterial3D) -> void:
	if a.distance_to(b)<0.001: return
	var mesh:=CylinderMesh.new()
	mesh.top_radius=0.018
	mesh.bottom_radius=0.018
	mesh.radial_segments=6
	mesh.height=a.distance_to(b)
	var part:=MeshInstance3D.new()
	part.mesh=mesh
	part.material_override=material
	part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(part)
	part.global_position=(a+b)*0.5
	part.global_basis=Basis(Quaternion(Vector3.UP,a.direction_to(b)))

static func cable(item: Dictionary,source: Dictionary) -> void:
	var old: Node3D=item.node.get_node_or_null("PowerCable")
	if is_instance_valid(old):
		item.node.remove_child(old)
		old.queue_free()
	if source.is_empty(): return
	var root:=Node3D.new()
	root.name="PowerCable"
	item.node.add_child(root)
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color("cb7837")
	var a: Vector3=source.at+Vector3.UP*0.59
	var b: Vector3=item.at+Vector3.UP*0.51
	var top:=maxf(a.y,b.y)+1.70
	var start:=Vector3(a.x,top,a.z)
	var end:=Vector3(b.x,top,b.z)
	line(root,a,start,mat)
	line(root,start,end,mat)
	line(root,end,b,mat)

static func spray(node: Node3D) -> void:
	var drops:=Node3D.new()
	node.add_child(drops)
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color(0.48,0.84,1.0,0.65)
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	var at:=node.global_position
	for i in 16:
		var origin:=at+Vector3.UP*(1.95-0.26*(i%4))
		var radial:=Vector3(0.11,0,0).rotated(Vector3.UP,i*2.4)
		line(drops,origin+radial,origin+radial*1.6-Vector3.UP*0.42,mat)
	var tween:=drops.create_tween().set_loops(6)
	tween.tween_property(drops,"position:y",-0.56,0.24).from(0.0)
	tween.finished.connect(drops.queue_free)
