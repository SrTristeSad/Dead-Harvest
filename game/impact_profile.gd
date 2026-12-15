extends RefCounted
## Cosmetic material data only. These values never change harvest or damage.

static func resolve(material: String, mined: bool = false, wood: bool = false) -> String:
	if material in ["wood", "stone", "ore", "coal", "copper", "metal", "flesh", "generic"]:
		return material
	if wood: return "wood"
	if mined: return "ore"
	return "generic"

static func for_material(material: String) -> Dictionary:
	match material:
		"wood":
			return {"tint":Color("b88756"), "count":7, "size":Vector3(0.035,0.035,0.095), "life":0.40, "speed":1.2}
		"stone":
			return {"tint":Color("b5b1a5"), "count":6, "size":Vector3(0.060,0.045,0.050), "life":0.38, "speed":1.0}
		"ore":
			return {"tint":Color("9baabd"), "count":6, "size":Vector3(0.045,0.035,0.050), "life":0.34, "speed":1.1}
		"coal":
			return {"tint":Color("55585a"), "count":5, "size":Vector3(0.055,0.040,0.050), "life":0.36, "speed":1.0}
		"copper":
			return {"tint":Color("d18a59"), "count":6, "size":Vector3(0.045,0.035,0.050), "life":0.34, "speed":1.1}
		"metal":
			return {"tint":Color("a6b4bd"), "count":6, "size":Vector3(0.025,0.018,0.082), "life":0.30, "speed":1.4}
		"flesh":
			# Small stylized flecks, without decals or persistent blood geometry.
			return {"tint":Color("a74b50"), "count":4, "size":Vector3(0.035,0.035,0.035), "life":0.22, "speed":0.6}
		_:
			return {"tint":Color("c1c8cc"), "count":3, "size":Vector3(0.025,0.025,0.025), "life":0.20, "speed":0.7}
