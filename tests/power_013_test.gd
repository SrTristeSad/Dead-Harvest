extends SceneTree
const RULES=preload("res://game/rules.gd")
const POWER=preload("res://game/power.gd")
const LOOT=preload("res://game/loot.gd")
const FURNITURE=preload("res://game/furniture.gd")

func _initialize() -> void:
	var rules=RULES.new()
	rules.survival_mode=true
	var p: Dictionary=rules.join("local")
	assert(not rules.mine_copper("local",5))
	rules.add_tool("local","pick",1)
	assert(rules.mine_copper("local",5) and p.raw_copper==5)
	p.coal=2
	var station: Dictionary={}
	assert(rules.start_smelting("local",station,"copper","coal"))
	assert(p.coal==1 and p.raw_copper==0 and station.smelt_left==12.0)
	assert(not rules.collect_smelting("local",station))
	station.smelt_left=0.0
	assert(rules.collect_smelting("local",station) and p.copper==5)
	assert(not rules.collect_smelting("local",station))
	assert(not POWER.pay_device(p,"generator") and p.copper==5)
	p.copper=10
	p.iron=15
	p.steel=3
	assert(POWER.pay_device(p,"generator"))
	assert(POWER.pay_device(p,"lamp"))
	assert(p.copper==0 and p.iron==0 and p.steel==0)
	var generator: Dictionary={"kind":"generator","at":Vector3.ZERO,"fuel_left":0.0}
	var lamp: Dictionary={"kind":"lamp","at":Vector3(12,0,0),"enabled":true}
	var devices: Array=[generator,lamp]
	assert(not POWER.is_powered(lamp,devices))
	assert(POWER.refuel(p,generator) and p.coal==0)
	assert(POWER.is_powered(lamp,devices))
	lamp.at=Vector3(16,0,0)
	assert(not POWER.is_powered(lamp,devices))
	lamp.at=Vector3(12,0,0)
	lamp.enabled=false
	assert(not POWER.is_powered(lamp,devices))
	lamp.enabled=true
	POWER.advance(devices,120.0)
	assert(not POWER.is_powered(lamp,devices) and generator.fuel_left==0.0)
	p.copper=2
	var stock: Dictionary={}
	assert(FURNITURE.transfer(p,stock,"copper",1,true)==1)
	assert(LOOT.contents(p).copper==1 and rules.snapshot("local").copper==1)
	print("Power 0.13 checks passed")
	quit()
