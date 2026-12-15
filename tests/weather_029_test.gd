extends SceneTree
## godot --headless --path . --script tests/weather_029_test.gd
const WEATHER = preload("res://game/weather.gd")
const GRAPHICS = preload("res://game/graphics_quality.gd")
const DAY_CYCLE = preload("res://game/day_cycle.gd")
const AMBIENT=preload("res://game/ambient_audio.gd")
const STEPS=preload("res://game/footstep_surface.gd")
var failures := 0

func check(condition: bool, description: String) -> void:
	if not condition:
		failures+=1
		printerr("FAIL: ",description)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	check(WEATHER.sample(77,0.0).kind==WEATHER.CLEAR,"clear initial sky")
	var events: Dictionary={}
	for seed_value in range(20):
		for slot in range(1,12):
			var t := float(slot)*WEATHER.SLOT_SECONDS
			var before := WEATHER.sample(seed_value,t-0.001)
			var after := WEATHER.sample(seed_value,t)
			var full := WEATHER.sample(seed_value,t+WEATHER.TRANSITION_SECONDS)
			check(before.kind!=after.kind,"alternating weather")
			check(is_equal_approx(before.cloud,after.cloud) and is_equal_approx(before.rain,after.rain) and is_equal_approx(before.fog,after.fog),"continuous transitions")
			check(full==WEATHER.sample(seed_value,t+WEATHER.TRANSITION_SECONDS),"same seed and time")
			check(full.rain>=0.0 and full.rain<=1.0 and full.fog>=0.0,"bounded intensity")
			events[full.kind]=true
	check(events.size()==4,"all weather kinds available")
	check(GRAPHICS.normalized(-10)==0 and GRAPHICS.normalized(90)==2,"bounded preset")
	var group := Node3D.new()
	root.add_child(group)
	var rain := WEATHER.make_rain(group)
	check(not rain.emitting and rain.multimesh.visible_instance_count==0,"rain starts off, world-space drops")
	check(rain.multimesh.mesh is BoxMesh and rain.material_override is StandardMaterial3D,"rain visual")
	var batch := MultiMeshInstance3D.new()
	var multi := MultiMesh.new()
	multi.transform_format=MultiMesh.TRANSFORM_3D
	multi.mesh=BoxMesh.new()
	multi.instance_count=100
	batch.multimesh=multi
	var cover_material := ShaderMaterial.new()
	cover_material.shader=preload("res://game/ground_cover.gdshader")
	batch.material_override=cover_material
	group.add_child(batch)
	GRAPHICS.apply_cover(group,0)
	check(multi.visible_instance_count==35 and batch.visibility_range_end==35.0,"low preset")
	check(cover_material.get_shader_parameter("wind_enabled")==false,"low disables cosmetic grass wind")
	GRAPHICS.apply_cover(group,2)
	check(multi.visible_instance_count==100 and batch.visibility_range_end==80.0,"high restores full density")
	check(multi.instance_count==100,"preset does not regenerate data")
	check(cover_material.get_shader_parameter("wind_enabled")==true,"high restores grass wind")
	group.free()
	# Local-only acoustic mix shares the cached shelter factor, preserving
	# exterior weather levels and the user's ambient volume preference.
	var base: Vector3=AMBIENT.targets(0.8,0.0,0.75)
	var exterior: Vector4=AMBIENT.interior_targets(0.8,0.0,0.75,0.0)
	check(Vector3(exterior.x,exterior.y,exterior.z).is_equal_approx(base) and exterior.w==0.0,"outside audio remains identical")
	var canopy: Vector4=AMBIENT.interior_targets(0.8,0.0,0.75,0.2)
	var closed: Vector4=AMBIENT.interior_targets(0.8,0.0,0.75,1.0)
	check(closed.x<canopy.x and closed.z<canopy.z and closed.y<exterior.y,"exterior wind, night and rainfall are muffled by shelter")
	check(canopy.w>0.0 and closed.w>=canopy.w,"roof rain audible even in open shelter")
	check(AMBIENT.interior_targets(0.0,0.0,1.0,1.0).w==0.0,"dry weather cannot create roof rain")
	check(AMBIENT.interior_targets(1.0,0.0,0.0,1.0)==Vector4.ZERO,"ambient mute includes roof rain")
	check(AMBIENT.acoustics(1.0).cutoff<AMBIENT.acoustics(0.2).cutoff and AMBIENT.acoustics(0.0).wet==0.0,"physical enclosure drives low-pass cutoff and reverberation")
	var original_bus_count: int=AudioServer.bus_count
	var master_volume: float=AudioServer.get_bus_volume_db(0)
	var audio=AMBIENT.new()
	root.add_child(audio)
	check(audio.layers.size()==4 and audio.get_child_count()==6,"bounded four loops and two event players")
	var outdoor_bus: StringName=audio.outside_bus
	var foot_bus: StringName=audio.step_bus
	var outdoor_index: int=AudioServer.get_bus_index(outdoor_bus)
	var foot_index: int=AudioServer.get_bus_index(foot_bus)
	check(AudioServer.bus_count==original_bus_count+2 and outdoor_index>0 and foot_index>0,"two isolated local audio buses")
	check(audio.layers.wind.bus==outdoor_bus and audio.layers.rain.bus==outdoor_bus and audio.layers.night.bus==outdoor_bus,"exterior layers share only the local filter")
	check(audio.layers.roof_rain.bus==&"Master" and audio.layers.roof_rain.pitch_scale<1.0 and audio.step_player.bus==foot_bus and audio.fish_player.bus==&"Master","roof variation and footstep effects do not process unrelated sounds")
	check(not AudioServer.is_bus_effect_enabled(outdoor_index,0) and not AudioServer.is_bus_effect_enabled(foot_index,0),"outside bypasses room effects")
	audio.update_layers(0.1,0.8,0.0,0.75,1.0)
	check(audio.acoustic_mix>0.0 and audio.acoustic_mix<1.0 and audio.roof_level>0.0,"entering a room crossfades continuously")
	audio.update_layers(5.0,0.8,0.0,0.75,1.0)
	check(is_equal_approx(audio.acoustic_mix,1.0) and is_equal_approx(audio.roof_level,closed.w),"closed room reaches target rain mix")
	check(AudioServer.is_bus_effect_enabled(outdoor_index,0) and AudioServer.is_bus_effect_enabled(foot_index,0),"interior enables its two effects")
	check(audio.outside_filter.cutoff_hz<1500.0 and audio.room_reverb.wet>0.2,"actual effect parameters reflect physical enclosure")
	audio.update_layers(5.0,0.8,0.0,0.0,1.0)
	check(audio.levels==Vector3.ZERO and audio.roof_level==0.0,"ambient volume silences every loop")
	audio.update_layers(5.0,0.8,0.0,0.75,0.0)
	check(audio.acoustic_mix==0.0 and audio.roof_level==0.0 and audio.levels.is_equal_approx(base),"leaving room restores original outdoor mix")
	check(not AudioServer.is_bus_effect_enabled(outdoor_index,0) and not AudioServer.is_bus_effect_enabled(foot_index,0),"outdoors bypasses processing again")
	check(AudioServer.get_bus_volume_db(0)==master_volume,"master volume remains unchanged")
	# Generated surface variants are finite, distinct, cached PCM, with no
	# extra audio players and no gameplay noise side effects.
	check(STEPS.natural_surface(true,true,"wood")=="water" and STEPS.natural_surface(false,true,"wood")=="wood","water and authored floor take precedence on natural ground")
	check(STEPS.natural_surface(false,true,"")=="gravel" and STEPS.natural_surface(false,false,"")=="dirt","path versus bare ground")
	check(STEPS.site_floor([{"id":9,"at":Vector3.ZERO}],8,Vector3(0,0.1,0))=="wood","residential floor is timber")
	check(STEPS.site_floor([{"id":11,"at":Vector3.ZERO}],8,Vector3(0,0.1,0))=="stone","fuel station concrete floor")
	check(STEPS.site_floor([{"id":6,"at":Vector3.ZERO}],8,Vector3.ZERO).is_empty(),"bare farm shed does not invent hard flooring")
	check(STEPS.site_floor([{"id":9,"at":Vector3.ZERO}],8,Vector3(0,3,0)).is_empty(),"upper floor does not inherit ground material")
	check(STEPS.posture_stride("crawl",true)<STEPS.posture_stride("crouch",false) and STEPS.posture_stride("crouch",false)<AMBIENT.stride(false),"shorter grounded contacts at low posture")
	check(STEPS.posture_volume("crawl",true)<STEPS.posture_volume("crouch",true) and STEPS.posture_volume("crouch",true)<STEPS.posture_volume("stand",false),"low posture is quieter even with sprint flag")
	check(STEPS.cached.size()==4*STEPS.VARIANTS,"fixed bank of synthesized surfaces")
	var unique_waveforms: Array[PackedByteArray]=[]
	for surface in STEPS.PROFILE:
		for index in range(STEPS.VARIANTS):
			var sample: AudioStreamWAV=STEPS.variant(surface,index)
			check(sample!=null and sample.get_length()>0.10 and sample.get_length()<0.26 and sample.mix_rate==STEPS.RATE,"valid short mono PCM for "+surface)
			check(sample==STEPS.variant(surface,index) and sample.data not in unique_waveforms,"distinct cached surface variation")
			check(sample.data.decode_s16(0)==0 and sample.data.size()<12000,"bounded PCM with soft onset")
			unique_waveforms.append(sample.data)
	var calls: Array[int]=[0]
	var surface_query:=func() -> String:
		calls[0]+=1
		return "metal"
	audio.update_steps(Vector3.ZERO,1,true,false,false,false,"stand",surface_query)
	audio.update_steps(Vector3(0.4,0,0),1,true,false,false,false,"stand",surface_query)
	check(calls[0]==0,"no contact lookup until actual stride")
	audio.update_steps(Vector3(1.2,0,0),1,true,false,false,false,"stand",surface_query)
	check(calls[0]==1 and audio.last_step_surface=="metal" and audio.step_player.stream in [STEPS.variant("metal",0),STEPS.variant("metal",1),STEPS.variant("metal",2)],"physical stride selects cached metal sample")
	audio.update_steps(Vector3(9,0,0),1,true,false,false,false,"stand",surface_query)
	audio.update_steps(Vector3(10.5,0,0),2,true,false,false,false,"stand",surface_query)
	audio.update_steps(Vector3(12,0,0),2,false,false,false,false,"stand",surface_query)
	audio.update_steps(Vector3(13.5,0,0),2,true,true,false,false,"stand",surface_query)
	check(calls[0]==1,"teleport, pose reset, air and vehicles never trigger steps")
	audio.update_steps(Vector3(13.5,0,0),2,true,false,true,false,"crawl",surface_query)
	audio.update_steps(Vector3(14.2,0,0),2,true,false,true,false,"crawl",surface_query)
	check(calls[0]==2 and audio.step_player.volume_db==STEPS.posture_volume("crawl",true)+STEPS.gain("metal"),"crawl uses quiet material-specific contacts")
	var second_audio=AMBIENT.new()
	root.add_child(second_audio)
	var second_bus: StringName=second_audio.outside_bus
	check(second_bus!=outdoor_bus and AudioServer.bus_count==original_bus_count+4,"independent controllers own distinct buses")
	audio.free()
	check(AudioServer.get_bus_index(outdoor_bus)==-1 and AudioServer.get_bus_index(foot_bus)==-1 and AudioServer.get_bus_index(second_bus)>0,"unloading removes only owned audio effects")
	second_audio.free()
	check(AudioServer.bus_count==original_bus_count,"repeated loads leave no bus leaks")
	# Integration: ensure the visual sky is driven by the same clock and weather.
	var world=load("res://game/main.tscn").instantiate()
	root.add_child(world)
	world.set_physics_process(false)
	world.map_seed=77
	world.graphics_quality=1
	world.make_daylight()
	check(world.daylight_sky is ShaderMaterial,"procedural sky shader bound")
	check(world.daylight_environment.sky.sky_material==world.daylight_sky,"sky material installed")
	for elapsed in [0.0,120.0,300.0,480.0,719.0]:
		world.daylight_elapsed=elapsed
		world.apply_daylight()
		var expected: Dictionary=WEATHER.sample(77,elapsed)
		var cycle: Dictionary=DAY_CYCLE.sample(elapsed)
		check(is_equal_approx(float(world.daylight_sky.get_shader_parameter("cloud_cover")),float(expected.cloud)),"clouds follow weather")
		check(is_equal_approx(world.daylight_environment.fog_density,maxf(0.0008,float(expected.fog))),"haze does not override dense weather")
		check(is_equal_approx(world.daylight_sun.light_energy,float(cycle.sun_energy)*(1.0-float(expected.cloud)*0.65)),"sun energy unchanged")
		var direction: Vector3=world.daylight_sky.get_shader_parameter("sun_direction")
		check(direction.is_equal_approx(world.daylight_sun.transform.basis.z.normalized()),"sun aligned with light")
	world.graphics_quality=0
	world.apply_daylight()
	check(not world.daylight_sun.shadow_enabled,"low preset keeps sun shadows disabled")
	var terrain_mat := ShaderMaterial.new()
	terrain_mat.shader=preload("res://game/terrain.gdshader")
	world.terrain_surface_material=terrain_mat
	world.make_shrub(Vector3(0,0,0),1.0)
	var shrub: MeshInstance3D=world.cosmetic_shrubs.back()
	world.apply_graphics()
	check(int(terrain_mat.get_shader_parameter("detail_level"))==0,"low terrain detail")
	check(int(world.daylight_sky.get_shader_parameter("detail_level"))==0,"low sky detail")
	check(shrub.visibility_range_end==GRAPHICS.SHRUB_RANGE[0],"low decorative shrub range")
	check(shrub.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"low disables shrub shadows")
	var shrub_transform: Transform3D=shrub.transform
	world.graphics_quality=2
	world.apply_graphics()
	check(int(terrain_mat.get_shader_parameter("detail_level"))==2,"high restores terrain detail")
	check(int(world.daylight_sky.get_shader_parameter("detail_level"))==2,"high restores sky detail")
	check(shrub.visibility_range_end==0.0,"high restores unrestricted shrub range")
	check(shrub.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_ON,"high restores shrub shadows")
	check(shrub.transform==shrub_transform,"quality does not alter shrub position or dimensions")
	check(is_equal_approx(world.daylight_sun.directional_shadow_max_distance,110.0),"high shadow distance")
	world.free()
	print("Weather and atmosphere failures: ",failures)
	quit(1 if failures else 0)
