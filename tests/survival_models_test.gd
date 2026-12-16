extends SceneTree
const PACK=preload("res://game/survival_models.gd")
const PROP=preload("res://game/held_resource.gd")
const PREVIEW=preload("res://game/craft_item_preview.gd")
const RULES=preload("res://game/rules.gd")
const TORCH=preload("res://game/torch_light.gd")
var failures:=0
var checks:=0

func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",label)

# Verify the actual vertices, independently of the model fitting code.
func bounds_in(parent: Node3D,model: Node3D) -> AABB:
	var result:=AABB()
	var first:=true
	var meshes:=model.find_children("*","MeshInstance3D",true,false)
	if model is MeshInstance3D: meshes.append(model)
	for child in meshes:
		var pose: Transform3D=parent.global_transform.affine_inverse()*child.global_transform
		for index in range(child.mesh.get_surface_count()):
			for vertex in child.mesh.surface_get_arrays(index)[Mesh.ARRAY_VERTEX]:
				var point: Vector3=pose*vertex
				if first: result=AABB(point,Vector3.ZERO)
				else: result=result.expand(point)
				first=false
	return result

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var world=load("res://game/main.tscn").instantiate()
	root.add_child(world)
	var preview:=PREVIEW.new()
	world.add_child(preview)
	preview.setup()
	var crate:=Node3D.new()
	world.add_child(crate)
	for key in RULES.TOOL_PARTS.ASSEMBLY:
		var recipe: Dictionary=RULES.GEAR[key]
		var kind: String=recipe.kind
		var tier: int=recipe.grade
		var id: String=kind+"_"+str(tier)
		preview.show_recipe(world,{"id":"gear_"+key},{})
		var sample: Node3D=preview.art.get_node_or_null("HarvestTool")
		check(is_instance_valid(sample),id+" preview")
		if not is_instance_valid(sample): continue
		var head: MeshInstance3D=sample.get_node("ToolHead")
		var handle: MeshInstance3D=sample.get_node("ToolHandle")
		var source: String=PACK.ROOT+("Axe_Small.fbx" if tier<2 else "Axe.fbx") if kind=="axe" else PACK.PICK
		check(head.get_meta("source_model")==source,id+" head source")
		check(bounds_in(sample,handle).has_point(Vector3.ZERO),id+" palm")
		check(bounds_in(sample,head).intersects(bounds_in(sample,handle)),id+" connected head")
		for left in [false,true]:
			var rig:=Node3D.new()
			world.add_child(rig)
			var grip: Vector3=world.make_held_tool(rig,id,tier,left)
			var tool: Node3D=rig.get_node("HarvestTool")
			check(tool.position.is_equal_approx(grip),id+" grip")
			check(tool.get_node("ToolHead").mesh==head.mesh and tool.get_node("ToolHandle").mesh==handle.mesh,id+" shared geometry")
			check(tool.find_children("*","CollisionObject3D",true,false).is_empty(),id+" cosmetic")
			rig.free()
		crate.set_meta("loot",{"equipment":{"kind":kind,"tier":tier}})
		world.refresh_loose_drop(crate)
		var dropped: Node3D=crate.get_node("LooseDropArt/HarvestTool")
		var box:=bounds_in(crate,dropped)
		check(absf(box.position.y-0.012)<0.002 and box.size.y<0.09,id+" ground")
		check(dropped.get_node("ToolHead").mesh==head.mesh,id+" same drop")
	for kind in PACK.HELD:
		crate.set_meta("loot",{kind:1})
		world.refresh_loose_drop(crate)
		var prop: Node3D=crate.get_node("LooseDropArt").get_child(0)
		check(prop.get_child(0).get_meta("source_model","")==PACK.ROOT+PACK.HELD[kind][0]+".fbx",kind+" original")
		check(absf(bounds_in(crate,prop).position.y-0.008)<0.002,kind+" supported")
	for kind in ["food","medkit"]:
		var prop:=PROP.new()
		world.add_child(prop)
		prop.configure(kind,true)
		check(prop.get_child(0).get_meta("source_model","")==PACK.ROOT+("Can_Open.fbx" if kind=="food" else "FirstAidKit.fbx"),kind+" in use")
		prop.free()
	var torch:=Node3D.new()
	world.add_child(torch)
	TORCH.add_effect(torch,1.0)
	var flame: Node3D=torch.get_node("TorchFlame")
	check(not flame.visible and flame.get_child(0).get_meta("source_model","").ends_with("WoodenTorch_Fire.fbx"),"unlit torch")
	TORCH.update_visual({"node":torch,"enabled":true,"kind":"torch","fuel_left":1.0},0.3)
	check(flame.visible and flame.get_child(0).mesh.get_surface_count()==1,"only fire surface")
	var survival:=preload("res://game/survival.gd").new()
	survival.world=world
	survival.add_camp(Vector3.ZERO)
	var props:=0
	for child in survival.camps[0].get_children():
		if child.has_meta("source_model"):
			props+=1
			check(absf(bounds_in(survival.camps[0],child).position.y)<0.001,"camp "+str(child.get_meta("source_model")))
	check(props==3,"camp props")
	survival.free()
	world.free()
	print("Survival models checks: ",checks,", failures: ",failures)
	quit(1 if failures else 0)
