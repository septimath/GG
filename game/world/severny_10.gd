extends RefCounted
## Северный бульвар, 10: two source fragments of the same retail outline.
const Seams=preload("res://world/building_seams.gd")
const CELL=Vector2i(-1,0)
const MAIN=[-175.7,230.7,-175.7,209.1,-176.3,206.5,-217.9,217.6,-211.8,240.4]
const END=[-170.3,229.3,-175.7,209.1,-175.7,230.7]
const CENTER=Vector2(-194.,224.)
const FRONT=Color("50565a")
const REAR=Color("85878a")
const FRAME=Color("30373a")
const GLASS=Color("61716f")
const ROOF=Color("6d7070")
const RAIL=Color("adb0ab")
const TOP=4.
const DOOR=2.7
var m
var y:float
var origin:Vector3
var n:Vector3
var r:Vector3
var yaw:float
var width:float

static func matches(poly:Array,outline:Array)->bool:
	if poly[0]!=TOP or poly[1]!=0. or poly[3].size()!=1 or int(poly[3][0])*2!=outline.size() or poly[4].size()!=outline.size(): return false
	for i in outline.size():
		if absf(float(poly[4][i])-outline[i])>.045: return false
	return true

static func apply(b,cell,polys:Array,region,edits:Dictionary,letters,distant:bool)->Array:
	var main:=polys.filter(func(p): return matches(p,MAIN))
	var end:=polys.filter(func(p): return matches(p,END))
	# Never drop either fragment if the geodata has changed.
	if main.size()!=1 or end.size()!=1: return polys
	var original:Array=main[0]
	var tip:Array=end[0]
	var a:=Seams.ring(original)
	var t:=Seams.ring(tip)
	# Exterior walk is the original 5+3 rings minus their common internal edge.
	var ring:=PackedVector2Array([a[2],a[3],a[4],a[0],t[0],a[1]])
	var model=new()
	model.m=b
	model.y=region.altitude(CENTER)
	var key_a:=Seams.key(original)
	var key_b:=Seams.key(tip)
	var custom:=Color(edits.get(key_a,edits.get(key_b,FRONT.to_html(false))))
	for i in ring.size():
		model.edge(ring[i],ring[(i+1)%ring.size()])
		if i==0: model.front(region,letters,distant,custom)
		elif i in [2,3]: model.rear(region,distant)
		else: model.service(region,distant)
	b.kind=Vector2(4.,0.)
	b.tint=ROOF
	for poly in [original,tip]:
		var pts:=Seams.ring(poly)
		for i in range(0,poly[5].size(),3):
			var p0:=pts[int(poly[5][i])]
			var p1:=pts[int(poly[5][i+1])]
			var p2:=pts[int(poly[5][i+2])]
			b.tri(Vector3(p0.x,model.y+TOP,p0.y),Vector3(p1.x,model.y+TOP,p1.y),Vector3(p2.x,model.y+TOP,p2.y))
	# Keep original collision ownership and both paint keys.
	cell.walls.append([[a],key_a,custom,TOP])
	cell.walls.append([[t],key_b,custom,TOP])
	return polys.filter(func(p):return p!=original and p!=tip)

func edge(a:Vector2,b:Vector2):
	var mid:=(a+b)*.5
	var normal:=(b-a).normalized().orthogonal()
	if normal.dot(mid-CENTER)<0.: normal=-normal
	n=Vector3(normal.x,0.,normal.y)
	r=Vector3(normal.y,0.,-normal.x)
	origin=Vector3(mid.x,y,mid.y)
	yaw=atan2(n.x,n.z)
	width=a.distance_to(b)

func at(x:float,h:float,z:float)->Vector3:
	return origin+r*x+Vector3.UP*h+n*z

func flat(x0:float,x1:float,h0:float,h1:float,z:float,color:Color,kind:=4.,variant:=0.):
	if x1<=x0 or h1<=h0: return
	m.kind=Vector2(kind,variant)
	m.tint=color
	m.quad(at(x1,h0,z),at(x0,h0,z),at(x0,h1,z),at(x1,h1,z),n,Vector2(x0,h0),Vector2(x1,h1))

func box(x:float,h:float,z:float,w:float,t:float,d:float,col:Color):
	m.box(at(x,h,z),Vector3(w,t,d),col,yaw)

func base(region)->float:
	var a:=at(-width*.5,0.,0.)
	var b:=at(width*.5,0.,0.)
	return minf(y,minf(region.altitude(Vector2(a.x,a.z)),region.altitude(Vector2(b.x,b.z))))-y-.21

func panel(x0:float,x1:float,h0:float,h1:float,color:Color,distant:bool):
	flat(x0,x1,h0,h1,0.,color,4. if distant else 8.,0. if distant else 4.)

