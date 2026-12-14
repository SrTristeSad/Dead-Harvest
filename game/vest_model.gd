extends Node3D
## Cosmetic modern torso protection. Origin at the bottom, front faces +Z.
## Shared by the inventory preview and dropped equipment; no gameplay state.
var tier: int = 0
var wear: int = 0
const PROTECTION = preload("res://game/protection.gd")

func block(at: Vector3, size: Vector3, tint: Color, roll: float=0.0) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size=size
	instance.mesh=shape
	var material := StandardMaterial3D.new()
	material.albedo_color=tint
	material.roughness=0.9
	instance.material_override=material
	add_child(instance)
	instance.position=at
	instance.rotation.z=roll
	return instance

func configure(new_tier: int, new_wear: int=0) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	tier=clampi(new_tier,0,2)
	wear=clampi(new_wear,0,int(PROTECTION.LIFE[tier]))
	if tier==0: return
	var tactical: bool=tier==2
	var fabric := Color("46534b") if tactical else Color("827351")
	var trim := Color("303b35") if tactical else Color("514b3b")
	var plate := Color("626f64") if tactical else Color("8b9188")
	var strap := Color("6b7864") if tactical else Color("b19a6c")
	var wear_fraction: float=float(wear)/float(PROTECTION.LIFE[tier])
	fabric=fabric.darkened(wear_fraction*0.24)
	plate=plate.darkened(wear_fraction*0.20)
	# Separate front/back panels, open armholes and neckline.
	for side in [-1.0,1.0]:
		block(Vector3(0,0.235,side*0.105),Vector3(0.43,0.43,0.075),fabric)
		block(Vector3(0,0.055,side*0.145),Vector3(0.40,0.05,0.018),trim)
		for x in [-1.0,1.0]:
			block(Vector3(x*0.155,0.46,side*0.09),Vector3(0.105,0.19,0.065),fabric,x*0.18)
	for x in [-1.0,1.0]:
		block(Vector3(x*0.155,0.55,0),Vector3(0.105,0.06,0.23),strap)
		block(Vector3(x*0.205,0.16,0),Vector3(0.05,0.13,0.24),trim)
		block(Vector3(x*0.205,0.16,0.145),Vector3(0.055,0.055,0.026),strap)
	for side in [-1.0,1.0]:
		# Sewn panel borders and shoulder adjustment buckles.
		for x in [-0.195,0.195]:
			block(Vector3(x,0.235,side*0.146),Vector3(0.022,0.35,0.012),trim)
		for x in [-0.155,0.155]:
			block(Vector3(x,0.49,side*0.137),Vector3(0.085,0.045,0.027),trim)
			block(Vector3(x,0.49,side*0.154),Vector3(0.045,0.018,0.009),strap)
	if tactical:
		block(Vector3(0,0.29,0.158),Vector3(0.32,0.25,0.035),plate)
		block(Vector3(0,0.29,-0.158),Vector3(0.32,0.25,0.035),plate)
		block(Vector3(0,0.39,0.181),Vector3(0.19,0.048,0.012),trim)
		for row in range(2):
			block(Vector3(0,0.24+row*0.085,-0.181),Vector3(0.29,0.016,0.012),trim)
		for row in range(3):
			block(Vector3(0,0.23+0.055*row,0.182),Vector3(0.31,0.017,0.018),trim)
		for column in range(3):
			var x: float=(column-1)*0.105
			block(Vector3(x,0.12,0.20),Vector3(0.09,0.13,0.08),strap)
			block(Vector3(x,0.18,0.242),Vector3(0.086,0.035,0.015),trim)
	else:
		for x in [-1.0,1.0]:
			block(Vector3(x*0.095,0.25,0.166),Vector3(0.17,0.26,0.042),plate,x*0.025)
			block(Vector3(x*0.095,0.26,-0.163),Vector3(0.17,0.24,0.035),plate)
		for y in [0.12,0.37]:
			block(Vector3(0,y,0.20),Vector3(0.43,0.035,0.018),strap)
			block(Vector3(0,y,-0.193),Vector3(0.43,0.035,0.018),strap)
	if wear_fraction>=0.6:
		block(Vector3(0.10,0.30,0.195 if tactical else 0.192),Vector3(0.065,0.025,0.014),trim,-0.5)
