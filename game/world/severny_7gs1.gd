extends RefCounted
## Address-specific end and street facade of Severny Blvd 7Гс1.
const F=preload("res://world/street_frame.gd")
const CELL=Vector2i(-4,1)
const RING=[-838.1,441.4,-826.,448.1,-803.9,408.2,-817.,400.9,-821.3,408.9,-817.6,410.9,-831.,435.7,-834.,434.]
const HIGH=15.
const CONCRETE=Color("b7b9b0")
const PINK=Color("c5b4a8")
const SEAM=Color("c9c9bf")
const SHADOW=Color("7d827c")
const ROOF=Color("666a65")
const PLINTH=Color("63544b")
const WHITE=Color("dce0d6")
const GLASS=Color("718487")
const BRONZE=Color("665044")
const BLUE=Color("354d75")
const PAVER=Color("8f938c")
const STEEL=Color("a1a5a0")
const YELLOW=Color("b69f57")

static func matches(p)->bool:
	if p[0]!=HIGH or p[1]!=0 or p[3].size()!=1 or p[3][0]!=8 or p[4].size()!=RING.size():return false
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
		var ground:float=region.altitude(center)
		var paint:=Color(edits.get("-838.1,441.4",CONCRETE))
		entry.walls.append([[ring],"-838.1,441.4",paint,HIGH])
		for i in ring.size():
			var a:=ring[i]
			var e:=ring[(i+1)%ring.size()]
			var m:=(a+e)*.5
			var n:=Vector2(a.y-e.y,e.x-a.x).normalized()
			var f=F.new(b,Vector3(m.x,ground,m.y),atan2(n.x,n.y),letters if not distant else null)
			var w:=a.distance_to(e)
			f.panel(0.,(HIGH-1.45)*.5,.007,w,HIGH+1.45,paint)
			f.panel(0.,.277,.026,w,1.330,PLINTH)
			f.box(0.,HIGH-.073,.052,w+.072,.161,.148,ROOF.lightened(.12))
			if i==1:
				street(f,w,region,distant)
			elif i==0:
				end_wall(f,w,distant)
			elif i==5:
				rear(f,w,distant)
			if not distant:
				joints(f,w,paint)
				roof_rail(f,w)
		b.kind=Vector2(4,0)
		b.tint=ROOF
		for i in range(0,p[5].size(),3):
			var a:=ring[p[5][i]]
			var d:=ring[p[5][i+1]]
			var e:=ring[p[5][i+2]]
			b.tri(Vector3(a.x,ground+HIGH,a.y),Vector3(d.x,ground+HIGH,d.y),Vector3(e.x,ground+HIGH,e.y))
		return polys.filter(func(other):return not matches(other))
	return polys

static func window(f,x:float,y:float,w:float,distant:bool,split:bool):
	f.panel(x,y-.03,.061,w+.21,1.744,SHADOW)
	f.panel(x,y,.073,w,1.63,WHITE)
	f.panel(x,y,.088,w-.111,1.514,GLASS,6)
	if distant:return
	var signum:=1. if split else -1.
	f.panel(x+signum*w*.124,y,.098,.043,1.531,WHITE)
	f.panel(x+signum*w*.291,y+.288,.099,w*.349,.051,WHITE)
	f.box(x,y-.815,.106,w+.176,.064,.143,SEAM)

static func joints(f,w:float,paint:Color):
	for y in [3.48,6.63,9.78,12.91,13.93]:
		f.panel(0.,y,.019,w,.024,SEAM)
	var n:=ceili(w/2.91)
	for j in range(1,n):
		f.panel(w*(j/float(n)-.5),8.862,.018,.025,11.91,paint.lightened(.132))
	f.panel(0.,3.40,.021,w,.055,paint.lightened(.127))

static func end_wall(f,w:float,distant:bool):
	var span:=w*.533
	f.panel(0.,6.45,.031,span,11.23,PINK)
	for y in [3.53,6.67,9.79]:
		f.panel(0.,y,.041,span,.364,CONCRETE)
	for i in 3:
		var x:=span*(float(i)-1.)*.351
		for j in 4:
			window(f,x,1.99+j*3.135,1.45,distant,i%2==0)
	f.panel(-span*.335,13.465,.032,.244,.809,SHADOW)
	f.panel(-span*.335,13.463,.043,.183,.726,ROOF.darkened(.23))
	if not distant:
		ac(f,-span*.340,4.02)
		ac(f,span*.010,4.00)
		ac(f,span*.404,10.18)

static func street(f,w:float,region,distant:bool):
	var x0:=-w*.378
	var x1:=w*.430
	var n:=13
	var span:=x1-x0
	f.panel((x0+x1)*.5,6.44,.031,span+1.30,11.31,PINK)
	for y in [3.53,6.68,9.80]:
		f.panel((x0+x1)*.5,y,.039,span+1.31,.353,CONCRETE)
	for j in n:
		var x:=lerpf(x0,x1,float(j)/(n-1))
		for floor_i in 4:
			if floor_i==0 and absf(x)<1.75:continue
			window(f,x,2.00+floor_i*3.13,1.49,distant,j%3!=0)
		if not distant:
			if j in [2,5,6,8,9,11]:
				ac(f,x+.73,7.21 if j%3 else 9.86)
			if j in [1,4,6,8,10]:
				ac(f,x+.75,4.17)
	f.panel(-w*.071,13.39,.027,.162,.402,ROOF.darkened(.30))
	f.box(-w*.476,3.78,.061,.53,.194,.085,BLUE)
	f.word(-w*.476,3.784,.108,"7Г",.104,.48,WHITE)
	entryway(f,region,distant)

