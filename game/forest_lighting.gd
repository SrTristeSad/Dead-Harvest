extends RefCounted
## Soft canopy ambient occlusion. Direct illumination (flashlights, fires
## and the existing sun shadows) remains controlled by the normal renderer.
static func strength(sun_energy: float,cloud: float,quality: int) -> float:
	var daylight: float=smoothstep(0.0,0.8,sun_energy)
	var weather: float=clampf(cloud,0.0,1.0)
	var intensity: float=lerpf(0.14,0.40,daylight)*(1.0-weather*0.20)
	var scale_value: float=[0.65,0.85,1.0][clampi(quality,0,2)]
	return intensity*scale_value

static func apply(terrain_material: ShaderMaterial,cover_material: ShaderMaterial,texture: ImageTexture,sun_energy: float,cloud: float,quality: int) -> void:
	var intensity: float=strength(sun_energy,cloud,quality)
	if is_instance_valid(terrain_material) and is_instance_valid(texture):
		terrain_material.set_shader_parameter("canopy_strength",intensity)
	if is_instance_valid(cover_material) and is_instance_valid(texture):
		cover_material.set_shader_parameter("canopy_enabled",quality>0)
		cover_material.set_shader_parameter("canopy_strength",intensity if quality>0 else 0.0)
