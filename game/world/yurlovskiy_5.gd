extends RefCounted
## North arrival front and east shop side of Yurlovskiy 5. Measured plan
## follows the existing snapshot; photos inform only the exterior.
const F=preload("res://world/street_frame.gd")
const CELL=Vector2i(1,1)
const RING=[376.2,525.5,362.4,484.6,339.0,492.3,352.4,533.2]
const HIGH=5.48
const GREEN=Color("268b48")
const DARK_GREEN=Color("256743")
const TILE=Color("bac0c2")
const PLINTH=Color("727c80")
const GLASS=Color("718b90")
const SILVER=Color("d9ddd8")
const TRIM=Color("899697")
const ROOF=Color("6f7879")
const RED=Color("c54d53")
const YELLOW=Color("cfaa48")
const PAVING=Color("827e77")

static func matches(p)->bool:
	if p[0]!=5 or p[1]!=0 or p[3].size()!=1 or p[3][0]!=4 or p[4].size()!=RING.size(): return false
	for i in RING.size():
		if not is_equal_approx(p[4][i],RING[i]): return false
	return true

static func apply(b,entry:Dictionary,polys:Array,region,edits:Dictionary,distant:bool,letters)->Array:
	for p in polys:
		if not matches(p): continue
		var ring:=PackedVector2Array()
		var center:=Vector2.ZERO
		for i in range(0,RING.size(),2):
			var pt:=Vector2(RING[i],RING[i+1])
			ring.append(pt)
			center+=pt
		center/=ring.size()
		var ground:float=region.altitude(center)
		var paint:=Color(edits.get("376.2,525.5",TILE))
		entry.walls.append([[ring],"376.2,525.5",paint,HIGH])
		for i in ring.size():
			var a:=ring[i]
			var e:=ring[(i+1)%ring.size()]
			var mid:=(a+e)*.5
			var no:=Vector2(a.y-e.y,e.x-a.x).normalized()
			var f=F.new(b,Vector3(mid.x,ground,mid.y),atan2(no.x,no.y),letters if not distant else null)
			var w:=a.distance_to(e)
			shell(f,w,paint,i,distant)
			if i==1:
				arrival(f,region,w,distant)
				apron(f,region,w+.7,7.1)
			elif i==0:
				east(f,w,distant)
				apron(f,region,w-.76,1.65)
		b.kind=Vector2(4,0)
		b.tint=ROOF
		for i in range(0,p[5].size(),3):
			var a:=ring[p[5][i]]
			var c:=ring[p[5][i+1]]
			var d:=ring[p[5][i+2]]
			b.tri(Vector3(a.x,ground+HIGH,a.y),Vector3(c.x,ground+HIGH,c.y),Vector3(d.x,ground+HIGH,d.y))
		return polys.filter(func(other): return not matches(other))
	return polys

static func shell(f,w:float,c:Color,side:int,distant:bool):
	f.panel(0.,1.61,0.,w,5.46,c)
	f.panel(0.,.15,.011,w,.67,PLINTH)
	f.box(0.,4.80,.048,w+.047,1.389,.157,GREEN)
	f.box(0.,5.468,.073,w+.17,.062,.179,DARK_GREEN)
	f.box(0.,4.11,.067,w+.101,.037,.174,DARK_GREEN)
	if not distant:
		var cols:=ceili(w/1.24)
		for j in range(1,cols):
			var x:=w*(j/float(cols)-.5)
			f.panel(x,2.29,.015,.012,3.62,c.darkened(.16))
			f.panel(x,4.793,.130,.019,1.376,DARK_GREEN)
		for j in 5:
			f.panel(0.,.65+float(j)*.69,.017,w,.014,c.darkened(.14))
		f.panel(0.,4.77,.132,w,.019,DARK_GREEN)
	# West is the street-panorama side: largely solid with only the visible
	# break of service access. Never mirror the retail storefront onto it.
	if side==3:
		f.box(-w*.20,1.38,.026,1.38,2.48,.094,PLINTH)
		f.panel(-w*.2,1.49,.077,.99,2.15,ROOF.darkened(.22))
	elif side==2:
		f.panel(0.,1.36,.021,2.20,2.47,PLINTH.darkened(.12))

static func arrangement(f,x:float,y:float,w:float,h:float,cols:int,distant:bool,transom:=true):
	f.box(x,y,.045,w+.205,h+.180,.161,TRIM)
	f.panel(x,y,.134,w,h,GLASS.darkened(.14),6,0.,Vector2(5.,2.))
	for j in range(1,cols):
		if distant and j%2==0: continue
		f.panel(x+w*(j/float(cols)-.5),y,.153,.077,h,SILVER)
	if transom:
		f.panel(x,y+h*.21,.158,w+.037,.074,SILVER)
	f.box(x,y-h*.5-.044,.111,w+.245,.067,.243,SILVER.darkened(.14))

