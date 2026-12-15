extends Node3D
## Cosmetic glove and sleeve rig. All coordinates are local to the viewmodel.
## No colliders, inventory mutations or camera/ray changes.
const GLOVE := Color("403c34")
const PAD := Color("56554a")
const SEAM := Color("2b302a")
var shared_shape: SphereMesh
var shared_materials: Dictionary={}
const CUFF := Color("55594c")
const SLEEVE := Color("626653")

var right_hand: Node3D
var left_hand: Node3D
var right_arm: MeshInstance3D
var left_arm: MeshInstance3D
var right_cuff: MeshInstance3D
var left_cuff: MeshInstance3D
var equipment_key: String = ""
var tool_grip: Vector3 = Vector3.ZERO

static func support_position(key: String, progress: float, reloading: bool) -> Vector3:
	var rest: Vector3 = Vector3(-0.045,-0.045,-0.23)
	match key:
		"pistol": rest=Vector3(-0.040,-0.075,0.025)
		"heavy": rest=Vector3(-0.055,-0.050,-0.22)
		"legendary": rest=Vector3(-0.050,-0.050,-0.34)
		_: pass
	if not reloading: return rest
	# Release, reach down, return to the magazine area, then regrip.
	var p: float = clampf(progress,0.0,1.0)
	var down: Vector3 = Vector3(-0.19,-0.25,0.10)
	var magazine: Vector3 = Vector3(-0.055,-0.14,-0.025)
	if p < 0.30: return rest.lerp(down,ease_phase(p/0.30))
	if p < 0.67: return down.lerp(magazine,ease_phase((p-0.30)/0.37))
	return magazine.lerp(rest,ease_phase((p-0.67)/0.33))

static func ease_phase(value: float) -> float:
	var t: float = clampf(value,0.0,1.0)
	return t*t*(3.0-2.0*t)

func ellipsoid(parent: Node3D, pos: Vector3, dimensions: Vector3, tint: Color) -> MeshInstance3D:
	var result := MeshInstance3D.new()
	if shared_shape==null:
		shared_shape=SphereMesh.new()
		shared_shape.radius=0.5
		shared_shape.height=1.0
		shared_shape.radial_segments=10
		shared_shape.rings=5
	result.mesh=shared_shape
	if not shared_materials.has(tint):
		var mat := StandardMaterial3D.new()
		mat.albedo_color=tint
		mat.roughness=0.92
		shared_materials[tint]=mat
	result.material_override=shared_materials[tint]
	result.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(result)
	result.position=pos
	result.scale=dimensions
	return result

func make_glove(side: float) -> Node3D:
	var grip := Node3D.new()
	add_child(grip)
	ellipsoid(grip,Vector3(side*0.035,-0.014,0.0),Vector3(0.072,0.086,0.105),GLOVE)
	# Raised protective panel on the outside of the palm.
	ellipsoid(grip,Vector3(side*0.066,-0.009,0.005),Vector3(0.018,0.066,0.077),PAD)
	ellipsoid(grip,Vector3(side*0.057,-0.037,0.034),Vector3(0.024,0.022,0.048),SEAM)
	for i in range(4):
		var finger := ellipsoid(grip,Vector3(side*0.005,-0.044+float(i)*0.022,-0.025),Vector3(0.050,0.023,0.059),GLOVE.lightened(0.04))
		finger.rotation.y=side*0.28
		ellipsoid(finger,Vector3(side*0.40,0.0,-0.10),Vector3(0.25,0.65,0.48),PAD)
	var thumb := ellipsoid(grip,Vector3(side*0.015,0.032,0.023),Vector3(0.044,0.055,0.048),GLOVE)
	thumb.rotation.z=side*0.55
	return grip

func configure(key: String, pick_grip: Vector3 = Vector3.ZERO) -> void:
	equipment_key=key
	tool_grip=pick_grip
	right_arm=ellipsoid(self,Vector3.ZERO,Vector3.ONE,SLEEVE)
	left_arm=ellipsoid(self,Vector3.ZERO,Vector3.ONE,SLEEVE)
	right_cuff=ellipsoid(self,Vector3.ZERO,Vector3.ONE,CUFF)
	left_cuff=ellipsoid(self,Vector3.ZERO,Vector3.ONE,CUFF)
	right_hand=make_glove(1.0)
	left_hand=make_glove(-1.0)
	apply_pose(0.0,false,0.0)

