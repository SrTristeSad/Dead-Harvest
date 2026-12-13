extends SceneTree
const HOMESTEAD=preload("res://game/homestead.gd")
const SURVIVAL=preload("res://game/survival.gd")
const RULES=preload("res://game/rules.gd")
class FakeWorld extends Node3D:
	var rules = RULES.new()
	var player := Node3D.new()
	func _ready() -> void:
		add_child(player)
		rules.join("local")
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var w := FakeWorld.new()
	root.add_child(w)
	var s= SURVIVAL.new()
	s.world=w
	w.add_child(s)
	var h= s.homestead
	var p: Dictionary=w.rules.players["local"]
	h.craft("rod")
	assert(not h.rod)
	p.wood=8
	p.iron=3
	h.craft("rod")
	assert(h.rod and p.wood==2 and p.iron==1)
	h.craft("rod")
	assert(p.wood==2 and p.iron==1)
	h.fish=2
	h.craft("cook_fish")
	assert(h.fish==2 and p.food==0)
	var camp := Node3D.new()
	w.add_child(camp)
	s.camps.append(camp)
	h.craft("cook_fish")
	assert(h.fish==1 and p.food==1)
	h.eggs=2
	h.chickens=1
	var saved: Dictionary=h.record()
	var restored=HOMESTEAD.new()
	restored.restore(saved)
	assert(restored.rod and restored.fish==1 and restored.eggs==2 and restored.chickens==1)
	w.free()
	print("Homestead 0.05: crafting and save checks passed")
	quit()
