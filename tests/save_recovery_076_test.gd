extends SceneTree
const STORE = preload("res://game/save_store.gd")
const RULES = preload("res://game/rules.gd")
var slot: Array[String]=["user://test_076.save","user://test_076.tmp","user://test_076.writing","user://test_076.backup"]
var checks: int=0
var failures: int=0
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",label)
func clean() -> void:
	for path in slot:
		if FileAccess.file_exists(path): DirAccess.remove_absolute(path)
func fixture(seed_value: int=76) -> Dictionary:
	var rules := RULES.new()
	rules.survival_mode=true
	var p: Dictionary=rules.join("local")
	return {"version":21,"seed":seed_value,"time":34.0,"player":p,"at":Vector3(1,0.9,2),"yaw":0.4,"pieces":[],"plots":[],"camps":[],"cars":[],"ores":[],"loot":[],"seeds":2,"crops":0,"hunger":90.0,"thirst":80.0,"harvested":0}
func legacy(path: String,record: Dictionary) -> void:
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_var(record,false)
	file.close()
func corrupt(path: String) -> void:
	var file := FileAccess.open(path,FileAccess.READ_WRITE)
	file.seek(12)
	var old: int=file.get_8()
	file.seek(12)
	file.store_8(old^1)
	file.close()
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	clean()
	check(STORE.inspect(slot).best.is_empty(),"empty slot")
	var record: Dictionary=fixture()
	var incomplete: Dictionary=record.duplicate(true)
	incomplete.erase("pieces")
	check(not STORE.valid_record(incomplete),"missing required field rejected")
	incomplete=record.duplicate(true)
	incomplete.player=[]
	check(not STORE.valid_record(incomplete),"wrong player type rejected")
	incomplete=record.duplicate(true)
	incomplete.loot=[[Vector3.ZERO,{},0.0]]
	check(not STORE.valid_record(incomplete),"truncated loot row rejected")
	incomplete=record.duplicate(true)
	incomplete.at=Vector3.INF
	check(not STORE.valid_record(incomplete),"nonfinite position rejected")
	var old: Dictionary=record.duplicate(true)
	old.version=9
	old.ores=[Vector3(2,0,2)]
	legacy(slot[0],old)
	check(STORE.inspect(slot).best.record.version==9,"legacy raw schema 9 accepted")
	check(STORE.save(record,slot).ok,"legacy migration save")
	check(STORE.inspect(slot).best.revision==1,"first protected revision")
	check(STORE.read_candidate(slot[3]).record.version==9,"old snapshot retained")
	record.player.wood=12
	check(STORE.save(record,slot).ok,"second protected save")
	check(STORE.read_candidate(slot[0]).checked,"checksum verified")
	check(STORE.read_candidate(slot[3]).revision==1,"previous revision retained")
	check(STORE.inspect(slot).best.revision==2,"newest primary selected")
	# Older clients can still read the length-prefixed dictionary.
	var file := FileAccess.open(slot[0],FileAccess.READ)
	var raw: Variant=file.get_var(false)
	file.close()
	check(raw is Dictionary and raw.version==21 and raw.player.wood==12,"legacy reader still decodes new file")
	corrupt(slot[0])
	check(STORE.read_candidate(slot[0]).is_empty(),"checksum detects bit flip")
	check(STORE.inspect(slot).best.path==slot[3],"corrupt primary falls back")
	record.player.wood=20
	check(STORE.save(record,slot).ok,"save after backup recovery")
	check(STORE.read_candidate(slot[3]).revision==1,"corrupt primary never overwrites valid backup")
	check(STORE.read_candidate(slot[0]).record.player.wood==20,"recovered progress saved")
	# Interrupted promotion: a complete staged revision newer than primary.
	var pending: Dictionary=record.duplicate(true)
	pending.save_revision=3
	pending.player.wood=31
	check(STORE.write_candidate(slot[1],pending)==OK,"complete staged save")
	check(STORE.inspect(slot).best.path==slot[1],"newer temporary selected")
	check(STORE.inspect(slot).best.record.player.wood==31,"recover staged progress")
	record.player.wood=41
	check(STORE.save(record,slot).ok,"save uses alternate while temp is newest")
	check(STORE.read_candidate(slot[3]).record.player.wood==31,"recovered staged snapshot becomes backup")
	check(STORE.read_candidate(slot[0]).revision==4,"revision follows staged recovery")
	# Truncated primary plus an unfinished staging file.
	file=FileAccess.open(slot[0],FileAccess.WRITE)
	file.store_32(400)
	file.store_8(1)
	file.close()
	file=FileAccess.open(slot[1],FileAccess.WRITE)
	file.store_32(32)
	file.close()
	check(STORE.inspect(slot).best.path==slot[3],"partial writes ignored")
	check(not STORE.save(incomplete,slot).ok,"invalid state not saved")
	check(STORE.inspect(slot).best.record.player.wood==31,"invalid write preserves backup")
	# Missing checksum trailer on a revisioned file must not downgrade to legacy.
	pending.save_revision=5
	legacy(slot[2],pending)
	check(STORE.read_candidate(slot[2]).is_empty(),"missing integrity trailer rejected")
	check(STORE.inspect(slot).rejected==3,"rejected file count")
	clean()
	legacy(slot[0],incomplete)
	check(STORE.inspect(slot).best.is_empty() and STORE.inspect(slot).present==1,"invalid only slot not resumable")
	check(FileAccess.file_exists(slot[0]),"inspection never deletes corrupt file")
	clean()
	print("Save recovery 0.76 checks: ",checks,"; failures: ",failures)
	quit(1 if failures else 0)
