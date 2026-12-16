extends RefCounted
## Independent linked building 7Гс2. Do not alter the L-shaped 7Гс1.
const F=preload("res://world/street_frame.gd")
const CELL=Vector2i(-4,1)
const RING=[-815.6,399.2,-808.9,387.4,-849.1,364.7,-855.8,376.4]
const HIGH=12.77
const MINT=Color("a6b3a8")
const WALL=Color("c4c5b7")
const SHADE=Color("acafa3")
const BROWN=Color("665249")
const ROOF=Color("62665b")
const SHAFT=Color("9d826a")
const WHITE=Color("dce0d7")
const GLASS=Color("697a79")
const STEEL=Color("555d5b")
const BLUE=Color("435b75")
const BANNER=Color("263b61")
const PAVER=Color("8d938d")
const MAT=Color("4d845a")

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
		var paint:=Color(edits.get("-815.6,399.2",WALL))
		entry.walls.append([[ring],"-815.6,399.2",paint,HIGH])
		for i in 4:
			var a:=ring[i]
			var d:=ring[(i+1)%4]
			var m:=(a+d)*.5
			var n:=Vector2(a.y-d.y,d.x-a.x).normalized()
			var f=F.new(b,Vector3(m.x,y,m.y),atan2(n.x,n.y),letters if not distant else null)
			var w:=a.distance_to(d)
			f.panel(0.,(HIGH-1.42)*.5,.006,w,HIGH+1.42,paint)
			f.box(0.,HIGH-.063,.049,w+.069,.157,.134,ROOF.lightened(.105))
			f.panel(0.,.102,.018,w,1.42,BROWN)
			if not distant:
				for h in [3.32,6.44,9.56,12.43]:
					f.panel(0.,h,.019,w,.018,paint.darkened(.153))
			match i:
				1: northeast(f,w,region,distant)
				3: southwest(f,w,distant)
				2: stair_return(f,w,distant)
		b.kind=Vector2(4,0)
		b.tint=ROOF
		for i in range(0,p[5].size(),3):
			var a:=ring[p[5][i]]
			var d:=ring[p[5][i+1]]
			var e:=ring[p[5][i+2]]
			b.tri(Vector3(a.x,y+HIGH,a.y),Vector3(d.x,y+HIGH,d.y),Vector3(e.x,y+HIGH,e.y))
		var rad:=ring[0].lerp(ring[3],.76)+Vector2(1.66,-2.95)
		b.box(Vector3(rad.x,y+HIGH+.50,rad.y),Vector3(2.39,1.00,1.82),SHAFT,-.513)
		b.box(Vector3(rad.x,y+HIGH+1.,rad.y),Vector3(2.54,.12,1.94),ROOF,-.513)
		return polys.filter(func(other):return not matches(other))
	return polys

static func win(f,x:float,y:float,w:float,h:float,distant:bool,thin:=false):
	f.panel(x,y,.028,w+.14,h+.09,SHADE.darkened(.185))
	f.panel(x,y,.049,w,h,WHITE)
	f.panel(x,y,.062,w-.121,h-.118,GLASS.darkened(.17) if thin else GLASS,6)
	if distant:return
	if not thin:f.panel(x,y,.070,.045,h-.071,WHITE)
	f.panel(x,y+h*.188,.073,w-.092,.041,WHITE)
	f.box(x,y-h*.5,.079,w+.139,.067,.127,WHITE.darkened(.17))

static func southwest(f,w:float,distant:bool):
	var shaft:=w*-.322
	f.box(shaft-.50,6.66,.059,3.54,11.98,.181,WALL.lightened(.067))
	for j in 4:
		var h:=1.78+j*3.09
		# Shaft window is intentionally vertically elongated, with two
		# narrow panes between concrete stringers.
		stair_win(f,shaft,h+.39,distant)
		for x in [-w*.444,-w*.397,-w*.214,-w*.146,-w*.078,-w*.008,w*.076,w*.160,w*.244,w*.328,w*.412]:
			if j==0 and x>-w*.09:continue
			win(f,x,h,1.66 if int(absf(x))%6==1 else 1.41,1.54,distant)
	f.box(w*.236,1.392,.047,w*.51,2.54,.116,STEEL)
	f.box(w*.048,.946,.126,1.84,1.69,.114,STEEL.darkened(.185))
	f.panel(-w*.172,1.36,.083,1.14,2.11,WHITE.darkened(.11))
	f.panel(-w*.172,1.72,.100,.89,1.21,GLASS,6)
	if not distant:
		for j in 9:
			f.panel(w*.236,.208+.279*j,.116,w*.510,.022,STEEL.lightened(.108))
		for x in [w*.17,w*.35]:
			f.box(x,2.74,.104,.063,.11,.073,ROOF)

