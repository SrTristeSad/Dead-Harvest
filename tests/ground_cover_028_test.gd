extends SceneTree
## godot --headless --path . --script tests/ground_cover_028_test.gd
const COVER = preload("res://game/ground_cover.gd")
const TERRAIN = preload("res://game/terrain.gd")
const AQUATIC = preload("res://game/aquatic_movement.gd")
const MAP = preload("res://game/map_layout.gd")
var failures := 0
var exclusion := Rect2(-60,-60,8,8)

func check(ok: bool, description: String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL: ",description)

func clear(p: Vector3, radius: float) -> bool:
	return not exclusion.grow(radius).has_point(Vector2(p.x,p.z))

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var terrain := TERRAIN.new()
	var legacy := TERRAIN.new()
	for seed_value in [12345,26026,77,48193]:
		terrain.generate(seed_value)
		legacy.generate(seed_value,false,false)
		var lake_depth: float=terrain.water_depth(terrain.lake_center.x,terrain.lake_center.y)
		check(lake_depth>3.5 and lake_depth<=4.31,"deep lake basin")
		var max_river: float=0.0
		for z in range(-110,111,5):
			max_river=maxf(max_river,terrain.water_depth(terrain.river_x(float(z)),float(z)))
		check(max_river>2.0 and max_river<=3.05,"deep river channel")
		for z in range(-118,119,3):
			for x in range(-118,119,3):
				var old: float=legacy.height_at(float(x)+0.37,float(z)+0.61)
				var new_height: float=terrain.height_at(float(x)+0.37,float(z)+0.61)
				check((old>=TERRAIN.WATER_Y)==(new_height>=TERRAIN.WATER_Y),"original shoreline preserved")
				if old>=TERRAIN.WATER_Y: check(is_equal_approx(old,new_height),"dry land heights unchanged")
		var lake: Vector2=terrain.lake_center
		var at := Vector3(lake.x,terrain.height_at(lake.x,lake.y)+0.9,lake.y)
		check(terrain.swimming(at),"submerged player activates swimming")
		check(not terrain.swimming(Vector3(lake.x,2.0,lake.y)),"airborne player above water does not swim")
		check(not terrain.swimming(Vector3.ZERO),"dry player does not swim")
		var velocity: float=0.0
		for frame in range(360):
			velocity=terrain.swim_vertical_speed(at,velocity,1.0/60.0)
			at.y+=velocity/60.0
		check(absf(at.y-TERRAIN.SWIM_CENTER)<0.02,"buoyancy reaches surface stably")
		print("Water seed ",seed_value,": lake ",lake_depth," m, river ",max_river," m")
	terrain.generate(12345)
	var swimming := AQUATIC.new()
	var lake_position: Vector2=terrain.lake_center
	var diver := Vector3(lake_position.x,TERRAIN.SWIM_CENTER,lake_position.y)
	var vy: float=0.0
	for frame in range(100):
		vy=swimming.vertical(terrain,diver,vy,true,false,1.0/60.0)
		diver.y+=vy/60.0
	check(swimming.diving and diver.y<TERRAIN.WATER_Y-1.0,"Ctrl dive reaches depth below surface")
	check(diver.y>=terrain.height_at(diver.x,diver.z)+0.90,"dive stops at bottom clearance")
	for frame in range(40):
		vy=swimming.vertical(terrain,diver,vy,false,false,1.0/60.0)
		diver.y+=vy/60.0
	check(absf(vy)<0.01 and swimming.diving,"release dive holds depth")
	for frame in range(200):
		vy=swimming.vertical(terrain,diver,vy,false,frame==0,1.0/60.0)
		diver.y+=vy/60.0
	check(not swimming.diving and absf(diver.y-TERRAIN.SWIM_CENTER)<0.03,"Space ascends and resumes floating")
	check(AQUATIC.submerged(terrain,Vector3(diver.x,TERRAIN.WATER_Y-0.1,diver.z)),"underwater eye detected")
	check(not AQUATIC.submerged(terrain,Vector3(diver.x,TERRAIN.WATER_Y+0.1,diver.z)),"air above surface")
	check(swimming.update_breath(true,29.0)==0 and is_equal_approx(swimming.air,1.0),"breath lasts thirty seconds")
	check(swimming.update_breath(true,1.0)==0 and swimming.air==0.0,"no premature drowning")
	check(swimming.update_breath(true,2.2)==10,"five damage per second without air")
	check(swimming.update_breath(false,1.0)==0 and swimming.air==12.0 and swimming.drown_clock==0.0,"air recovers above water")
	swimming.restore(18.0)
	check(swimming.air==18.0 and not swimming.underwater,"restore breath clears transient states")
	var water: ArrayMesh=terrain.make_water_mesh()
	var water_arrays: Array=water.surface_get_arrays(0)
	var depth_uv: PackedVector2Array=water_arrays[Mesh.ARRAY_TEX_UV]
	check(depth_uv.size()==terrain.heights.size(),"water depth data matches terrain grid")
	var index: int=0
	for i in range(depth_uv.size()):
		if depth_uv[i].x>depth_uv[index].x: index=i
	check(is_equal_approx(depth_uv[index].x,TERRAIN.WATER_Y-terrain.heights[index]),"water shader receives physical depth")

	var layout := MAP.new()
	layout.generate(12345)
	var rng_before := layout.rng.state
	var total := 0
	var old_total: int=0
	var allowed_total: int=0
	for lot in layout.lots:
		var first := COVER.samples(12345,lot,terrain,clear)
		var second := COVER.samples(12345,lot,terrain,clear)
		check(first==second,"decoration deterministic")
		var budget: Vector3i=COVER.BUDGET[lot.kind]
		var old: Vector3i=COVER.OLD_BUDGET[lot.kind]
		old_total+=old.x+old.y+old.z
		allowed_total+=budget.x+budget.y+budget.z
		for k in range(COVER.KINDS.size()):
			var items: Array=first[COVER.KINDS[k]]
			check(items.size()<=budget[k],"sector budget")
			total+=items.size()
			for item in items:
				var p: Vector3=item.position
				var point := Vector2(p.x,p.z)
				check(lot.rect.has_point(point),"within sector")
				check(point.length()>=7.0,"spawn clearing")
				check(terrain.dry_area(point,0.35),"dry ground")
				check(clear(p,0.45),"static obstacle exclusion")
				check(is_equal_approx(p.y,terrain.height_at(p.x,p.z)),"matches terrain")
	check(total>old_total*2 and total<=allowed_total,"more than twice previous maximum density within new budget")
	check(COVER.make_mesh("grass").get_aabb().size.y>=0.54,"taller grass geometry")
	check(COVER.make_mesh("fern").get_aabb().size.y>=0.55,"taller fern geometry")
	print("Dense cover instances: ",total," / ",allowed_total," (previous budget ",old_total,")")
	check(layout.rng.state==rng_before,"layout RNG unchanged")
	var group := Node3D.new()
	root.add_child(group)
	var drawn := COVER.populate(group,[layout.lots[0]],12345,terrain,clear)
	var counted := 0
	for child in group.get_children():
		check(child is MultiMeshInstance3D,"batched, no collision nodes")
		if child is MultiMeshInstance3D:
			counted+=child.multimesh.instance_count
			check(child.visibility_range_end==COVER.RANGE,"limited draw distance")
			check(child.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"no extra shadow pass")
	check(drawn==counted and group.get_child_count()<=3,"at most three batches per sector")
	group.free()
	print("Ground cover 0.28 failures: ",failures)
	quit(1 if failures else 0)
