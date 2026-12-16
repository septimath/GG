extends RefCounted
## Separately mapped Каргопольская, 14к2. Surveyed public courtyard exterior.
const OUTLINE=[-1635.2,698.,-1643.2,711.1,-1629.8,719.2,-1622.1,706.1,-1609.4,713.5,-1602.,700.7,-1609.7,696.,-1604.7,687.3,-1618.1,679.3,-1630.8,700.7]
const CENTER=Vector2(-1620.5,701.1)
const FINISH=Color("b4b8b9")
const PLINTH=Color("565451")
const JOINT=Color("969592")
const FRAME=Color("d3d7d5")
const GLASS=Color("657172")
const ROOF=Color("6f7173")
const RED=Color("64403e")
const CANOPY=Color("414d45")
const TOP=5.
var batch
var origin:Vector3
var right:Vector3
var normal:Vector3
var width:float
var yaw:float
var datum:float
var finish:Color

static func matches(poly:Array)->bool:
	if poly[0]!=TOP or poly[1]!=0. or poly[3].size()!=1 or int(poly[3][0])!=10 or poly[4].size()!=OUTLINE.size(): return false
	for i in OUTLINE.size():
		if absf(float(poly[4][i])-OUTLINE[i])>.045: return false
	return true

static func build(b,cell,ring:PackedVector2Array,poly:Array,region,key:String,edits:Dictionary,distant:bool)->bool:
	if not matches(poly): return false
	var m=new()
	m.batch=b
	m.datum=region.altitude(CENTER)
	m.finish=Color(edits.get(key,FINISH.to_html(false)))
	for i in ring.size():
		m.face(ring[i],ring[(i+1)%ring.size()])
		m.wall(i,distant,region)
	b.kind=Vector2(4.,0.)
	b.tint=ROOF
	for i in range(0,poly[5].size(),3):
		var points:Array[Vector3]=[]
		for j in 3:
			var v:=ring[int(poly[5][i+j])]
			points.append(Vector3(v.x,m.datum+TOP,v.y))
		b.tri(points[0],points[1],points[2])
	cell.walls.append([[ring],key,m.finish,TOP])
	return true

func face(a:Vector2,b:Vector2):
	var tangent:=(b-a).normalized()
	# The input ring has negative signed XZ area; a centre test is wrong
	# on the two short returns inside its concave courtyard.
	var n:=Vector2(-tangent.y,tangent.x)
	normal=Vector3(n.x,0.,n.y)
	right=Vector3(n.y,0.,-n.x)
	var p:=(a+b)*.5
	origin=Vector3(p.x,datum,p.y)
	width=a.distance_to(b)
	yaw=atan2(n.x,n.y)

func at(x:float,h:float,z:float)->Vector3:
	return origin+right*x+Vector3.UP*h+normal*z

func box(x:float,h:float,z:float,w:float,t:float,d:float,c:Color):
	batch.box(at(x,h,z),Vector3(w,t,d),c,yaw)

func rect(l:float,r:float,b:float,t:float,z:float,c:Color,kind:=4.,mode:=0.):
	if r-l<.002 or t-b<.002: return
	batch.kind=Vector2(kind,mode)
	batch.tint=c
	batch.quad(at(r,b,z),at(l,b,z),at(l,t,z),at(r,t,z),normal,Vector2(-r,b),Vector2(-l,t))

func masonry(l:float,r:float,b:float,t:float,far:bool):
	rect(l,r,b,t,0.,finish,4. if far else 8.,0. if far else 1.)

func sill_band(edge:int,floor_:int,half:float,far:bool):
	var bottom:=.48 if floor_==0 else 2.59
	var top:=2.52 if floor_==0 else 4.89
	var holes:Array=[]
	match edge:
		0:
			holes=[[-4.6,1.55],[-1.4,1.21],[1.6,1.48],[4.55,1.52]]
		1:
			holes=[[-4.88,1.62],[-1.66,1.43],[1.57,1.61],[4.85,1.43]]
		2:
			holes=[[-5.04,1.43],[-1.58,1.32],[1.38,1.68],[4.86,1.36]]
		3:
			holes=[[-4.98,1.43],[-2.55,1.17],[.55,1.52],[4.54,1.39]]
		4:
			holes=[[-4.45,1.12],[.29,1.27],[4.42,1.05]]
		# Only unobstructed photoreferenced elevations get openings. The
		# unresolved faces keep quiet masonry rather than guessed stores.
		_:
			holes=[]
	if floor_==0 and edge==3: holes[1]=[-2.55,1.21,true]
	if floor_==0 and edge==2: holes[2]=[1.38,1.41,true]
	var cursor:=-half
	for row in holes:
		var l:=float(row[0])-float(row[1])*.5
		var r:=float(row[0])+float(row[1])*.5
		var door:bool=row.size()>2
		var b:=.52 if door else (1.06 if floor_==0 else 3.19)
		var t:=2.33 if door else (1.98 if floor_==0 else 4.08)
		masonry(cursor,l,bottom,top,far)
		masonry(l,r,bottom,b,far)
		masonry(l,r,t,top,far)
		if door: rect(l,r,b,t,-.085,Color("4b4a47"))
		else: window(l,r,b,t,far)
		cursor=r
	masonry(cursor,half,bottom,top,far)

