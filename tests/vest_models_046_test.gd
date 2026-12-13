extends SceneTree
const MODEL = preload("res://game/vest_model.gd")
const PROTECTION = preload("res://game/protection.gd")
const LOOT = preload("res://game/loot.gd")

func _initialize() -> void:
	var vest := MODEL.new()
	root.add_child(vest)
	vest.configure(0)
	assert(vest.get_child_count()==0)
	var counts: Array[int]=[]
	for tier in [1,2]:
		var payload := LOOT.ground_contents({"equipment":{"kind":"armor","tier":tier,"wear":30}})
		var original := payload.duplicate(true)
		vest.configure(int(payload.equipment.tier),int(payload.equipment.wear))
		assert(vest.tier==tier and vest.wear==30)
		assert(payload==original)
		assert(vest.get_child_count()>10)
		counts.append(vest.get_child_count())
		for child in vest.get_children():
			assert(child is MeshInstance3D and child.mesh!=null)
		var panel: MeshInstance3D=vest.get_child(0)
		var color: Color=panel.material_override.albedo_color
		vest.configure(tier,999)
		assert(vest.wear==PROTECTION.LIFE[tier])
		assert(vest.get_child_count()==counts[-1]+1)
		var worn: MeshInstance3D=vest.get_child(0)
		assert(worn.material_override.albedo_color!=color)
	assert(counts[0]!=counts[1])
	vest.configure(0)
	assert(vest.get_child_count()==0)
	vest.free()
	print("vest_models_046 checks passed")
	quit()