func link_arm(part: MeshInstance3D, cuff: MeshInstance3D, wrist: Vector3, rear: Vector3) -> void:
	var axis: Vector3 = rear-wrist
	if axis.length_squared()<0.0001: axis=Vector3(0,-0.1,0.1)
	var unit: Vector3 = axis.normalized()
	var alignment := Quaternion(Vector3.UP,unit)
	part.position=(wrist+rear)*0.5
	part.quaternion=alignment
	part.scale=Vector3(0.106,axis.length()+0.08,0.108)
	cuff.position=wrist+unit*0.035
	cuff.quaternion=alignment
	cuff.scale=Vector3(0.112,0.085,0.115)

func apply_pose(progress: float, reloading: bool, aim: float) -> void:
	if not is_instance_valid(right_hand): return
	var pick: bool = equipment_key.begins_with("pick_") or equipment_key.begins_with("axe_") or equipment_key.begins_with("rod_")
	var resource: bool=equipment_key.begins_with("resource:")
	var right: Vector3 = tool_grip if pick or resource else Vector3(0.015,-0.065,0.035)
	var left: Vector3 = tool_grip+Vector3(-0.06,0.10,-0.06) if equipment_key.begins_with("rod_") else support_position(equipment_key,progress,reloading)
	right_hand.position=right
	right_hand.rotation=Vector3(-0.30,0.0,-0.55) if resource else Vector3(0.15,0.0,-0.30 if pick else 0.0)
	left_hand.position=left
	left_hand.rotation=Vector3(-0.15,0.0,0.12)
	var tuck: float = clampf(aim,0.0,1.0)*0.05
	link_arm(right_arm,right_cuff,right+Vector3(0.045,-0.025,0.025),Vector3(0.22-tuck,-0.29,0.39))
	link_arm(left_arm,left_cuff,left+Vector3(-0.035,-0.025,0.025),Vector3(-0.35+tuck,-0.32,0.40))
	var medical: bool=equipment_key in ["resource:bandage","resource:medkit"]
	if medical:
		left_hand.position=tool_grip+Vector3(-0.16,0.025,-0.04)
		link_arm(left_arm,left_cuff,left_hand.position+Vector3(-0.035,-0.025,0.025),Vector3(-0.35,-0.32,0.40))
	left_arm.visible=(not pick and not resource) or equipment_key.begins_with("rod_") or medical
	left_cuff.visible=left_arm.visible
	left_hand.visible=left_arm.visible

# Reel movement is cosmetic and applied after the ordinary pose each frame.
func apply_fishing_reel(offset: Vector3) -> void:
	if not equipment_key.begins_with("rod_") or not is_instance_valid(left_hand): return
	left_hand.position+=offset
	link_arm(left_arm,left_cuff,left_hand.position+Vector3(-0.035,-0.025,0.025),Vector3(-0.35,-0.32,0.40))

# Standalone left hand for the second carried item; never drives attack state.
func configure_support(grip: Vector3) -> void:
	left_arm=ellipsoid(self,Vector3.ZERO,Vector3.ONE,SLEEVE)
	left_cuff=ellipsoid(self,Vector3.ZERO,Vector3.ONE,CUFF)
	left_hand=make_glove(-1.0)
	left_hand.position=grip
	left_hand.rotation=Vector3(-0.15,0.0,0.30)
	link_arm(left_arm,left_cuff,grip+Vector3(-0.035,-0.025,0.025),Vector3(-0.22,-0.29,0.39))

# Alternating reaches and pulls in camera space. No item or collision state.
func apply_swim(phase: float,effort: float) -> void:
	if equipment_key!="swim" or not is_instance_valid(right_hand): return
	for side in [-1.0,1.0]:
		var p: float=phase+(PI if side<0.0 else 0.0)
		var reach: float=(sin(p)+1.0)*0.5
		var sweep: float=0.08+0.10*effort
		var wrist:=Vector3(side*(0.26+sweep*(1.0-reach)),-0.43+0.10*reach,-0.43-0.35*reach*effort)
		var hand: Node3D=left_hand if side<0.0 else right_hand
		var arm: MeshInstance3D=left_arm if side<0.0 else right_arm
		var cuff: MeshInstance3D=left_cuff if side<0.0 else right_cuff
		hand.position=wrist
		hand.rotation=Vector3(-0.3-0.55*reach,side*0.2,side*0.18)
		link_arm(arm,cuff,wrist+Vector3(side*0.03,-0.025,0.045),Vector3(side*0.37,-0.66,0.03))
		hand.show()
		arm.show()
		cuff.show()

