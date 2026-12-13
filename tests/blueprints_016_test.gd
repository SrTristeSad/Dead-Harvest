extends SceneTree
const RULES = preload("res://game/rules.gd")
const BP = preload("res://game/blueprints.gd")
const LOOT = preload("res://game/loot.gd")

func _initialize() -> void:
	var rules=RULES.new()
	rules.survival_mode=true
	var p: Dictionary=rules.join("local")
	rules.gain(p,1000,0)
	p.tool_tier=3
	p.wood=100
	p.iron=100
	p.steel=100
	assert(BP.known(p,"pistol") and not BP.known(p,"rifle"))
	assert(rules.craft_gear("local","rifle",true).contains("Projeto"))
	assert(rules.craft_armor("local","steel_armor",true).contains("Projeto"))
	assert(p.wood==100 and p.iron==100 and p.steel==100)
	assert(BP.learn(p,BP.for_site(0,3))==["rifle"])
	assert(BP.learn(p,BP.for_site(0,3)).is_empty())
	assert(rules.craft_gear("local","rifle",false).contains("bancada"))
	assert(rules.craft_gear("local","rifle",true).ends_with("fabricada!"))
	assert(p.iron==70 and p.wood==90)
	assert(BP.for_site(1,2)==["heavy","steel_armor"])
	assert(BP.for_site(0,1)==BP.ORDER)
	assert(BP.for_site(3,3).is_empty())
	BP.learn(p,BP.for_site(1,2))
	assert(rules.craft_armor("local","steel_armor",true).contains("equipada"))
	var restored: Dictionary=bytes_to_var(var_to_bytes(p))
	assert(BP.known(restored,"heavy"))
	restored.alive=false
	LOOT.extract_dead(restored)
	assert(BP.known(restored,"rifle") and BP.known(restored,"steel_armor"))
	var old: Dictionary={"owned_weapons":["heavy"],"armor_tier":2}
	BP.migrate(old,[0],3)
	assert(old.blueprints.size()==3)
	BP.migrate(old,[0],3)
	assert(old.blueprints.size()==3)
	var fallback: Dictionary={"alive":true}
	BP.migrate(fallback,[],0)
	assert(fallback.blueprints.size()==3)
	print("Blueprints 0.16 checks passed")
	quit()
