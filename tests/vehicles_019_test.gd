extends SceneTree
const VEHICLES = preload("res://game/vehicle_survival.gd")
const FURNITURE = preload("res://game/furniture.gd")
const LOOT = preload("res://game/loot.gd")

func _initialize() -> void:
	assert(VEHICLES.capacity(2)==360)
	assert(VEHICLES.capacity(0)==120 and VEHICLES.capacity(1)==100)
	assert(is_equal_approx(VEHICLES.fuel_after(40.0,1.0,10.0),36.0))
	assert(VEHICLES.fuel_after(40.0,0.0,10.0)==40.0)
	assert(VEHICLES.fuel_after(1.0,-1.0,10.0)==0.0)
	var pack := {"alive":true,"fuel":2,"wood":500}
	assert(VEHICLES.refuel(pack,40.0)==65.0 and pack.fuel==1)
	assert(VEHICLES.refuel(pack,80.0)==80.0 and pack.fuel==1)
	assert(LOOT.contents(pack).fuel==1)
	var cargo := {}
	assert(FURNITURE.transfer(pack,cargo,"wood",500,true,360)==360)
	assert(FURNITURE.transfer(pack,cargo,"fuel",1,true,360)==0)
	assert(FURNITURE.transfer(pack,cargo,"wood",20,false,360)==20)
	assert(FURNITURE.transfer(pack,cargo,"fuel",1,true,360)==1)
	assert(FURNITURE.total(cargo)==341 and pack.fuel==0)
	assert(FURNITURE.total(cargo.duplicate(true))==341)
	for kind in range(3):
		var reward:=VEHICLES.salvage_reward(kind)
		assert(reward.glass==[4,3,5][kind] and reward.iron>0 and reward.copper>0 and reward.steel>0)
		assert(VEHICLES.salvage_reward(kind,3).iron==reward.iron+6)
		assert(LOOT.ground_contents(reward)==reward and LOOT.describe(reward).contains("vidro"))
	pack.glass=5
	assert(FURNITURE.transfer(pack,cargo,"glass",5,true,360)==5)
	assert(FURNITURE.clean_stock(cargo).glass==5)
	assert(FURNITURE.transfer(pack,cargo,"glass",5,false,360)==5 and pack.glass==5)
	print("Vehicle survival 0.19 checks passed")
	quit()
