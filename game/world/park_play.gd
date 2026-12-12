extends RefCounted
# Airport and Space play islands west of the avenue. Survey: docs/park-detail.md.
const AIR=Vector2(-1274,904)
const PLANE=Vector2(-1257.5,900)
const NET=Vector2(-1291,892)
const SPACE=Vector2(-1271,855.5)
const BLUE=Color("18519c")
const SKY=Color("2b7198")
const WHITE=Color("e2e0d8")
const WOOD=Color("c49c64")
const STEEL=Color("a2b5c3")
const PIPE=Color("384657")
const RUBBER=Color("395c7c")
const APRICOT=Color("c89455")
const CORAL=Color("aa574c")
const ORANGE=Color("ec8527")
const UP=Vector3.UP
var park
var b
var origin
var angle

# Illustrative positions sampled off the OSM paths, pads and viewing points.
# Reuse city tree LOD meshes and visibility groups; no extra tree draw calls.
const WOODS=[
	Vector2(-1314,895),Vector2(-1314,924),Vector2(-1313,881),Vector2(-1312,856),Vector2(-1312,909),Vector2(-1309,875),Vector2(-1308,865),
	Vector2(-1308,932),Vector2(-1305,896),Vector2(-1303,854),Vector2(-1303,871),Vector2(-1302,837),Vector2(-1301,887),Vector2(-1300,863),
	Vector2(-1300,934),Vector2(-1299,846),Vector2(-1296,833),Vector2(-1295,857),Vector2(-1294,840),Vector2(-1294,881),Vector2(-1288,832),
	Vector2(-1288,875),Vector2(-1287,861),Vector2(-1282,854),Vector2(-1279,882),Vector2(-1277,890),Vector2(-1277,928),Vector2(-1274,917),
	Vector2(-1272,834),Vector2(-1270,843),Vector2(-1270,923),Vector2(-1269,882),Vector2(-1267,870),Vector2(-1266,913),Vector2(-1264,829),
	Vector2(-1264,891),Vector2(-1263,921),Vector2(-1263,934),Vector2(-1262,841),Vector2(-1261,866),Vector2(-1258,881),Vector2(-1257,856),
	Vector2(-1256,831),Vector2(-1255,845),Vector2(-1255,928),Vector2(-1254,871),Vector2(-1251,889),Vector2(-1249,924),Vector2(-1248,880),
	Vector2(-1247,834),Vector2(-1247,865),Vector2(-1247,910),Vector2(-1245,899),Vector2(-1242,934),Vector2(-1241,853),Vector2(-1240,831),
	Vector2(-1240,893),Vector2(-1239,869),Vector2(-1238,885),Vector2(-1236,839),Vector2(-1235,857),Vector2(-1235,877),Vector2(-1234,930),
	Vector2(-1232,847),Vector2(-1232,901),Vector2(-1232,921),Vector2(-1231,888),Vector2(-1229,832),Vector2(-1229,912),Vector2(-1228,865)
]

static func grove(district,id,rows):
	if id.y!=3: return
	for i in WOODS.size():
		var q=WOODS[i]
		if not district.owns(id,q): continue
		rows.append([q.x,q.y,9.4+(i*47%75)*.1])
		if i%3==0: rows.append([q.x+1.14,q.y-.91,2.6])

static func clear(q):
	if q.x< -1312 or q.x> -1245 or q.y<843 or q.y>929: return false
	for island in [[AIR,13.],[PLANE,9.],[NET,9.],[SPACE,10.],[Vector2(-1296,915),12.],[Vector2(-1274,875),8.]]:
		if q.distance_squared_to(island[0])<island[1]*island[1]: return true
	return false