static func stair_win(f,x:float,y:float,distant:bool):
	f.panel(x,y,.167,.98,2.43,SHADE.darkened(.20))
	f.panel(x,y,.179,.867,2.31,WHITE)
	f.panel(x,y,.188,.755,2.201,GLASS.darkened(.202),6)
	if not distant:
		for v in [-.61,.07,.44]:
			f.panel(x,y+v,.199,.77,.040,WHITE)
		f.panel(x,y,.203,.043,2.22,WHITE)

static func stair_return(f,w:float,distant:bool):
	# Confirmed return uses pale masonry; concealed ground passages omitted.
	for x in [-w*.245,-w*.02]:
		for j in range(1,4):
			win(f,x,1.78+j*3.09,1.13,1.47,distant,true)

static func northeast(f,w:float,region,distant:bool):
	var door:=w*.074
	for j in 4:
		var y:=1.78+j*3.09
		for i in range(15):
			var x:=w*(float(i+1)/16.-.5)
			if j==0 and absf(x-door)<1.78:continue
			win(f,x,y,1.64,1.58,distant)
			if j==0 and not distant and absf(x-door)<4.6:
				for t in 6:
					f.tube(Vector3(x,1.04,.115),Vector3(x+(float(t)-2.5)*.265,2.50,.115),.018,WHITE.darkened(.14))
	vestibule(f,door,region,distant)

static func vestibule(f,x:float,region,distant:bool):
	var h0:=grade(f,region,x,1.51)
	var landing:=h0+.136
	f.box(x,landing+2.70,.58,3.72,.199,1.36,WHITE)
	f.box(x,landing+.11,.61,3.26,.549,1.28,STEEL)
	f.box(x,landing+.011,.645,3.36,.127,1.38,MINT.darkened(.135))
	f.panel(x,landing+1.534,1.263,3.42,2.32,GLASS,6)
	f.panel(x,landing+1.350,1.277,1.04,2.39,WHITE)
	f.panel(x,landing+1.45,1.294,.817,1.676,GLASS.darkened(.23),6)
	f.panel(x,landing+1.17,1.307,.085,.072,WHITE)
	f.disc(x+.08,landing+1.815,1.312,.079,Color("c9ac4f"),12)
	f.box(x,landing+2.673,1.253,3.70,.492,.115,WHITE)
	f.word(x,landing+2.733,1.314,"МЕДИУС С",.242,3.07,BANNER)
	for a in [-1.663,-.573,.573,1.663]:
		f.box(x+a,landing+1.51,1.29,.058,2.30,.059,WHITE)
	f.box(x,landing+2.086,1.296,3.42,.043,.053,WHITE)
	for s in [-1.,1.]:
		var origin:Vector3=f.at(x+s*1.636,landing,.625)
		var side=F.new(f.b,origin,f.yaw+s*PI*.5)
		side.panel(0.,1.523,.028,1.28,2.30,GLASS,6)
		for v in [-.60,0.,.60]:
			side.box(v,1.51,.075,.045,2.31,.044,WHITE)
		side.box(0.,2.086,.073,1.32,.043,.045,WHITE)
	surface(f,region,x-.62,x+.62,1.31,2.0,MAT)
	surface(f,region,x-1.02,x+1.02,2.00,4.64,PAVER)
	if not distant:
		for v in range(25):
			var u:=x+(float(v)-12.)*.131
			if absf(u-x)>.55:
				f.panel(u,landing+.118,1.253,.037,.514,STEEL.lightened(.094))
		f.box(x-.337,landing+1.20,1.329,.033,.264,.053,WHITE)
		for u in [-1.75,1.77]:
			f.box(x+u,h0+.15,1.42,.32,.31,.37,MINT.lightened(.13))

static func grade(f,region,x:float,z:float)->float:
	var p:Vector3=f.at(x,0.,z)
	return region.altitude(Vector2(p.x,p.z))-f.origin.y

static func surface(f,region,x0:float,x1:float,z0:float,z1:float,ink:Color):
	var a:Vector3=f.at(x0,grade(f,region,x0,z0)+.037,z0)
	var b:Vector3=f.at(x1,grade(f,region,x1,z0)+.037,z0)
	var c:Vector3=f.at(x1,grade(f,region,x1,z1)+.037,z1)
	var d:Vector3=f.at(x0,grade(f,region,x0,z1)+.037,z1)
	f.b.tint=ink
	f.b.kind=Vector2(10,0)
	f.b.quad(a,b,c,d,Vector3.UP)
