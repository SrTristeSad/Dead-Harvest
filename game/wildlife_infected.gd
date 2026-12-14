extends RefCounted
## Procedural mottling in model-local coordinates; original imported textures remain intact.
static func lesion_texture() -> NoiseTexture2D:
	var noise:=FastNoiseLite.new()
	noise.seed=731
	noise.frequency=0.045
	noise.fractal_octaves=3
	var ramp:=Gradient.new()
	ramp.offsets=PackedFloat32Array([0.0,0.32,0.43,0.57,0.72,1.0])
	ramp.colors=PackedColorArray([Color(0.20,0.11,0.09),Color(0.35,0.22,0.17),Color(0.63,0.65,0.44),Color(0.84,0.85,0.71),Color(0.45,0.35,0.29),Color(0.24,0.18,0.14)])
	var texture:=NoiseTexture2D.new()
	texture.width=128
	texture.height=128
	texture.noise=noise
	texture.color_ramp=ramp
	texture.seamless=true
	texture.generate_mipmaps=true
	return texture

static func material_for(original: BaseMaterial3D, mottling: Texture2D) -> BaseMaterial3D:
	var material: BaseMaterial3D=original.duplicate() as BaseMaterial3D
	var color: Color=original.albedo_color
	material.albedo_color=Color(color.r*0.65,color.g*0.79,color.b*0.53,color.a)
	material.roughness=0.95
	material.detail_enabled=true
	material.detail_albedo=mottling
	material.detail_uv_layer=BaseMaterial3D.DETAIL_UV_1
	material.detail_blend_mode=BaseMaterial3D.BLEND_MODE_MUL
	return material

## Bounded locomotion variation; never changes the original skeleton or hitbox.
static func gait_factor(phase: float, chasing: bool) -> float:
	return (1.05+sin(phase*5.0)*0.19) if chasing else (0.72+sin(phase*3.0)*0.16)

static func gait_lean(phase: float, moving: bool) -> Vector2:
	if not moving: return Vector2(0.025*sin(phase*2.0),0.035*sin(phase*1.7))
	return Vector2(0.045*sin(phase*7.0),0.085*sin(phase*4.0))
