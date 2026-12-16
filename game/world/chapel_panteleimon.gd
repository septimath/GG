extends RefCounted
## The small separate chapel, not St Nicholas's main church or the Lenin-region namesake.
const F=preload("res://world/street_frame.gd")
# Reuse only mesh primitives; the building shape, dimensions and materials below are independent.
const ArchKit=preload("res://world/church_nikola.gd")
const CELL=Vector2i(-8,5)
const HEAD=[-1823.1,1486.4,-1822.8,1480.7]
const CENTER=Vector2(-1826.74,1483.47)
const VIEW=Vector2(-1829.2,1501.8)
const REAR_VIEW=Vector2(-1816.0,1474.2)
const LOOK=Vector2(-1827.45,1483.75)
const BRICK=Color("bc684e")
const RED=Color("913d38")
const MORTAR=Color("667d83")
const IVORY=Color("d5d6d0")
const BLUE=Color("5b9fb6")
const METAL=Color("687880")
const GLASS=Color("293b43")
const BRASS=Color("aa9468")
const KEY="chapel-panteleimon-khachaturyana"

static func matches(p)->bool:
	return p[0]==5. and p[1]==0. and p[3].size()==1 and int(p[3][0])==4 and p[4].slice(0,4)==HEAD

static func apply(b,entry:Dictionary,polys:Array,region,distant:bool)->Array:
	var found:=polys.filter(matches)
	if found.size()!=1: return polys
	var p=found[0]
	var origin:Vector3=region.point(CENTER)
	draw(b,origin,region,distant)
	var ring:=PackedVector2Array()
	for i in range(0,p[4].size(),2): ring.append(Vector2(p[4][i],p[4][i+1]))
	entry.walls.append([[ring],KEY,BRICK,p[0]])
	return polys.filter(func(other):return other!=p)

static func draw(b,o:Vector3,region,far:bool):
	const WIDTH:=7.40
	var body:=o+Vector3(0.,0.,-.06)
	b.box(body+Vector3(0.,.24,0.),Vector3(WIDTH,.67,5.79),RED)
	# Crossed vaults, lead-clad roof panels and narrow bluish/white recesses.
	for side in [-1.,1.]:
		var f=F.new(b,body+Vector3(side*WIDTH*.5,0.,0.),side*PI*.5)
		f.panel(0.,1.63,0.,5.75,3.26,BRICK,8,1,Vector2(5.75,3.26))
		gable(f,.42,1.69,3.22,1.89,2.85,far)
		cross_window(f,.42,1.40,.188,1.06,2.83,far)
		var wing:float=-2.16 if side>0. else 2.16
		niche(f,wing,.88,.092,.68,1.97,far)
		if not far:
			f.tube(Vector3(2.78,.32,.048),Vector3(2.78,3.51,.048),.042,METAL)
	for side in [-1.,1.]:
		var f=F.new(b,body+Vector3(0.,0.,side*2.87),0. if side>0. else PI)
		f.panel(0.,1.63,0.,WIDTH,3.26,BRICK,8,1,Vector2(WIDTH,3.26))
		f=F.new(b,body+Vector3(-.81,0.,side*2.88),f.yaw)
		gable(f,0.,1.66,3.23,1.91,3.00,far)
		if side>0.: entrance(f,region,far)
	b.box(body+Vector3(-.62,4.54,0.),Vector3(3.25,.53,3.25),BRICK)
	b.box(body+Vector3(-.62,4.82,0.),Vector3(3.37,.08,3.37),METAL)
	var core:=body+Vector3(-.62,4.87,0.)
	var n:=14 if far else 28
	ArchKit.turn(b,core,[[0.,1.63],[.12,1.65],[.24,1.61],[2.12,1.61],[2.23,1.69]],n,BRICK)
	ArchKit.turn(b,core,[[2.13,1.665],[2.31,1.71],[2.40,1.70]],n,IVORY)
	if not far:
		for j in 28:
			var t:=TAU*j/28.
			b.box(ArchKit.radial(core+Vector3.UP*2.171,1.666,t),Vector3(.132,.126,.093),IVORY,PI*.5-t)
	var count:=6 if far else 8
	for j in count:
		var a:=TAU*(j+.5)/count
		var d:=Vector3(cos(a),0.,sin(a))
		var f=F.new(b,core+d*1.621,atan2(d.x,d.z))
		niche(f,0.,.33,.043,.62,1.66,far,j%2==1)
	ArchKit.turn(b,core,ArchKit.cap_profile(2.40,1.73,1.06,5 if far else 9),n,METAL,true)
	ArchKit.crosspiece(b,core+Vector3.UP*3.488,.80,far)
	apse(b,body+Vector3(-.81,0.,-2.87),far)

