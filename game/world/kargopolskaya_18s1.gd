extends RefCounted
## Kargopolskaya 18с1, distinct from the residential No. 18.
const OUTLINE=[-1651.9,623.3,-1622.4,639.7,-1602.,601.9,-1631.5,585.8]
const CENTER=Vector2(-1627.,612.7)
const FINISH=Color("9e9fa2")
const PLINTH=Color("393c3d")
const JOINT=Color("7d8184")
const FRAME=Color("b8bfc1")
const GLASS=Color("606e76")
const ROOF=Color("676a6c")
const TOP=8.
# Window width and stagger measured as proportions of the mapped length.
const UPPER=[[-18.49,1.45],[-15.62,1.73],[-12.74,1.76],[-10.19,1.83],[-7.1,1.87],[-4.17,2.07],[-.94,2.18],[2.56,2.32],[7.19,2.41],[12.2,3.16],[17.25,3.3]]
const LOWER=[[-18.49,1.45],[-15.62,1.73],[-12.74,1.76],[-10.19,1.83],[-7.1,1.87],[-4.17,2.07],[-.18,1.24,true],[3.0,2.30],[7.35,2.44],[12.20,3.12],[17.30,3.29]]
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
	# Keep the exact existing obstacle outline rather than filling the ramp.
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

func masonry(l:float,r:float,b:float,t:float,far:bool):
	rect(l,r,b,t,0.,finish,4. if far else 8.,0. if far else 1.)


func window(l:float,r:float,b:float,t:float,far:bool,door:bool):
	if far:
		rect(l,r,b,t,-.025,GLASS.darkened(.17) if not door else PLINTH)
		return
	const Z=-.115
	rect(l,r,b,b+.085,Z,FRAME)
	rect(l,r,t-.085,t,Z,FRAME)
	rect(l,l+.08,b+.085,t-.085,Z,FRAME)
	rect(r-.08,r,b+.085,t-.085,Z,FRAME)
	rect(l+.08,r-.08,b+.085,t-.085,Z,GLASS.darkened(.13) if door else GLASS,6.)
	box((l+r)*.5,(b+t)*.5,-.078,.057,t-b-.17,.073,FRAME)
	if not door: box((l+r)*.5,b+.019,.006,r-l+.1,.073,.22,FRAME)
	var shadow:=JOINT.darkened(.16)
	batch.kind=Vector2(4.,0.)
	batch.tint=shadow
	batch.quad(at(r,b,0.),at(r,b,Z),at(r,t,Z),at(r,t,0.),-right)
	batch.quad(at(l,b,Z),at(l,b,0.),at(l,t,0.),at(l,t,Z),right)

func row(windows:Array,bottom:float,top:float,far:bool,region):
	var cursor:=-width*.5
	for w in windows:
		var x:float=w[0]
		var l:=x-float(w[1])*.5
		var r:=x+float(w[1])*.5
		var door:bool=w.size()>2
		var b:=bottom+(.42 if door else 1.08)
		if door:
			var foot:=at(x,0.,.55)
			b=maxf(bottom+.07,region.altitude(Vector2(foot.x,foot.z))-datum+.25)
		var t:=top-.78
		masonry(cursor,l,bottom,top,far)
		masonry(l,r,bottom,b,far)
		masonry(l,r,t,top,far)
		window(l,r,b,t,far,door)
		cursor=r
	masonry(cursor,width*.5,bottom,top,far)

func wall(edge:int,far:bool,region):
	var h:=width*.5
	var p:=at(-h,0.,0.)
	var q:=at(h,0.,0.)
	var a:float=region.altitude(Vector2(p.x,p.z))-datum
	var b:float=region.altitude(Vector2(q.x,q.z))-datum
	batch.kind=Vector2(4.,0.)
	batch.tint=PLINTH
	batch.quad(at(h,b-.25,0.),at(-h,a-.25,0.),at(-h,.33,0.),at(h,.33,0.),normal)
	if edge==3:
		row(LOWER,.33,4.10,far,region)
		row(UPPER,4.10,7.82,far,region)
		if not far:
			for x in [-11.5,-6.5,1.3,5.5,9.6,14.6]:
				box(x,5.05,.218,.77,.47,.42,Color("b4b2a9"))
				rect(x-.30,x+.30,4.91,5.20,.434,Color("676967"),8.,1.)
			# Address plaque is a small non-emissive blue physical marker.
			box(8.8,3.72,.028,1.63,.23,.047,Color("303b58"))
		ramp(region,far)
	else:
		masonry(-h,h,.33,7.82,far)
	rect(-h,h,7.82,TOP,0.,finish.darkened(.05))

func ramp(region,far:bool):
	# The ramp rises from the left as seen from the street. Its thin
	# yellow lip and light rail follow the same actual walk surface.
	const START=-10.4
	const END=-.18
	const Z1=.18
	const Z2=1.43
	var start:=at(START,0.,Z2)
	var end:=at(END,0.,Z2)
	var a:float=region.altitude(Vector2(start.x,start.z))-datum+.035
	var b:float=region.altitude(Vector2(end.x,end.z))-datum+.25
	var slope:=(b-a)/(END-START)
	batch.kind=Vector2(4.,0.)
	batch.tint=Color("797877")
	batch.quad(at(END,b,Z2),at(START,a,Z2),at(START,a,Z1),at(END,b,Z1),Vector3.UP)
	batch.tint=Color("bca146")
	batch.quad(at(END,b-.1,Z2),at(START,a-.1,Z2),at(START,a,Z2),at(END,b,Z2),normal)
	if far: return
	var s:=Color("b9b9ac")
	for j in 8:
		var x:=lerpf(START,END,float(j)/7.)
		var y:=a+(x-START)*slope
		box(x,y+.43,Z2,.053,.86,.053,s)
	for ht in [.46,.88]:
		batch.kind=Vector2(4.,0.)
		batch.tint=s
		batch.quad(at(END,b+ht-.026,Z2),at(START,a+ht-.026,Z2),at(START,a+ht+.026,Z2),at(END,b+ht+.026,Z2),normal)
		batch.quad(at(START,a+ht+.026,Z2+.028),at(END,b+ht+.026,Z2+.028),at(END,b+ht+.026,Z2-.023),at(START,a+ht+.026,Z2-.023),Vector3.UP)
