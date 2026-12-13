extends RefCounted
## Visual clock derived only from authoritative match time, never local wall time.
const DAY_SECONDS := 720.0
const START_HOUR := 8.0
const MAX_EXTRAPOLATION := 0.25
const KEYS := [
	[0.0, Color("15233d"), Color("43536d"), Color("202b40"), Color("879bbd"), 0.0, 0.48],
	[5.0, Color("15233d"), Color("43536d"), Color("202b40"), Color("879bbd"), 0.0, 0.48],
	[6.0, Color("526e9b"), Color("e4a17e"), Color("63505a"), Color("f3c8ae"), 0.38, 0.55],
	[8.0, Color("579bd1"), Color("c6e1ed"), Color("8b9682"), Color("fff2d6"), 0.92, 0.65],
	[12.0, Color("4d98d9"), Color("c6e4ef"), Color("94a18a"), Color("fff8e9"), 1.12, 0.68],
	[16.0, Color("579bd1"), Color("c6e1ed"), Color("8b9682"), Color("fff2d6"), 0.92, 0.65],
	[18.0, Color("626e9b"), Color("ed9568"), Color("695464"), Color("f4b08b"), 0.38, 0.55],
	[19.0, Color("15233d"), Color("43536d"), Color("202b40"), Color("879bbd"), 0.0, 0.48],
	[24.0, Color("15233d"), Color("43536d"), Color("202b40"), Color("879bbd"), 0.0, 0.48],
]

static func hour_at(elapsed: float) -> float:
	return fposmod(START_HOUR+maxf(0.0,elapsed)*24.0/DAY_SECONDS,24.0)

static func visual_time(authority_time: float, packet_age: float, previous: float) -> float:
	# Hold during long outages. Never step backwards after a delayed packet.
	return maxf(previous,authority_time+clampf(packet_age,0.0,MAX_EXTRAPOLATION))

static func phase(hour: float) -> String:
	if hour>=5.0 and hour<8.0: return "AMANHECER"
	if hour>=8.0 and hour<16.0: return "DIA"
	if hour>=16.0 and hour<19.0: return "ENTARDECER"
	return "NOITE"

static func clock_text(elapsed: float) -> String:
	var hour := hour_at(elapsed)
	var minutes := mini(1439,floori(hour*60.0))
	return "%02d:%02d | %s" % [floori(float(minutes)/60.0),minutes%60,phase(hour)]

static func sample(elapsed: float) -> Dictionary:
	var hour := hour_at(elapsed)
	var a: Array=KEYS[0]
	var b: Array=KEYS[1]
	for i in range(KEYS.size()-1):
		if hour>=float(KEYS[i][0]) and hour<float(KEYS[i+1][0]):
			a=KEYS[i]
			b=KEYS[i+1]
			break
	var w := smoothstep(0.0,1.0,(hour-float(a[0]))/(float(b[0])-float(a[0])))
	var top: Color=a[1]
	var horizon: Color=a[2]
	var ground: Color=a[3]
	var sun_color: Color=a[4]
	var elevation := sin((hour-6.0)*TAU/24.0)*65.0
	return {
		"top": top.lerp(b[1],w),
		"horizon": horizon.lerp(b[2],w),
		"ground": ground.lerp(b[3],w),
		"sun_color": sun_color.lerp(b[4],w),
		"sun_energy": lerpf(a[5],b[5],w),
		"ambient_energy": lerpf(a[6],b[6],w),
		"ambient_color": Color("aebfdf").lerp(Color("e8edff"),smoothstep(0.0,0.8,maxf(0.0,elevation/65.0))),
		"elevation": elevation,
		"azimuth": -25.0+(hour-8.0)*15.0,
	}
