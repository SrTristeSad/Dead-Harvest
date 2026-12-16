extends SceneTree
const CARRY=preload("res://game/carry_slots.gd")
const PROP=preload("res://game/held_resource.gd")
const HANDS=preload("res://game/first_person_hands.gd")

func _initialize() -> void:
	assert(PROP.COLORS.size()==CARRY.LIMITS.size())
	for kind in CARRY.LIMITS:
		assert(PROP.COLORS.has(kind))
		var state: Dictionary={"backpack":false,"carry_selected":0,"carry_slots":["stack:1",""],"carry_stacks":{"stack:1":{"kind":kind,"count":1}}}
		state[kind]=1
		var before: Dictionary=state.duplicate(true)
		assert(CARRY.selected_stack_kind(state)==kind and state==before)
		var prop:=PROP.new()
		root.add_child(prop)
		prop.configure(kind)
		assert(prop.get_child_count()>0)
		if kind.begins_with("furniture_") and not PROP.FURNITURE_ART.ORIGINALS.has(kind.trim_prefix("furniture_")):
			assert(prop.get_child_count()>=4)
		var meshes:=prop.find_children("*","MeshInstance3D",true,false)
		assert(not meshes.is_empty())
		for child in meshes:
			assert(child is MeshInstance3D and child.mesh!=null)
			assert(child.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		prop.free()
		state[kind]=0
		assert(CARRY.selected_stack_kind(state).is_empty())
		state[kind]=1
		state.carry_selected=1
		assert(CARRY.selected_stack_kind(state).is_empty())
		state.carry_selected=2
		state.carry_slots.append("stack:1")
		assert(CARRY.selected_stack_kind(state).is_empty())
		state.carry_selected=0
		state.carry_stacks["stack:1"].count=0
		assert(CARRY.selected_stack_kind(state).is_empty())
	var tool_art=preload("res://game/tool_visual.gd")
	for tier in range(4):
		for axe in [false,true]:
			var head: ArrayMesh=tool_art.head_mesh(axe,tier)
			assert(head.get_surface_count()==1 and head.get_aabb().size.is_finite())
			assert(head.get_aabb().size.x>0.25 and head.get_aabb().size.z>0.06)
	var hands:=HANDS.new()
	root.add_child(hands)
	hands.configure("resource:wood",PROP.GRIP)
	assert(hands.right_hand.position.is_equal_approx(PROP.GRIP))
	assert(not hands.left_hand.visible)
	hands.free()
	print("held_resources_037 checks passed")
	quit()
