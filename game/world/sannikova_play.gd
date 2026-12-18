extends RefCounted
const Frame=preload("res://world/street_frame.gd")
const Solid=preload("res://world/street_solids.gd")
const BLUE=Color("23529a")
const SUN=Color("f6ac26")
const STEEL=Color("bbc3c5")
const WHITE=Color("efece1")
const RED=Color("c74232")
const GREEN=Color("426c59")
const TRACK=Color("864641")
# Anchor, width, length, yaw, layout. Long axis follows local Z.
const YARDS=[
	[Vector2(-1618.6,1157),35.,65.,-.48,"field"],
	[Vector2(-1631.7,1112),15.,26.,-.51,"basket"],
	[Vector2(-1646,1095),11.,20.,1.06,"gym"],
	[Vector2(-1706.3,1244),14.,32.,-.012,"rink"],
	[Vector2(-1725,1263),9.,5.,0.,"bars"],
	[Vector2(-1730,1245),16.,19.,0.,"red"],
	[Vector2(-1770,1207),7.,24.,0.,"long"],
	[Vector2(-1759,1125),8.,30.,0.,"long"],
	[Vector2(-1674,1251),16.,24.,PI/2,"sand"],
	[Vector2(-1592.5,1196.5),14.,20.,-.52,"garden"],
	[Vector2(-1825.5,1364.5),15.,52.,0.,"garden"],
	[Vector2(-1963,1353),11.,27.,-.05,"red"],
	[Vector2(-2041,1204),12.,14.,.04,"basket"],
	[Vector2(-1575,866),12.,17.,-.5,"sand"],
	[Vector2(-1559,876),13.,22.,1.07,"basket"],
	[Vector2(-1621,825),12.,24.,1.06,"long"],
	[Vector2(-1646,816),12.,18.,1.06,"basket"],
	[Vector2(-1410,1365),11.,13.,.56,"sand"]
]

static func clear(q:Vector2):
	if q.x< -2060 or q.x> -1395 or q.y<795 or q.y>1400: return false
	for a in YARDS:
		var v=(q-a[0]).rotated(a[3]).abs()
		if a[4]=="field":
			if Vector2(v.x,maxf(0.,v.y-25.)).length()<23.: return true
		elif v.x<a[1]*.5+.7 and v.y<a[2]*.5+.7: return true
	return false

static func replaces_fixture(key,point):
	return key in ["playground","basketball","soccer","gymnastics","ice_hockey","pitch"] and clear(point)

static func build(d,id,b,groups,entry):
	for a in YARDS:
		if d.owns(id,a[0]):
			var yard=new()
			yard.district=d
			yard.batch=b
			yard.bins=entry.solids
			yard.make(a,groups)

var district
var batch
var bins
var center:Vector2
var angle:float

func ground(x,z):
	return center+Vector2(x,z).rotated(-angle)

func frame(x,z,turn=0.):
	return Frame.new(batch,district.region.point(ground(x,z),.09),angle+turn)

func block(f,x,z,r=.29):
	var p=f.at(x,0,z)
	Solid.put(bins,Vector2(p.x,p.z),r)

func paint(x,z,w,h,col=WHITE,y=.124):
	district.paving(batch,ground(x,z),angle,Vector2(w,h),col,y,4)

