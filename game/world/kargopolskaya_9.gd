extends RefCounted
## Каргопольская, 9 — independent civic shell, not the kiosks or № 9А.
const OUTLINE=[-1895.5,852.8,-1869.4,852.8,-1869.4,807.6,-1895.5,807.6]
const CENTER=Vector2(-1882.45,830.2)
const FINISH=Color("c2c2b6")
const BASE=Color("787a74")
const WHITE=Color("dce2dd")
const GLASS=Color("566c6b")
const BLUE=Color("2c5873")
const ROOF=Color("666969")
const RAIL=Color("aeb4af")
const TOP=5.
const SOUTH_DOOR=-5.65
const DOOR_Y=1.21
var batch
var y:float
var origin:Vector3
var normal:Vector3
var right:Vector3
var width:float
var yaw:float
var finish:Color
var customized:bool

static func matches(poly:Array)->bool:
	if poly[0]!=TOP or poly[1]!=0. or poly[3].size()!=1 or int(poly[3][0])!=4 or poly[4].size()!=OUTLINE.size(): return false
	for i in OUTLINE.size():
		if absf(float(poly[4][i])-OUTLINE[i])>.045: return false
	return true

static func build(b,cell,ring:PackedVector2Array,poly:Array,region,key:String,edits:Dictionary,letters,distant:bool)->bool:
	if not matches(poly): return false
	var f=new()
	f.batch=b
	f.y=region.altitude(CENTER)
	f.finish=Color(edits.get(key,FINISH.to_html(false)))
	f.customized=edits.has(key)
	for i in ring.size():
		f.edge(ring[i],ring[(i+1)%ring.size()])
		f.elevation(i,distant,region,letters)
	b.kind=Vector2(4.,0.)
	b.tint=ROOF
	for i in range(0,poly[5].size(),3):
		var a:=ring[int(poly[5][i])]
		var d:=ring[int(poly[5][i+1])]
		var e:=ring[int(poly[5][i+2])]
		b.tri(Vector3(a.x,f.y+TOP,a.y),Vector3(d.x,f.y+TOP,d.y),Vector3(e.x,f.y+TOP,e.y))
	# The small raised rooftop block is visible above the north stretch
	# of the east wall in the 2024 side photo. Exact plan is approximate.
	b.box(Vector3(-1870.89,f.y+TOP+.31,818.9),Vector3(2.32,.62,4.58),BLUE.lerp(f.finish,.35))
	cell.walls.append([[ring],key,f.finish,TOP])
	return true

func edge(a:Vector2,b:Vector2):
	var mid:=(a+b)*.5
	var n:=(b-a).normalized().orthogonal()
	if n.dot(mid-CENTER)<0.: n=-n
	normal=Vector3(n.x,0.,n.y)
	right=Vector3(n.y,0.,-n.x)
	yaw=atan2(n.x,n.y)
	width=a.distance_to(b)
	origin=Vector3(mid.x,y,mid.y)

func at(x:float,h:float,z:float)->Vector3:
	return origin+right*x+Vector3.UP*h+normal*z

func box(x:float,h:float,z:float,w:float,t:float,d:float,c:Color):
	batch.box(at(x,h,z),Vector3(w,t,d),c,yaw)

func rectangle(l:float,r:float,b:float,t:float,z:float,color:Color,kind:=4.,style:=0.):
	if r-l<=.002 or t-b<=.002: return
	batch.kind=Vector2(kind,style)
	batch.tint=color
	batch.quad(at(r,b,z),at(l,b,z),at(l,t,z),at(r,t,z),normal,Vector2(-r,b),Vector2(-l,t))

func tiles(l:float,r:float,b:float,t:float,side:int):
	rectangle(l,r,b,t,0.,finish,4. if customized else 8.,5.+side)

