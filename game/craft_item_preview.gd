extends SubViewportContainer
## One isolated, on-demand render. No duplicate simulation, camera, or collisions.
const FURNITURE_ART = preload("res://game/furniture_art.gd")
const RULES = preload("res://game/rules.gd")
const HELD_RESOURCE = preload("res://game/held_resource.gd")
var viewport: SubViewport
var stage: Node3D
var art: Node3D
var camera: Camera3D
var shown: String=""

func setup() -> void:
	custom_minimum_size=Vector2(146,116)
	stretch=true
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	viewport=SubViewport.new()
	viewport.size=Vector2i(146,116)
	viewport.own_world_3d=true
	viewport.transparent_bg=true
	viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(viewport)
	stage=Node3D.new()
	viewport.add_child(stage)
	camera=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	stage.add_child(camera)
	camera.current=true
	for angles in [Vector3(-35,-30,0),Vector3(-20,135,0)]:
		var light:=DirectionalLight3D.new()
		light.rotation_degrees=angles
		light.light_energy=1.2 if angles.y<0.0 else 0.65
		stage.add_child(light)
	hide()

func show_recipe(world,item: Dictionary,pack: Dictionary) -> void:
	var id: String=str(item.get("id",""))
	var key: String=id+":"+str(RULES.CARRY.pack_tier(pack)) if id.begins_with("backpack") else id
	if key==shown: return
	shown=key
	if is_instance_valid(art):
		stage.remove_child(art)
		art.queue_free()
	art=Node3D.new()
	stage.add_child(art)
	var center:=Vector3.ZERO
	var extent: float=1.0
	if id.begins_with("place_") or id.begins_with("assemble_furniture_"):
		var kind: String=id.trim_prefix("place_").trim_prefix("assemble_furniture_")
		if FURNITURE_ART.SIZES.has(kind):
			var size: Vector3=FURNITURE_ART.SIZES[kind]
			FURNITURE_ART.attach(art,kind)
			center.y=size.y*0.5
			extent=maxf(size.x,maxf(size.y,size.z))
	elif id.begins_with("backpack"):
		var tier: int=clampi(RULES.CARRY.pack_tier(pack)+1,1,3)
		var model: Node3D=world.model(art,"res://assets/survival/Backpack.fbx",Vector3.ZERO,0.55+0.13*tier)
		if is_instance_valid(model): preload("res://game/visual_upgrade.gd").finish_pack(model,tier)
		if is_instance_valid(model):
			center.y=float(model.get_meta("model_size",Vector3(0.5,0.7,0.5)).y)*0.5
			extent=0.55+0.13*tier
	elif RULES.TOOL_PARTS.PARTS.has(id):
		var prop:=HELD_RESOURCE.new()
		art.add_child(prop)
		prop.configure(id)
		extent=0.37
	elif id.begins_with("gear_") or id.begins_with("assemble_"):
		var gear: String=id.trim_prefix("gear_").trim_prefix("assemble_")
		var recipe: Dictionary=RULES.GEAR.get(gear,{})
		if recipe.has("kind"):
			var tier: int=int(recipe.get("grade",0))
			world.make_held_tool(art,str(recipe.kind)+"_"+str(tier),tier)
			center.y=0.15
			extent=0.66
		else:
			if gear in ["pistol","rifle","heavy"]:
				var model: Node3D=world.make_weapon_art(art,gear,Vector3.ZERO)
				if is_instance_valid(model):
					var size: Vector3=model.get_meta("model_size",Vector3(0.5,0.2,0.5))
					center.y=size.y*0.5
					extent=maxf(size.x,maxf(size.y,size.z))
	visible=not art.get_children().is_empty()
	if not visible:
		viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
		return
	camera.size=extent*1.6
	camera.position=center+Vector3(1.7,1.2,2.3)*extent
	camera.look_at(center,Vector3.UP)
	viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
