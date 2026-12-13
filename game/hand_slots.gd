extends RefCounted
## Read-only view of hand slots. Does not change equipment, stacks or totals.
const CARRY=preload("res://game/carry_slots.gd")

static func active_key(p: Dictionary) -> String:
	var slots: Array=p.get("carry_slots",[])
	var i: int=int(p.get("carry_selected",0))
	return str(slots[i]) if i>=0 and i<mini(slots.size(),CARRY.quick_count(p)) else ""

static func support_allowed(p: Dictionary, active: String) -> bool:
	if p.is_empty() or not p.get("alive",false) or int(p.get("carry_selected",0)) not in [0,1]: return false
	if active.begins_with("gun:"): return false
	if active.begins_with("item:"):
		for item in p.get("tools",[]):
			if int(item.id)==int(active.trim_prefix("item:")): return str(item.kind) in ["axe","pick"]
		return false
	return active.is_empty() or active.begins_with("stack:") or active.begins_with("armor:")

static func support_item(p: Dictionary) -> Dictionary:
	var slots: Array=p.get("carry_slots",[])
	var i: int=int(p.get("carry_selected",0))
	if p.is_empty() or not p.get("alive",false) or i not in [0,1] or slots.size()<2: return {}
	var key: String=str(slots[1-i])
	if key.is_empty() or key==active_key(p): return {}
	if key.begins_with("stack:"):
		var record: Dictionary=CARRY.stack(p,key)
		var kind: String=str(record.get("kind",""))
		if CARRY.LIMITS.has(kind) and int(record.get("count",0))>0 and int(p.get(kind,0))>0:
			return {"key":key+":"+kind,"kind":"resource","resource":kind}
	if key.begins_with("item:"):
		for item in p.get("tools",[]):
			if int(item.id)==int(key.trim_prefix("item:")) and str(item.kind) in ["axe","pick"]:
				var tier: int=clampi(int(item.tier),0,3)
				return {"key":key+":"+str(item.kind)+":"+str(tier),"kind":"%s_%d" % [item.kind,tier],"tier":tier}
	return {}

# A secondary strike is possible only with a real axe/pick in the opposite hand.
static func support_tool_id(p: Dictionary) -> int:
	if not support_allowed(p,active_key(p)): return -1
	var item: Dictionary=support_item(p)
	var kind: String=str(item.get("kind",""))
	if not (kind.begins_with("axe_") or kind.begins_with("pick_")): return -1
	return int(str(item.key).get_slice(":",1))
