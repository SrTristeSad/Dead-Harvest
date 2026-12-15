extends SceneTree
const F = preload("res://game/furniture.gd")
const VIEW = preload("res://game/storage_view.gd")
const CARRY = preload("res://game/carry_slots.gd")
const RULES = preload("res://game/rules.gd")
const VEHICLES = preload("res://game/vehicle_survival.gd")
const FX=preload("res://game/storage_transfer_fx.gd")
var checks: int=0
var failures: int=0
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",label)
func _initialize() -> void:
	var stock: Dictionary={"wood":70,"steel":6,"food":4,"ammo":8,"seed_carrot":5,"equipment":[{"kind":"pick","tier":2,"wear":42},{"kind":"axe","tier":1,"wear":10}]}
	var original: Dictionary=stock.duplicate(true)
	var cards: Array[Dictionary]=F.stock_cards(stock)
	var metal: Array[Dictionary]=VIEW.filter_cards(cards,F.LABELS,1,"AÇO")
	check(metal.size()==1 and metal[0].key=="steel","accent independent search")
	check(VIEW.filter_cards(cards,F.LABELS,2,"aco").is_empty(),"category and search combined")
	check(VIEW.resource_keys(VIEW.filter_cards(cards,F.LABELS,1,""))==["wood","steel"],"deduplicate stacks in resource filter")
	check(VIEW.filter_cards(cards,F.LABELS,3,"cenoura").size()==1,"farm filter")
	var gear: Array[Dictionary]=VIEW.filter_cards(cards,F.LABELS,5,"",2)
	check(gear.size()==2 and gear[0].index==1 and gear[1].index==0,"sort retains equipment identities")
	check(VIEW.resource_keys(gear).is_empty(),"equipment excluded from bulk")
	var sorted: Array[Dictionary]=VIEW.filter_cards(cards,F.LABELS,0,"",1)
	check(int(sorted[0].count)==32,"largest stacks first")
	check(stock==original,"view never mutates stock")
	check(F.card_amount(12,3,5)==5 and F.card_amount(12,3,99)==12 and F.card_amount(0,3,5)==0,"exact amount bounded by stack")
	var rules := RULES.new()
	rules.survival_mode=true
	var p: Dictionary=rules.join("local")
	rules.ensure_tools("local")
	p.tools=[p.tools[0]]
	p.backpack=true
	p.wood=50
	p.food=7
	p.ammo=12
	p.owned_weapons=["pistol"]
	p.weapon="pistol"
	p.clip=5
	CARRY.sync(p)
	var gear_before: Array=p.tools.duplicate(true)
	var keys: Array[String]=["wood","food","ammo"]
	var cargo: Dictionary={"stone":90}
	var result: Dictionary=F.transfer_resources(p,cargo,keys,true,VEHICLES.capacity(1))
	check(result.moved==10 and result.remaining==59 and F.total(cargo)==100,"vehicle capacity limits bulk deposit")
	check(p.wood+cargo.get("wood",0)==50 and p.food+cargo.get("food",0)==7 and p.ammo+cargo.get("ammo",0)==12,"resource conservation")
	check(p.tools==gear_before and p.clip==5 and p.owned_weapons==["pistol"],"equipment and loaded magazine preserved")
	var full_before: Dictionary=cargo.duplicate(true)
	check(F.transfer_resources(p,cargo,keys,true,100).moved==0 and cargo==full_before,"full container unchanged")
	cargo={}
	result=F.transfer_resources(p,cargo,keys,true)
	check(result.moved==59 and p.wood==0 and p.food==0 and p.ammo==0,"all resources deposited")
	var only_food: Array[String]=["food"]
	result=F.transfer_resources(p,cargo,only_food,false)
	check(result.moved==7 and cargo.food==0 and cargo.wood==40 and cargo.ammo==12,"filtered withdrawal only chosen resource")
	var two: Dictionary={"alive":true,"tools":[{"id":1,"kind":"axe","tier":0,"wear":0}],"owned_weapons":[],"backpack":false,"wood":0}
	CARRY.sync(two)
	var large: Dictionary={"wood":100,"food":10}
	result=F.transfer_resources(two,large,["wood","food"],false)
	check(result.moved==32 and result.remaining==78 and two.wood==32 and large.wood==68 and large.food==10,"physical hand capacity respected")
	check(two.carry_slots.size()==2 and two.resource_overflow.is_empty(),"no new overflow")
	var overflow: Dictionary={"alive":true,"backpack":false,"tools":[],"owned_weapons":[],"wood":100}
	CARRY.sync(overflow)
	check(int(overflow.resource_overflow.wood)==36,"legacy overflow fixture")
	var dest: Dictionary={}
	result=F.transfer_resources(overflow,dest,["wood"],true)
	check(result.moved==100 and dest.wood==100 and overflow.wood==0,"legacy reserve included in bulk")
	overflow.alive=false
	check(F.transfer_resources(overflow,dest,["wood"],false).moved==0 and dest.wood==100,"dead player rejected")
	# The direction, arc and quantity are purely presentational. Rapid
	# transactions cannot create an unbounded visual queue.
	var start:=Vector2(150,200)
	var finish:=Vector2(700,200)
	var first: Dictionary=FX.sample(start,finish,0.0)
	var middle: Dictionary=FX.sample(start,finish,0.5)
	var last: Dictionary=FX.sample(start,finish,1.0)
	check(first.at==start and last.at==finish and first.alpha==1.0 and last.alpha==0.0,"animation starts and ends at correct pane")
	check(is_equal_approx(middle.at.x,425.0) and middle.at.y<200.0,"smooth curved flight")
	check(FX.sample(finish,start,0.5).at.is_equal_approx(middle.at),"withdrawal reverses trajectory")
	check(FX.sample(start,finish,0.85).arrival>0.0,"destination pulses near arrival")
	var fx:=FX.new()
	check(not fx.show_transfer(true,0,"wood",start,finish,"no transfer") and fx.flights.is_empty(),"failed transfer cannot animate")
	for i in range(10):
		check(fx.show_transfer(i%2==0,i+1,"wood",start,finish,"resource"),"positive receipt accepted")
	check(fx.flights.size()==FX.MAX_FLIGHTS and fx.total_receipts==10 and fx.last_receipt.count==10,"rapid receipts use bounded flight buffer")
	check(fx.flights.back().texture==fx.ITEMS.texture("wood"),"animation uses cached original inventory texture")
	fx.advance(FX.DURATION*0.5)
	check(fx.flights.size()==FX.MAX_FLIGHTS and is_equal_approx(float(fx.flights[0].elapsed),FX.DURATION*0.5),"effects advance independently")
	fx.advance(FX.DURATION)
	check(fx.flights.is_empty() and not fx.is_processing(),"finished effects stop processing")
	fx.show_transfer(false,1,"eat",finish,start,"food")
	fx.clear()
	check(fx.flights.is_empty() and fx.last_receipt.is_empty() and not fx.is_processing(),"closing session removes every transient receipt")
	fx.free()
	print("Storage organization 0.79 checks: ",checks,"; failures: ",failures)
	quit(1 if failures else 0)
