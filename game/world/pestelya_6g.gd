extends RefCounted
## Stand-alone shop pavilion on Pestelya, plot 6G, not residential #6.
const F=preload("res://world/street_frame.gd")
const CELL=Vector2i(-2,2)
const RING=[-314.7,575.1,-319.7,555.3,-326.1,557.0,-321.1,576.8]
const HIGH=4.36
const SKIN=Color("a1a8a7")
const DARK=Color("64716e")
const TRIM=Color("c0c5c0")
const SILVER=Color("d1d5ce")
const FRAME=Color("d6d9cf")
const GLASS=Color("52635d")
const BACK=Color("657477")
const GREEN=Color("247a56")
const RED=Color("b65742")
const BLUE=Color("3d5681")
const ASPHALT=Color("666967")
const CONCRETE=Color("8d8880")
const AMBER=Color("b19353")

static func matches(p)->bool:
	if p[0]!=5 or p[1]!=0 or p[3].size()!=1 or p[3][0]!=4 or p[4].size()!=RING.size():return false
	for i in RING.size():
		if not is_equal_approx(p[4][i],RING[i]):return false
	return true

static func apply(b,entry:Dictionary,polys:Array,region,edits:Dictionary,distant:bool,letters)->Array:
	for p in polys:
		if not matches(p):continue
		var ring:=PackedVector2Array()
		var center:=Vector2.ZERO
		for i in range(0,RING.size(),2):
			var v:=Vector2(RING[i],RING[i+1])
			ring.append(v)
			center+=v
		center/=ring.size()
		var y:float=region.altitude(center)
		var paint:=Color(edits.get("-314.7,575.1",SKIN))
		entry.walls.append([[ring],"-314.7,575.1",paint,HIGH])
		for i in ring.size():
			var a:=ring[i]
			var d:=ring[(i+1)%4]
			var m:=(a+d)*.5
			var n:=Vector2(a.y-d.y,d.x-a.x).normalized()
			var f=F.new(b,Vector3(m.x,y,m.y),atan2(n.x,n.y),letters if not distant else null)
			var width:=a.distance_to(d)
			skin(f,width,paint,distant)
			apron(f,width,2.87 if i==0 else 1.05,region)
			match i:
				0: east(f,width,region,distant)
				1: north(f,width,distant)
				2: west(f,width,distant)
				3: south(f,width)
		b.kind=Vector2(4,0)
		b.tint=DARK
		for i in range(0,p[5].size(),3):
			var a:=ring[p[5][i]]
			var d:=ring[p[5][i+1]]
			var e:=ring[p[5][i+2]]
			b.tri(Vector3(a.x,y+HIGH,a.y),Vector3(d.x,y+HIGH,d.y),Vector3(e.x,y+HIGH,e.y))
		return polys.filter(func(other):return not matches(other))
	return polys

static func skin(f,w:float,paint:Color,distant:bool):
	f.panel(0.,1.23,.009,w,4.65,paint)
	f.box(0.,.045,.039,w+.05,.18,.13,DARK)
	f.box(0.,3.79,.038,w+.074,1.15,.27,TRIM)
	f.box(0.,3.24,.113,w+.054,.062,.155,DARK)
	if distant:return
	for j in range(1,4):
		f.panel(0.,3.22+float(j)*.28,.176,w,.018,DARK)
	var cols:=ceili(w/1.157)
	for j in range(1,cols):
		f.panel(w*(float(j)/cols-.5),3.80,.177,.018,1.11,DARK)
	for j in range(1,ceili(w/.56)):
		var x:=w*(j/float(ceili(w/.56))-.5)
		f.panel(x,1.603,.021,.012,3.06,paint.darkened(.09))

static func east(f,w:float,region,distant:bool):
	var door_x:float=-w*.405
	var sample:Vector3=f.at(door_x,0.,.95)
	var floor_y:float=region.altitude(Vector2(sample.x,sample.z))-f.origin.y
	var threshold:=floor_y+.335
	f.box(door_x,1.91,.056,2.12,2.53,.142,DARK)
	f.panel(door_x,threshold+1.145,.134,1.76,2.25,FRAME)
	f.panel(door_x,threshold+1.531,.139,1.54,1.20,GLASS,6)
	f.panel(door_x,2.98,.136,1.91,.535,TRIM.darkened(.245))
	f.panel(door_x,threshold+1.14,.146,.069,2.25,FRAME)
	f.panel(door_x,threshold+.955,.145,1.65,.055,FRAME)
	for j in 3:
		var h:=.335-float(j)*.106
		f.box(door_x,floor_y+h*.5-.040,.24+float(j)*.22,2.00+float(j)*.265,h+.077,.468,CONCRETE)
		f.box(door_x,floor_y+h-.026,.454+float(j)*.22,2.00+float(j)*.265,.042,.064,AMBER)
	var x0:=door_x+1.04
	var x1:=w*.354
	var x:=(x0+x1)*.5
	var len:=x1-x0
	f.panel(x,1.80,.064,len+.1,1.542,DARK)
	f.panel(x,1.80,.078,len,1.416,FRAME)
	f.panel(x,1.80,.083,len-.13,1.292,GLASS,6,0.,Vector2(4,1))
	var count:=6 if distant else 9
	for j in range(1,count):
		var at:=lerpf(x0,x1,float(j)/count)
		if not distant:
			f.panel(at+.092,1.8,.090,(len/count)*.43,1.27,GLASS.lightened(float((j*13)%8)*.025),6)
		f.box(at,1.8,.109,.043,1.41,.051,FRAME)
	f.box(x,1.08,.104,len+.11,.054,.118,TRIM)
	far_door(f,w*.405,distant)
	if not distant:
		f.box(door_x+.12,threshold+1.06,.18,.197,.022,.042,DARK)
		f.box(door_x-.11,threshold+1.06,.18,.197,.022,.042,DARK)
		f.box(door_x+1.42,floor_y+.31,.493,.31,.56,.36,DARK.lightened(.14))

