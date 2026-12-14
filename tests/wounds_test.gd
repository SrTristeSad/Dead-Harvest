extends SceneTree
const W=preload("res://game/wounds.gd")
const MED=preload("res://game/medical.gd")
const C=preload("res://game/carry_slots.gd")
var failures: int=0

func check(ok: bool,label: String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL: ",label)

func _initialize() -> void:
	var p: Dictionary={"hp":100,"alive":true}
	check(W.severity(p)==0 and W.valid({}),"legacy healthy player")
	check(W.add_contact(p,7)==0,"small contact below threshold")
	check(W.add_contact(p,8)==1 and W.valid(p.wounds),"light contact creates valid wound")
	check(W.advance(p,5.5)==0 and W.advance(p,0.5)==1,"exact first pulse")
	check(W.advance(p,2.0)==0,"accumulated phase")
	check(W.add_contact(p,16)==3 and p.wounds.credit==2.0,"hard impact raises severity without postponing pulse")
	check(W.advance(p,4.0)==3,"intense pulse")
	check(W.treat(p,"bandage")==1 and W.severity(p)==2,"bandage reduces severity")
	check(W.treat(p,"medkit")==2 and W.severity(p)==0,"medkit clears remainder")
	W.add_contact(p,8)
	check(W.advance(p,100.0)==5 and W.severity(p)==0,"finite natural recovery without excessive overdue damage")
	check(not W.valid({"severity":2,"remaining":INF,"credit":0.0}),"invalid time")
	check(not W.valid({"severity":9,"remaining":45.0,"credit":0.0}),"invalid severity")
	check(not W.valid({"severity":1,"remaining":30.0,"credit":6.0}),"invalid pulse phase")
	var injured: Dictionary={"alive":true,"hp":100,"bandage":1,"medkit":1,"backpack":true,"carry_slots":[]}
	C.sync(injured)
	for i in range(injured.carry_slots.size()):
		if C.stack(injured,str(injured.carry_slots[i])).get("kind","")=="medkit":
			C.swap(injured,0,i)
			break
	injured.carry_selected=0
	W.add_contact(injured,16)
	check(MED.can_use(injured,MED.selected_key(injured),"medkit",100),"full hp but bleeding may be treated")
	check(MED.complete(injured,MED.selected_key(injured),"medkit",100)==0 and injured.medkit==0 and W.severity(injured)==0,"full-health treatment consumes item to clear wounds")
	print("Wounds: severity, exact pulse intervals, natural recovery, treatment and invalid save fields")
	quit(1 if failures else 0)
