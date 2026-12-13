extends SceneTree
const CARRY = preload("res://game/carry_slots.gd")
const CACHE = preload("res://game/carry_sync_cache.gd")
const CADENCE = preload("res://game/presentation_cadence.gd")
const RETICLE = preload("res://game/reticle.gd")
const INVENTORY = preload("res://game/inventory_view.gd")
var checks: int=0
var failures: int=0
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",label)
func _initialize() -> void:
	call_deferred("run")
func compare_sync(cache,p: Dictionary,label: String) -> void:
	var expected: Dictionary=p.duplicate(true)
	CARRY.sync(expected)
	cache.reconcile(p)
	check(p==expected,label)
func run() -> void:
	var cadence := CADENCE.new()
	var count: int=0
	for i in range(60):
		if cadence.due(1.0/60.0): count+=1
	check(count>=11 and count<=13,"one second at 60 physics ticks: 12 map redraws")
	var before: int=cadence.updates
	check(cadence.due(1.2) and cadence.updates==before+1,"no redraw burst after hitch")
	check(not cadence.due(0.001),"cadence retains fractional time")
	var p: Dictionary={"wood":12,"tools":[{"id":1,"kind":"axe","tier":0,"wear":0}],"owned_weapons":[]}
	var cache := CACHE.new()
	compare_sync(cache,p,"initial reconciliation")
	var initial_runs: int=cache.runs
	for i in range(120): cache.reconcile(p)
	check(cache.runs==initial_runs,"unchanged frames skip full reconciliation")
	p.wood+=5
	compare_sync(cache,p,"resource total changes detected")
	check(cache.runs==initial_runs+1,"resource change performs reconciliation")
	p.tools[0].wear=2
	compare_sync(cache,p,"in-place tool change detected")
	check(cache.runs==initial_runs+2,"deep tool snapshot")
	p.backpack=true
	p.backpack_tier=1
	compare_sync(cache,p,"backpack change reconciles capacity")
	check(p.carry_slots.size()==18,"new backpack slots")
	var key: String=""
	for slot in p.carry_slots:
		if slot.begins_with("stack:"): key=slot
	check(not key.is_empty(),"wood stack present")
	if not key.is_empty():
		p.carry_stacks[key].count=1
		compare_sync(cache,p,"in-place stack changes")
		check(int(p.carry_stacks[key].count)==17,"stack total restored")
	p.carry_slots[0]=""
	compare_sync(cache,p,"changed physical slot")
	p.carry_selected=99
	compare_sync(cache,p,"selected index clamped")
	p.armor_reserve={"1":5}
	compare_sync(cache,p,"reserved vest added")
	p.owned_weapons.append("pistol")
	compare_sync(cache,p,"new equipment")
	p.wood=0
	compare_sync(cache,p,"consumption clears stacks")
	var reticle := RETICLE.new()
	root.add_child(reticle)
	check(reticle.update_state(0,false,false,0),"initial crosshair draws")
	var redundant: int=0
	for i in range(120):
		if reticle.update_state(0,false,false,0): redundant+=1
	check(redundant==0,"stationary crosshair avoids redraw")
	check(reticle.update_state(0,false,false,0.5),"movement changes crosshair")
	check(reticle.update_state(1,false,false,0.5),"aim changes crosshair")
	check(reticle.update_state(1,true,false,0.5),"switch to tool dot")
	check(not reticle.update_state(0,true,false,0.0),"tool dot ignores unrelated changes")
	check(reticle.update_state(0,false,true,0),"driving hides crosshair")
	check(not reticle.update_state(1,false,true,1),"hidden crosshair ignores motion")
	check(reticle.update_state(0,false,false,0,0,true,0.25),"reload circle")
	check(reticle.update_state(0,false,false,0,0,true,0.5),"reload progress redraws")
	reticle.configure(Color.RED,1,1.2)
	check(reticle.update_state(0,false,false,0),"settings invalidate cache")
	check(not reticle.update_state(1,false,false,1,0.2),"dot-only ignores gap")
	reticle.free()
	var inventory := INVENTORY.new()
	check(inventory.style()==inventory.style(),"reuse normal style resource")
	check(inventory.style(true)==inventory.style(true),"reuse selected style resource")
	check(inventory.style()!=inventory.style(true),"distinct visual states")
	inventory.free()
	print("Presentation 0.74 checks: ",checks,"; failures: ",failures,"; map redraws/60 ticks: ",count,"; redundant stationary reticle redraws: ",redundant)
	quit(1 if failures else 0)