static func gable(f:F,x:float,r:float,y:float,h:float,depth:float,far:bool):
	# Wide cap and projecting arch collar, with thin white inner voussoirs.
	ArchKit.vault_front(f,x,r,y,h,depth,far)
	ArchKit.arch_band(f,x,y,.184,r-.29,h-.30,.100,IVORY,far)
	for sign_ in [-1.,1.]:
		f.box(x+sign_*(r-.236),y*.50,.175,.081,y,.105,IVORY)

static func niche(f:F,x:float,y:float,z:float,w:float,h:float,far:bool,painted:=false):
	ArchKit.arch_patch(f,x,y,z,w+.17,h+.13,MORTAR,far)
	ArchKit.arch_patch(f,x,y+.033,z+.044,w+.071,h+.05,IVORY,far)
	ArchKit.arch_patch(f,x,y+.076,z+.069,w,h-.055,BLUE,far)
	if not painted:
		ArchKit.arch_patch(f,x,y+.17,z+.097,w*.43,h*.71,GLASS,far)
		f.box(x,y+.04,z+.126,w+.18,.061,.165,MORTAR)
	else:
		# Small colored icon panel suggested geometrically; not copied or textured.
		f.panel(x,y+h*.43,z+.107,w*.52,h*.53,Color("6b584a"))
		f.disc(x,y+h*.69,z+.129,w*.22,Color("b49863"),8 if far else 14)
		f.disc(x,y+h*.69,z+.145,w*.133,Color("906c58"),6 if far else 12)

static func cross_window(f:F,x:float,y:float,z:float,w:float,h:float,far:bool):
	# Individual blue cross-shaped reveal with a slender actual glazed opening.
	ArchKit.arch_patch(f,x,y,z,w*.49+.13,h+.10,IVORY,far)
	f.panel(x,y+h*.57,z+.019,w,.49,IVORY)
	ArchKit.arch_patch(f,x,y+.07,z+.047,w*.47,h-.024,BLUE,far)
	f.panel(x,y+h*.57,z+.064,w-.13,.34,BLUE)
	f.panel(x,y+h*.50,z+.09,w*.214,h*.875,GLASS)
	f.box(x,y+.058,z+.101,w*.51,.089,.132,MORTAR)

static func entrance(f:F,region,far:bool):
	ArchKit.arch_patch(f,0.,1.08,.092,1.72,3.24,MORTAR,far)
	ArchKit.arch_patch(f,0.,1.18,.122,1.55,3.08,Color("8d896e"),far)
	for x in [-.36,.36]:
		f.panel(x,2.05,.152,.62,1.74,Color("b0a58a"))
		f.panel(x,2.04,.179,.072,1.14,GLASS)
		f.panel(x,2.18,.183,.311,.084,GLASS)
		f.disc(x+.23,2.06,.196,.022,DARK_HANDLE,6)
	niche(f,0.,2.99,.145,.98,1.00,far,true)
	var r:=1.11
	var n:=7 if far else 14
	for j in n:
		var a:=PI*j/n
		var d:=PI*(j+1)/n
		var pa:=f.at(cos(a)*r,3.45+sin(a)*.90,.17)
		var pd:=f.at(cos(d)*r,3.45+sin(d)*.90,.17)
		ArchKit.q(f.b,METAL,pd,pa,pa+f.normal*1.04,pd+f.normal*1.04)
	ArchKit.arch_band(f,0.,3.45,1.25,1.11,.90,.045,IVORY,far)
	if not far:
		for j in 9:
			var a:=PI*(j+.5)/9.
			var x:=cos(a)*.93
			var y:=3.45+sin(a)*.78
			f.disc(x,y-.11,1.259,.064,IVORY,9)
			f.bar(x,y-.19,x*.73,y-.31,1.26,.028,IVORY)
	stairs(f,region,far)
