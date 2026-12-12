extends RefCounted
# Small footprints use a local 12 m broad phase. Geometry and lighting remain batched.
const SIZE=12.
const HIT=[[], "street-fixture", Color("65706f"), 2.8]

static func put(bins:Dictionary,p:Vector2,radius:float):
	var lo=Vector2i(((p-Vector2.ONE*radius)/SIZE).floor())
	var hi=Vector2i(((p+Vector2.ONE*radius)/SIZE).floor())
	for x in range(lo.x,hi.x+1):
		for z in range(lo.y,hi.y+1):
			var key=Vector2i(x,z)
			if not bins.has(key): bins[key]=[]
			bins[key].append([p,radius*radius])

static func fixture(bins:Dictionary,key:String,xf:Transform3D):
	var p=Vector2(xf.origin.x,xf.origin.z)
	if key=="light":
		put(bins,p,.34)
	elif key=="bus_stop":
		var right=Vector2(xf.basis.x.x,xf.basis.x.z)
		var rear=Vector2(xf.basis.z.x,xf.basis.z.z)*-.68
		# Keep the front of the shelter, sidewalk and boarding area traversable.
		# The contiguous capsules cover the glass wall and the bench under it.
		for i in range(-4,5): put(bins,p+right*(i*.5)+rear,.37)
		for i in [-2,2]: put(bins,p+right*i+rear*.37,.34)

static func hit(bins:Dictionary,p:Vector2)->bool:
	for a in bins.get(Vector2i((p/SIZE).floor()),[]):
		if p.distance_squared_to(a[0])<a[1]: return true
	return false