func populate(owner,id):
	park=owner
	b=owner.b
	if park.d.owns(id,AIR):
		select(AIR,-1.15)
		pad(AIR,10.2,APRICOT,RUBBER)
		airport()
		select(AIR+Vector2(-5.6,3.75),.54)
		elephant()
		park.instance("bench",AIR+Vector2(6.,8.65),-2.53)
		park.instance("light",AIR+Vector2(7.5,8.),0.)
	if park.d.owns(id,PLANE):
		select(PLANE,-.76)
		pad(PLANE,7.45,APRICOT,CORAL)
		airplane()
		park.instance("bench",PLANE+Vector2(6.7,-4.4),-1.03)
	if park.d.owns(id,NET):
		pad(NET,6.7,CORAL,APRICOT)
		pad(Vector2(-1296,915),11.,APRICOT,RUBBER)
		select(NET,-.16)
		rope_arch()
		select(Vector2(-1298,916),-.42)
		rope_bridge()
		select(Vector2(-1300,902),-.37)
		swing()
		park.instance("bench",Vector2(-1306.7,912),1.32)
	if park.d.owns(id,SPACE):
		select(SPACE,-.59)
		pad(SPACE,8.6,SKY,RUBBER)
		pad(Vector2(-1274,875),6.7,CORAL,APRICOT)
		space()
		select(Vector2(-1274,875),-.54)
		swing()
		park.instance("bench",Vector2(-1263,853),-1.3)

func select(center,yaw):
	origin=park.pt(center,.1)
	angle=yaw

func at(x,y,z):
	return park.d.at(origin,angle,x,y,z)

func box(x,y,z,w,h,l,color):
	b.box(at(x,y,z),Vector3(w,h,l),color,angle)

# Simple quadrilateral sweep rather than cylinders for the many rope segments.
func tube(a,c,r,col):
	var dir=a.direction_to(c)
	var u=dir.cross(Vector3.RIGHT if absf(dir.y)>.94 else UP).normalized()*r
	var v=dir.cross(u)
	var corners=[u,v,-u,-v]
	b.kind=Vector2(4,0)
	b.tint=col
	for i in 4:
		var x=corners[i]
		var y=corners[(i+1)%4]
		b.quad(a+x,c+x,c+y,a+y,(x+y).normalized())

func face(a,c,d,e,col,kind=4):
	b.kind=Vector2(kind,0)
	b.tint=col
	b.quad(a,c,d,e,(e-a).cross(c-a).normalized())

func pad(center,r,inside,outside):
	# Short subdivisions closely follow the terrain triangulation.
	for i in 32:
		var a=Vector2.RIGHT.rotated(TAU*i/32)
		var c=Vector2.RIGHT.rotated(TAU*(i+1)/32)
		for j in range(1,5):
			var lo=r*(j-1)*.25
			var hi=r*j*.25
			var h=.095
			b.kind=Vector2(4,0)
			b.tint=inside if j<4 else outside
			if j==1:
				b.tri(park.pt(center,h),park.pt(center+a*hi,h),park.pt(center+c*hi,h))
			else:
				b.quad(park.pt(center+a*lo,h),park.pt(center+a*hi,h),park.pt(center+c*hi,h),park.pt(center+c*lo,h),UP)
		var p=park.pt(center+a*r,.095)
		var q=park.pt(center+c*r,.095)
		face(p,q,q-UP*.154,p-UP*.154,PIPE)

func solid(cx,cz,w,l,key):
	var outline=[]
	for sign_ in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
		var q=at(cx+sign_.x*w*.5,0,cz+sign_.y*l*.5)
		outline.append(Vector2(q.x,q.z))
	park.blocker(outline,key,BLUE,2.)

func post(x,z,h):
	box(x,h*.5-.1,z,.132,h+.2,.132,WOOD)
	box(x,.09,z,.154,.24,.154,BLUE)
	box(x,h,z,.154,.057,.154,BLUE)

