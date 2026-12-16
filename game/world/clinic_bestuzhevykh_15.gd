extends RefCounted
## ГП 107, филиал 2, Бестужевых 15. Four rows rather than a 5m proxy.
const F=preload("res://world/street_frame.gd")
const CELL=Vector2i(-4,-1)
const OUTLINE=[-917.1,-106.4,-968.1,-86.7,-963.,-74.3,-912.4,-94.4]
const FRONT=2
const CENTER=Vector2(-940.,-91.)
const TOP=15.15
const FINISH=Color("dcd5bd")
const SLATE=Color("343e43")
const GLASS=Color("627983")
const STONE=Color("626463")
const BLUE=Color("3089b5")
const STEEL=Color("b3bbba")
const SCREEN=Color("454d4f")
const MARK_X=.72
const STREET_Z=14.1

static func matches(poly:Array)->bool:
	if poly[0]!=5. or poly[1]!=0. or poly[3].size()!=1 or int(poly[3][0])!=4 or poly[4].size()!=OUTLINE.size(): return false
	for i in OUTLINE.size():
		if absf(float(poly[4][i])-OUTLINE[i])>.045: return false
	return true

static func frame(b,a:Vector2,d:Vector2,base:float,letters):
	var dir:=(d-a).normalized()
	var n:=Vector2(-dir.y,dir.x)
	return F.new(b,Vector3((a.x+d.x)*.5,base,(a.y+d.y)*.5),atan2(n.x,n.y),letters)

static func build(b,entry,ring:PackedVector2Array,poly:Array,region,key:String,edits:Dictionary,letters,distant:bool)->bool:
	if not matches(poly): return false
	var base:float=region.altitude(CENTER)
	var paint:=Color(edits.get(key,FINISH.to_html(false)))
	for i in ring.size():
		var a:=ring[i]
		var d:=ring[(i+1)%ring.size()]
		var f=frame(b,a,d,base,null if distant else letters)
		var bottom:float=minf(region.altitude(a),region.altitude(d))-base-.32
		var w:=a.distance_to(d)
		wall(f,w,bottom,i,paint,distant)
		if i==FRONT:
			portal(f,region,paint,distant)
	b.kind=Vector2(4.,0.)
	b.tint=Color("696d6c")
	for j in range(0,poly[5].size(),3):
		var a:=ring[int(poly[5][j])]
		var d:=ring[int(poly[5][j+1])]
		var e:=ring[int(poly[5][j+2])]
		b.tri(Vector3(a.x,base+TOP,a.y),Vector3(d.x,base+TOP,d.y),Vector3(e.x,base+TOP,e.y))
	var f=frame(b,ring[FRONT],ring[(FRONT+1)%ring.size()],base,null)
	for x in [-7.10,-2.55]:
		f.box(x,TOP+.44,-5.24,2.77,.88,1.67,Color("80534a"))
		f.box(x,TOP+.933,-5.24,2.90,.11,1.79,SLATE)
		if not distant:
			f.panel(x,TOP+.45,-4.386,.67,.356,Color("b1a6a1"),8.,1.,Vector2(.67,.36))
	entry.walls.append([[ring],key,paint,TOP])
	return true

static func wall(f,w:float,bottom:float,edge:int,paint:Color,distant:bool):
	f.panel(0.,(TOP+bottom)*.5,0.,w,TOP-bottom,paint,4 if distant else 8,3.,Vector2(w,TOP-bottom))
	f.panel(0.,(1.08+bottom)*.5,.014,w,1.08-bottom,STONE.darkened(.19))
	f.panel(0.,TOP-.17,.018,w,.33,SLATE)
	for y in [4.16,7.49,10.81,14.26]:
		if distant: f.panel(0.,y,.025,w,.18,paint.lightened(.12))
		else: f.box(0.,y,.045,w,.207,.172,paint.lightened(.12))
	if edge in [1,3]: return
	var cols:=17 if edge==FRONT else 15
	var pitch:=(w-1.0)/18. if edge==FRONT else (w-1.8)/cols
	for column in cols:
		var x:=(-w*.5+.47+(column+.5)*pitch) if edge==FRONT else (pitch*(column+.5-cols*.5))
		var ww:=pitch*.623
		for floor_ in 4:
			if edge==FRONT and floor_==0 and absf(x-MARK_X)<4.0: continue
			var y:=2.56+float(floor_)*3.32
			f.panel(x,y,.031,ww,2.37,SLATE.darkened(.13))
			f.panel(x,y-.245,.054,ww-.11,1.69,GLASS.lightened(float((column+floor_)%3)*.035),4 if distant else 6)
			if not distant and edge==FRONT:
				f.panel(x,y+.84,.074,ww,.68,SLATE)
				f.panel(x,y-.26,.081,.054,1.55,SLATE)
				f.panel(x,y-1.13,.070,ww+.11,.061,STONE)
	if edge==FRONT and not distant:
		emblem(f,w*.456,12.74,.059,1.62)