static func rear(f,w:float,distant:bool):
	# This recess is not an additional advertised entrance.
	for x in [-w*.352,-w*.170,0.,w*.170,w*.352]:
		for j in range(1,4):
			window(f,x,2.0+j*3.13,1.18,distant,true)

static func ac(f,x:float,y:float):
	f.box(x,y,.212,.614,.454,.395,SEAM.darkened(.173))
	f.panel(x,y,.414,.552,.362,ROOF)
	f.disc(x-.104,y,.418,.157,ROOF.darkened(.25),12)
	f.box(x-.228,y-.282,.229,.063,.117,.332,ROOF)
	f.box(x+.218,y-.282,.229,.063,.117,.332,ROOF)
	f.tube(Vector3(x+.261,y+.134,.27),Vector3(x+.475,y+.051,.083),.019,SHADOW)

static func roof_rail(f,w:float):
	f.box(0.,HIGH+.248,-.073,w,.049,.041,ROOF)
	var n:=ceili(w/1.94)
	for j in range(1,n):
		f.box(w*(float(j)/n-.5),HIGH+.118,-.074,.031,.269,.037,ROOF)

static func grade(f,region,x:float,z:float)->float:
	var p:Vector3=f.at(x,0.,z)
	return region.altitude(Vector2(p.x,p.z))-f.origin.y

static func entryway(f,region,distant:bool):
	var low:=grade(f,region,0.,3.14)+.045
	var h:=low+.34
	f.panel(0.,h+1.31,.062,2.97,2.61,SHADOW)
	f.panel(0.,h+1.28,.079,2.68,2.55,WHITE)
	f.panel(-.83,h+1.22,.093,.67,2.113,GLASS,6)
	f.panel(.179,h+1.33,.095,1.06,1.79,GLASS.darkened(.127),6)
	f.panel(.904,h+1.27,.098,.411,1.95,GLASS,6)
	f.panel(0.,h+.197,.105,2.57,.30,WHITE.darkened(.047))
	f.panel(-.451,h+1.146,.106,.047,2.11,WHITE)
	f.panel(.724,h+1.184,.109,.038,2.11,WHITE)
	f.box(0.,h+2.54,.102,2.65,.456,.154,BLUE)
	f.word(0.,h+2.65,.181,"ДЕТСКАЯ СТОМАТОЛОГИЯ",.098,2.49,WHITE)
	f.word(0.,h+2.486,.182,"ПОЛИКЛИНИКА №59",.092,2.40,WHITE)
	f.box(0.,h+3.009,.847,3.82,.168,1.740,BRONZE)
	f.box(0.,h+2.949,1.695,3.80,.280,.092,BRONZE)
	if not distant:
		for j in range(1,4):
			f.panel(0.,h+2.827+.057*j,1.744,3.78,.014,BRONZE.lightened(.165))
		f.box(.60,h+1.17,.138,.073,.158,.074,WHITE)
		f.box(0.,h+2.877,.838,.496,.056,.242,WHITE)
	# Support faces, not a decorative graphic on vertical walls.
	landing(f,-1.71,1.72,.053,1.28,h,h,PAVER)
	landing(f,-1.64,-.23,1.27,3.20,h,grade(f,region,-.88,3.20)+.048,PAVER)
	for k in 3:
		var yy:=lerpf(h,grade(f,region,.75,2.46)+.035,float(k+1)/3.4)
		f.box(.74,yy-.296,1.43+float(k)*.293,1.87,.592,.346,PAVER.darkened(k*.032))
		f.box(.74,yy-.018,1.591+float(k)*.293,1.87,.026,.031,YELLOW)
	for k in 4:
		var z0:=3.18+float(k)*1.38
		var z1:=z0+1.38
		landing(f,-1.61,1.61,z0,z1,grade(f,region,0.,z0)+.031,grade(f,region,0.,z1)+.031,PAVER)
	if distant:return
	for x in [-1.58,-.229]:
		var y0:=grade(f,region,x,3.18)+.042
		f.tube(Vector3(x,h+.820,1.24),Vector3(x,y0+.81,3.18),.028,STEEL)
		f.tube(Vector3(x,h+.449,1.26),Vector3(x,y0+.439,3.18),.020,STEEL)
		for t in [0.,.5,1.]:
			var p:=Vector3(x,lerpf(h,y0,t),lerpf(1.24,3.18,t))
			f.tube(p,p+Vector3.UP*.821,.022,STEEL)

static func landing(f,x0:float,x1:float,z0:float,z1:float,y0:float,y1:float,color:Color):
	f.b.tint=color
	f.b.kind=Vector2(10,0)
	f.b.quad(f.at(x0,y0,z0),f.at(x1,y0,z0),f.at(x1,y1,z1),f.at(x0,y1,z1),Vector3.UP)
