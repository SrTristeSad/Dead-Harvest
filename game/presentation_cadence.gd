extends RefCounted
## Presentation-only cadence. No gameplay simulation time is discarded.
const MAP_INTERVAL: float=1.0/12.0
var elapsed: float=0.0
var first: bool=true
var updates: int=0

func due(dt: float,interval: float=MAP_INTERVAL) -> bool:
	interval=maxf(0.001,interval)
	elapsed+=maxf(dt,0.0)
	if not first and elapsed+0.000001<interval: return false
	if first:
		first=false
		elapsed=0.0
	else:
		# Do not issue multiple redraws after a hitch.
		elapsed=fmod(elapsed,interval) if elapsed>=interval else 0.0
	updates+=1
	return true