static func arrival(f,region,w:float,distant:bool):
	var enter:float=-w*.330
	var foot:Vector3=f.at(enter,0.,3.16)
	var offset:float=region.altitude(Vector2(foot.x,foot.z))-f.origin.y
	var glass_x:float=w*.14
	var glass_w:float=w*.615
	arrangement(f,glass_x,2.367,glass_w,2.51,11,distant)
	arrangement(f,enter,2.21+offset,2.66,2.98,4,distant)
	f.panel(enter,1.41+offset,.159,1.68,1.12,GLASS.darkened(.29),6)
	f.panel(enter,1.70+offset,.173,.072,1.54,SILVER)
	f.box(enter,3.866,.918,4.53,.732,1.87,GREEN)
	f.box(enter,3.491,.898,4.51,.061,1.81,DARK_GREEN)
	f.box(enter,.27+offset,.975,4.24,.68,2.04,PLINTH)
	f.box(enter,.627+offset,.977,4.35,.068,2.09,PLINTH.lightened(.20))
	for s in [-1,1]:
		f.box(enter+float(s)*1.90,.67+offset,1.56,.41,.31,.48,PLINTH.lightened(.17))
		f.box(enter+float(s)*1.90,2.04+offset*.5,1.56,.178,2.84-offset,.173,SILVER)
	for j in 4:
		var yy:=.63-j*.151
		f.box(enter+.391,yy*.5-.09+offset,2.16+j*.251,2.53,yy+.18,.258,PLINTH)
		f.box(enter+.391,yy+.012+offset,2.289+j*.251,2.53,.043,.026,YELLOW)
	ramp(f,region,enter-1.49,offset+.637,distant)
	if not distant:
		for s in [-1,1]:
			var xx:float=enter+.39+float(s)*1.207
			f.tube(Vector3(xx,1.45+offset,2.04),Vector3(xx,.86+offset,3.21),.023,SILVER)
			for j in 4:
				var t:=j/3.
				var z:=lerpf(2.03,3.20,t)
				var y:=lerpf(.63,.12,t)+offset
				f.tube(Vector3(xx,y,z),Vector3(xx,y+.78,z),.016,SILVER)
		for j in 8:
			var xx:=w*((j+.5)/8.-.5)
			f.box(xx,5.51,.150,.194,.095,.164,ROOF)
		for j in 5:
			var xx:=glass_x+glass_w*((j+.5)/5.-.5)
			f.panel(xx,1.62,.144,.79,.83,TILE.lightened(.13))
			f.panel(xx,1.90,.148,.72,.11,Color("99b687"))
	var logo:float=glass_x-.31
	f.disc(logo-2.18,4.75,.144,.323,SILVER,22)
	f.disc(logo-2.18,4.75,.156,.277,RED,22)
	f.word(logo-2.18,4.77,.176,"5",.40,.41,SILVER)
	f.word(logo+.274,4.77,.163,"Пятёрочка",.402,4.35,SILVER)

static func ramp(f,region,x:float,hi:float,distant:bool):
	var inner:=1.62
	var outer:=4.86
	var foot:Vector3=f.at(x,0.,outer)
	var low:float=region.altitude(Vector2(foot.x,foot.z))-f.origin.y+.041
	var a:Vector3=f.at(x-.57,hi,inner)
	var b:Vector3=f.at(x+.57,hi,inner)
	var c:Vector3=f.at(x+.57,low,outer)
	var d:Vector3=f.at(x-.57,low,outer)
	f.b.kind=Vector2(4,0)
	f.b.tint=PLINTH.lightened(.18)
	f.b.quad(a,b,c,d,(c-a).cross(b-a).normalized())
	f.b.tint=PLINTH
	f.b.quad(a,d,d-Vector3.UP*.29,a-Vector3.UP*.86,-f.right)
	f.b.quad(b,b-Vector3.UP*.86,c-Vector3.UP*.29,c,f.right)
	if distant: return
	for s in [-1,1]:
		var xx:float=x+float(s)*.531
		for y in [.45,.86]:
			f.tube(Vector3(xx,hi+y,inner),Vector3(xx,low+y,outer),.021,SILVER)
		for k in 5:
			var t:=k/4.
			var p:=Vector3(xx,lerpf(hi,low,t),lerpf(inner,outer,t))
			f.tube(p,p+Vector3.UP*.86,.019,SILVER)

static func east(f,w:float,distant:bool):
	# Only public bays visible at the southern end of the eastern façade.
	var x:float=-w*.36
	arrangement(f,x,2.06,3.42,2.38,3,distant)
	arrangement(f,x+5.12,2.06,2.25,2.15,2,distant)
	arrangement(f,x+8.11,1.25,1.20,2.32,2,distant,false)
	f.box(x+8.11,2.49,.42,1.80,.16,.95,PLINTH.darkened(.23))
	f.box(x+8.11,.085,.62,1.66,.22,1.24,PLINTH)
	f.box(x,3.58,.062,4.11,.34,.178,DARK_GREEN)
	f.word(x,3.64,.161,"PAPA JOHNS",.204,3.82,SILVER)
	f.box(x+5.38,4.61,.141,3.19,.266,.071,PLINTH.darkened(.34))
	f.word(x+5.38,4.64,.190,"SAVE POINT",.176,2.95,SILVER)
	if not distant:
		for off in [6.45,7.3]:
			f.box(x+off,3.69,.18,.71,.57,.38,SILVER)
			f.disc(x+off,3.69,.382,.171,TRIM,14)

static func apron(f,region,w:float,depth:float):
	var a:Vector3=f.at(-w*.5,0.,.064)
	var b:Vector3=f.at(w*.5,0.,.064)
	var c:Vector3=f.at(w*.5,0.,depth)
	var d:Vector3=f.at(-w*.5,0.,depth)
	a.y=region.altitude(Vector2(a.x,a.z))+.040
	b.y=region.altitude(Vector2(b.x,b.z))+.040
	c.y=region.altitude(Vector2(c.x,c.z))+.040
	d.y=region.altitude(Vector2(d.x,d.z))+.040
	f.b.kind=Vector2(1,0)
	f.b.tint=PAVING
	f.b.quad(a,b,c,d,Vector3.UP,Vector2.ZERO,Vector2(w,depth))
