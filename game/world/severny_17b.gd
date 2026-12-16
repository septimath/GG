extends RefCounted
## Severny 17B: park-side pale shop front and a substantially different
## road-side timber/graphite skin, both observed in 2025.
const F=preload("res://world/street_frame.gd")
const CELL=Vector2i(-2,0)
const RING=[-397.5,187.4,-400.8,175.4,-416.9,179.7,-413.9,191.8]
const HIGH=4.57
const PARK_JOIN=Vector2(-403.2,200.8)
const PALE=Color("b5b7ae")
const ORANGE=Color("c46b41")
const LOGO=Color("ce783f")
const PLINTH=Color("6e6e66")
const ASPHALT=Color("797c76")
const CHARCOAL=Color("474d49")
const ROOF=Color("5d625f")
const TIMBER=Color("9c724f")
const WHITE=Color("ebe9df")
const SILVER=Color("b6bbba")
const GLASS=Color("7f9695")
const YELLOW=Color("bda14d")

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
		for k in range(0,RING.size(),2):
			var v:=Vector2(RING[k],RING[k+1])
			ring.append(v)
			center+=v
		center/=ring.size()
		var floor_y:float=region.altitude(center)
		var paint:=Color(edits.get("-397.5,187.4",PALE))
		entry.walls.append([[ring],"-397.5,187.4",paint,HIGH])
		for i in ring.size():
			var a:=ring[i]
			var e:=ring[(i+1)%ring.size()]
			var m:=(a+e)*.5
			var n:=Vector2(a.y-e.y,e.x-a.x).normalized()
			var f=F.new(b,Vector3(m.x,floor_y,m.y),atan2(n.x,n.y),letters if not distant else null)
			var w:=a.distance_to(e)
			match i:
				3: park_front(f,region,w,paint,distant)
				1: road_back(f,w,distant)
				0,2: side(f,w,i,paint,distant)
			f.box(0.,HIGH-.062,.075,w+.12,.168,.249,ROOF)
		b.kind=Vector2(4,0)
		b.tint=ROOF
		for i in range(0,p[5].size(),3):
			var a:=ring[p[5][i]]
			var c:=ring[p[5][i+1]]
			var d:=ring[p[5][i+2]]
			b.tri(Vector3(a.x,floor_y+HIGH,a.y),Vector3(c.x,floor_y+HIGH,c.y),Vector3(d.x,floor_y+HIGH,d.y))
		return polys.filter(func(other): return not matches(other))
	return polys

static func matte_tiles(f,w:float,paint:Color,distant:bool):
	f.panel(0.,1.57,.008,w,5.88,paint)
	f.box(0.,.066,.048,w+.029,.242,.126,PLINTH)
	if distant: return
	var cols:=ceili(w/1.40)
	for j in range(1,cols):
		f.panel(w*(j/float(cols)-.5),2.64,.021,.017,3.81,paint.darkened(.25))
	for j in range(1,6):
		f.panel(0.,j*.686,.026,w,.014,paint.darkened(.24))

static func park_front(f,region,w:float,paint:Color,distant:bool):
	matte_tiles(f,w,paint,distant)
	f.box(0.,4.196,.047,w+.04,.642,.162,ORANGE)
	var x:=w*.078
	var foot:Vector3=f.at(x,0.,3.09)
	var base_y:float=region.altitude(Vector2(foot.x,foot.z))-f.origin.y
	var h:=.396
	# Orange front only. Signs are recreated as lettering and geometry.
	f.disc(x-1.18,4.19,.140,.215,LOGO,18)
	f.word(x-1.18,4.209,.148,"Д",.270,.29,WHITE)
	f.word(x+.36,4.208,.143,"ДИКСИ",.340,2.55,WHITE)
	# Slim projecting framed vestibule. Closed on the inside so this is not
	# a fake route through the original collision footprint.
	f.box(x,base_y+h+2.537,.61,3.85,.127,1.29,SILVER)
	f.box(x,base_y+.09,.637,3.76,.699,1.38,PLINTH)
	f.box(x,base_y+h,.674,3.81,.052,1.46,BASE_TILE())
	f.panel(x,base_y+1.60,1.357,3.59,2.36,GLASS.darkened(.12),6,0.,Vector2(4.,2.))
	f.panel(x,base_y+1.605,1.371,1.55,2.34,GLASS.darkened(.29),6)
	for d in [-1.82,-.77,0.,.77,1.82]:
		f.box(x+d,base_y+1.63,1.39,.054,2.44,.057,SILVER)
	f.box(x,base_y+.43,1.389,3.72,.067,.067,SILVER)
	f.box(x,base_y+2.49,1.382,3.72,.044,.066,SILVER)
	for s in [-1,1]:
		var xx:float=x+float(s)*1.823
		var side_origin:Vector3=f.at(xx,base_y,.685)
		var side=F.new(f.b,side_origin,f.yaw+float(s)*PI*.5)
		side.panel(0.,1.61,.013,1.33,2.34,GLASS,6)
		side.box(0.,2.18,.026,1.39,.045,.064,SILVER)
		for d in [-.63,0.,.63]:
			side.box(d,1.63,.024,.047,2.41,.041,SILVER)
	for j in 3:
		var y:=h-j*.119
		f.box(x-.397,base_y+y*.5-.09,1.503+j*.267,2.92,y+.18,.273,PLINTH)
		f.box(x-.397,base_y+y+.001,1.638+j*.267,2.92,.044,.025,YELLOW)
	ramp(f,region,x+1.79,base_y+h,distant)
	walkway(f,region,x)
	if not distant:
		# Two plain duct/utility covers seen at the end of the main fascia.
		f.box(w*.378,3.75,.15,.39,.79,.301,PALE.lightened(.11))
		f.box(w*.410,3.79,.12,.17,.43,.238,PALE.lightened(.14))
		f.box(x+.365,base_y+1.418,1.413,.041,.146,.041,SILVER)
		f.box(x-.115,base_y+1.418,1.413,.041,.146,.041,SILVER)

