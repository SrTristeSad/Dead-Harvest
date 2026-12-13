extends SceneTree
const FURNITURE = preload("res://game/furniture.gd")
const CARRY = preload("res://game/carry_slots.gd")

func _initialize() -> void:
	var pack: Dictionary={"alive":true,"backpack":true,"wood":50,"tools":[],"owned_weapons":[]}
	CARRY.sync(pack)
	var cards: Array[Dictionary]=FURNITURE.player_cards(pack)
	assert(cards.size()==18)
	assert(cards[0].key=="wood" and cards[0].count==32)
	assert(cards[1].key=="wood" and cards[1].count==18)
	var stock: Dictionary={}
	assert(FURNITURE.deposit_slot(pack,stock,0,12)==12)
	assert(pack.wood==38 and stock.wood==12)
	cards=FURNITURE.player_cards(pack)
	assert(cards[0].count==20 and cards[1].count==18)
	assert(FURNITURE.deposit_slot(pack,stock,1,50,20)==8)
	assert(pack.wood==30 and stock.wood==20)
	assert(FURNITURE.deposit_slot(pack,stock,0,1,20)==0)
	assert(FURNITURE.transfer(pack,stock,"wood",20,false)==20)
	assert(pack.wood==50 and stock.wood==0)
	stock={"wood":70,"eggs":17,"equipment":[{"kind":"pick","tier":2,"wear":57}]}
	var view: Array[Dictionary]=FURNITURE.stock_cards(stock)
	assert(view.size()==6)
	assert(view[0].count==32 and view[1].count==32 and view[2].count==6)
	assert(view.back().kind=="equipment" and view.back().item.wear==57)
	assert(FURNITURE.total(stock)==88)
	var huge: Array[Dictionary]=FURNITURE.stock_cards({"wood":1000000})
	assert(huge.size()==25 and huge.back().kind=="reserve")
	var count: int=0
	for card in huge: count+=int(card.count)
	assert(count==1000000)
	assert(FURNITURE.card_amount(17,0)==1)
	assert(FURNITURE.card_amount(17,1)==9)
	assert(FURNITURE.card_amount(17,2)==17)
	assert(FURNITURE.card_amount(1,1)==1)
	print("storage_grid_034 checks passed")
	quit()
