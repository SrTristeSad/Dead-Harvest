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
