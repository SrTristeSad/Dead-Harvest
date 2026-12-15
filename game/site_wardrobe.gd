extends RefCounted
## Walk-in hiding furniture. It uses the same physical door and damage
## authority as abandoned building entries; no teleport or hidden-player flag.
const SITE_DOOR=preload("res://game/site_door.gd")
const SIZE:=Vector3(1.56,2.22,1.22)
const WALL: float=0.10
const DOOR_HEIGHT: float=2.10
const PLACEMENT:=Vector3(0.85,0,-3.06)

static func panel(world,parent: Node3D,at: Vector3,size: Vector3,tint: Color,nav: bool=true) -> Node3D:
	var part: Node3D=world.box(parent,at,size,tint,true)
	if nav: world.mark_solid(part.global_position,size)
	return part

static func attach(world,parent: Node3D,at: Vector3=PLACEMENT) -> Node3D:
	var closet:=Node3D.new()
	closet.name="HidingWardrobe"
	parent.add_child(closet)
	closet.position=at
	var wood:=Color("74614d")
	var trim:=Color("51483b")
	for side in [-1.0,1.0]:
		panel(world,closet,Vector3(side*(SIZE.x-WALL)*0.5,SIZE.y*0.5,0),Vector3(WALL,SIZE.y,SIZE.z),wood)
	panel(world,closet,Vector3(0,SIZE.y*0.5,-(SIZE.z-WALL)*0.5),Vector3(SIZE.x,SIZE.y,WALL),wood)
	panel(world,closet,Vector3(0,SIZE.y-WALL*0.5,0),Vector3(SIZE.x,WALL,SIZE.z),trim,false)
	# Full-height cavity without a floor obstacle or invisible interior collider.
	var door:=SITE_DOOR.new()
	door.name="WardrobeDoor"
	closet.add_child(door)
	door.position=Vector3(0,0,SIZE.z*0.5)
	door.configure(world,SIZE.x-2.0*WALL,DOOR_HEIGHT,true)
	door.apply_open(false)
	return door