func elevation(side:int,far:bool,region,letters):
	var half:=width*.5
	var p:=at(-half,0.,0.)
	var q:=at(half,0.,0.)
	# Follow the terrain rather than turning the entire exposed underside of
	# the flat building datum into an exaggerated dark plinth.
	var gl:=minf(.12,region.altitude(Vector2(p.x,p.z))-y)
	var gr:=minf(.12,region.altitude(Vector2(q.x,q.z))-y)
	const BELT=.165
	var ml:=minf(BELT,gl+.15)
	var mr:=minf(BELT,gr+.15)
	batch.kind=Vector2(4.,0.)
	batch.tint=BASE
	batch.quad(at(half,gr-.22,0.),at(-half,gl-.22,0.),at(-half,ml,0.),at(half,mr,0.),normal)
	batch.kind=Vector2(4.,0.) if customized else Vector2(8.,5.+side)
	batch.tint=finish
	batch.quad(at(half,mr,0.),at(-half,ml,0.),at(-half,BELT,0.),at(half,BELT,0.),normal,Vector2(-half,minf(ml,mr)),Vector2(half,BELT))
	rectangle(-half,half,4.88,TOP,0.,ROOF)
	var holes:Array
	match side:
		0: holes=[[-10.8,1.72,1.66,1.25,false],[SOUTH_DOOR,1.29,DOOR_Y,2.04,true],[2.15,1.50,1.66,1.29,false],[9.88,1.57,1.64,1.32,false]]
		1: holes=[[-16.1,1.75,1.52,1.33,false],[-10.5,.86,1.51,1.31,false],[-5.02,.87,1.51,1.31,false],[.59,1.51,1.51,1.31,false],[6.55,.87,1.50,1.32,false],[11.63,1.62,1.51,1.31,false],[17.,.86,1.64,1.26,false]]
		2: holes=[[3.85,1.06,.39,2.06,true]]
		_: holes=[[-13.26,.94,1.51,1.27,false],[2.3,1.03,1.52,1.22,false],[12.65,1.29,1.62,1.15,false]]
	var cursor:=-half
	for row in holes:
		var x:float=row[0]
		var w:float=row[1]
		var b:float=row[2]
		var t:=b+float(row[3])
		var l:=x-w*.5
		var r:=x+w*.5
		tiles(cursor,l,.165,4.88,side)
		tiles(l,r,.165,b,side)
		tiles(l,r,t,4.88,side)
		opening(l,r,b,t,row[4],far)
		cursor=r
	tiles(cursor,half,.165,4.88,side)
	if not far:
		box(0.,4.944,.023,width,.098,.12,ROOF)
		if side==0:
			stairs(region)
		if side==1:
			box(-half+1.82,3.20,.063,1.61,.33,.074,Color("294975"))
			if letters: letters.line(at(-half+1.82,3.22,.118),yaw,"КАРГОПОЛЬСКАЯ 9",.132,1.48,WHITE)
			duct(-half+.87)
	elif side==0:
		var terrain:float=region.altitude(Vector2(at(SOUTH_DOOR,0.,3.4).x,at(SOUTH_DOOR,0.,3.4).z))-y
		box(SOUTH_DOOR,(terrain+DOOR_Y)*.5,1.12,3.46,DOOR_Y-terrain,2.22,BASE)

