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
	# An explicit empty graph distinguishes a new save from legacy auto-plumbing.
	assert(f.record()=={"pieces":[],"bed":-1,"water_links":[]})
	f.legacy_plumbing=true
	assert(f.record()=={"pieces":[],"bed":-1})
	f.legacy_plumbing=false
	var origin:=Vector3(1,0,0)
	var destination:=Vector3(4,0,0)
	f.pieces.append({"kind":"rain_collector","at":origin,"stock":{"water":7},"smelt_left":0.0,"smelt_output":0})
	f.pieces.append({"kind":"water_tank","at":destination,"stock":{"water":5},"smelt_left":0.0,"smelt_output":0,"pipe_source":origin,"pipe_open":false,"pipe_paid":true})
	var plumbing_save: Dictionary=f.record()
	assert(plumbing_save.water_links==[[origin,destination,false,true]])
	assert(preload("res://game/water_network.gd").valid_links(plumbing_save.water_links,plumbing_save.pieces))
	assert(plumbing_save.pieces[0][2].water==7 and plumbing_save.pieces[1][2].water==5)
	f.pieces[1].erase("pipe_source")
	assert(f.record().water_links.is_empty())
	f.pieces.clear()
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
	var torch=preload("res://game/torch_light.gd")
	var fuel: Dictionary={"alive":true,"wood":5,"carry_slots":[],"backpack":true}
	var device: Dictionary={"kind":"torch","enabled":false,"fuel_left":0.0}
	assert(torch.interact(fuel,device).contains("acesa") and torch.burning(device))
	assert(fuel.wood==4 and device.fuel_left==120.0)
	torch.advance(device,30.0)
	assert(device.fuel_left==90.0)
	assert(torch.interact(fuel,device).contains("apagada") and not torch.burning(device))
	torch.advance(device,100.0)
	assert(device.fuel_left==90.0 and fuel.wood==4)
	assert(torch.interact(fuel,device,true).contains("abastecida"))
	assert(torch.interact(fuel,device,true).contains("abastecida"))
	assert(device.fuel_left==330.0 and fuel.wood==2 and not torch.burning(device))
	assert(not torch.refuel(fuel,device) and fuel.wood==2)
	assert(torch.interact(fuel,device).contains("acesa") and fuel.wood==2)
	torch.advance(device,331.0)
	assert(device.fuel_left==0.0 and not device.enabled and not torch.burning(device))
	assert(not torch.refuel({"alive":true,"wood":0},device))
	assert(FURNITURE.recipe_cost("torch")=={"wood":3,"stone":2})
	var torch_pack: Dictionary={"alive":true,"wood":3,"stone":2,"backpack":true,"carry_slots":[]}
	assert(FURNITURE.craft_item(torch_pack,"torch").contains("inventário"))
	assert(torch_pack.furniture_torch==1 and torch_pack.wood==0 and torch_pack.stone==0)
	var torch_model:=Node3D.new()
	art.attach(torch_model,"torch")
	assert(is_instance_valid(torch_model.get_node_or_null("OriginalFurniture")))
	assert(torch_model.find_children("*","OmniLight3D",true,false).is_empty())
	torch_model.free()
	assert(preload("res://game/loot.gd").ground_contents({"furniture_torch":1})=={"furniture_torch":1})
	print("Furniture: original models, ghost bounds, portable items, shelf capacity and torch fuel")
	quit()
