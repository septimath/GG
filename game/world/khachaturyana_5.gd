extends RefCounted
## The paired blue ribbon façade photographed from Khachaturyana street.
const F=preload("res://world/street_frame.gd")
const CELL=Vector2i(-8,5)
const HEAD=[-1948.8,1412.0,-1949.1,1394.6]
const CENTER=Vector2(-1976.98,1403.64)
const VIEW=Vector2(-1973.65,1441.28)
const PORCH_VIEW=Vector2(-1997.02,1428.75)
const LOOK=Vector2(-1977.08,1412.30)
const ENTRY_LOOK=Vector2(-1995.77,1412.36)
const HEIGHT=23.6
const BLUE=Color("3e83a5")
const EDGE=Color("c5c7bc")
const LIGHT=Color("aebcbc")
const NEUTRAL=Color("8f9391")
const GLASS=Color("5d747b")
const CAP=Color("59676c")
const KEY="khachaturyana-5-office"

static func matches(p)->bool:
	return p[0]==5. and p[1]==0. and p[3].size()==1 and int(p[3][0])==4 and p[4].slice(0,4)==HEAD

static func apply(b,entry:Dictionary,polys:Array,region,far:bool)->Array:
	var exact:=polys.filter(matches)
	if exact.size()!=1: return polys
	var p=exact[0]
	var ring:=PackedVector2Array()
	for i in range(0,p[4].size(),2): ring.append(Vector2(p[4][i],p[4][i+1]))
	entry.walls.append([[ring],KEY,BLUE,p[0]])
	draw(b,ring,region,far)
	return polys.filter(func(other):return other!=p)

static func draw(b,ring:PackedVector2Array,region,far:bool):
	var base:float=region.altitude(CENTER)
	for i in ring.size():
		var a:=ring[i]
		var d:=ring[(i+1)%ring.size()]
		var c:=(a+d)*.5
		var n:=(d-a).orthogonal().normalized()
		if Geometry2D.is_point_in_polygon(c+n*.2,ring): n=-n
		var f=F.new(b,Vector3(c.x,base,c.y),atan2(n.x,n.y))
		var w:=a.distance_to(d)
		var y:=minf(base,minf(region.altitude(a),region.altitude(d)))-base-.31
		if n.y>.89 and w>48.:
			south(f,w,y,far,region)
		else:
			# Visible return is pale, but no verified back rows were available.
			f.panel(0.,(HEIGHT+y)*.5,0.,w,HEIGHT-y,NEUTRAL,26,4.,Vector2(maxf(1.,w/3.),7.))
			f.panel(0.,(.57+y)*.5,.021,w,.57-y,Color("747975"))
			f.box(0.,HEIGHT-.10,.04,w,.14,.22,CAP)
			if w<20.:
				f.box(w*.5-.64,HEIGHT*.5,.079,1.14,HEIGHT,.17,EDGE)
	b.box(Vector3(CENTER.x,base+HEIGHT-.045,CENTER.y),Vector3(56.27,.125,17.385),CAP,.011)
	if not far: b.box(Vector3(CENTER.x-.80,base+HEIGHT+.38,CENTER.y-2.09),Vector3(5.58,.69,2.06),NEUTRAL,.011)