func front(region,letters,distant:bool,custom:Color):
	var half:=width*.5
	var left:=DOOR-2.1
	var right:=DOOR+2.1
	var low:=base(region)
	flat(-half,half,low,.41,0.,FRAME)
	panel(-half,half,2.65,3.89,custom,distant)
	flat(-half,half,3.89,TOP,0.,ROOF)
	panel(-half,left,.41,1.77,custom.lightened(.105),distant)
	panes(-half,left,1.77,2.65,distant,GLASS.darkened(.11))
	panes(right,half,.41,2.65,distant,GLASS)
	flat(left,right,.41,2.65,-.055,FRAME)
	if distant: return
	box(DOOR,2.79,.37,4.58,.58,.86,custom)
	for side in [-1.,1.]:
		box(DOOR+side*2.12,1.43,.25,.27,2.5,.55,custom.lightened(.15))
	for i in 4:
		var x:=left+.55+i*1.03
		flat(x-.45,x+.45,.47,2.55,.048,GLASS.lightened(.055*(i%2)),6.)
		if i in [1,2]: box(x,1.35,.074,.071,.31,.064,RAIL)
	# Small approach stairs and the long accessible ramp alongside the wall.
	box(DOOR,.28,.48,4.14,.22,1.0,Color("777773"))
	box(DOOR,.142,1.03,4.14,.16,.38,Color("777773"))
	var ramp_l:=left-6.9
	m.kind=Vector2(4.,0.)
	m.tint=Color("787a77")
	m.quad(at(ramp_l,.035,.42),at(left,.39,.42),at(left,.39,1.67),at(ramp_l,.035,1.67),Vector3.UP)
	for i in 5:
		var x:=lerpf(ramp_l,left,float(i)/4.)
		var h:=lerpf(.035,.39,float(i)/4.)
		box(x,h+.37,1.72,.052,.74,.052,RAIL)
	var bar_a:=at(ramp_l,.806,1.72)
	var bar_b:=at(left,1.161,1.72)
	var dir:=(bar_b-bar_a).normalized()
	var d:=n*.027
	m.tint=RAIL
	m.quad(bar_b+d,bar_a+d,bar_a-d,bar_b-d,Vector3.UP)
	m.quad(bar_b+d-Vector3.UP*.046,bar_a+d-Vector3.UP*.046,bar_a+d,bar_b+d,n)
	if letters:
		letters.line(at(-11.,3.16,.057),yaw,"СУПЕР",.78,4.0,Color("489c69"))
		letters.line(at(-5.9,3.16,.057),yaw,"ЛЕНТА",.78,4.4,Color("ecefeb"))
		letters.line(at(DOOR,2.78,.843),yaw,"СУПЕР ЛЕНТА",.34,3.85,Color("e3eee4"))

func panes(a:float,b:float,h0:float,h1:float,distant:bool,tint:Color):
	if distant:
		flat(a,b,h0,h1,0.,tint.darkened(.16))
		return
	var count:=maxi(1,roundi((b-a)/1.27))
	var span:=(b-a)/count
	for i in count:
		var x:=a+i*span
		flat(x,x+.068,h0,h1,0.,FRAME)
		var c:=tint.darkened(.033*((i*7)%4))
		flat(x+.068,x+span,h0,h1,-.027,c,6.)
		if h1-h0>1.6:
			box(x+span*.5,h0+.54,.006,span,.055,.052,FRAME)

func rear(region,distant:bool):
	var half:=width*.5
	var a:=-half+.55
	var b:=half-.75
	panel(-half,half,base(region),1.38,REAR,distant)
	panel(-half,half,2.08,TOP,REAR,distant)
	if width>6.:
		panel(-half,a,1.38,2.08,REAR,distant)
		panel(b,half,1.38,2.08,REAR,distant)
		var pier:=clampf(2.,a+1.8,b-1.8)
		panes(a,pier-.73,1.38,2.08,distant,GLASS.darkened(.13))
		panel(pier-.73,pier+.73,1.38,2.08,REAR,distant)
		panes(pier+.73,b,1.38,2.08,distant,GLASS.darkened(.18))
		if not distant and width>19.:
			# Dated rear view shows a narrow fixed roof-access ladder.
			for side in [-1.,1.]:
				box(pier+side*.28,2.7,.125,.045,2.46,.06,FRAME.lightened(.27))
			for i in 9:
				box(pier,1.56+i*.265,.125,.57,.048,.052,RAIL.darkened(.29))
	else:
		panel(-half,half,1.38,2.08,REAR,distant)

func service(region,distant:bool):
	var half:=width*.5
	panel(-half,half,base(region),TOP,REAR.darkened(.09),distant)
