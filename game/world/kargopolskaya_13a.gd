extends RefCounted
## Каргопольская 13А: mapped utility-scale structure, not the taller nearby school.
const OUTLINE=[-1724.3,550.3,-1743.7,538.6,-1751.1,551.,-1731.6,562.7]
const CENTER=Vector2(-1737.65,550.66)
const FINISH=Color("7b9d9d")
const PLINTH=Color("3a4145")
const FASCIA=Color("797363")
const DRIP=Color("624b43")
const ROOF=Color("53595a")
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
	if poly[0]!=TOP or poly[1]!=0. or poly[3].size()!=1 or int(poly[3][0])!=4 or poly[4].size()!=OUTLINE.size(): return false
	for i in OUTLINE.size():
		if absf(float(poly[4][i])-OUTLINE[i])>.045: return false
	return true

static func build(b,cell,ring:PackedVector2Array,poly:Array,region,key:String,edits:Dictionary,distant:bool)->bool:
	if not matches(poly): return false
	# Keep the exact existing obstacle outline and keep the photographed service gate closed.
	var m=new()
	m.batch=b
	m.datum=region.altitude(CENTER)
	m.finish=Color(edits.get(key,FINISH.to_html(false)))
	for i in ring.size():
		m.face(ring[i],ring[(i+1)%ring.size()])
		m.wall(i,distant,region)
	m.vent(distant)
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
	# The source ring has negative signed XZ area.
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

func wall(edge:int,far:bool,region):
	var h:=width*.5
	var p:=at(-h,0.,0.)
	var q:=at(h,0.,0.)
	var a:float=region.altitude(Vector2(p.x,p.z))-datum
	var b:float=region.altitude(Vector2(q.x,q.z))-datum
	batch.kind=Vector2(4.,0.)
	batch.tint=PLINTH
	batch.quad(at(h,b-.19,0.),at(-h,a-.19,0.),at(-h,1.37,0.),at(h,1.37,0.),normal)
	rect(-h,h,1.37,4.11,0.,finish,4. if far else 8.,0.)
	rect(-h,h,4.11,4.23,.007,DRIP)
	rect(-h,h,4.23,4.91,0.,FASCIA)
	rect(-h,h,4.91,TOP,.01,ROOF)
	if edge==2:
		service_gate(-5.25,far,a,b)
	elif edge==3:
		# The east end has corrugated grey facing at plinth level. The
		# free-standing waste bins seen in the panorama are not the building.
		rect(-h+.04,h-.04,.36,1.34,.017,PLINTH.lightened(.19),4. if far else 8.,0. if far else 1.)
	if far: return
	box(0.,4.937,.012,width,.108,.135,ROOF)
	var cols:=maxi(1,roundi(width/3.86))
	for i in range(1,cols):
		var x:=lerpf(-h,h,float(i)/cols)
		if edge==2 and absf(x+5.25)<2.65: continue
		rect(x-.016,x+.016,1.40,4.10,.003,finish.darkened(.14))
	if edge!=3:
		rect(-h,h,.61,.645,.003,PLINTH.darkened(.14))

func service_gate(x:float,far:bool,a:float,b:float):
	var bottom:=lerpf(a,b,(x+width*.5)/width)+.04
	const TOP_GATE=3.66
	const MID=1.56
	rect(x-2.07,x+2.07,bottom,TOP_GATE,.027,Color("74787a"))
	rect(x-2.04,x+2.04,bottom,MID,.031,Color("33393d"))
	if far: return
	for s in [-1.,1.]:
		box(x+float(s)*2.135,(TOP_GATE+bottom)*.5,.073,.139,TOP_GATE-bottom,.156,Color("363e41"))
	box(x,TOP_GATE+.038,.134,4.45,.138,.36,Color("43494c"))
	for j in [.0,.61]:
		var offset:=float(j)
		rect(x+offset-.018,x+offset+.018,bottom+.016,MID+.02,.038,Color("252b2e"))
	rect(x-.10,x+.10,1.03,1.1,.044,Color("666c6b"))
	box(x,3.48,.064,4.02,.036,.031,Color("575c5d"))

func vent(far:bool):
	var c:=Vector3(CENTER.x-.84,datum+TOP+.31,CENTER.y-.51)
	batch.box(c,Vector3(.91,.62,.83),Color("b9b9a9"),-.54)
	batch.box(c+Vector3.UP*.352,Vector3(1.08,.09,.99),ROOF,-.54)
	if not far:
		batch.box(c+Vector3(-.02,.122,.38),Vector3(.44,.27,.12),Color("40484a"),-.54)
