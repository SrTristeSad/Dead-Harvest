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
	var art=preload("res://game/furniture_art.gd")
	for kind in FURNITURE.DECOR_COSTS:
		var record: Dictionary=art.original_record(kind)
		assert(not record.is_empty() and not record.meshes.is_empty())
		var size: Vector3=record.size
		var envelope: Vector3=art.SIZES[kind]
		assert(size.is_finite() and size.x>0.2 and size.y>0.2 and size.z>0.2)
		assert(size.x<=envelope.x+0.001 and size.y<=envelope.y+0.001 and size.z<=envelope.z+0.001)
		var host:=Node3D.new()
		var ghost:=StandardMaterial3D.new()
		art.attach(host,kind,1.0,Vector3.ZERO,ghost)
		var model: Node3D=host.get_node("OriginalFurniture")
		assert(model.get_meta("source_model")==art.ORIGINALS[kind])
		assert(host.find_children("*","CollisionShape3D",true,false).is_empty())
		for mesh in host.find_children("*","MeshInstance3D",true,false): assert(mesh.material_override==ghost)
		host.free()
		var materials: Dictionary=FURNITURE.recipe_cost(kind)
		var supplies: Dictionary={"alive":true,"carry_slots":[],"backpack":true}
		for key in materials: supplies[key]=materials[key]
		assert(FURNITURE.craft_item(supplies,kind).contains("inventário"))
		assert(int(supplies.get("furniture_"+kind,0))==1)
		assert(preload("res://game/loot.gd").ground_contents({"furniture_"+kind:1})=={"furniture_"+kind:1})
	assert(FURNITURE.storage_capacity("shelf")==120 and FURNITURE.storage_capacity("chest")==240)
	assert(FURNITURE.is_storage_kind("shelf") and not FURNITURE.is_storage_kind("chair"))
	var shelf_pack: Dictionary={"alive":true,"wood":200}
	var shelf_stock: Dictionary={}
	assert(FURNITURE.transfer(shelf_pack,shelf_stock,"wood",200,true,FURNITURE.storage_capacity("shelf"))==120)
	assert(FURNITURE.total(shelf_stock)==120 and shelf_pack.wood==80)
	print("Furniture: original models, ghost bounds, portable items and shelf capacity")
	quit()
