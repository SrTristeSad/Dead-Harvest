extends RefCounted
## Independent fuel-powered lighting. All values are fictional game balance.
const PACK_ART=preload("res://game/survival_models.gd")
const CARRY = preload("res://game/carry_slots.gd")
const FUEL_SECONDS := 120.0
const MAX_FUEL := 360.0
const LIGHT_RANGE := 7.0

static func burning(item: Dictionary) -> bool:
	return item.get("kind","")=="torch" and bool(item.get("enabled",false)) and float(item.get("fuel_left",0.0))>0.0

static func refuel(pack: Dictionary,item: Dictionary) -> bool:
	if item.get("kind","")!="torch" or not pack.get("alive",false): return false
	var left: float=clampf(float(item.get("fuel_left",0.0)),0.0,MAX_FUEL)
	if left+FUEL_SECONDS>MAX_FUEL: return false
	if not CARRY.try_change(pack,{"wood":-1}): return false
	item.fuel_left=left+FUEL_SECONDS
	return true

static func interact(pack: Dictionary,item: Dictionary,alternate: bool=false) -> String:
	if item.get("kind","")!="torch" or not pack.get("alive",false): return "Tocha indisponível."
	if alternate:
		return "Tocha abastecida: +120 s" if refuel(pack,item) else "Precisa de 1 madeira ou reserva de combustível cheia."
	if burning(item):
		item.enabled=false
		return "Tocha apagada. Combustível preservado."
	if float(item.get("fuel_left",0.0))<=0.0 and not refuel(pack,item): return "Precisa de 1 madeira para acender."
	item.enabled=true
	return "Tocha acesa."

static func advance(item: Dictionary,delta: float) -> void:
	if not burning(item): return
	item.fuel_left=maxf(0.0,float(item.fuel_left)-maxf(0.0,delta))
	if item.fuel_left<=0.0: item.enabled=false

# Only the installed torch has a light and flame. Preview, held and dropped
# versions remain inert. No physics, damage, spread or real-world fire model.
static func add_effect(parent: Node3D,tip_y: float) -> void:
	var effect:=Node3D.new()
	effect.name="TorchFlame"
	parent.add_child(effect)
	effect.position.y=tip_y
	var flame:=PACK_ART.centered(effect,"WoodenTorch_Fire",0.36,Vector3.UP*0.12,"flame")
	if flame==null:
		var shape:=CylinderMesh.new()
		shape.top_radius=0.0
		shape.bottom_radius=0.085
		shape.height=0.24
		shape.radial_segments=6
		flame=MeshInstance3D.new()
		flame.mesh=shape
		flame.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		effect.add_child(flame)
		flame.position.y=shape.height*0.5
	var material:=StandardMaterial3D.new()
	material.albedo_color=Color("ff983e")
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	material.emission_enabled=true
	material.emission=material.albedo_color
	flame.material_override=material
	var light:=OmniLight3D.new()
	light.name="TorchLight"
	light.light_color=Color("ffad61")
	light.light_energy=1.65
	light.omni_range=LIGHT_RANGE
	light.shadow_enabled=false
	effect.add_child(light)
	light.position.y=0.16
	effect.hide()

static func flicker(phase: float) -> float:
	return 1.0+sin(phase*7.2)*0.075+sin(phase*11.9)*0.035

static func update_visual(item: Dictionary,phase: float) -> void:
	var node: Variant=item.get("node")
	if not is_instance_valid(node) or not node is Node3D: return
	var flame: Node3D=node.get_node_or_null("TorchFlame")
	if not is_instance_valid(flame): return
	flame.visible=burning(item)
	if not flame.visible: return
	var wave: float=flicker(phase)
	flame.scale=Vector3(1.0,wave,1.0)
	var light: OmniLight3D=flame.get_node_or_null("TorchLight")
	if is_instance_valid(light): light.light_energy=1.65*wave