# Raised blue trim and a recessed dark port on the observation gallery.
func port(center,yaw,r):
	var right=Vector3.RIGHT.rotated(UP,yaw)
	var n=Vector3.BACK.rotated(UP,yaw)
	for i in 12:
		var a=(right*cos(TAU*i/12)+UP*sin(TAU*i/12))*r
		var c=(right*cos(TAU*(i+1)/12)+UP*sin(TAU*(i+1)/12))*r
		b.kind=Vector2(4,0)
		b.tint=Color("182e46")
		b.tri(center,center+a*.79,center+c*.79)
		b.tint=BLUE
		b.quad(center+a*.79,center+a,center+c,center+c*.79,n)
		if i%3==0: b.box(center+a*.89+n*.014,Vector3(.032,.032,.028),STEEL,yaw)

func slide(x,z,height,length):
	var prev=[]
	for t in [[0.,1.],[.13,.98],[.66,.19],[.74,.132],[.93,.115],[1.,.078]]:
		var p=at(x,t[1]*height+.05,z+t[0]*length)
		var right=Vector3.RIGHT.rotated(UP,angle)*.38
		var row=[p-right,p+right]
		if prev:
			face(prev[0],prev[1],row[1],row[0],STEEL,6)
			for j in 2:
				face(prev[j]-UP*.055,row[j]-UP*.055,row[j]+UP*.21,prev[j]+UP*.21,BLUE)
				tube(prev[j]+UP*.21,row[j]+UP*.21,.038,BLUE)
		prev=row

func elephant():
	# Spring toy beside the airport island, modelled from the playground view.
	var grey=Color("92a1af")
	var prev=at(.104,.04,0)
	for i in range(1,49):
		var a=TAU*i/12.
		var point=at(.104*cos(a),.04+.32*i/48.,.104*sin(a))
		tube(prev,point,.025,BLUE)
		prev=point
	box(0,.423,0,.62,.11,.345,Color("edb22f"))
	box(-.035,.508,0,.41,.068,.32,BLUE)
	for s in [-1.,1.]:
		var z=s*.16
		box(-.05,.437,z,.63,.274,.048,grey)
		box(.28,.668,z,.285,.44,.055,grey)
		box(.085,.679,z+s*.04,.206,.26,.052,STEEL)
		box(.34,.754,z+s*.041,.045,.05,.021,PIPE)
		box(-.32,.298,z,.12,.235,.05,grey)
		tube(at(.38,.69,z),at(.51,.441,z),.064,grey)
		tube(at(.51,.441,z),at(.61,.492,z),.051,grey)
	tube(at(.19,.815,-.3),at(.19,.815,.3),.027,BLUE)
	tube(at(.12,.326,-.28),at(.12,.326,.28),.036,BLUE)
	solid(.05,0,1.,.58,"play-elephant")