static func BASE_TILE()->Color:
	return PLINTH.lightened(.19)

static func side(f,w:float,i:int,paint:Color,distant:bool):
	f.panel(0.,1.62,0.,w,5.90,CHARCOAL)
	var strip:float=w*.42
	var at:float=strip*.66 if i==0 else -strip*.66
	f.box(at,2.44,.017,strip,4.08,.067,paint.darkened(.09))
	f.box(at,4.19,.06,strip,.628,.121,ORANGE.darkened(.12))
	if not distant:
		for j in ceili(w/.155):
			var x:=w*((j+.5)/ceili(w/.155)-.5)
			if absf(x-at)>strip*.5:
				f.panel(x,2.29,.015,.028,4.38,CHARCOAL.lightened(.085))

static func road_back(f,w:float,distant:bool):
	f.panel(0.,1.61,.009,w,5.91,CHARCOAL)
	f.box(0.,.075,.04,w,.267,.12,PLINTH.darkened(.24))
	var n:=roundi(w/.146)
	var inset_x:=w*.128
	var inset_width:=w*.443
	f.box(inset_x,2.238,.039,inset_width,4.22,.14,TIMBER)
	if distant: return
	for j in n:
		var x:=w*((j+.5)/n-.5)
		if absf(x-inset_x)<inset_width*.5-.019:
			var c:Color=TIMBER.lightened(float(j%7)*.014) if j%3>0 else TIMBER.darkened(.104)
			f.box(x,2.236,.119,.091,4.21,.031,c)
		else:
			f.panel(x,2.24,.024,.024,4.21,CHARCOAL.lightened(.079))

static func ramp(f,region,x:float,h:float,distant:bool):
	var outer:=3.95
	var foot:Vector3=f.at(x,0.,outer)
	var low:float=region.altitude(Vector2(foot.x,foot.z))-f.origin.y+.045
	var a:Vector3=f.at(x-.580,h,1.292)
	var b:Vector3=f.at(x+.580,h,1.292)
	var c:Vector3=f.at(x+.580,low,outer)
	var d:Vector3=f.at(x-.580,low,outer)
	f.b.kind=Vector2(4,0)
	f.b.tint=BASE_TILE()
	f.b.quad(a,b,c,d,(c-a).cross(b-a).normalized())
	f.b.tint=PLINTH
	f.b.quad(a,d,d-Vector3.UP*.29,a-Vector3.UP*.63,-f.right)
	f.b.quad(b,b-Vector3.UP*.63,c-Vector3.UP*.29,c,f.right)
	if distant: return
	var z0:=1.32
	var xx:=x+.55
	for y in [.41,.91]:
		f.tube(Vector3(xx,h+y,z0),Vector3(xx,low+y,outer),.022,SILVER)
	for j in 5:
		var t:=j/4.
		var p:=Vector3(xx,lerpf(h,low,t),lerpf(z0,outer,t))
		f.tube(p,p+Vector3.UP*.91,.019,SILVER)

static func walkway(f,region,x:float):
	# Only the short verified approach, not the entire boulevard network.
	var origin:Vector3=f.origin
	var delta:=Vector3(PARK_JOIN.x-origin.x,0.,PARK_JOIN.y-origin.z)
	var end_x:float=delta.dot(f.right)
	var end_z:float=delta.dot(f.normal)
	var sections:=[Vector3(x,4.83,.13),Vector3(x+.11,4.73,3.29),Vector3(x+.42,3.82,5.71),Vector3(x+.20,2.78,8.20),Vector3(end_x,1.90,end_z)]
	for i in range(1,sections.size()):
		var p:Vector3=sections[i-1]
		var v:Vector3=sections[i]
		var a:Vector3=f.at(p.x-p.y*.5,0.,p.z)
		var b:Vector3=f.at(p.x+p.y*.5,0.,p.z)
		var c:Vector3=f.at(v.x+v.y*.5,0.,v.z)
		var d:Vector3=f.at(v.x-v.y*.5,0.,v.z)
		a.y=region.altitude(Vector2(a.x,a.z))+.039
		b.y=region.altitude(Vector2(b.x,b.z))+.039
		c.y=region.altitude(Vector2(c.x,c.z))+.039
		d.y=region.altitude(Vector2(d.x,d.z))+.039
		f.b.kind=Vector2(1,0)
		f.b.tint=ASPHALT
		f.b.quad(a,b,c,d,Vector3.UP,Vector2.ZERO,Vector2(p.y,v.z-p.z))
