extends SubViewportContainer
## One isolated, on-demand render. No duplicate simulation, camera, or collisions.
const FURNITURE_ART = preload("res://game/furniture_art.gd")
const RULES = preload("res://game/rules.gd")
const HELD_RESOURCE = preload("res://game/held_resource.gd")
const PORTABLE_LIGHT = preload("res://game/portable_light.gd")
const TIMING = preload("res://game/workbench_timing.gd")
const RECIPE_PARTS = preload("res://game/recipe_parts.gd")
var viewport: SubViewport
var stage: Node3D
var art: Node3D
var camera: Camera3D
var shown: String=""
var model_center: Vector3=Vector3.ZERO
var model_extent: float=1.0
var assembly_root: Node3D
var assembly_mallet: Node3D
var assembly_props: Array[Node3D]=[]
var assembly_starts: Array[Vector3]=[]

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
	end_assembly()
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
	elif RULES.TOOL_PARTS.PARTS.has(id) or id in [PORTABLE_LIGHT.ID,"bandage","medkit","cook_water","pipe_kit"]:
		var prop:=HELD_RESOURCE.new()
		art.add_child(prop)
		prop.configure("clean_water" if id=="cook_water" else id)
		extent=0.37
	elif id.begins_with("gear_") or id.begins_with("assemble_"):
		var gear: String=id.trim_prefix("gear_").trim_prefix("assemble_")
		var recipe: Dictionary=RULES.GEAR.get(gear,{})
		if recipe.has("kind"):
			var tier: int=int(recipe.get("grade",0))
			var preview:=HELD_RESOURCE.PACK_ART.tool(art,recipe.kind=="axe",tier)
			if not is_instance_valid(preview): world.make_held_tool(art,str(recipe.kind)+"_"+str(tier),tier)
			center.y=0.12
			extent=0.57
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
	model_center=center
	model_extent=extent
	camera.size=extent*1.6
	camera.position=center+Vector3(1.7,1.2,2.3)*extent
	camera.look_at(center,Vector3.UP)
	viewport.render_target_update_mode=SubViewport.UPDATE_ONCE

# The preview owns all transient geometry. Ingredients on the tabletop are
# a visual projection of the selected recipe, not real inventory objects.
func begin_assembly(id: String,cost: Dictionary) -> bool:
	if not visible or not is_instance_valid(art) or cost.is_empty(): return false
	end_assembly()
	assembly_root=Node3D.new()
	assembly_root.name="AssemblyTable"
	stage.add_child(assembly_root)
	var size: float=model_extent
	var center: Vector3=model_center
	var tabletop: Vector3=center-Vector3.UP*size*0.34
	for i in range(5):
		FURNITURE_ART.add_part(assembly_root,tabletop+Vector3(0,0,(-0.32+float(i)*0.16)*size),Vector3(1.05,0.065,0.155)*size,Color("9c7752").lightened(0.03*float(i%3)),1.0,Vector3.ZERO)
	for z in [-0.33,0.33]:
		FURNITURE_ART.add_part(assembly_root,tabletop+Vector3(0,-0.07,z)*size,Vector3(1.08,0.09,0.08)*size,Color("62472f"),1.0,Vector3.ZERO)
	assembly_mallet=Node3D.new()
	assembly_mallet.name="AssemblyMallet"
	assembly_root.add_child(assembly_mallet)
	assembly_mallet.position=center+Vector3(0.29,0.11,0.03)*size
	var handle: MeshInstance3D=FURNITURE_ART.add_part(assembly_mallet,Vector3(-0.13,0,0),Vector3(0.045,0.28,0.045),Color("9c7752"),size,Vector3.ZERO,null,true)
	handle.rotation.z=PI/2.0
	FURNITURE_ART.add_part(assembly_mallet,Vector3(-0.28,0,0),Vector3(0.10,0.10,0.19),Color("586163"),size,Vector3.ZERO)
	var cells: Array[Dictionary]=RECIPE_PARTS.layout(id,cost)
	for i in range(cells.size()):
		var cell: Dictionary=cells[i]
		if cell.is_empty() or not HELD_RESOURCE.COLORS.has(cell.kind): continue
		var prop:=HELD_RESOURCE.new()
		assembly_root.add_child(prop)
		prop.configure(str(cell.kind))
		prop.scale=Vector3.ONE*size*0.95
		prop.rotation.y=0.35 if i%2==0 else -0.4
		var at: Vector3=center+Vector3(-0.33 if i%2==0 else 0.33,-0.18,-0.22 if i<2 else 0.22)*size
		prop.position=at
		assembly_props.append(prop)
		assembly_starts.append(at)
	if assembly_props.is_empty():
		end_assembly()
		return false
	art.hide()
	viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	update_assembly(0.0)
	return true

func update_assembly(progress: float) -> void:
	if not is_instance_valid(assembly_root): return
	var t: float=clampf(progress,0.0,1.0)
	if is_instance_valid(assembly_mallet):
		assembly_mallet.rotation.z=lerpf(-0.95,0.20,TIMING.contact_strength(t))
	for i in range(assembly_props.size()):
		var prop: Node3D=assembly_props[i]
		if not is_instance_valid(prop): continue
		var blend: float=TIMING.convergence(t,i,assembly_props.size())
		prop.position=assembly_starts[i].lerp(model_center-Vector3.UP*model_extent*0.08,blend)
		prop.position.y+=sin(blend*PI)*model_extent*0.16
		prop.scale=Vector3.ONE*model_extent*0.95*maxf(0.05,1.0-blend*0.95)
		prop.visible=t<TIMING.RESULT_AT
	assembly_root.visible=t<TIMING.RESULT_AT
	art.visible=t>=TIMING.RESULT_AT

func end_assembly() -> void:
	if is_instance_valid(assembly_root):
		assembly_root.hide()
		stage.remove_child(assembly_root)
		assembly_root.queue_free()
	assembly_root=null
	assembly_mallet=null
	assembly_props.clear()
	assembly_starts.clear()
	if is_instance_valid(art): art.show()
	if is_instance_valid(viewport): viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
