extends RefCounted
## Finite, themed containers. Splitting the original reward never adds resources.
## Layouts and actual contents are saved by the existing loot authority.
const META := "site_cache_kind"
const FIXTURE_META := "site_fixture_index"
# Exactly one secondary cache is assigned to an existing authored fixture.
# Indices refer to the stable ordering in site_interiors/rural_houses/community_sites.
const FIXTURE_SLOTS := {0:0,1:0,2:1,3:2,8:2,9:2,10:2,11:0,12:0}
const MODELS := {
	"materials":"res://assets/furniture/cardboardBoxClosed.glb",
	"fuel":"res://assets/survival/GasCan.fbx",
	"food":"res://assets/survival/Backpack.fbx",
	"minerals":"res://assets/furniture/cardboardBoxClosed.glb",
	"electrical":"res://assets/survival/Battery_Big.fbx",
	"seeds":"res://assets/furniture/cardboardBoxClosed.glb",
	"wood":"res://assets/survival/WoodLog.fbx",
	"medical":"res://assets/survival/FirstAidKit_Hard.fbx"
}
const NAMES := {
	"materials":"Caixa de suprimentos","fuel":"Galão de combustível",
	"food":"Mochila de mantimentos","minerals":"Caixa de minérios",
	"electrical":"Componentes elétricos","seeds":"Caixa de sementes",
	"wood":"Reserva de madeira","medical":"Suprimentos médicos"
}
# Each location has its own secondary supply category.
const SECONDARY := [
	["fuel",["fuel"]],
	["wood",["wood"]],
	["food",["food","cloth","bandage"]],
	["medical",["food","cloth","bandage","medkit"]],
	["minerals",["raw_iron","coal"]],
	["electrical",["raw_copper","copper"]],
	["seeds",["seed_greens","seed_carrot","seed_tomato"]],
	["fuel",["fuel"]],
	["food",["food"]],
	["medical",["cloth","bandage","medkit"]],
	["medical",["cloth","bandage","medkit"]],
	["fuel",["fuel"]],
	["medical",["cloth","bandage","medkit"]]
]

static func valid_kind(kind: String) -> bool:
	return MODELS.has(kind)

static func label(kind: String) -> String:
	return str(NAMES.get(kind,"Suprimentos"))

static func secondary_offset(site_id: int) -> Vector3:
	# Within the walkable aisle, with a separate aiming volume and no collider.
	if site_id in [9,10]: return Vector3(0.55,0.08,1.65)
	if site_id in [11,12]: return Vector3(0.55,0.08,0.75)
	return Vector3(0.50,0.08,-1.45)

static func plan(site_id: int,reward: Dictionary,main_offset: Vector3) -> Array[Dictionary]:
	if reward.is_empty(): return []
	var primary: Dictionary=reward.duplicate(true)
	if site_id<0 or site_id>=SECONDARY.size():
		return [{"kind":"materials","at":main_offset,"loot":primary}]
	var spec: Array=SECONDARY[site_id]
	var secondary: Dictionary={}
	for key in spec[1]:
		if int(primary.get(key,0))<=0: continue
		secondary[key]=primary[key]
		primary.erase(key)
	if primary.is_empty() or secondary.is_empty():
		return [{"kind":"materials","at":main_offset,"loot":reward.duplicate(true)}]
	return [
		{"kind":"materials","at":main_offset,"loot":primary},
		{"kind":str(spec[0]),"at":secondary_offset(site_id),"loot":secondary}
	]

static func count_remaining(crates: Array,site_id: int,excluding: Variant=null) -> int:
	var count: int=0
	for crate in crates:
		if not is_instance_valid(crate) or not crate is Node3D or crate.is_queued_for_deletion() or crate==excluding: continue
		if int(crate.get_meta("site_id",-1))==site_id and not crate.get_meta("loot",{}).is_empty(): count+=1
	return count

static func linked_body(crate: Node3D) -> StaticBody3D:
	if not is_instance_valid(crate) or not crate.has_meta("site_fixture_body"): return null
	var body: Variant=crate.get_meta("site_fixture_body")
	if not is_instance_valid(body) or not body is StaticBody3D or body.is_queued_for_deletion(): return null
	return body

static func linked_cache(body: Node3D,crates: Array) -> Node3D:
	if not is_instance_valid(body) or not body.has_meta("site_fixture_cache"): return null
	var crate: Variant=body.get_meta("site_fixture_cache")
	if not is_instance_valid(crate) or not crate is Node3D or crate.is_queued_for_deletion() or crate not in crates: return null
	if linked_body(crate)!=body or crate.get_meta("loot",{}).is_empty(): return null
	return crate
