extends Control
const BUILD=preload("res://game/build_layout.gd")
var kind: int
func _init(piece: int) -> void:
	kind=piece
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)

func _draw() -> void:
	draw_set_transform(Vector2(29,size.y/2),0,Vector2.ONE*0.78)
	icon(self,Vector2.ZERO,kind,Color("d6b575"))

# Small line illustrations for the building parts. No scene or texture loads.
static func icon(canvas: CanvasItem,at: Vector2,kind: int,ink: Color) -> void:
	var lines: Array=[]
	match kind:
		5,6,7,8:
			lines=[[-19,-13,-19,15],[19,-13,19,15],[-19,-6,19,-6],[-19,9,19,9]]
			if kind==6: lines.append([-19,9,19,-6])
			if kind==7: lines.append_array([[-8,-12,-8,12],[8,-12,8,12]])
			if kind==8: lines.append_array([[4,-19,-4,-10],[-4,-10,4,-10],[4,-10,-4,0]])
		BUILD.REINFORCED_DOOR:
			lines=[[-14,16,-14,-16],[-14,-16,14,-16],[14,-16,14,16],[-14,16,14,16],[-14,-8,14,-8],[-14,9,14,9],[-4,0,4,0]]
		0,1,BUILD.DOOR,BUILD.WINDOW:
			lines=[[-21,16,-21,-16],[-21,-16,21,-16],[21,-16,21,16]]
			if kind in [1,BUILD.DOOR]:
				lines.append_array([[-21,16,-10,16],[-10,16,-10,-9],[-10,-9,10,-9],[10,-9,10,16],[10,16,21,16]])
				if kind==BUILD.DOOR:
					lines.append([-10,16,10,16])
					canvas.draw_circle(at+Vector2(5,4),2.0,ink)
			else:
				lines.append([-21,16,21,16])
				if kind==BUILD.WINDOW:
					canvas.draw_rect(Rect2(at-Vector2(12,8),Vector2(24,16)),ink,false,2.0)
					lines.append([0,-8,0,8])
				else: lines.append_array([[-21,-5,21,-5],[-21,5,21,5]])
		2,3:
			lines=[[0,-12,23,-2],[23,-2,0,8],[0,8,-23,-2],[-23,-2,0,-12],[-23,-2,-23,4],[-23,4,0,14],[0,14,23,4],[23,4,23,-2],[0,8,0,14]]
			if kind==3: lines.append_array([[-21,4,-21,14],[21,4,21,14]])
			else: lines.append_array([[-12,-7,11,3],[-11,3,12,-7]])
		BUILD.TRIANGLE: lines=[[-21,-10,21,-10],[21,-10,-21,14],[-21,14,-21,-10],[-15,-10,-15,-4],[-15,-4,-21,-4]]
		BUILD.POST: lines=[[-10,-15,10,-15],[-10,15,10,15],[-6,-15,-6,15],[6,-15,6,15],[-7,-9,7,-9],[-7,9,7,9]]
		BUILD.BEAM: lines=[[-20,-12,20,-12],[-20,-4,20,-4],[-20,-12,-20,-4],[20,-12,20,-4],[-16,-4,-16,14],[16,-4,16,14]]
		BUILD.HALF_WALL: lines=[[-19,0,19,0],[-19,7,19,7],[-19,14,19,14],[-19,0,-19,14],[19,0,19,14],[-19,-7,-19,-12],[19,-7,19,-12],[-19,-12,-10,-12],[10,-12,19,-12]]
		BUILD.DIAGONAL: lines=[[-19,17,-19,-4],[-19,-4,19,-17],[19,-17,19,4],[19,4,-19,17],[-19,6,19,-7]]
		BUILD.STAIRS:
			for j in 4:
				var x:=j*10-20
				var y:=16-j*8
				lines.append([x,y,x,y-8])
				lines.append([x,y-8,x+10,y-8])
			lines.append([-12,16,20,-10])
		4: lines=[[-21,14,21,-14],[21,-14,21,14],[21,14,-21,14]]
		BUILD.PITCHED_ROOF: lines=[[-24,7,0,-13],[0,-13,24,7],[-18,3,-18,13],[-18,13,18,13],[18,13,18,3]]
	for line in lines:
		canvas.draw_line(at+Vector2(line[0],line[1]),at+Vector2(line[2],line[3]),ink,2.3,true)
