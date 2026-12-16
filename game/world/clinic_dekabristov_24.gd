extends RefCounted
## ГП 107, головной корпус, Декабристов 24. No stock one-storey shell.
const F=preload("res://world/street_frame.gd")
const CELL=Vector2i(-3,3)
const OUTLINE=[-762.3,949.3,-765.7,955.,-758.7,959.,-755.6,954.,-731.5,968.1,-723.1,953.7,-748.3,939.3,-744.6,933.6,-750.9,929.9,-754.6,936.3,-771.1,926.9,-778.8,939.6]
const CENTER=Vector2(-750.2,946.2)
const TOWER=Vector2(-752.4,943.8)
const TOP=27.15
const WING=24.20
const FRONT=9
const FINISH=Color("d8d4c5")
const SLATE=Color("36414a")
const GLASS=Color("58717e")
const STONE=Color("666965")
const ROOF=Color("666d6e")
const BLUE=Color("3885a9")
const STEEL=Color("9ea7a7")

static func matches(poly:Array)->bool:
	if poly[0]!=5. or poly[1]!=0. or poly[3].size()!=1 or int(poly[3][0])!=12 or poly[4].size()!=OUTLINE.size(): return false
	for i in OUTLINE.size():
		if absf(float(poly[4][i])-OUTLINE[i])>.045: return false
	return true

static func frame(b,a:Vector2,d:Vector2,base:float,letters):
	var tangent:=(d-a).normalized()
	var n:=Vector2(-tangent.y,tangent.x)
	# The official source ring has negative signed area in X/Z.
	return F.new(b,Vector3((a.x+d.x)*.5,base,(a.y+d.y)*.5),atan2(n.x,n.y),letters)

static func build(b,entry,ring:PackedVector2Array,poly:Array,region,key:String,edits:Dictionary,letters,distant:bool)->bool:
	if not matches(poly): return false
	var base:float=region.altitude(CENTER)
	var paint:=Color(edits.get(key,FINISH.to_html(false)))
	for i in ring.size():
		var a:=ring[i]
		var d:=ring[(i+1)%ring.size()]
		var f=frame(b,a,d,base,null if distant else letters)
		var bottom:float=minf(region.altitude(a),region.altitude(d))-base-.28
		var tower_face:bool=i in [0,1,2,6,7,8]
		var h:=TOP if i in [1,7] else WING
		var w:=a.distance_to(d)
		f.panel(0.,(h+bottom)*.5,0.,w,h-bottom,paint,4 if distant else 8,3.,Vector2(w,h-bottom))
		f.panel(0.,(1.07+bottom)*.5,.013,w,1.07-bottom,STONE)
		f.panel(0.,h-.22,.018,w,.40,SLATE)
		if tower_face:
			if i in [1,7]:
				tower_glass(f,w,h,distant,i==7)
		elif i==5 or i==9:
			wing(f,w,paint,distant,8 if i==5 else 4,i==FRONT)
		elif i in [3,10]:
			wing(f,w,paint,distant,maxi(2,roundi(w/4.25)),false)
		elif not distant:
			for y in [4.95,10.91,17.24,23.53]:
				f.panel(0.,y,.015,w,.095,paint.darkened(.13))
		if i==FRONT: portal(f,region,distant,paint)
	b.kind=Vector2(4.,0.)
	b.tint=ROOF
	for j in range(0,poly[5].size(),3):
		var a:=ring[int(poly[5][j])]
		var d:=ring[int(poly[5][j+1])]
		var e:=ring[int(poly[5][j+2])]
		b.tri(Vector3(a.x,base+WING,a.y),Vector3(d.x,base+WING,d.y),Vector3(e.x,base+WING,e.y))
	# Raised core spans the full building depth, as in the satellite roof.
	# It is slightly skew between existing end points, not a box through the apron.
	var core:=PackedVector2Array([ring[1],ring[2],ring[7],ring[8]])
	for i in core.size():
		var a:=core[i]
		var d:=core[(i+1)%core.size()]
		var side=frame(b,a,d,base,null)
		if i in [1,3]:
			side.panel(0.,(WING+TOP)*.5,0.,a.distance_to(d),TOP-WING,paint)
		side.panel(0.,TOP-.11,.025,a.distance_to(d),.14,SLATE)
	b.kind=Vector2(4.,0.)
	b.tint=ROOF.darkened(.11)
	b.quad(Vector3(core[0].x,base+TOP,core[0].y),Vector3(core[1].x,base+TOP,core[1].y),Vector3(core[2].x,base+TOP,core[2].y),Vector3(core[3].x,base+TOP,core[3].y),Vector3.UP)
	entry.walls.append([[ring],key,paint,TOP])
	return true

