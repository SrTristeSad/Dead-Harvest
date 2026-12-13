extends RefCounted
## Shared, immutable-by-convention primitive resources. Node scale supplies variation.
## Collision shapes are independent; resource positions and regeneration stay unchanged.
var meshes: Dictionary={}
var materials: Dictionary={}

func mesh_for(key: String) -> PrimitiveMesh:
	if meshes.has(key): return meshes[key]
	var mesh: PrimitiveMesh
	match key:
		"trunk":
			var cylinder := CylinderMesh.new()
			cylinder.top_radius=0.15
			cylinder.bottom_radius=0.27
			cylinder.height=0.73
			cylinder.radial_segments=7
			mesh=cylinder
		"pine0","pine1","pine2":
			var cone := CylinderMesh.new()
			var index: int=int(key.right(1))
			cone.top_radius=0.0
			cone.bottom_radius=0.32-index*0.065
			cone.height=0.47
			cone.radial_segments=8
			mesh=cone
		"crown","stone","shrub","mineral":
			var sphere := SphereMesh.new()
			match key:
				"crown":
					sphere.radius=0.24
					sphere.height=0.50
					sphere.radial_segments=8
					sphere.rings=4
				"stone":
					sphere.radius=0.68
					sphere.height=1.0
					sphere.radial_segments=6
					sphere.rings=3
				"shrub":
					sphere.radius=1.0
					sphere.height=1.15
					sphere.radial_segments=7
					sphere.rings=3
				"mineral":
					sphere.radius=0.56
					sphere.height=0.72
					sphere.radial_segments=7
					sphere.rings=3
			mesh=sphere
		_: return null
	meshes[key]=mesh
	return mesh

func material_for(color: Color) -> StandardMaterial3D:
	if materials.has(color): return materials[color]
	var material := StandardMaterial3D.new()
	material.albedo_color=color
	material.roughness=0.88
	materials[color]=material
	return material