func airport():
	# Slender timber frame, octagonal control tower, roof facets and radar.
	for x in [-.82,.82]:
		for z in [-.79,.79]: post(x,z,3.64)
	box(0,1.69,0,2.16,.15,1.81,BLUE)
	solid(0,0,1.8,1.72,"play-airport")
	var top=at(0,4.62,0)
	for i in 8:
		var yaw=angle+i*TAU/8
		var n=Vector3.BACK.rotated(UP,yaw)
		var right=Vector3.RIGHT.rotated(UP,yaw)
		var p=at(0,3.59,0)+n*1.18
		b.box(p,Vector3(1.0,.75,.075),WHITE,yaw)
		b.box(p+n*.042,Vector3(.98,.068,.026),BLUE,yaw)
		port(p+n*.065,yaw,.244)
		b.tint=SKY if i%2 else BLUE
		b.tri(p+UP*.37-right*.54+n*.112,p+UP*.37+right*.54+n*.112,top)
		tube(p+UP*.37-right*.54+n*.112,top,.037,BLUE)
	tube(top,top+UP*.34,.037,STEEL)
	port(top+UP*.4,angle,.19)
	for side in [-1.,1.]:
		var x=side*3.97
		for z in [-.65,.65]:
			for w in [-.59,.59]: post(x+w,z,3.03)
		box(side*2.85,1.69,0,3.55,.155,1.36,WOOD)
		for j in 10:
			var q=1.24+j*.216
			for z in [-.625,.625]:
				box(side*q,2.16,z,.15,.81,.071,WHITE)
				box(side*q,2.55,z,.217,.11,.09,WHITE)
				box(side*q,1.81,z,.217,.14,.09,WHITE)
		for z in [-.68,.68]:
			tube(at(x+side*.58,1.71,z),at(x+side*2.47,.06,z),.125,BLUE)
		for j in 8: box(x+side*(.73+j*.233),1.59-j*.201,0,.23,.08,1.31,WOOD)
		for j in 6: box(x,.32+j*.236,-.676,1.14,.052,.057,BLUE)
	slide(3.97,.62,1.67,3.19)
	box(0,1.94,1.074,3.6,.55,.081,WHITE)
	park.d.sign_text(park.entry.node,at(0,1.946,1.124),angle,"АЭРОПОРТ",.305,BLUE,62)
	var prev
	for i in 33:
		var t=i/32.
		var q=at(-2.41+.39*cos(t*TAU*3.),.08+2.46*t,1.44+.39*sin(t*TAU*3.))
		if i: tube(prev,q,.044,BLUE)
		prev=q
	tube(at(-2.41,.02,1.44),at(-2.41,2.64,1.44),.035,BLUE)
	for side in [-1.,1.]:
		for i in 10:
			var q=at(-3.97+side*.56,1.68*cos(i*PI/20.),.65+2.4*sin(i*PI/20.))
			var c=at(-3.97+side*.56,1.68*cos((i+1)*PI/20.),.65+2.4*sin((i+1)*PI/20.))
			tube(q,c,.048,BLUE)
			if side<0: tube(q,q+Vector3.RIGHT.rotated(UP,angle)*1.12,.038,BLUE)

func airplane():
	# The short climbing fuselage has an open cockpit and a slide at the side.
	for x in [-.79,.79]:
		for z in [-.46,.46]: post(x,z,.97)
	box(0,.93,0,2.62,.12,1.36,WOOD)
	box(0,2.76,0,2.75,.103,1.48,BLUE)
	box(.4,2.79,0,.71,.093,3.42,SKY)
	box(1.43,2.77,0,.46,.1,2.22,WHITE)
	box(-1.59,1.57,0,.47,.48,1.34,BLUE)
	for side in [-1.,1.]:
		var z=side*.69
		face(at(-1.84,1.38,z),at(-1.42,.94,z),at(-.31,.94,z),at(-.31,1.87,z),WHITE)
		face(at(-1.84,1.38,z),at(-1.85,1.8,z),at(-1.42,1.89,z),at(-.31,1.87,z),WHITE)
		tube(at(-1.78,1.84,z),at(-1.13,2.72,z),.11,WHITE)
		face(at(.56,.93,z),at(1.29,.95,z),at(1.4,1.85,z),at(.56,1.85,z),WHITE)
		face(at(1.21,1.85,z),at(1.6,1.85,z),at(1.61,3.32,z),at(1.34,3.32,z),SKY)
		for x in [-.31,.56]:
			box(x,2.23,z,.1,1.06,.1,BLUE)
		box(0,2.64,z,2.45,.185,.108,BLUE)
		tube(at(-1.31,.84,z*.65),at(-1.31,1.29,z*.65),.068,PIPE)
		port(at(-1.31,.66,z*.66),angle if side>0 else angle+PI,.218)
	slide(.08,.62,.87,1.68)
	solid(0,0,2.52,1.26,"play-plane")

