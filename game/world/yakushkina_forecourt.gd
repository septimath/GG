extends RefCounted
## Local frame: +x follows the shop frontage south, +z points at the street.
## Shell coordinates are those of the already verified building, not GPS offsets.
const ROAD = Vector2(1,4)
const WALK = Vector2(38,1)
const STONE = Vector2(37,0)
const PAINT = Vector2(4,0)
const TAR = Color("777777")
const PAVEMENT = Color("95918c")
const GRANITE = Color("a6a399")
const MARK = Color("c6c4b9")
const CURB_Z := 3.52
const LOT_END := 15.2
const SIDE_W := 2.15
const ROAD_Y := .078
const WALK_Y := .165

var origin: Vector2
var along: Vector2
var out: Vector2
var region
var b
var far: bool
var half_width: float

func _init(batch, source, ring: PackedVector2Array, distant: bool):
	b = batch
	region = source
	far = distant
	origin = (ring[2] + ring[3]) * .5
	along = ring[2].direction_to(ring[3])
	out = Vector2(-along.y, along.x)
	half_width = ring[2].distance_to(ring[3]) * .5

func pos(x: float, z: float) -> Vector2:
	return origin + along*x + out*z

func point(x: float, z: float, lift: float) -> Vector3:
	return region.point(pos(x,z),lift)

# The outer curb tapers at the ends instead of leaving a raised lip across
# walking approaches. Use the same profile for the cap, walk and curb reveal.
func rim_y(x: float) -> float:
	var inset := minf(x+half_width, half_width+SIDE_W-x)
	return lerpf(ROAD_Y+.009, WALK_Y, smoothstep(.12,1.45,inset))

func surface_y(x: float, z: float, part: int) -> float:
	if part == 1: # street walk: a low edge at the wall meets the existing steps
		return lerpf(.042,rim_y(x),smoothstep(.1,CURB_Z-.16,z))
	if part == 2: # narrow side walk; grade the corner into the west walk
		return lerpf(.042,.069,clampf(-z/2.5,0.,1.))
	if part == 3: return ROAD_Y+.012 # paint follows lot triangles to the DEM
	return ROAD_Y

func mask(boxes, x0: float, x1: float, z0: float, z1: float):
	if boxes != null:
		boxes.append([pos((x0+x1)*.5,(z0+z1)*.5),
			Vector2(x1-x0,z1-z0)*.5,-along.angle()])

func strip(x0: float, x1: float, z0: float, z1: float,
		mode: Vector2, col: Color, part: int):
	var spacing := 4.5 if far else 2.2
	var nx := maxi(1,ceili((x1-x0)/spacing))
	var nz := maxi(1,ceili((z1-z0)/spacing))
	b.kind = mode
	b.tint = col
	for i in nx:
		var s := lerpf(x0,x1,float(i)/nx)
		var t := lerpf(x0,x1,float(i+1)/nx)
		for j in nz:
			var u := lerpf(z0,z1,float(j)/nz)
			var v := lerpf(z0,z1,float(j+1)/nz)
			var uv0 := Vector2(s,u) if mode == STONE else Vector2(.46,.2)
			var uv1 := Vector2(t,v) if mode == STONE else Vector2(.46,.8)
			b.quad(point(s,u,surface_y(s,u,part)),point(t,u,surface_y(t,u,part)),
				point(t,v,surface_y(t,v,part)),point(s,v,surface_y(s,v,part)),
				Vector3.UP,uv0,uv1)

func cap(x0: float, x1: float):
	var nx := maxi(1,ceili((x1-x0)/(4.5 if far else 2.2)))
	b.tint = GRANITE
	b.kind = STONE
	var normal := Vector3(out.x,0,out.y)
	for i in nx:
		var a := lerpf(x0,x1,float(i)/nx)
		var e := lerpf(x0,x1,float(i+1)/nx)
		var p := point(a,CURB_Z,rim_y(a)-.018)
		var q := point(e,CURB_Z,rim_y(e)-.018)
		b.quad(p-Vector3.UP*.18,q-Vector3.UP*.18,q,p,normal,Vector2(a,0),Vector2(e,1))
		b.quad(p,q,point(e,CURB_Z-.026,rim_y(e)),point(a,CURB_Z-.026,rim_y(a)),
			(normal*.018+Vector3.UP*.026).normalized(),Vector2(a,0),Vector2(e,1))
		b.quad(point(a,CURB_Z-.16,rim_y(a)),point(e,CURB_Z-.16,rim_y(e)),
			point(e,CURB_Z-.026,rim_y(e)),point(a,CURB_Z-.026,rim_y(a)),
			Vector3.UP,Vector2(a,0),Vector2(e,.134))

func build(side_length: float):
	# The north service frontage is a different road and the southern lawn
	# stays unpaved. Only the narrow path against the south wall turns east.
	var lo := -half_width
	var hi := half_width+SIDE_W
	var south_length := side_length-.7
	var masks = b.paving
	b.paving = null # three rectangles suffice; avoid one lawn mask per quad
	mask(masks,lo,hi,0.,CURB_Z)
	mask(masks,half_width,hi,-south_length,0.)
	mask(masks,lo+.45,half_width+.95,CURB_Z,LOT_END)
	strip(half_width,hi,-south_length,0.,WALK,PAVEMENT,2)
	strip(lo+.45,half_width+.95,CURB_Z,LOT_END,ROAD,TAR,0)
	# Explicitly split the ends at the two grade transitions.
	var breaks := [lo,lo+1.45,hi-1.45,hi]
	for i in range(breaks.size()-1):
		strip(breaks[i],breaks[i+1],0.,CURB_Z-.16,WALK,PAVEMENT,1)
		cap(breaks[i],breaks[i+1])
	if not far:
		# Several perpendicular dividers are legible; don't infer a measured
		# space count or put permanent cars in the moving service aisle.
		for i in range(-4,5):
			var x := float(i)*2.68
			strip(x-.047,x+.047,CURB_Z+.26,CURB_Z+4.77,PAINT,MARK,3)
	b.paving = masks