func wall(edge:int,far:bool,region):
	var h:=width*.5
	var left:=at(-h,0.,0.)
	var right_:=at(h,0.,0.)
	var gl:=minf(.19,region.altitude(Vector2(left.x,left.z))-datum)
	var gr:=minf(.19,region.altitude(Vector2(right_.x,right_.z))-datum)
	batch.kind=Vector2(4.,0.)
	batch.tint=PLINTH
	batch.quad(at(h,gr-.24,0.),at(-h,gl-.24,0.),at(-h,gl+.22,0.),at(h,gr+.22,0.),normal)
	batch.tint=finish
	batch.quad(at(h,gr+.22,0.),at(-h,gl+.22,0.),at(-h,.48,0.),at(h,.48,0.),normal)
	rect(-h,h,2.52,2.59,0.,JOINT)
	rect(-h,h,4.89,TOP,0.,ROOF)
	for floor_ in 2: sill_band(edge,floor_,h,far)
	if far: return
	box(0.,4.926,.029,width,.087,.124,ROOF)
	if edge in [1,2,3,4]:
		var pitch:=width/float(roundi(width/3.35))
		for j in range(1,roundi(width/pitch)):
			var x:=-h+float(j)*pitch
			# Cut vertical facade saw lines above the window band only; this
			# avoids drawing over the separately recessed frames.
			box(x,4.50,.008,.035,.73,.035,JOINT)
	if edge==2:
		entry(1.38,false)
		bulkhead(-4.8)
		split_unit(-2.97,3.37)
	elif edge==3:
		entry(-2.55,true)
		bulkhead(-.29)
		split_unit(3.06,3.24)
	elif edge==4:
		split_unit(1.65,2.94)
		split_unit(4.31,2.85)

func window(l:float,r:float,b:float,t:float,far:bool):
	if far:
		rect(l,r,b,t,-.026,GLASS.darkened(.16))
		return
	const Z=-.109
	rect(l,r,b,b+.09,Z,FRAME)
	rect(l,r,t-.087,t,Z,FRAME)
	rect(l,l+.086,b+.09,t-.087,Z,FRAME)
	rect(r-.086,r,b+.09,t-.087,Z,FRAME)
	rect(l+.086,r-.086,b+.09,t-.087,Z,GLASS,6.)
	box((l+r)*.5,b+.017,.007,r-l+.09,.074,.19,FRAME)
	box((l+r)*.5,(b+t)*.5,-.062,.052,t-b-.14,.07,FRAME)

func entry(x:float,curved:bool):
	var w:=1.95
	for j in 2:
		box(x,.05+j*.125,.69-j*.23,1.51,.18,.26,PLINTH.lightened(.18))
	box(x,.27,.28,1.55,.15,.58,PLINTH.lightened(.22))
	for side in [-1.,1.]:
		box(x+float(side)*.607,1.38,-.027,.055,1.67,.1,FRAME.darkened(.22))
	var n:=5 if curved else 1
	for j in n:
		var u:=-1.+2.*float(j)/n
		var v:=-1.+2.*float(j+1)/n
		var a:=2.38+(1.-u*u)*.34 if curved else 2.44
		var b:=2.38+(1.-v*v)*.34 if curved else 2.44
		var back:=.04
		var tip:=1.05
		batch.kind=Vector2(4.,0.)
		batch.tint=CANOPY
		batch.quad(at(x+v*w*.5,b,tip),at(x+u*w*.5,a,tip),at(x+u*w*.5,a+.052,back),at(x+v*w*.5,b+.052,back),Vector3.UP)
		rect(x+u*w*.5,x+v*w*.5,minf(a,b)-.061,minf(a,b),tip+.003,CANOPY.darkened(.26))
	if not curved:
		box(x,2.43,.79,w,.093,.19,CANOPY.darkened(.16))

func bulkhead(x:float):
	# The 2025 image shows the two red-brown basement vestibules as
	# small one-slope volumes, distinct from the upper public doors.
	const HALF=.86
	const DEPTH=1.41
	box(x,.51,.55,1.57,1.18,1.61,finish.darkened(.06))
	rect(x-HALF,x+HALF,-.03,.97,DEPTH,RED)
	rect(x-HALF+.22,x+HALF-.24,.02,.86,DEPTH+.013,RED.lightened(.13))
	var a:=at(x+HALF,1.27,.11)
	var b:=at(x-HALF,1.27,.11)
	var c:=at(x-HALF,1.05,DEPTH+.10)
	var d:=at(x+HALF,1.05,DEPTH+.10)
	batch.kind=Vector2(4.,0.)
	batch.tint=RED
	batch.quad(d,c,b,a,Vector3.UP)
	box(x,1.046,DEPTH+.084,1.78,.105,.108,RED.darkened(.13))
	for s in [-1.,1.]:
		box(x+float(s)*.855,.56,DEPTH*.52,.081,1.02,1.46,RED.darkened(.16))

func split_unit(x:float,h:float):
	box(x,h,.185,.69,.405,.37,Color("9b9d98"))
	for i in 4:
		box(x,h-.12+i*.071,.379,.52,.025,.031,Color("575e5e"))
