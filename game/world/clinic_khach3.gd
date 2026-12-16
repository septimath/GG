extends RefCounted
## ДГП 110 ф. 1: only mapped 3-storey building on Khachaturyana 3.
const F=preload("res://world/street_frame.gd")
const CELL=Vector2i(-8,5)
const HEAD=[-2057.7,1416.7,-2057.7,1414.0]
const FRONT_EDGE=3
const VIEW=Vector2(-2047.5,1451.3)
const LOOK=Vector2(-2043.75,1428.94)
const CORNER_VIEW=Vector2(-2078.26,1434.75)
const CORNER_LOOK=Vector2(-2053.72,1423.)
const IVORY=Color("d2cabb")
const DARK=Color("353f46")
const STONE=Color("4c5050")
const GLASS=Color("54676f")
const GREEN=Color("88b846")
const STEEL=Color("929c9a")

static func matches(p)->bool:
	return p[0]==11. and p[1]==0. and p[3].size()==1 and int(p[3][0])==8 and p[4].slice(0,4)==HEAD

static func apply(b,entry:Dictionary,polys:Array,region,edits:Dictionary,distant:bool,letters)->Array:
	var found:=polys.filter(matches)
	if found.size()!=1: return polys
	var body=found[0]
	var ring:=PackedVector2Array()
	for i in range(0,body[4].size(),2):
		ring.append(Vector2(body[4][i],body[4][i+1]))
	var base:float=region.altitude(LOOK)
	var key:="-2057.7,1416.7"
	var paint:=Color(edits.get(key,IVORY))
	for i in ring.size():
		var a:=ring[i]
		var d:=ring[(i+1)%ring.size()]
		var mid:=(a+d)*.5
		var axis:=a.direction_to(d)
		var n:=Vector2(axis.y,-axis.x)
		if Geometry2D.is_point_in_polygon(mid+n*.17,ring): n=-n
		var f=F.new(b,Vector3(mid.x,base,mid.y),atan2(n.x,n.y),null if distant else letters)
		var bottom:float=minf(region.altitude(a),region.altitude(d))-base-.35
		face(f,a.distance_to(d),i,bottom,paint,distant)
		if i==FRONT_EDGE: portal(f,region,distant,paint)
	b.kind=Vector2(4,0)
	b.tint=Color("676b6b")
	for j in range(0,body[5].size(),3):
		var a:=ring[int(body[5][j])]
		var c:=ring[int(body[5][j+1])]
		var d:=ring[int(body[5][j+2])]
		b.tri(Vector3(a.x,base+11.,a.y),Vector3(c.x,base+11.,c.y),Vector3(d.x,base+11.,d.y))
	entry.walls.append([[ring],key,paint,11.])
	return polys.filter(func(p):return p!=body)

static func face(f,w:float,edge:int,bottom:float,paint:Color,distant:bool):
	f.panel(0,(11.+bottom)*.5,0,w,11.-bottom,paint)
	f.panel(0,(bottom+.51)*.5,.055,w,.51-bottom,STONE)
	for y in [3.38,6.51,9.61]:
		f.box(0,y,.078,w,.207,.187,paint.lightened(.073))
	f.panel(0,10.68,.024,w,.34,DARK)
	f.box(0,10.91,.044,w,.141,.155,DARK)
	if w<6.: return
	var columns:=maxi(2,roundi(w/3.24))
	if edge in [2,4]: columns=2
	var pitch:=(w-(2.1 if edge in [2,4] else .6))/columns
	for i in columns:
		var x:=pitch*(i+.5-columns*.5)
		if edge in [2,4]: x*=1.55
		for row in 3:
			var yy:=1.83+row*3.13
			if edge==FRONT_EDGE and row==0 and absf(x)<3.15: continue
			window(f,x,yy,minf(1.90,pitch*.71),i+row,distant)
	# Tall, finely ribbed pale panels with modeled band caps between floors.
	if not distant and edge in [2,3,4]:
		var ribs:=floori(w/.225)
		for i in ribs:
			var x:=.225*(i+.5-ribs*.5)
			for y in [1.92,5.02,8.16]:
				f.panel(x,y,.013,.029,2.79,paint.darkened(.10))

