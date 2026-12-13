extends SceneTree
const OBJECTIVES = preload("res://game/objectives.gd")

func _initialize() -> void:
	var tracker = OBJECTIVES.new()
	var state: Dictionary = {"wood":12,"stone":8,"tool_tier":1,"skills":{}}
	var progress: Dictionary = tracker.values(state,["bench"],0,0,false)
	assert(tracker.evaluate(progress).xp == 40)
	assert(tracker.evaluate(progress).xp == 0)
	assert(tracker.completed.size() == 4)
	tracker.advance(719.0)
	assert(tracker.evaluate(tracker.values(state,["bench"],0,0,false)).xp == 0)
	tracker.death()
	tracker.advance(1.0)
	assert(tracker.alive_seconds == 1.0)
	tracker.advance(719.0)
	tracker.kills = 10
	assert(tracker.evaluate(tracker.values(state,["bench"],0,0,false)).xp == 45)
	var restored = OBJECTIVES.new()
	restored.restore(bytes_to_var(var_to_bytes(tracker.record())))
	assert(restored.kills == 10 and restored.completed.size() == 6)
	assert(restored.evaluate(restored.values(state,["bench"],0,0,false)).xp == 0)
	restored.death()
	assert(restored.completed.has("survive") and restored.alive_seconds == 0.0)
	state.tool_tier=3
	state.armor_tier=1
	state.skills={"mining":3,"combat":2}
	progress=restored.values(state,["bench","furnace","bed"],10,1,true)
	assert(restored.evaluate(progress).xp == 177)
	assert(restored.completed.size() == OBJECTIVES.GOALS.size())
	assert(restored.evaluate(progress).xp == 0)
	assert(restored.journal(progress).contains("15/15"))
	var legacy = OBJECTIVES.new()
	legacy.restore({})
	assert(legacy.kills == 0 and legacy.alive_seconds == 0.0 and legacy.completed.is_empty())
	print("Objectives 0.22 checks passed")
	quit()
