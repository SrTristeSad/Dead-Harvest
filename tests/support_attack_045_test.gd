extends SceneTree
const RULES=preload("res://game/rules.gd")
const HANDS=preload("res://game/hand_slots.gd")

func _initialize() -> void:
	var rules=RULES.new()
	rules.survival_mode=true
	var p: Dictionary=rules.join("local")
	rules.ensure_tools("local")
	var axe: int=rules.add_tool("local","axe",1,3)
	var pick: int=rules.add_tool("local","pick",2,9)
	p.carry_slots=["item:%d" % axe,"item:%d" % pick]
	p.carry_selected=0
	p.backpack=false
	assert(rules.equip_tool("local",axe))
	assert(HANDS.support_tool_id(p)==pick)
	assert(rules.begin_support_tool("local"))
	assert(not rules.begin_support_tool("local"))
	assert(rules.tool_kind("local")=="pick" and rules.effective_tool_tier("local")==2)
	assert(not rules.tool_matches("local","wood") and rules.tool_matches("local","ore"))
	assert(not rules.gather_wood("local",1) and rules.gather_stone("local",1))
	assert(not rules.wear_tool("local"))
	assert(int(rules.find_tool("local",pick).wear)==10)
	assert(int(rules.find_tool("local",axe).wear)==3)
	assert(int(p.active_tool)==axe and int(p.tool_wear)==3 and int(p.carry_selected)==0)
	rules.end_support_tool("local")
	assert(rules.tool_kind("local")=="axe" and rules.tool_remaining("local")==87)
	assert(rules.tool_matches("local","wood") and not rules.tool_matches("local","ore"))
	p.carry_slots[0]="gun:pistol"
	assert(not rules.begin_support_tool("local"))
	p.carry_slots[0]=""
	assert(rules.begin_support_tool("local"))
	rules.find_tool("local",pick).wear=180
	assert(not rules.usable_tool("local"))
	rules.end_support_tool("local")
	p.carry_slots[0]="item:%d" % axe
	p.carry_slots[1]=""
	assert(not rules.begin_support_tool("local"))
	p.carry_slots[1]="item:%d" % pick
	p.alive=false
	assert(not rules.begin_support_tool("local"))
	assert(rules.support_tool_context.is_empty())
	print("Support attack 0.45 checks passed")
	quit()
