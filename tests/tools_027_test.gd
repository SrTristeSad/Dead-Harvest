extends SceneTree
const RULES = preload("res://game/rules.gd")
const HOTBAR = preload("res://game/hotbar.gd")
func _initialize() -> void:
	var rules = RULES.new()
	rules.survival_mode=true
	var p: Dictionary=rules.join("local")
	rules.ensure_tools("local")
	assert(rules.tool_items("local").size()==2)
	assert(rules.tool_kind("local")=="axe")
	assert(rules.gather_wood("local",1) and not rules.gather_stone("local"))
	assert(rules.equip_tool("local",2))
	assert(not rules.gather_wood("local") and rules.gather_stone("local",1))
	p.wood=40
	p.stone=40
	assert(rules.craft_gear("local","stone_tool",false).contains("fabricada"))
	var first: int=int(p.active_tool)
	assert(rules.craft_gear("local","stone_tool",false).contains("fabricada"))
	var second: int=int(p.active_tool)
	assert(first!=second and rules.tool_items("local").size()==4 and p.wood==32 and p.stone==24)
	assert(rules.equip_tool("local",first))
	rules.wear_tool("local")
	assert(rules.tool_remaining("local")==89 and int(rules.find_tool("local",second).wear)==0)
	for i in range(89): rules.wear_tool("local")
	assert(not rules.usable_tool("local") and not rules.mine_raw("local",2))
	assert(rules.equip_tool("local",second) and rules.tool_remaining("local")==90)
	assert(rules.mine_raw("local",2))
	assert(rules.equip_tool("local",first))
	assert(rules.repair_tool("local",true).contains("reparada") and rules.tool_remaining("local")==90)
	var layout := HOTBAR.assign(HOTBAR.normalize(HOTBAR.DEFAULTS),0,"item:%d" % first)
	layout=HOTBAR.assign(layout,1,"item:%d" % second)
	assert(layout[0]!=layout[1] and HOTBAR.normalize(layout)==layout)
	p.item_hotbar=layout
	var saved: Dictionary=p.duplicate(true)
	rules.players["local"]=saved
	assert(rules.tool_items("local").size()==4 and saved.item_hotbar==layout)
	var old: Dictionary=rules.join("legacy")
	old.tool_tier=2
	old.tool_wear=10
	rules.ensure_tools("legacy")
	assert(rules.tool_items("legacy").size()==4 and rules.tool_remaining("legacy")==170 and rules.tool_tier("legacy")==2)
	print("tools_027 checks passed")
	quit()