const DARK_HANDLE=Color("596062")

static func stairs(f:F,region,far:bool):
	const STEPS:=8
	for j in STEPS:
		var z:=3.58-.391*j
		var y:=.064*(j+1)
		f.box(.24,y,z,2.17,y*2.,.405,IVORY.darkened(.09 if j%2 else .05))
		if not far and j%2==0:
			f.box(.93,y*2.+.005,z+.125,.47,.025,.254,MORTAR)
	# The adjacent narrow ramp is a continuous slope, not added steps.
	var a:=f.at(-1.68,0.,3.80)
	var b:=f.at(-.87,0.,3.80)
	var c:=f.at(-.87,1.025,.59)
	var d:=f.at(-1.68,1.025,.59)
	ArchKit.q(f.b,IVORY.darkened(.12),b,a,d,c,10,0,Vector2(.82,3.22))
	if far: return
	var tile:=[]
	for k in [Vector2(-1.87,3.66),Vector2(1.57,3.66),Vector2(1.57,5.41),Vector2(-1.87,5.41)]:
		var p:Vector3=f.at(k.x,0.,k.y)
		tile.append(region.point(Vector2(p.x,p.z),.061))
	ArchKit.q(f.b,IVORY.darkened(.17),tile[0],tile[1],tile[2],tile[3],10,0,Vector2(3.44,1.75))
	for x in [-1.68,-.82,1.38]:
		f.tube(Vector3(x,.67,3.74),Vector3(x,1.85,.60),.032,METAL)
		for j in 8:
			var y:=.74+j*.148
			var z:=3.52-j*.397
			f.tube(Vector3(x,y,z),Vector3(x,y-.67,z),.021,IVORY)
			if j>0: f.tube(Vector3(x,y-.50,z),Vector3(x,y-.43,z+.28),.012,IVORY)

static func half(b,p:Vector3,prof:Array,n:int,paint:Color,wall:bool):
	for j in range(prof.size()-1):
		var lo:=Vector2(prof[j][0],prof[j][1])
		var hi:=Vector2(prof[j+1][0],prof[j+1][1])
		for i in n:
			var a:=-PI+PI*float(i)/n
			var d:=-PI+PI*float(i+1)/n
			ArchKit.q(b,paint,ArchKit.radial(p+Vector3.UP*lo.x,lo.y,a),ArchKit.radial(p+Vector3.UP*lo.x,lo.y,d),
				ArchKit.radial(p+Vector3.UP*hi.x,hi.y,d),ArchKit.radial(p+Vector3.UP*hi.x,hi.y,a),
				8 if wall else 4,1 if wall else 0,Vector2(lo.y*PI/n,hi.x-lo.x))

static func apse(b,p:Vector3,far:bool):
	var n:=9 if far else 18
	half(b,p,[[0.,1.28],[.38,1.28],[.48,1.24],[3.30,1.24],[3.41,1.28]],n,BRICK,true)
	half(b,p,[[0.,1.295],[.39,1.292]],n,RED,true)
	half(b,p,ArchKit.cap_profile(3.42,1.35,.67,5 if far else 8),n,METAL,false)
	var f=F.new(b,p+Vector3(0.,0.,-1.264),PI)
	ArchKit.arch_patch(f,0.,.92,.048,.87,2.17,IVORY,far)
	ArchKit.arch_patch(f,0.,.98,.092,.73,2.04,BLUE,far)
	f.panel(0.,1.89,.17,.087,1.53,RED)
	f.panel(0.,2.19,.178,.59,.093,RED)
	f.bar(-.21,1.65,.23,1.47,.18,.069,RED)
