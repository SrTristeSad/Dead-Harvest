extends SceneTree
const LAYOUT = preload("res://game/map_layout.gd")
const COMBAT = preload("res://game/combat_zones.gd")
var failures := 0
func check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",description)
func _initialize() -> void:
	var a := LAYOUT.new()
	var b := LAYOUT.new()
	a.generate(42)
	b.generate(42)
	check(a.lots == b.lots,"same seed generates same terrain")
	b.generate(43)
	check(a.lots != b.lots,"different seed varies vegetation sectors")
	for seed_value in range(100):
		a.generate(seed_value)
		check(a.lots.size()==36,"sampling sector count")
		for lot in a.lots:
			check(lot.kind in ["forest","grove","meadow"],"natural terrain only")
			var r: Rect2=lot.rect
			check(r.size==Vector2(40,40),"valid sampling sector")
	check(COMBAT.pick_damage(0.0,1.8,60,false)==12,"body hit preserves damage")
	check(COMBAT.pick_damage(0.70,1.8,60,false)==60,"head hit kills full-health zombie")
	check(COMBAT.pick_damage(0.70,1.8,24,false)==24,"head hit kills wounded zombie")
	check(COMBAT.pick_damage(1.35,3.2,650,true)==12,"boss resistant to one-hit kill")
	check(COMBAT.pick_damage(-0.7,1.8,60,false)==12,"leg hit is normal damage")
	print("Map/combat failures: ",failures)
	quit(1 if failures else 0)
