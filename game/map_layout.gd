extends RefCounted
## Seeded natural terrain: invisible sampling sectors, not roads or city blocks.
const EDGE := 120.0
const BLOCKS := 6
var rng := RandomNumberGenerator.new()
var seed_value := 0
var lots: Array[Dictionary] = []

func generate(value: int) -> void:
	seed_value = value
	rng.seed = value
	lots.clear()
	var noise := FastNoiseLite.new()
	noise.seed = value % 2147483647
	noise.frequency = 0.014
	var step := EDGE*2.0/BLOCKS
	for x in range(BLOCKS):
		for z in range(BLOCKS):
			var p := Vector2(-EDGE+x*step,-EDGE+z*step)
			var r := Rect2(p,Vector2(step,step))
			var n := noise.get_noise_2dv(r.get_center())
			var kind := "forest" if n>0.13 else "grove" if n> -0.14 else "meadow"
			lots.append({"kind":kind,"rect":r})