func make(a,groups):
	center=a[0]
	angle=a[3]
	var w=a[1]
	var h=a[2]
	var mode=a[4]
	var surface=TRACK
	if mode in ["gym","bars","field","garden"]: surface=GREEN
	if mode=="sand": surface=Color("c5aa79")
	if mode=="rink": surface=Color("758e96")
	paint(0,0,w+.38,h+.38,Color("85817b"),.066)
	paint(0,0,w,h,surface,.092)
	if mode in ["field","basket","rink"]:
		court(w,h,mode)
		return
	if mode=="bars":
		parallel(frame(0,0,PI/2))
		return
	if mode=="gym":
		for i in [-3,0,3]:
			parallel(frame(i,5))
			ladder(frame(i,-4),2.4+i*.1)
		return
	var accent=BLUE if mode in ["red","long"] else Color("238581")
	tower(frame(0,-h*.23),accent)
	swings(frame(0,h*.27),accent)
	if h>25: ladder(frame(0,0),2.1)
	if h>40:
		tower(frame(0,21,PI),RED)
		parallel(frame(0,-21))
	if w>=11:
		var x=w*.5-2.
		var f=frame(x,0)
		paint(x,0,2.5,2.5,Color("ddc595"))
		for s in [-1,1]:
			f.box(0,.16,s*1.25,2.7,.26,.17,SUN)
			f.box(s*1.25,.16,0,.17,.26,2.45,accent)
			for j in [-1,0,1]:
				block(f,j,s*1.25,.52)
			block(f,s*1.25,0,.7)
		ladder(frame(-x,-2,PI/2),1.85)
	for s in [-1,1]:
		var q=ground(s*(w*.5-.67),minf(4.1,h*.34))
		district.add(groups,"bench",district.region.point(q,.1),angle-s*PI/2)

func parallel(f):
	for x in [-.32,.32]:
		for z in [-.94,.94]:
			f.box(x,.56,z,.102,1.28,.102,BLUE)
			f.box(x,.04,z,.23,.08,.23,STEEL)
			f.box(x,1.17,z,.14,.11,.14,BLUE)
			block(f,x,z)
		f.tube(Vector3(x,1.21,-1.12),Vector3(x,1.21,1.12),.029,STEEL)
		for z in [-.48,0.,.48]: block(f,x,z)

func ladder(f,h):
	for x in [-1.25,0.,1.25]:
		f.box(x,h*.5,0,.11,h+.25,.11,BLUE)
		f.box(x,h+.13,0,.14,.1,.14,SUN)
		block(f,x,0)
	for i in range(1,9):
		f.box(-.625,h*i/8,0,1.25,.046,.046,STEEL)
	f.box(.625,h,0,1.25,.05,.05,SUN)
	block(f,-.625,0,.44)

func swings(f,c):
	for x in [-2.,2.]:
		for s in [-1.,1.]:
			f.tube(Vector3(x,-.15,s*1.12),Vector3(x,2.55,0),.065,c)
			block(f,x,s*.86,.36)
		f.box(x,1.,0,.09,.1,1.36,SUN)
		block(f,x,0,.55)
	f.box(0,2.52,0,4.38,.14,.16,SUN)
	for x in [-.94,.94]:
		for s in [-1,1]:
			f.tube(Vector3(x+s*.29,.5,0),Vector3(x+s*.4,2.5,0),.017,STEEL)
			f.box(x+s*.4,2.44,0,.1,.19,.21,RED)
		f.box(x,.49,0,.65,.092,.38,Color("353638"))
		block(f,x,0,.44)

func tower(f,c):
	f.box(0,1.36,0,1.56,.16,1.52,Color("91644a"))
	for s in [-1,1]:
		for k in [-1,1]:
			f.box(s*.68,1.48,k*.66,.117,3.22,.117,c)
			block(f,s*.68,k*.66,.38)
		f.box(s*.68,2.14,0,.086,.1,1.34,SUN)
		for j in range(-2,3): f.box(s*.68,1.77,j*.215,.052,.7,.055,RED)
		f.tube(Vector3(s*.84,3.,0),Vector3(0,3.68,0),.075,c)
		f.tube(Vector3(s*.53,.71,-2.04),Vector3(s*.53,2.17,-.69),.049,c)
		for j in range(5):
			f.box(s*.53,.35+j*.27,-2.04+j*.27,.07,.8,.07,SUN)
	for j in range(12):
		var x=(j-5.5)*.157
		f.box(x,3.66-absf(x)*.79,0,.17,.16,1.9,RED if j<6 else SUN)
	for j in range(5):
		f.box(0,.152+j*.25,-2.04+j*.27,1.1,.12,.32,Color("bc8b55"))

	# Stainless bed and raised runners share the same transition profile.
	var path=[Vector2(.74,1.43),Vector2(1.06,1.38),Vector2(2.88,.33),Vector2(3.18,.26),Vector2(3.6,.26)]
	for j in range(4):
		var a=path[j]
		var b=path[j+1]
		batch.kind=Vector2(4,0)
		batch.tint=STEEL
		var p=f.at(0,a.y,a.x)
		var q=f.at(0,b.y,b.x)
		var u=f.right*.45
		batch.quad(p-u,p+u,q+u,q-u,(q-p).cross(f.right).normalized())
		for s in [-.44,.44]:
			f.tube(Vector3(s,a.y+.054,a.x),Vector3(s,b.y+.054,b.x),.09,SUN)
	for s in [-.35,.35]: f.box(s,.1,3.26,.09,.32,.09,c)