static func wing(f,w:float,paint:Color,distant:bool,cols:int,portal_side:bool):
	var pitch:=(w-.55)/cols
	for column in cols:
		var x:=pitch*(column+.5-cols*.5)
		var ww:=pitch*.76
		if not portal_side:
			f.panel(x,2.78,.024,ww,2.98,GLASS.darkened(.17),4 if distant else 6)
			if not distant: f.panel(x,2.6,.071,.055,2.59,SLATE)
		for band in 3:
			var y:=7.87+float(band)*5.95
			f.panel(x,y,.027,ww,5.38,SLATE.darkened(.09))
			f.panel(x,y+.96,.051,ww,1.59,GLASS.lightened(float((column+band)%3)*.045),4 if distant else 6)
			f.panel(x,y-1.60,.053,ww,1.60,GLASS.darkened(.08),4 if distant else 6)
			if not distant:
				f.panel(x,y-.321,.081,ww+.07,1.58,SLATE)
				f.panel(x,y+.955,.078,.057,1.56,SLATE)
				f.panel(x,y-1.60,.080,.057,1.55,SLATE)
	for y in [4.92,10.91,16.86,22.80,23.49]:
		if distant:
			f.panel(0.,y,.03,w,.14,paint.lightened(.085))
		else:
			f.box(0.,y,.075,w,.142,.164,paint.lightened(.085))

static func emblem(f,x:float,y:float,z:float,scale:float):
	var heart:=[Vector2(0,-.41),Vector2(-.33,-.15),Vector2(-.45,.13),Vector2(-.36,.35),Vector2(-.17,.39),Vector2(0,.26),Vector2(.17,.39),Vector2(.36,.35),Vector2(.45,.13),Vector2(.33,-.15),Vector2(0,-.41)]
	for i in range(heart.size()-1):
		var a:Vector2=heart[i]*scale
		var d:Vector2=heart[i+1]*scale
		f.bar(x+a.x,y+a.y,x+d.x,y+d.y,z,.073*scale,BLUE)
	f.word(x,y+.07*scale,z+.007,"М",.36*scale,.34*scale,BLUE)

static func tower_glass(f,w:float,h:float,distant:bool,front:bool):
	var x:=w*.265 if front else -w*.22
	var glass_w:=w*.235
	var y0:=4.38 if front else 2.09
	f.panel(x,(y0+h-.24)*.5,.029,glass_w,h-.24-y0,GLASS,4 if distant else 6)
	if front and not distant: emblem(f,-w*.182,19.05,.046,2.09)
	if distant: return
	for j in ceili((h-.24-y0)/.91):
		var y:=y0+float(j)*.91
		f.panel(x,y,.057,glass_w,.056,SLATE)
	f.panel(x,y0+(h-.24-y0)*.5,.064,.053,h-.24-y0,SLATE)
	for y in [5.06,11.25,17.44,23.62]:
		f.panel(-w*.232,y,.028,w*.53,.103,FINISH.darkened(.13))

