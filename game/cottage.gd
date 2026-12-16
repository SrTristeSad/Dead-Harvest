extends RefCounted
## A placement shortcut only. Save and edit the six normal pieces individually.
const BUILD=preload("res://game/build_layout.gd")
const PIECE=preload("res://game/build_piece.gd")
const PARTS:=[[2,0],[BUILD.DOOR,0],[BUILD.WINDOW,1],[0,2],[BUILD.WINDOW,3],[BUILD.PITCHED_ROOF,1]]
const PREVIEW_OFFSET:=10000

static func cost(material: int) -> Dictionary:
	var total: Dictionary={}
	for entry in PARTS:
		var price:=BUILD.material_costs(entry[0],material)
		for key in price: total[key]=int(total.get(key,0))+int(price[key])
	return total

static func price_text(material: int) -> String:
	var labels: Dictionary={"wood":"madeira","stone":"pedra","iron":"ferro"}
	var price:=cost(material)
	var text:=PackedStringArray()
	for key in price: text.append("%d %s" % [price[key],labels[key]])
	return " + ".join(text)

static func preview(base,material: int) -> void:
	for entry in PARTS.slice(1):
		var ghost:=PIECE.new()
		ghost.configure(Vector2i.ZERO,entry[0],entry[1],"local",true,0,material)
		base.add_child(ghost)
		ghost.add_to_group("cottage_preview")

static func roof_direction(world,cell: Vector2i,turn: int) -> int:
	var site: Dictionary=world.SITE.profile(world,cell,2,turn,0,"local",true)
	return world.SITE.roof_turn(world,cell,0,site.base,posmod(turn+1,4))

static func error(world,cell: Vector2i,turn: int,material: int) -> String:
	if world.client_mode or not world.rules.survival_mode: return "Construção indisponível"
	var owned:=0
	for piece in world.build_pieces:
		if is_instance_valid(piece) and not piece.is_queued_for_deletion() and piece.builder_id=="local": owned+=1
	if owned+PARTS.size()>BUILD.MAX_PIECES or world.build_pieces.size()+PARTS.size()>512: return "Sem espaço para as seis peças"
	var pack: Dictionary=world.rules.living("local")
	var price:=BUILD.payment(cost(material),pack)
	for key in price:
		if not world.creative_mode and int(pack.get(key,0))<price[key]: return "Faltam materiais"
	for entry in PARTS:
		var reason: String=world.build_error(world.player,"local",cell,entry[0],posmod(turn+entry[1],4),0,material,true)
		if not reason.is_empty(): return reason
	return ""

static func build(world,cell: Vector2i,turn: int,material: int) -> String:
	var reason:=error(world,cell,turn,material)
	if not reason.is_empty(): return reason
	var debit:=BUILD.payment(cost(material),world.rules.living("local"))
	for key in debit: debit[key]=-int(debit[key])
	if not world.creative_mode and not world.RULES.CARRY.try_change(world.rules.living("local"),debit): return "Faltam materiais"
	var ridge:=roof_direction(world,cell,turn)
	for entry in PARTS:
		var orientation:=ridge if entry[0]==BUILD.PITCHED_ROOF else posmod(turn+entry[1],4)
		world.spawn_build_piece(cell,entry[0],orientation,"local",0,material)
	world.structure_sound("place",world.piece_at(BUILD.key(cell,2,0)).position)
	world.navigation_dirty=true
	world.player.build_mode=false
	world.player.cottage_plan=false
	world.hide_build_preview()
	return "Cabana construída • Mire nas peças para reformar."