static func emblem(f,x:float,y:float,z:float,scale:float):
	var heart:=[Vector2(0.,-.35),Vector2(-.37,-.10),Vector2(-.41,.16),Vector2(-.29,.34),Vector2(-.12,.39),Vector2(0.,.24),Vector2(.12,.39),Vector2(.29,.34),Vector2(.41,.16),Vector2(.37,-.10),Vector2(0.,-.35)]
	for i in range(heart.size()-1):
		var a:Vector2=heart[i]*scale
		var d:Vector2=heart[i+1]*scale
		f.bar(x+a.x,y+a.y,x+d.x,y+d.y,z,.076*scale,BLUE)
	f.word(x,y+.06*scale,z+.004,"М",.39*scale,.35*scale,BLUE)

static func terrain(f,region,x:float,z:float)->float:
	var p:Vector3=f.at(x,0.,z)
	return region.altitude(Vector2(p.x,p.z))-f.origin.y

static func deck(f,x0:float,x1:float,z0:float,z1:float,y0:float,y1:float):
	f.b.kind=Vector2(4.,0.)
	f.b.tint=STONE.lightened(.07)
	f.b.quad(f.at(x0,y0,z0),f.at(x1,y1,z0),f.at(x1,y1,z1),f.at(x0,y0,z1),Vector3.UP)
	f.b.tint=STONE.darkened(.14)
	f.b.quad(f.at(x1,y1-.16,z1),f.at(x0,y0-.16,z1),f.at(x0,y0,z1),f.at(x1,y1,z1),f.normal)

static func rail(f,x0:float,x1:float,z:float,y0:float,y1:float):
	const N=4
	for i in N:
		var t:=float(i)/(N-1)
		f.box(lerpf(x0,x1,t),lerpf(y0,y1,t)+.47,z,.048,.94,.044,STEEL)
	for h in [.52,.94]:
		f.bar(x0,y0+h,x1,y1+h,z,.045,STEEL)

static func steps(f,x:float,width:float,z_front:float,z_back:float,top:float,bottom:float,n:int,distant:bool):
	if distant:
		var l:=x-width*.5
		var r:=x+width*.5
		f.b.kind=Vector2(4.,0.)
		f.b.tint=STONE
		f.b.quad(f.at(l,top,z_back),f.at(r,top,z_back),f.at(r,bottom,z_front),f.at(l,bottom,z_front),Vector3.UP)
		return
	var tread:=(z_front-z_back)/n
	var rise:=(top-bottom)/n
	for i in n:
		var z:=z_front-(float(i)+.5)*tread
		var y:=bottom+rise*(i+1)
		f.box(x,y-.132,z,width,.264,tread+.015,STONE)
		f.panel(x,y-.06,z+tread*.5+.008,width,.043,Color("b8b8ad"))

