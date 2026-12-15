extends SceneTree
const MED=preload("res://game/medical.gd")
const ILLNESS=preload("res://game/illness.gd")
const CARRY=preload("res://game/carry_slots.gd")
const PROP=preload("res://game/held_resource.gd")
const LOOT=preload("res://game/loot.gd")
const MOTION=preload("res://game/consumption_motion.gd")
const SITES=preload("res://game/settlement.gd")

func select_kind(p: Dictionary,kind: String) -> void:
	for i in range(p.carry_slots.size()):
		if CARRY.stack(p,str(p.carry_slots[i])).get("kind","")==kind:
			CARRY.swap(p,0,i)
			p.carry_selected=0
			return

func _initialize() -> void:
	var p: Dictionary={"alive":true,"hp":25,"bandage":2,"medkit":1,"cloth":4,"backpack":true,"carry_slots":[]}
	CARRY.sync(p)
	select_kind(p,"bandage")
	var selected: String=MED.selected_key(p)
	assert(not selected.is_empty())
	assert(MED.complete(p,"wrong","bandage",100)==0 and p.hp==25 and p.bandage==2)
	assert(MED.complete(p,selected,"medkit",100)==0 and p.medkit==1)
	assert(MED.complete(p,selected,"bandage",100)==18 and p.hp==43 and p.bandage==1)
	select_kind(p,"medkit")
	assert(MED.complete(p,MED.selected_key(p),"medkit",60)==17 and p.hp==60 and p.medkit==0)
	select_kind(p,"bandage")
	assert(MED.complete(p,MED.selected_key(p),"bandage",60)==0 and p.bandage==1)
	assert(MED.craft_bandage(p).contains("inventário") and p.cloth==2 and p.bandage==2)
	MED.WOUNDS.add_contact(p,16)
	assert(MED.can_use(p,MED.selected_key(p),"bandage",60))
	assert(MED.complete(p,MED.selected_key(p),"bandage",60)==0 and p.bandage==1 and MED.WOUNDS.severity(p)==1)
	assert(MED.complete(p,MED.selected_key(p),"bandage",60)==0 and p.bandage==0 and MED.WOUNDS.severity(p)==0)
	var full: Dictionary={"alive":true,"hp":10,"cloth":16,"wood":32,"backpack":false,"carry_slots":[]}
	CARRY.sync(full)
	assert(MED.craft_bandage(full,func(_payload: Dictionary): return false).contains("Sem espaço"))
	assert(full.cloth==16)
	var dropped: Array[Dictionary]=[]
	assert(MED.craft_bandage(full,func(payload: Dictionary):
		dropped.append(payload)
		return true).contains("chão"))
	assert(full.cloth==14 and dropped==[{"bandage":1}])
	assert(LOOT.ground_contents({"bandage":2,"medkit":1,"cloth":3})=={"bandage":2,"medkit":1,"cloth":3})
	for kind in ["bandage","medkit"]:
		var prop:=PROP.new()
		prop.configure(kind)
		assert(prop.get_child_count()>0)
		for child in prop.get_children():
			assert(child is MeshInstance3D and child.has_meta("source_model"))
		assert(prop.find_children("*","CollisionShape3D",true,false).is_empty())
		prop.free()
	var kit_pack: Dictionary={"alive":true,"hp":25,"bandage":3,"cloth":2,"iron":1,"backpack":true,"carry_slots":[]}
	CARRY.sync(kit_pack)
	var kit_before: Dictionary=kit_pack.duplicate(true)
	assert(MED.craft_medkit(kit_pack).contains("bancada") and kit_pack==kit_before)
	assert(MED.craft_medkit(kit_pack,true).contains("inventário"))
	assert(kit_pack.medkit==1 and kit_pack.bandage==0 and kit_pack.cloth==0 and kit_pack.iron==0)
	assert(MED.craft_medkit(kit_pack,true).contains("insuficientes"))
	var clinic: Array[Dictionary]=SITES.cache_plan(3)
	assert(clinic.size()==3 and clinic[1].kind=="medical" and clinic[1].loot.medkit==1 and clinic[1].loot.bandage==3)
	assert(clinic[2].kind=="food" and clinic[2].loot=={"food":6})
	for id in [9,10,12]:
		var caches: Array[Dictionary]=SITES.cache_plan(id)
		assert(caches.size()==3 and caches[1].kind=="medical" and caches[1].has("fixture"))
		assert(caches[1].loot.bandage==(2 if id==10 else 1))
		assert(not caches[0].loot.has("bandage") and not caches[0].loot.has("medkit"))
		assert(int(caches[1].loot.get("medkit",0))==(1 if id==12 else 0))
		assert(caches[2].kind=="food" and caches[2].loot.food==SITES.reward_for(id).food)
	assert(MOTION.medical_sample(0.0).position==MOTION.REST and MOTION.medical_sample(1.0).position==MOTION.REST)
	assert(MOTION.medical_sample(0.5).position.y<MOTION.MOUTH.y)
	for kind in ["bandage","medkit"]:
		assert(MOTION.medical_sample(0.0,kind).position==MOTION.REST)
		assert(MOTION.medical_sample(1.0,kind).position==MOTION.REST)
		assert(MOTION.medical_sample(0.0,kind).left_offset==Vector3.ZERO)
		assert(MOTION.medical_sample(1.0,kind).left_offset==Vector3.ZERO)
		for i in range(101):
			var pose: Dictionary=MOTION.medical_sample(float(i)/100.0,kind)
			assert(pose.position.is_finite() and pose.rotation.is_finite() and pose.left_offset.is_finite())
	assert(MOTION.medical_sample(0.5,"bandage").rotation!=MOTION.medical_sample(0.5,"medkit").rotation)
	var sick: Dictionary={"alive":true}
	assert(not ILLNESS.expose(sick,"water",0.25))
	assert(ILLNESS.expose(sick,"water",0.24))
	assert(ILLNESS.expose(sick,"food",0.49))
	assert(ILLNESS.valid(sick.illness))
	assert(ILLNESS.advance(sick,10.0).is_equal_approx(Vector2(1.8,3.6)))
	assert(sick.illness.water==50.0 and sick.illness.food==65.0)
	assert(ILLNESS.advance(sick,100.0).is_equal_approx(Vector2(11.7,19.8)))
	assert(not sick.has(ILLNESS.KEY))
	assert(not ILLNESS.valid({"food":999.0}))
	var water_pack: Dictionary={"alive":true,"water":2,"backpack":true,"carry_slots":[]}
	CARRY.sync(water_pack)
	var water_before: Dictionary=water_pack.duplicate(true)
	assert(ILLNESS.purify_water(water_pack,false).contains("fogueira") and water_pack==water_before)
	assert(ILLNESS.purify_water(water_pack,true).contains("inventário"))
	assert(water_pack.water==1 and water_pack.clean_water==1)
	assert(LOOT.ground_contents({"water":1,"clean_water":1})=={"water":1,"clean_water":1})
	assert(ILLNESS.purify_water(water_pack,true).contains("inventário"))
	assert(water_pack.water==0 and water_pack.clean_water==2)
	assert(ILLNESS.purify_water(water_pack,true).contains("Sem água"))
	var station=preload("res://game/water_station.gd")
	var supply: Dictionary={"alive":true,"water":8,"coal":2,"cloth":2,"wood":2,"backpack":true,"carry_slots":[]}
	CARRY.sync(supply)
	var machine: Dictionary={"stock":{},"smelt_left":0.0,"smelt_output":0}
	assert(station.start(supply,machine).contains("Filtrando"))
	assert(supply.water==4 and supply.coal==1 and supply.cloth==1 and supply.wood==1)
	assert(station.start(supply,machine).contains("andamento") and supply.water==4)
	assert(not station.advance(machine,15.0) and machine.stock.is_empty())
	assert(station.advance(machine,1.0) and machine.stock.clean_water==4)
	assert(not station.advance(machine,100.0) and machine.stock.clean_water==4)
	machine.stock.clean_water=24
	assert(station.start(supply,machine).contains("Retire") and supply.water==4)
	assert(station.valid_saved(["water_station",Vector3.ZERO,{"clean_water":20},8.0,4,"iron",0.0,true,0]))
	assert(not station.valid_saved(["water_station",Vector3.ZERO,{"clean_water":24},8.0,4,"iron",0.0,true,0]))
	var network=preload("res://game/water_network.gd")
	var collector: Dictionary={"kind":"rain_collector","at":Vector3.ZERO,"stock":{"water":8}}
	var sprinkler: Dictionary={"kind":"sprinkler","at":Vector3(3,0,0),"stock":{},"smelt_left":0.0,"enabled":true}
	var other: Dictionary={"kind":"rain_collector","at":Vector3(12,0,0),"stock":{"water":5}}
	assert(network.nearest_source(sprinkler,[other,collector])==collector)
	assert(network.nearest_source(sprinkler,[collector],func(_a,_b): return false).is_empty())
	assert(network.transfer_one(collector,sprinkler) and collector.stock.water==7 and sprinkler.stock.water==1)
	var generator: Dictionary={"kind":"generator","at":Vector3.ZERO,"fuel_left":100.0}
	network.advance_sprinklers([sprinkler],10.0)
	assert(sprinkler.stock.water==1 and network.irrigation_bonus(Vector3.ZERO,[sprinkler])==0.0)
	network.advance_sprinklers([generator,sprinkler],10.0)
	assert(sprinkler.stock.water==0 and sprinkler.smelt_left==10.0)
	assert(network.irrigation_bonus(Vector3.ZERO,[sprinkler])==5.0)
	network.advance_sprinklers([generator,sprinkler],30.0)
	assert(sprinkler.smelt_left==0.0 and network.irrigation_bonus(Vector3.ZERO,[sprinkler])==5.0)
	network.advance_sprinklers([generator,sprinkler],1.0)
	assert(network.irrigation_bonus(Vector3.ZERO,[sprinkler])==0.0)
	var linked_station: Dictionary={"kind":"water_station","at":Vector3(2,0,0),"stock":{"water":4},"smelt_left":0.0,"smelt_output":0}
	var fuel_pack: Dictionary={"alive":true,"coal":1,"cloth":1,"wood":1,"backpack":true,"carry_slots":[]}
	CARRY.sync(fuel_pack)
	assert(station.start(fuel_pack,linked_station).contains("Filtrando") and linked_station.stock.water==0)
	assert(station.advance(linked_station,16.0) and linked_station.stock.clean_water==4)
	var pipe_pack: Dictionary={"alive":true,"iron":2,"copper":1,"backpack":true,"carry_slots":[]}
	CARRY.sync(pipe_pack)
	assert(network.craft_kit(pipe_pack).contains("inventário") and pipe_pack.pipe_kit==1)
	var tank: Dictionary={"kind":"water_tank","at":Vector3(4,0,0),"stock":{}}
	assert(network.connect_pipe(pipe_pack,collector,tank,func(_a,_b): return false).contains("obstáculo") and pipe_pack.pipe_kit==1)
	assert(network.connect_pipe(pipe_pack,collector,tank).contains("instalada") and pipe_pack.pipe_kit==0)
	assert(network.transfer_one(collector,tank) and tank.stock.water==1)
	tank.pipe_open=false
	assert(not network.transfer_one(collector,tank) and tank.stock.water==1)
	assert(network.transfer_one(tank,sprinkler) and tank.stock.water==0)
	assert(not network.can_connect(tank,{"kind":"water_tank","at":Vector3(5,0,0)}))
	assert(network.valid_links([[Vector3.ZERO,tank.at,false,true]],[["rain_collector",Vector3.ZERO],["water_tank",tank.at]]))
	assert(not network.valid_links([[tank.at,Vector3.ZERO,true,true]],[["rain_collector",Vector3.ZERO],["water_tank",tank.at]]))
	assert(network.disconnect_pipe(pipe_pack,tank) and pipe_pack.pipe_kit==1)
	assert(not network.disconnect_pipe(pipe_pack,tank) and pipe_pack.pipe_kit==1)
	print("Medical supplies: physical stacks, exact healing, capacity, original assets, finite site rewards")
	quit()
