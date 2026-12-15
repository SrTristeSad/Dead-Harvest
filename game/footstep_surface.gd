extends RefCounted
## Cosmetic step classification and original synthetic impact variants.
## Never feeds AI hearing or changes terrain/character physics.
const SURFACES := ["dirt","water","gravel","wood","stone","metal"]
const VARIANTS: int=3
const RATE: int=22050
const FOOT_OFFSET: float=0.90
const SITE_LIGHTING=preload("res://game/site_lighting.gd")
const PROFILE: Dictionary={
	"gravel":[0.22,0.045,115.0,0.27,0.64,-1.0],
	"wood":[0.19,0.055,145.0,0.58,0.28,0.0],
	"stone":[0.15,0.032,100.0,0.38,0.60,0.0],
	"metal":[0.24,0.075,410.0,0.66,0.20,-2.0]
}
static var cached: Dictionary={}

static func posture_stride(posture: String,sprinting: bool) -> float:
	if posture=="crawl": return 0.68
	if posture=="crouch": return 0.82
	return 1.55 if sprinting else 1.15

static func posture_volume(posture: String,sprinting: bool) -> float:
	if posture=="crawl": return -27.0
	if posture=="crouch": return -23.0
	return -12.0 if sprinting else -16.0

static func material_surface(material: int) -> String:
	return ["wood","stone","metal"][clampi(material,0,2)]

static func site_floor(sites: Array,layout: int,feet: Vector3) -> String:
	# These authored floors are visual, laid directly on NaturalTerrain.
	# Open quarries/sheds with bare ground do not have a false hard floor.
	if not feet.is_finite(): return ""
	for site in sites:
		var id: int=int(site.id)
		if id not in [0,1,2,3,8,9,10,11,12]: continue
		var local: Vector3=feet-Vector3(site.at)
		if absf(local.y)>0.32: continue
		if SITE_LIGHTING.footprint(id,layout).has_point(Vector2(local.x,local.z)):
			return "wood" if id in [9,10,12] else "stone"
	return ""

static func classify(body: Object,natural: String) -> String:
	if not is_instance_valid(body): return natural
	if body.has_meta("step_surface"):
		var marked: String=str(body.get_meta("step_surface"))
		if marked in SURFACES: return marked
	return "stone"

static func natural_surface(wet: bool,road: bool,site: String) -> String:
	if wet: return "water"
	if site in ["wood","stone"]: return site
	return "gravel" if road else "dirt"

static func gain(surface: String) -> float:
	return float(PROFILE[surface][5]) if PROFILE.has(surface) else 0.0

static func variant(surface: String,index: int) -> AudioStreamWAV:
	if not PROFILE.has(surface): return null
	var key: String="%s:%d" % [surface,posmod(index,VARIANTS)]
	if cached.has(key): return cached[key]
	var spec: Array=PROFILE[surface]
	var rng:=RandomNumberGenerator.new()
	rng.seed=68191+SURFACES.find(surface)*173+posmod(index,VARIANTS)*37
	var duration: float=float(spec[0])
	var decay: float=float(spec[1])
	var frequency: float=float(spec[2])*rng.randf_range(0.91,1.09)
	var count: int=roundi(duration*RATE)
	var data:=PackedByteArray()
	data.resize(count*2)
	var previous: float=0.0
	var low: float=0.0
	var grain: float=0.0
	for i in range(count):
		var t: float=float(i)/RATE
		var raw: float=rng.randf_range(-1.0,1.0)
		low=lerpf(low,raw,0.13)
		var high: float=raw-low
		var attack: float=minf(1.0,t/0.004)
		var fade: float=minf(1.0,(duration-t)/0.018)
		var heel: float=attack*exp(-t/decay)
		var second_t: float=maxf(0.0,t-0.047)
		var toe: float=minf(1.0,second_t/0.004)*exp(-second_t/(decay*0.64))*0.44
		var tone: float=sin(TAU*frequency*t)*0.68+sin(TAU*frequency*1.91*t)*0.24+sin(TAU*frequency*3.17*t)*0.08
		if surface=="gravel":
			if rng.randf()<0.038: grain=rng.randf_range(-0.9,0.9)
			grain*=0.91
			high=high*0.55+grain*0.70
		var textured: float=high*0.75+(raw-previous)*0.15+low*0.22
		previous=raw
		var signal_value: float=(tone*float(spec[3])+textured*float(spec[4]))*(heel+toe)*fade
		data.encode_s16(i*2,roundi(clampf(signal_value*0.64,-1.0,1.0)*32767.0))
	var stream:=AudioStreamWAV.new()
	stream.format=AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate=RATE
	stream.stereo=false
	stream.data=data
	cached[key]=stream
	return stream

static func prepare() -> void:
	for surface in PROFILE:
		for index in range(VARIANTS): variant(surface,index)