func rope_arch():
	# Curved paired rails with an orange cargo net stretched between them.
	for i in 18:
		var a=PI*i/18
		var c=PI*(i+1)/18
		for k in 9:
			var z=(k-4)*.252
			var p=at(-3.72*cos(a),2.83*sin(a),z)
			var q=at(-3.72*cos(c),2.83*sin(c),z)
			if k==0 or k==8:
				tube(p,q,.098,PIPE)
			else:
				tube(p,q,.018,ORANGE)
			if k==0:
				tube(p,at(-3.72*cos(a),2.83*sin(a),-z),.024,ORANGE)

func rope_bridge():
	var green=Color("297462")
	var yellow=Color("dbab45")
	for side in [-1.,1.]:
		var x=side*2.61
		tube(at(x,-.09,0),at(x,2.04,0),.098,PIPE)
		tube(at(x,2.04,0),at(x,2.09,0),.103,STEEL)
		for h in [.43,1.83]: tube(at(x,h-.034,0),at(x,h+.034,0),.117,yellow)
		solid(x,0,.24,.24,"rope-post"+str(int(side)))
	var bottom
	var rail
	for j in 23:
		var t=j/22.
		var x=5.22*t-2.61
		var sag=4.*t*(1.-t)
		var a=at(x,.43-.19*sag,0)
		var d=at(x,1.83-.39*sag,0)
		if j:
			tube(bottom,a,.113,Color("a28767"))
			tube(rail,d,.028,green)
		if j%2==1:
			tube(a,d,.019,green)
			tube(a-UP*.071,a+UP*.071,.125,PIPE)
		bottom=a
		rail=d

func swing():
	for s in [-1,1]:
		var x=s*2.26
		for z in [-1.08,1.08]: tube(at(x,-.12,z),at(x,2.64,0),.106,WOOD)
		box(x,2.51,0,.18,.33,.44,CORAL)
		for t in [-1,1]:
			var a=at(s*1.02+t*.26,.53,0)
			tube(a,at(s*1.02+t*.34,2.64,0),.025,PIPE)
		box(s*1.02,.505,0,.63,.09,.35,BLUE)
	tube(at(-2.26,2.64,0),at(2.26,2.64,0),.1,BLUE)

func space():
	# Low timber play towers with a round-window gallery and crawl tunnel.
	for s in [-1.,1.]:
		var x=s*2.42
		var h=3.91 if s>0 else 3.33
		for sign_ in [-1,1]:
			for z in [-.59,.59]: post(x+sign_*.6,z,h)
			box(x+sign_*.615,h*.5,0,.076,h,1.24,WHITE)
		box(x,h-.45,0,1.32,.92,1.31,WHITE)
		box(x,1.56,0,1.33,.12,1.33,BLUE)
		port(at(x,h-.47,.675),angle,.27)
		for k in 10:
			var a=TAU*k/10
			var c=TAU*(k+1)/10
			b.tint=BLUE if k%2 else SKY
			b.tri(at(x+.93*sin(a),h,.93*cos(a)),at(x+.93*sin(c),h,.93*cos(c)),at(x,h+.61,0))
		solid(x,0,1.26,1.26,"play-space"+str(int(s)))
	box(0,1.56,0,3.74,.127,1.19,SKY)
	for s in [-1.,1.]:
		box(0,1.99,s*.586,3.71,.81,.089,BLUE)
		for j in [-1.,0.,1.]:
			port(at(j*1.12,2.0,s*.642),angle if s>0 else angle+PI,.257)
			box(j*1.12+.56,2.,s*.642,.033,.8,.037,WHITE)
	for i in 16:
		var t=i*TAU/16
		var t2=(i+1)*TAU/16
		var a=at(-1.83,.77+.5*sin(t),.5*cos(t))
		var c=at(-1.83,.77+.5*sin(t2),.5*cos(t2))
		var span=Vector3.RIGHT.rotated(UP,angle)*3.66
		face(a,c,c+span,a+span,BLUE if i%2 else SKY)
	slide(-2.42,.61,1.52,2.89)
	for i in 6: box(2.42,.24+.23*i,.79,1.05,.05,.068,BLUE)