static func window(f,x:float,y:float,w:float,i:int,distant:bool):
	f.panel(x,y,.058,w+.10,2.44,DARK.darkened(.15))
	f.panel(x,y-.32,.099,w-.08,1.73,GLASS.lightened(float(i%4)*.037),6)
	f.box(x,y+.855,.098,w+.15,.72,.215,DARK)
	f.panel(x,y-.30,.128,.058,1.69,DARK)
	if distant: return
	f.box(x,y-1.22,.139,w+.12,.069,.196,STONE)
	if i%3==0: f.panel(x+w*.225,y-.352,.119,w*.405,1.55,Color("677674"),6)

static func portal(f,region,distant:bool,paint:Color):
	var width:=20.7
	f.box(0,3.47,1.66,width,.61,3.4,paint)
	f.box(0,3.81,1.65,width+.16,.105,3.50,DARK)
	for side in [-1.,1.]:
		var x:float=side*6.64
		f.box(x,.31,1.77,6.96,.61,3.56,STONE)
		f.panel(x,1.98,.61,7.34,2.78,GLASS.darkened(.19),6)
		f.box(x,3.127,3.321,7.29,.094,.11,DARK)
		f.box(x,.656,3.318,7.31,.087,.104,DARK)
		var bars:=8 if distant else 18
		for j in bars:
			f.box(x+7.11*(float(j)/(bars-1)-.5),1.902,3.306,.066,2.52,.165,DARK)
		# Visible wing returns; terminal bays are not solid blocks.
		for j in range(3 if distant else 8):
			f.box(side*10.20,1.906,.52+float(j)*(1.12 if distant else .38),.135,2.54,.071,DARK)
		f.panel(side*.90,1.81,.124,1.54,2.19,DARK)
		f.panel(side*.90,1.80,.167,1.41,2.06,GLASS,6)
		f.panel(side*.90,1.56,.194,1.33,.060,DARK)
	for j in 5:
		var tread:=.345
		f.box(0,.068*(j+1),4.69-tread*j,5.81,.136*(j+1),tread+.022,STONE.lightened(.06))
	if distant: return
	var edges:=[-2.62,2.62]
	for x in edges:
		for j in 3:
			var z:=3.15+j*.73
			f.box(x,.95-j*.201,z,.047,.84,.044,STEEL)
		f.tube(Vector3(x,1.38,3.07),Vector3(x,.98,4.73),.025,STEEL)
	f.word(1.79,3.47,3.385,"МОЯ ПОЛИКЛИНИКА",.34,5.93,Color("e4e6de"))
	var shape:=[Vector2(0,-.215),Vector2(-.153,-.087),Vector2(-.245,.061),Vector2(-.213,.193),Vector2(-.118,.229),Vector2(0,.132),Vector2(.118,.229),Vector2(.213,.193),Vector2(.245,.061),Vector2(.153,-.087),Vector2(0,-.215)]
	for j in range(shape.size()-1):
		f.bar(-1.75+shape[j].x,3.474+shape[j].y,-1.75+shape[j+1].x,3.474+shape[j+1].y,3.394,.038,GREEN)
	f.word(-1.75,3.49,3.398,"М",.162,.119,GREEN)
	f.disc(-2.20,3.48,3.392,.125,Color("d9a946"),8)
	f.box(7.67,.97,4.18,.64,1.93,.078,GREEN)
	f.panel(7.67,1.57,4.225,.49,.109,Color("e2e7ce"))
	f.box(6.05,.36,3.86,2.26,.106,.44,Color("736055"))
	for side in [-.90,.90]:
		f.box(6.05+side,.154,3.87,.095,.306,.341,DARK)
	var tile:=[]
	for p in [Vector2(-10.45,3.37),Vector2(10.45,3.37),Vector2(10.45,8.16),Vector2(-10.45,8.16)]:
		var v:Vector3=f.at(p.x,0.,p.y)
		tile.append(region.point(Vector2(v.x,v.z),.067))
	f.b.kind=Vector2(10,0)
	f.b.tint=Color("ada699")
	f.b.quad(tile[0],tile[1],tile[2],tile[3],Vector3.UP,Vector2.ZERO,Vector2(20.9,4.8))
