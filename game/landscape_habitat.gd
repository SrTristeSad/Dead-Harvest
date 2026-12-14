extends RefCounted
## Visual-only environmental mask: red = forest floor, green = riparian influence,
## blue = current living canopy (updated when trees are felled or restored).
## One small texture shared by terrain shading and ground cover placement.
const MAP = preload("res://game/map_layout.gd")
const SIZE := 120
const EDGE := MAP.EDGE
const STEP := EDGE*2.0/SIZE
const SHORE_RADIUS := 5.5

static func point_at(x: int,z: int) -> Vector2:
	return Vector2((float(x)+0.5)*STEP-EDGE,(float(z)+0.5)*STEP-EDGE)

static func pixel_at(point: Vector2) -> Vector2i:
	return Vector2i(clampi(floori((point.x+EDGE)/STEP),0,SIZE-1),clampi(floori((point.y+EDGE)/STEP),0,SIZE-1))

static func sample(mask: Image,point: Vector2) -> Color:
	if mask==null or mask.is_empty(): return Color.BLACK
	# Match the shader's linear sampling between pixel centers.
	var uv: Vector2=(point+Vector2.ONE*EDGE)/STEP-Vector2.ONE*0.5
	var x: int=floori(uv.x)
	var z: int=floori(uv.y)
	var a: Color=mask.get_pixel(clampi(x,0,SIZE-1),clampi(z,0,SIZE-1))
	var b: Color=mask.get_pixel(clampi(x+1,0,SIZE-1),clampi(z,0,SIZE-1))
	var c: Color=mask.get_pixel(clampi(x,0,SIZE-1),clampi(z+1,0,SIZE-1))
	var d: Color=mask.get_pixel(clampi(x+1,0,SIZE-1),clampi(z+1,0,SIZE-1))
	return a.lerp(b,fposmod(uv.x,1.0)).lerp(c.lerp(d,fposmod(uv.x,1.0)),fposmod(uv.y,1.0))

static func stamp(mask: Image,point: Vector2,radius: float,shore: bool,canopy: bool=false) -> void:
	var low: Vector2i=pixel_at(point-Vector2.ONE*radius)
	var high: Vector2i=pixel_at(point+Vector2.ONE*radius)
	for z in range(low.y,high.y+1):
		for x in range(low.x,high.x+1):
			var distance: float=point_at(x,z).distance_to(point)
			if distance>=radius: continue
			var strength: float=1.0-smoothstep(radius*0.20,radius,distance)
			var old: Color=mask.get_pixel(x,z)
			if canopy:
				old.b=1.0-(1.0-old.b)*(1.0-strength)
			elif shore:
				old.g=maxf(old.g,strength)
			else:
				# Nearby trees gradually merge their forest-floor patches.
				old.r=1.0-(1.0-old.r)*(1.0-strength)
			mask.set_pixel(x,z,old)

static func make_mask(terrain,trees: Array) -> Image:
	var image:=Image.create(SIZE,SIZE,false,Image.FORMAT_RGB8)
	image.fill(Color.BLACK)
	var wet:=PackedByteArray()
	wet.resize(SIZE*SIZE)
	for z in range(SIZE):
		for x in range(SIZE):
			var p: Vector2=point_at(x,z)
			wet[z*SIZE+x]=1 if terrain.water_depth(p.x,p.y)>0.04 else 0
	# Only stamp wet cells adjoining dry land, not the entire river/lake bed.
	for z in range(1,SIZE-1):
		for x in range(1,SIZE-1):
			var index: int=z*SIZE+x
			if wet[index]==0: continue
			if wet[index-1]!=0 and wet[index+1]!=0 and wet[index-SIZE]!=0 and wet[index+SIZE]!=0: continue
			stamp(image,point_at(x,z),SHORE_RADIUS,true)
	for entry in trees:
		var at: Vector3=entry.at
		var height: float=clampf(float(entry.get("height",4.5)),1.0,8.0)
		stamp(image,Vector2(at.x,at.z),clampf(height*0.95,2.6,6.0),false)
	refresh_canopy(image,trees)
	return image

static func refresh_canopy(mask: Image,trees: Array) -> void:
	# Preserve the generated soil and shoreline. Only the live canopy changes.
	var data: PackedByteArray=mask.get_data()
	for i in range(2,data.size(),3): data[i]=0
	mask.set_data(SIZE,SIZE,false,Image.FORMAT_RGB8,data)
	for entry in trees:
		var at: Vector3=entry.at
		var height: float=clampf(float(entry.get("height",4.5)),1.0,8.0)
		var pine: bool=bool(entry.get("pine",false))
		# Wider broadleaf crowns have a larger soft ambient influence.
		var radius: float=clampf(height*(0.66 if pine else 0.82),2.6,6.2)
		stamp(mask,Vector2(at.x,at.z),radius,false,true)