func opening(l:float,r:float,b:float,t:float,door:bool,far:bool):
	if far:
		rectangle(l,r,b,t,-.02,GLASS.darkened(.10))
		return
	var x:=(l+r)*.5
	var span:=r-l
	var depth:=-.108
	var pane_base:=b+(.654 if door else .121)
	rectangle(l,r,b,pane_base,depth,WHITE)
	rectangle(l,r,t-.104,t,depth,WHITE)
	rectangle(l,l+.096,pane_base,t-.104,depth,WHITE)
	rectangle(r-.097,r,pane_base,t-.104,depth,WHITE)
	rectangle(l+.096,r-.097,pane_base,t-.104,depth,GLASS,6.)
	var sill:=b+(.12 if door else .025)
	box(x,sill,.012,span+.044,.066,.192,WHITE)
	box(x,t-.052,-.044,span,.10,.15,WHITE)
	box(l+.042,(b+t)*.5,-.044,.083,t-b,.151,WHITE)
	box(r-.042,(b+t)*.5,-.044,.083,t-b,.151,WHITE)
	if door:
		box(x+.18,(pane_base+t)*.5,-.051,.051,t-pane_base,.075,WHITE)
		box(x,t-.318,-.046,span,.057,.067,WHITE)
		box(x-.045,b+.94,-.025,.045,.26,.046,RAIL)
	else:
		if span>1.24: box(x,(b+t)*.5,-.052,.055,t-b,.071,WHITE)

func stairs(region):
	var p:=at(SOUTH_DOOR,0.,3.4)
	var terrain:float=region.altitude(Vector2(p.x,p.z))-y
	var height:=DOOR_Y-terrain
	const COUNT=8
	const RUN=.305
	const DECK=1.04
	var rise:=height/COUNT
	for i in COUNT:
		var z:=DECK+(COUNT-i-.5)*RUN
		var tread:=terrain+(i+1)*rise
		box(SOUTH_DOOR,(terrain+tread)*.5,z,3.48,tread-terrain,RUN,Color("74706a"))
		box(SOUTH_DOOR,tread+.018,z+RUN*.455,3.38,.029,.066,Color("c8b385"))
	box(SOUTH_DOOR,(terrain+DOOR_Y)*.5,DECK*.5,3.48,height,DECK,BASE)
	for s in [-1.,1.]:
		var x:=SOUTH_DOOR+float(s)*1.87
		box(x,terrain+.47,1.74,.27,.94,3.45,BASE)
		for j in 3:
			var z:=DECK+float(j)*(COUNT-1)*RUN*.5
			var landing:=DOOR_Y-float(j)*(COUNT-1)*rise*.5
			box(x-s*.12,landing+.43,z,.052,.86,.052,RAIL)
		for h in [.31,.58,.84]:
			bar(at(x-s*.12,DOOR_Y+h,DECK),at(x-s*.12,terrain+rise+h,DECK+(COUNT-1)*RUN),.045,RAIL)
	batch.box(at(SOUTH_DOOR,DOOR_Y+2.38,.173),Vector3(1.25,.061,.176),Color("e7d8b8"),yaw,true)

func bar(a:Vector3,b:Vector3,diam:float,col:Color):
	var along:=(b-a).normalized()
	var s:=right*diam*.5
	var u:=along.cross(right).normalized()*diam*.5
	if u.y<0.: u=-u
	batch.kind=Vector2(4.,0.)
	batch.tint=col
	batch.quad(a+s+u,a-s+u,b-s+u,b+s+u,u)
	batch.quad(a+s-u,a+s+u,b+s+u,b+s-u,right)
	batch.quad(b-s-u,b-s+u,a-s+u,a-s-u,-right)

func duct(x:float):
	var color:=Color("a4adae")
	var centers=[at(x,3.42,.05),at(x,3.42,.255),at(x,3.56,.437),at(x,4.90,.437),at(x,5.11,.33),at(x,5.19,.092),at(x,5.19,-.71)]
	var radius:=.159
	for i in centers.size()-1:
		var a:Vector3=centers[i]
		var b:Vector3=centers[i+1]
		var axis:=(b-a).normalized()
		var side:=axis.cross(right).normalized()
		for j in 8:
			var t:=TAU*float(j)/8.
			var q:=TAU*float(j+1)/8.
			var v0:=(right*cos(t)+side*sin(t))*radius
			var v1:=(right*cos(q)+side*sin(q))*radius
			batch.kind=Vector2(4.,0.)
			batch.tint=color
			batch.quad(a+v0,a+v1,b+v1,b+v0,(v0+v1).normalized())
