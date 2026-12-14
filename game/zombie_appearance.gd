extends RefCounted
## Cosmetic variants retain the original atlas, skinning and animation.
const PALETTES := {
	"common": [Color("ffffff"),Color("d8d7c6"),Color("c7d4cb"),Color("d9c5b5")],
	"runner": [Color("e8e2ce"),Color("d2c6ac"),Color("e0d1b6"),Color("c7cbb9")],
	"brute": [Color("c8b9a8"),Color("bcbca7"),Color("d5b9aa"),Color("bbc5b4")],
	"hunter": [Color("b5c3c1"),Color("aab6c0"),Color("c1c4ce"),Color("bfc8b5")],
	"boss": [Color("d5ad93"),Color("c7a791"),Color("d3b9a1"),Color("bcaa9b")]
}
var materials: Dictionary={}

static func variant_at(_kind: String, at: Vector3) -> int:
	return posmod(hash(Vector3i(roundi(at.x*10.0),roundi(at.y*10.0),roundi(at.z*10.0))),4)

func apply(model: Node3D, kind: String, variant: int) -> int:
	var palette: Array=PALETTES.get(kind,PALETTES.common)
	var tint: Color=palette[posmod(variant,palette.size())]
	var changed: int=0
	var meshes: Array=model.find_children("*","MeshInstance3D",true,false)
	if model is MeshInstance3D: meshes.append(model)
	for mesh_node in meshes:
		var instance: MeshInstance3D=mesh_node
		if instance.mesh==null: continue
		for i in range(instance.mesh.get_surface_count()):
			var source: Material=instance.get_active_material(i)
			if not source is StandardMaterial3D: continue
			var original: StandardMaterial3D=source
			var key: String="%s:%s" % [original.get_instance_id(),tint.to_html()]
			if not materials.has(key):
				var finish: StandardMaterial3D=original.duplicate()
				finish.albedo_color=original.albedo_color*tint
				finish.roughness=0.94
				materials[key]=finish
			instance.set_surface_override_material(i,materials[key])
			changed+=1
	return changed
