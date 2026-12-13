extends SceneTree
const FURNITURE=preload("res://game/furniture.gd")

func _initialize() -> void:
	var pack := {"alive":true,"wood":300,"food":8}
	var stock := {}
	assert(FURNITURE.transfer(pack,stock,"wood",999,true)==240)
	assert(FURNITURE.total(stock)==240 and pack.wood==60)
	assert(FURNITURE.transfer(pack,stock,"food",5,true)==0)
	assert(FURNITURE.transfer(pack,stock,"wood",5,false)==5)
	assert(FURNITURE.transfer(pack,stock,"food",8,true)==5)
	assert(pack.food==3 and FURNITURE.total(stock)==240)
	assert(FURNITURE.transfer(pack,stock,"xp",1,true)==0)
	assert(FURNITURE.transfer(pack,stock,"wood",0,true)==0)
	pack.alive=false
	assert(FURNITURE.transfer(pack,stock,"wood",5,false)==0)
	var f=FURNITURE.new()
	assert(f.record()=={"pieces":[],"bed":-1})
	assert(f.respawn(Vector3(0,1,0))==Vector3(0,1,0))
	print("Furniture 0.08: storage capacity, conservation, invalid actions and spawn fallback")
	quit()
