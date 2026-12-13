extends Control
## Reticle stays exactly on the center ray, including when changing FOV.
var aim_blend := 0.0
var mining := false
var driving := false
var movement := 0.0
var recoil := 0.0
var reloading := false
var reload_progress := 0.0
var tint := Color(0.96,0.98,1.0,0.95)
var style := 0
var scale_factor := 1.0
var last_visual: Array=[]

func configure(color: Color, kind: int, factor: float) -> void:
	tint=color
	style=clampi(kind,0,2)
	scale_factor=clampf(factor,0.7,1.6)
	last_visual=[]
	queue_redraw()

func update_state(blend: float, pick: bool, in_car: bool, moving: float, kick: float = 0.0, reload_active: bool = false, progress: float = 0.0) -> bool:
	aim_blend=blend
	mining=pick
	driving=in_car
	movement=moving
	recoil=kick
	reloading=reload_active
	reload_progress=clampf(progress,0.0,1.0)
	# Cache only what the draw method actually uses in the active mode.
	# Keep all source values and the center ray untouched.
	var visual: Array
	if driving: visual=["hidden"]
	elif mining: visual=["dot"]
	elif reloading: visual=["reload",reload_progress]
	elif style==1: visual=["dot_only"]
	else:
		visual=["aim",lerpf(7.0+clampf(movement,0,1)*3.0,3.0,aim_blend)+recoil*35.0,lerpf(9.0,5.0,aim_blend)]
	if visual==last_visual: return false
	last_visual=visual
	queue_redraw()
	return true

func _draw() -> void:
	if driving: return
	var center := size*0.5
	var white := tint
	var outline := Color(0.04,0.06,0.08,0.9)
	if mining:
		draw_circle(center,4.0*scale_factor,outline)
		draw_circle(center,2.2*scale_factor,white)
		return
	if reloading:
		draw_arc(center,17.0*scale_factor,-PI/2.0,TAU-PI/2.0,48,outline,4.0,true)
		if reload_progress>0.0: draw_arc(center,17.0*scale_factor,-PI/2.0,-PI/2.0+TAU*reload_progress,48,Color("ffdc84"),2.5,true)
		draw_circle(center,1.5*scale_factor,white)
		return
	var gap := lerpf(7.0+clampf(movement,0,1)*3.0,3.0,aim_blend)+recoil*35.0
	var length := lerpf(9.0,5.0,aim_blend)*scale_factor
	gap*=scale_factor
	if style!=1:
		for axis in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
			var a: Vector2=center+axis*gap
			var b: Vector2=center+axis*(gap+length)
			draw_line(a,b,outline,4.0,true)
			draw_line(a,b,white,2.0,true)
	if style!=2:
		draw_circle(center,2.5*scale_factor,outline)
		draw_circle(center,1.25*scale_factor,white)