func ring(radius,width,z,col,y):
	for i in range(48):
		var pts=[]
		for step in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
			var t=TAU*(i+step.x)/48.
			var v=Vector2.from_angle(t)*(radius+step.y*width)
			v.y+=z if i<24 else -z
			pts.append(district.region.point(ground(v.x,v.y),y))
		batch.kind=Vector2(4,0)
		batch.tint=col
		batch.quad(pts[0],pts[1],pts[2],pts[3],Vector3.UP)
	if z>0:
		for s in [-1,1]: paint(s*(radius+width*.5),0,width,z*2,col,y)

func court(w,h,mode):
	var x=w*.5-1
	var z=h*.5-1.4
	if mode=="field":
		ring(18.,4.,24.,TRACK,.103)
		for i in range(5): ring(18.+i,.067,24.,WHITE,.136)
		for i in range(9): paint((i-4)*3.7,0,3.7,h,Color("49775a") if i%2 else GREEN,.107)
	paint(0,0,2*x,.1,RED if mode=="rink" else WHITE)
	ring(minf(x*.32,5.),.095,0,WHITE,.135)
	for s in [-1,1]:
		paint(s*x,0,.1,2*z)
		paint(0,s*z,2*x,.1)
		var depth=minf(z*.52,9)
		paint(0,s*(z-depth),x,.1)
		for k in [-1,1]: paint(k*x*.5,s*(z-depth*.5),.1,depth)
		var f=frame(0,s*z,PI if s==1 else 0.)
		if mode=="basket":
			f.box(0,1.62,-.81,.14,3.5,.14,BLUE)
			block(f,0,-.81)
			f.box(0,3.39,-.08,.11,.12,1.55,BLUE)
			f.box(0,3.43,.68,1.8,1.06,.09,WHITE)
			for k in [-1,1]:
				f.box(k*.3,3.29,.736,.045,.48,.015,RED)
				f.box(0,3.29+k*.22,.736,.6,.045,.015,RED)
			for i in range(12):
				var a=Vector3(.238,0,0).rotated(Vector3.UP,TAU*i/12)
				var p=Vector3(0,3.05,.98)
				f.tube(p+a,p+a.rotated(Vector3.UP,PI/6),.021,RED)
				f.tube(p+a,p+a*.68-Vector3.UP*.39,.008,WHITE)
		else:
			var r=2.5 if mode=="field" else 1.18
			var top=2.1 if mode=="field" else 1.42
			for k in [-1,1]:
				f.box(k*r,top*.5,0,.1,top+.15,.1,WHITE)
				f.tube(Vector3(k*r,top,0),Vector3(k*r,0,-1),.044,STEEL)
				block(f,k*r,0)
			f.box(0,top,0,2*r,.1,.1,WHITE)
			for i in range(1,10): f.box(0,top*i/10,i*.1-1,2*r,.018,.018,WHITE)
			for i in range(-9,10):
				f.tube(Vector3(i*r*.1,top,0),Vector3(i*r*.1,0,-1),.009,WHITE)
				block(f,i*r*.1,-.93,.32)
		if mode=="rink":
			for j in range(-16,16):
				if j in [-1,0]: continue
				board(frame(s*w*.5,j+.5,PI/2))
			for j in range(-7,7): board(frame(j+.5,s*h*.5))

func board(f):
	f.box(0,.51,0,1.01,1.17,.11,WHITE)
	f.box(0,1.1,0,1.01,.093,.15,BLUE)
	f.box(0,.1,0,1.01,.19,.14,SUN)
	block(f,0,0,.54)
