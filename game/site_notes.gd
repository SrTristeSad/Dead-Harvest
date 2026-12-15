extends RefCounted
## Authored environmental notes, not loot or quest requirements.
## Flat paper meshes have no physical obstruction. Aiming respects the
## first solid ray hit, so even an unread note cannot be read through a wall.
const SIZE:=Vector3(0.44,0.32,0.045)
const REACH: float=2.4
const NOTES: Dictionary={
	0:["Lista da oficina","Combustível na mesa. Madeira nas caixas.",Vector3(0,1.56,-2.36),6],
	1:["Controle de estoque","Madeira na estante. Mantimentos na caixa.",Vector3(0,1.56,-2.36),6],
	2:["Lembrete do acampamento","Deixamos os mantimentos sobre a mesa.",Vector3(0,1.56,-2.36),6],
	3:["Registro do posto","Medicamentos no armário. Alimentos na mesa de atendimento.",Vector3(0,1.56,-2.36),6],
	8:["Inventário da mercearia","Alimentos no balcão. Sementes na estante.",Vector3(0,1.56,-2.36),6],
	9:["Bilhete da cozinha","Comida na geladeira. Curativos no armário.",Vector3(-1.60,1.58,0.15),7],
	10:["Anotação da família","Separem as sementes. Os mantimentos ficam na geladeira.",Vector3(-1.60,1.58,0.15),7],
	11:["Controle do posto","Combustível na mesa. Alimentos na caixa.",Vector3(0,1.56,-3.80),8],
	12:["Aviso da escola","Material de primeiros socorros na mesa. Comida na estante.",Vector3(0,1.67,-3.72),8]
}

static func plan(site_id: int,layout: int) -> Dictionary:
	if not NOTES.has(site_id): return {}
	var data: Array=NOTES[site_id]
	if layout<int(data[3]): return {}
	return {"id":site_id,"title":str(data[0]),"text":str(data[1]),"at":data[2]}

static func valid_record(raw: Variant) -> bool:
	if not raw is Array or raw.size()>NOTES.size(): return false
	var seen: Array[int]=[]
	for id in raw:
		if not id is int or not NOTES.has(id) or id in seen: return false
		seen.append(id)
	return true

static func render(world,parent: Node3D,data: Dictionary) -> Node3D:
	var note:=Node3D.new()
	note.name="EnvironmentalNote"
	parent.add_child(note)
	note.position=data.at
	note.set_meta("note_id",data.id)
	note.set_meta("note_title",data.title)
	note.set_meta("note_text",data.text)
	if not world.network.dedicated:
		world.box(note,Vector3.ZERO,Vector3(SIZE.x,SIZE.y,0.018),Color("cbbd98"))
		world.box(note,Vector3(0,0.147,0.014),Vector3(0.15,0.04,0.008),Color("91876a"))
		for i in range(5):
			var width: float=0.27-0.035*float(i%3)
			world.box(note,Vector3(-0.165+width*0.5,0.085-float(i)*0.044,0.014),Vector3(width,0.009,0.006),Color("63594a"))
	return note

static func aimed(notes: Dictionary,origin: Vector3,direction: Vector3,player_at: Vector3,maximum: float,segment: Callable) -> Dictionary:
	var best: float=maximum
	var chosen: Node3D
	for note in notes.values():
		if not is_instance_valid(note) or not note.is_inside_tree() or note.is_queued_for_deletion(): continue
		if player_at.distance_to(note.global_position)>REACH: continue
		var bounds:=AABB(note.global_position-SIZE*0.5,SIZE)
		var distance: float=float(segment.call(bounds,origin,direction,maximum))
		if distance<best:
			best=distance
			chosen=note
	if not is_instance_valid(chosen): return {}
	return {"kind":"site_note","node":chosen,"distance":best,"hit":{}}