# Ground crawl: alternate planting and pulling, with a small stationary pose.
# Absolute camera-local transforms; never drive gameplay movement or aim.
func apply_crawl(phase: float,effort: float) -> void:
	if equipment_key!="crawl" or not is_instance_valid(right_hand): return
	var amount: float=clampf(effort,0.0,1.0)
	for side in [-1.0,1.0]:
		var p: float=phase+(PI if side<0.0 else 0.0)
		var reach: float=cos(p)*0.5+0.5
		var lift: float=maxf(0.0,sin(p))
		var wrist:=Vector3(side*(0.22+0.025*reach*amount),-0.20+lift*0.055*amount,-0.36-(reach-0.5)*0.32*amount)
		var hand: Node3D=left_hand if side<0.0 else right_hand
		var arm: MeshInstance3D=left_arm if side<0.0 else right_arm
		var cuff: MeshInstance3D=left_cuff if side<0.0 else right_cuff
		hand.position=wrist
		hand.rotation=Vector3(-0.65-lift*0.20*amount,side*0.12,side*0.50)
		link_arm(arm,cuff,wrist+Vector3(side*0.025,0.0,0.055),Vector3(side*0.29,-0.28,0.04))
		hand.show()
		arm.show()
		cuff.show()

# Alternating reach and rummage, with a short reach-in/retract envelope.
# The fixed camera-space pose never changes aim, position or inventory.
func apply_search(progress: float) -> void:
	if equipment_key!="search" or not is_instance_valid(right_hand): return
	var p: float=clampf(progress,0.0,1.0)
	var envelope: float=ease_phase(p/0.16)*ease_phase((1.0-p)/0.18)
	for side in [-1.0,1.0]:
		var phase: float=p*TAU*2.0+(PI if side<0.0 else 0.0)
		var sweep: float=(sin(phase)+1.0)*0.5
		var reach: float=(cos(phase)+1.0)*0.5
		var rest:=Vector3(side*0.23,-0.52,-0.24)
		var working:=Vector3(side*(0.13+0.09*sweep),-0.20+0.035*sin(phase),-0.37-0.16*reach)
		var wrist: Vector3=rest.lerp(working,envelope)
		var hand: Node3D=left_hand if side<0.0 else right_hand
		var arm: MeshInstance3D=left_arm if side<0.0 else right_arm
		var cuff: MeshInstance3D=left_cuff if side<0.0 else right_cuff
		hand.position=wrist
		hand.rotation=Vector3(-0.55-0.25*reach*envelope,side*0.25*sweep,side*0.45)
		link_arm(arm,cuff,wrist+Vector3(side*0.025,0.0,0.045),Vector3(side*0.29,-0.38,0.12))
		hand.show()
		arm.show()
		cuff.show()

# Confirmed pickup: reach, pull the prop toward the palm and stow it.
# Only the right hand is used; the actual item remains a separate visual.
func apply_pickup(wrist: Vector3,progress: float) -> void:
	if equipment_key!="pickup" or not is_instance_valid(right_hand): return
	var p: float=clampf(progress,0.0,1.0)
	right_hand.position=wrist
	right_hand.rotation=Vector3(-0.38-0.52*smoothstep(0.60,1.0,p),-0.18,-0.50)
	link_arm(right_arm,right_cuff,wrist+Vector3(0.025,-0.025,0.045),Vector3(0.37,-0.54,0.07))
	right_hand.show()
	right_arm.show()
	right_cuff.show()
	left_hand.hide()
	left_arm.hide()
	left_cuff.hide()

# Absolute camera-local offset: repeated updates never accumulate drift.
func apply_medical_hand(offset: Vector3,grip: Vector3) -> void:
	if equipment_key not in ["resource:bandage","resource:medkit"] or not is_instance_valid(left_hand): return
	left_hand.position=grip+Vector3(-0.16,0.025,-0.04)+offset
	link_arm(left_arm,left_cuff,left_hand.position+Vector3(-0.035,-0.025,0.025),Vector3(-0.35,-0.32,0.40))