static func south(f:F,w:float,lo:float,far:bool,region):
	f.panel(0.,(3.75+lo)*.5,.018,w,3.75-lo,EDGE,26,4.,Vector2(16,1))
	f.panel(0.,(.71+lo)*.5,.023,w,.71-lo,Color("757a77"))
	f.panel(0.,(HEIGHT+3.75)*.5,0.,w,HEIGHT-3.75,BLUE,26,4.,Vector2(30.,16.))
	for sign_ in [-1.,1.]:
		var s:float=sign_
		f.box((w*.5-.49)*s,(HEIGHT+lo)*.5,.022,.93,HEIGHT-lo,.19,EDGE)
		f.box((w*.5-.93)*s,(HEIGHT+lo)*.5,.118,.12,HEIGHT-lo,.21,BLUE.darkened(.32))
	f.box(0.,HEIGHT-.09,.077,w,.17,.28,BLUE.darkened(.34))
	var inner:=w-1.84
	var pitches:=[4.91,6.72,9.20,10.97,13.42,15.12,17.66,19.31,21.76]
	for j in pitches.size():
		glazing(f,inner,pitches[j],j,far)
	for i in 18:
		var x:=inner*(float(i)+.5)/18.-inner*.5
		if absf(x+18.)<6.: continue
		f.panel(x,2.00,.055,inner/19.,2.21,Color("9caaa8"),6)
		var glass:=GLASS.lightened(.08 if i%3==1 else .0)
		f.panel(x,2.03,.068,inner/21.,2.06,glass,6)
	var q:=f.at(-18.25,0.,3.52)
	var ground:float=region.altitude(Vector2(q.x,q.z))
	entrance(F.new(f.b,f.at(-18.25,ground-f.origin.y,.032),f.yaw),far,region)

static func glazing(f:F,w:float,y:float,seed:int,far:bool):
	const H:=.962
	f.panel(0.,y,.031,w,H,LIGHT,6)
	f.box(0.,y-.495,.067,w,.069,.128,Color("8c9f9f"))
	f.box(0.,y+.496,.062,w,.062,.115,CAP.lightened(.16))
	const SLOTS:=35
	var step:=w/SLOTS
	for i in SLOTS:
		var x:=(float(i)+.5-SLOTS*.5)*step
		var blank:=(i*13+seed*23)%19 in [1,2,11]
		var shade:=(float((i*17+seed*29)%17)-8.)*.013
		var c:=LIGHT.lerp(EDGE,.74) if blank else GLASS.lightened(shade)
		f.panel(x,y,.049,step-.073,H-.109,c,4 if blank else 6)
		if not far:
			f.panel(x+.21,y,.057,.038,H-.102,EDGE)
			if i%8==3 and seed%3!=2:
				f.box(x+.06,y-.659,.149,.43,.284,.213,LIGHT)

static func entrance(f:F,far:bool,region):
	const W:=10.52
	f.box(0.,3.35,1.88,W,.364,3.77,BLUE)
	f.box(0.,3.53,1.92,W+.12,.079,3.86,BLUE.lightened(.10))
	f.box(0.,3.12,1.88,W-.19,.087,3.63,CAP)
	for x in [-4.64,-1.66,1.61,4.55]: f.box(x,1.68,3.31,.243,3.11,.248,EDGE)
	f.panel(0.,1.63,.038,W-.25,3.18,Color("8f9794"),6)
	for x in [-3.68,-2.53,-1.11,0.,1.10,2.51,3.67]:
		f.panel(x,1.69,.069,.916,2.72,GLASS.darkened(.12),6)
		f.panel(x,1.69,.087,.044,2.72,LIGHT)
	f.panel(0.,.20,.105,W-.21,.346,Color("a9aaa1"))
	if not far:
		for x in [-3.66,-1.25,1.25,3.67]:
			f.box(x,3.07,2.83,.165,.076,.141,EDGE)
		var pts:=[f.at(-W*.51,0.,.12),f.at(W*.51,0.,.12),f.at(W*.51,0.,4.79),f.at(-W*.51,0.,4.79)]
		var uv:=PackedVector3Array()
		for p:Vector3 in pts: uv.append(region.point(Vector2(p.x,p.z),.085))
		f.b.kind=Vector2(22,0)
		f.b.tint=Color("90908a")
		f.b.quad(uv[0],uv[1],uv[2],uv[3],Vector3.UP)
		if f.b.paving!=null:
			var c:Vector3=(uv[0]+uv[2])*.5
			f.b.paving.append([Vector2(c.x,c.z),Vector2(W*.51,2.335),f.yaw])