static func surface(f,x0:float,x1:float,z0:float,z1:float,y0:float,y1:float,col:Color,kind:=4):
	f.b.kind=Vector2(kind,0.)
	f.b.tint=col
	f.b.quad(f.at(x0,y0,z0),f.at(x1,y1,z0),f.at(x1,y1,z1),f.at(x0,y0,z1),Vector3.UP,Vector2.ZERO,Vector2(x1-x0,z1-z0))

static func portal(f,region,distant:bool,paint:Color):
	const X=-.90
	const CAN_W=17.9
	const CAN_Z=3.45
	const EDGE_Z=8.75
	const Z0=6.63
	const FLOOR=.94
	f.box(X,4.15,CAN_Z*.5,CAN_W,.54,CAN_Z,paint)
	f.box(X,3.70,CAN_Z*.5+.037,CAN_W,.49,CAN_Z+.068,SLATE)
	# Main glazing is stepped back under the projecting fascia.
	f.panel(1.11,2.25,.05,11.33,2.64,GLASS.darkened(.30),4 if distant else 6)
	for j in range(0,10,2 if distant else 1):
		f.panel(-4.35+float(j)*1.20,2.25,.075,.066,2.64,SLATE.darkened(.36))
	f.panel(1.11,3.13,.081,11.32,.075,SLATE.darkened(.36))
	f.panel(1.11,1.12,.085,11.32,.081,SLATE.darkened(.36))
	f.box(1.11,FLOOR-.12,.93,11.80,.24,4.46,STONE)
	for i in 6:
		var y:=FLOOR-.145*float(i)
		f.box(1.11,y-.15,3.28+.51*float(i),11.8,.30,.53,STONE.lightened(float(i%2)*.04))
	var p:Vector3=f.at(-17.12,0.,EDGE_Z)
	var street:float=region.altitude(Vector2(p.x,p.z))-f.origin.y+.032
	surface(f,-17.12,-5.05,Z0,EDGE_Z,street,FLOOR,STONE.lightened(.11))
	surface(f,-5.05,-4.79,2.83,EDGE_Z,FLOOR,FLOOR,STONE.lightened(.08))
	f.b.kind=Vector2(4.,0.)
	f.b.tint=STONE
	f.b.quad(f.at(-5.05,FLOOR-.16,EDGE_Z),f.at(-17.12,street-.16,EDGE_Z),f.at(-17.12,street,EDGE_Z),f.at(-5.05,FLOOR,EDGE_Z),f.normal)
	if distant: return
	f.word(X+.64,3.70,CAN_Z+.091,"МОЯ ПОЛИКЛИНИКА",.37,6.08,Color("e7ece7"))
	emblem(f,X-2.95,3.70,CAN_Z+.100,.48)
	emblem(f,X+CAN_W*.458,3.70,CAN_Z+.100,.43)
	for side in [-4.56,1.10,6.76]:
		for i in 3:
			var z:=2.66+1.49*float(i)
			var y:=1.43-.246*float(i)
			f.box(side,y,z,.052,.91,.056,STEEL)
		f.tube(Vector3(side,1.87,2.66),Vector3(side,1.38,5.74),.029,STEEL)
	for z in [Z0+.10,EDGE_Z-.15]:
		for i in 7:
			var t:=float(i)/6.
			var x:=lerpf(-17.10,-5.06,t)
			var h:=lerpf(street,FLOOR,t)
			f.box(x,h+.46,z,.053,.92,.053,STEEL)
		for ht in [.56,.95]:
			f.tube(Vector3(-17.10,street+ht,z),Vector3(-5.06,FLOOR+ht,z),.028,STEEL)
	var s:Vector3=f.at(-11.83,0.,11.2)
	var grade:float=region.altitude(Vector2(s.x,s.z))-f.origin.y
	f.box(-11.83,grade+1.18,11.2,1.1,2.28,.13,BLUE)
	f.box(-11.83,grade+.061,11.2,1.28,.12,.34,SLATE)
	emblem(f,-11.83,grade+2.08,11.273,.28)