static func far_door(f,x:float,distant:bool):
	f.box(x,1.224,.102,2.38,2.41,.246,SKIN.darkened(.16))
	f.panel(x,1.358,.232,1.068,2.22,FRAME.darkened(.31))
	f.panel(x,1.661,.236,.75,1.18,GLASS,6)
	var segments:=5 if distant else 12
	for j in segments:
		var a:=PI*float(j)/segments
		var c:=PI*float(j+1)/segments
		var v0:Vector3=f.at(x+1.245*cos(a),2.84+.70*sin(a),-.07)
		var v1:Vector3=f.at(x+1.245*cos(a),2.84+.70*sin(a),1.03)
		var v2:Vector3=f.at(x+1.245*cos(c),2.84+.70*sin(c),1.03)
		var v3:Vector3=f.at(x+1.245*cos(c),2.84+.70*sin(c),-.07)
		f.b.kind=Vector2(4,0)
		f.b.tint=SILVER
		f.b.quad(v0,v1,v2,v3,(v3-v0).cross(v1-v0).normalized())
		if not distant:
			f.tube(Vector3(x+1.245*cos(a),2.84+.70*sin(a),1.041),Vector3(x+1.245*cos(c),2.84+.70*sin(c),1.041),.025,FRAME)
	f.box(x,2.835,.484,2.48,.078,1.123,SILVER)

static func north(f,w:float,distant:bool):
	# Neutralize this service side: entrance details visible only in 2022.
	f.panel(0.,1.385,.023,w-.16,2.71,BACK)
	for x in [-w*.245,w*.225]:
		f.panel(x,3.813,.18,.55,.54,DARK)
		f.panel(x,3.813,.188,.391,.375,GLASS,6)
	f.panel(w*.26,1.18,.028,.89,2.22,DARK)
	f.box(-.97,2.67,.057,3.91,.135,.321,BACK.darkened(.24))
	if not distant:
		f.box(w*.69-1.02,.55,.047,.068,.397,.127,DARK)

static func west(f,w:float,distant:bool):
	var x:=w*.414
	f.box(x,3.81,.196,1.75,.42,.076,BLUE)
	f.word(x-.20,3.834,.236,"ПЕСТЕЛЯ",.104,1.13,FRAME)
	f.word(x+.64,3.822,.236,"6Г",.151,.30,FRAME)
	if distant:return
	var edge:=w*.48
	f.tube(Vector3(edge,3.31,.151),Vector3(edge,.42,.124),.047,SILVER)
	f.tube(Vector3(edge,.42,.124),Vector3(edge,.084,.213),.046,SILVER)
	f.tube(Vector3(edge,3.31,.151),Vector3(edge-.269,3.42,.204),.047,SILVER)
	for y in [.72,2.06]:
		f.box(edge,y,.14,.145,.036,.091,DARK)

static func south(f,w:float):
	f.box(0.,3.80,.19,w-.14,.98,.073,GREEN)
	for y in [3.4,3.47]:
		f.panel(0.,y,.228,w-.21,.027,RED)
	f.word(0.,3.83,.231,"ПРОДУКТЫ",.275,w*.72,RED)

static func apron(f,w:float,depth:float,region):
	var spans:=maxi(1,ceili(w/4.))
	for i in spans:
		var l:=w*(float(i)/spans-.5)
		var r:=w*(float(i+1)/spans-.5)
		var a:=surface(f,region,l,.015)
		var b:=surface(f,region,r,.015)
		var c:=surface(f,region,r,depth)
		var d:=surface(f,region,l,depth)
		f.b.tint=ASPHALT
		f.b.kind=Vector2(1,0)
		f.b.quad(a,b,c,d,Vector3.UP,Vector2(l,0.)*.5,Vector2(r,depth)*.5)

static func surface(f,region,x:float,z:float)->Vector3:
	var p:Vector3=f.at(x,0.,z)
	p.y=region.altitude(Vector2(p.x,p.z))+.031
	return p
