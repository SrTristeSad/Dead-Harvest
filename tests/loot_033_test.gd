extends SceneTree
const LOOT = preload("res://game/loot.gd")
const RULES = preload("res://game/rules.gd")
var failures := 0
func check(ok: bool, label: String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL: ",label)
func _initialize() -> void:
	var rules := RULES.new()
	var a := rules.join("a")
	var b := rules.join("b")
	a.iron=13
	a.wood=22
	a.food=3
	a.ammo=99
	check(LOOT.extract_dead(a).is_empty(),"living inventory cannot be extracted")
	check(rules.hurt("a",100,"b"),"death")
	var items := LOOT.extract_dead(a)
	check(items=={"iron":13,"wood":22,"food":3},"only gathered resources")
	check(LOOT.extract_dead(a).is_empty(),"death extraction is idempotent")
	check(not LOOT.grant(a,items),"dead player cannot collect")
	var xp: int=b.xp
	var score: int=b.score
	check(LOOT.grant(b,items),"living player can collect")
	check(b.iron==13 and b.wood==22 and b.food==3,"exact grant")
	check(b.ammo==24 and b.xp==xp and b.score==score,"no ammo, XP or score from loot")
	check(LOOT.contents({"iron":-5,"legend_clip":40,"food":1})=={"food":1},"filter unsupported fields")
	check(not LOOT.grant(b,{}),"empty loot rejected")
	check(LOOT.describe(items)=="13 ferro | 22 madeira | 3 comida","description")
	print("Loot 0.33 failures: ",failures)
	quit(1 if failures else 0)