static func portal(f,region,paint:Color,distant:bool):
	const X=MARK_X
	const Z=3.22
	var fore:=terrain(f,region,X,7.43)+.13
	var street:=terrain(f,region,X,STREET_Z)
	var court:=maxf(fore,street+.48)
	var landing:=maxf(terrain(f,region,X,Z)+.81,court+.58)
	# Separate glazed projecting room and its pale thin cantilever, not the
	# tall stair core or dark fascia of the head clinic.
	f.box(X,landing+2.83,Z*.50,10.72,.48,Z+.16,paint)
	f.box(X,landing+3.117,Z*.49,10.88,.105,Z+.27,SLATE)
	f.panel(X,landing+1.24,Z,9.28,2.47,GLASS.darkened(.16),4 if distant else 6)
	for side in [-1.,1.]:
		var x:=X+float(side)*4.65
		f.b.kind=Vector2(4. if distant else 6.,0.)
		f.b.tint=GLASS.darkened(.17)
		if side<0.:
			f.b.quad(f.at(x,landing,.0),f.at(x,landing,Z),f.at(x,landing+2.45,Z),f.at(x,landing+2.45,0.),-f.right)
		else:
			f.b.quad(f.at(x,landing,Z),f.at(x,landing,0.),f.at(x,landing+2.45,0.),f.at(x,landing+2.45,Z),f.right)
	# Use buffered returns rather than fake opaque textured vestibule sides.
	if not distant:
		for j in 12: f.panel(X+(j-5.5)*.829,landing+1.23,Z+.014,.088,2.46,SLATE)
		f.panel(X,landing+1.80,Z+.020,9.24,.085,SLATE)
		for x in [-2.83,-1.52,1.61,2.89]:
			f.panel(X+x,landing+.84,Z+.095,1.01,.13,BLUE)
		f.word(X+.24,landing+2.84,Z+.113,"МОЯ ПОЛИКЛИНИКА",.34,5.30,SLATE)
		emblem(f,X-2.915,landing+2.84,Z+.118,.43)
		emblem(f,X+4.69,landing+2.84,Z+.118,.41)
	for side in [-1.,1.]:
		var x:=X+float(side)*4.66
		f.box(x,landing-.07,Z*.5,.16,.14,Z+.47,STONE)
	deck(f,X-4.76,X+4.76,Z-1.03,Z+.56,landing,landing)
	steps(f,X,8.77,7.15,Z+.53,landing,fore,7,distant)
	steps(f,X+1.29,3.98,STREET_Z,STREET_Z-2.20,court,street,4,distant)
	var start:=terrain(f,region,-9.27,STREET_Z-.54)+.025
	var half:=lerpf(start,court,.5)
	deck(f,-9.27,-3.72,STREET_Z-1.11,STREET_Z+.22,start,half)
	deck(f,-3.72,-2.35,STREET_Z-2.81,STREET_Z+.22,half,half)
	deck(f,-9.27,-3.72,STREET_Z-2.81,STREET_Z-1.41,court,half)
	deck(f,-9.63,-8.24,7.25,STREET_Z-2.81,court,court)
	deck(f,-9.63,-3.66,6.24,7.25,court,court)
	f.b.kind=Vector2(4.,0.)
	f.b.tint=STONE
	f.b.quad(f.at(-9.63,landing,2.20),f.at(-8.24,landing,2.20),f.at(-8.24,court,6.24),f.at(-9.63,court,6.24),Vector3.UP)
	deck(f,-9.63,X-4.66,2.20,3.25,landing,landing)
	if distant: return
	for z in [STREET_Z-1.11,STREET_Z+.22]:
		rail(f,-9.27,-3.72,z,start,half)
	for z in [STREET_Z-2.81,STREET_Z-1.41]:
		rail(f,-9.27,-3.72,z,court,half)
	for side in [-4.16,0.,4.14]:
		f.b.kind=Vector2(4.,0.)
		f.b.tint=STEEL
		f.b.quad(f.at(X+side,landing+.91,3.79),f.at(X+side,fore+.91,7.19),f.at(X+side,fore+.97,7.19),f.at(X+side,landing+.97,3.79),f.right)
		f.b.quad(f.at(X+side+.028,landing+.97,3.79),f.at(X+side-.028,landing+.97,3.79),f.at(X+side-.028,fore+.97,7.19),f.at(X+side+.028,fore+.97,7.19),Vector3.UP)
		for i in 3:
			var t:=float(i)*.5
			f.box(X+side,lerpf(landing,fore,t)+.48,lerpf(3.79,7.19,t),.049,.96,.049,STEEL)
	var sign_y:=terrain(f,region,6.12,8.92)
	f.box(6.12,sign_y+1.02,8.92,.83,1.94,.13,BLUE)
	f.box(6.12,sign_y+.061,8.92,1.06,.12,.28,SLATE)
	emblem(f,6.12,sign_y+1.78,8.991,.32)
	# The photographed frontage has slim vertical steel slats and a broad
	# unobstructed opening at the separate pedestrian approach.
	for bounds in [Vector2(-24.,-10.12),Vector2(3.78,23.90)]:
		var count:=roundi((bounds.y-bounds.x)/.23)
		for i in count:
			var x:=lerpf(bounds.x,bounds.y,(float(i)+.5)/count)
			var y:=terrain(f,region,x,STREET_Z-.27)
			f.panel(x,y+.83,STREET_Z-.27,.065,1.64,SCREEN)
		for y in [.30,1.26]:
			var start_:=terrain(f,region,bounds.x,STREET_Z-.28)
			var end_:=terrain(f,region,bounds.y,STREET_Z-.28)
			f.bar(bounds.x,start_+y,bounds.y,end_+y,STREET_Z-.28,.060,SCREEN)
