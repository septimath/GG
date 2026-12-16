extends RefCounted
## Exact mapped shell at Алтуфьевское шоссе, 14А.
const OUTLINE=[-2083.5,1616.8,-2085.5,1594.6,-2098.2,1596.0,-2095.8,1618.1]
const CENTER=Vector2(-2090.75,1606.38)
const FINISH=Color("b9c4ca")
const WEST=Color("859eb2")
const TOP_SKIN=Color("c3cbd0")
const BASE=Color("584d48")
const STEEL=Color("777a78")
const ROOF=Color("46494a")
const TOP=5.
const EAVES=4.55
const BELT=3.12
var batch
var base_y:float
var origin:Vector3
var right:Vector3
var normal:Vector3
var width:float
var yaw:float

static func matches(poly:Array)->bool:
	if poly[0]!=TOP or poly[1]!=0. or poly[3].size()!=1 or int(poly[3][0])!=4 or poly[4].size()!=OUTLINE.size(): return false
	for i in OUTLINE.size():
		if absf(float(poly[4][i])-OUTLINE[i])>.045: return false
	return true

static func build(b,cell,ring:PackedVector2Array,poly:Array,region,key:String,edits:Dictionary,distant:bool)->bool:
	if not matches(poly): return false
	var f=new()
	f.batch=b
	f.base_y=region.altitude(CENTER)
	var paint:=Color(edits.get(key,FINISH.to_html(false)))
	for i in ring.size():
		f.edge(ring[i],ring[(i+1)%ring.size()])
		var skin:= (WEST if i==2 else paint) if not edits.has(key) else paint
		f.wall(i,skin,distant,region)
	f.roof(ring)
	cell.walls.append([[ring],key,paint,TOP])
	return true

func edge(a:Vector2,b:Vector2):
	var mid:=(a+b)*.5
	var n:=(b-a).normalized().orthogonal()
	if n.dot(mid-CENTER)<0.: n=-n
	normal=Vector3(n.x,0.,n.y)
	right=Vector3(n.y,0.,-n.x)
	yaw=atan2(n.x,n.y)
	origin=Vector3(mid.x,base_y,mid.y)
	width=a.distance_to(b)

func at(x:float,h:float,z:float)->Vector3:
	return origin+right*x+Vector3.UP*h+normal*z

func box(x:float,h:float,z:float,w:float,t:float,d:float,col:Color):
	batch.box(at(x,h,z),Vector3(w,t,d),col,yaw)

func flat(x:float,h:float,z:float,w:float,t:float,col:Color):
	batch.kind=Vector2(4.,0.)
	batch.tint=col
	var a:=at(x+w*.5,h,z)
	var b:=a-right*w
	batch.quad(a,b,b+Vector3.UP*t,a+Vector3.UP*t,normal)

func wall(i:int,skin:Color,distant:bool,region):
	var a:=at(width*.5,0.,0.)
	var b:=at(-width*.5,0.,0.)
	var ground:=minf(base_y,minf(region.altitude(Vector2(a.x,a.z)),region.altitude(Vector2(b.x,b.z))))-.18-base_y
	flat(0.,ground,0.,width,.29-ground,BASE)
	flat(0.,.29,0.,width,BELT-.29,skin)
	flat(0.,BELT,0.,width,EAVES-BELT,skin.lerp(TOP_SKIN,.15))
	flat(0.,EAVES-.06,.045,width,.14,ROOF)
	if i in [1,3]:
		# Visible shallow ridge, not the exaggerated barrel suggested by
		# the thumbnail's perspective projection.
		batch.kind=Vector2(4.,0.)
		batch.tint=skin.darkened(.095)
		batch.tri(at(width*.5,EAVES,0.),at(-width*.5,EAVES,0.),at(0.,TOP,0.))
	if distant: return
	if i in [0,2,3]:
		box(0.,BELT+.029,.037,width,.089,.135,skin.darkened(.20))
		var n:=maxi(5,roundi(width/1.52))
		var step:=width/n
		for segment in n:
			var x:=-width*.5+segment*step
			var z:=.098
			var p:=at(x+.02,BELT+.075,z)
			var q:=at(x+step*.5,EAVES-.128,z)
			var r:=at(x+step-.02,BELT+.075,z)
			brace(p,q)
			brace(q,r)
		box(0.,EAVES-.02,.035,width,.112,.14,ROOF)
	if i==3:
		# Sparing, externally visible details on the south-facing end.
		box(-1.95,1.19,.041,.94,1.96,.105,Color("9ca5a6"))
		box(-1.95,1.19,.104,.78,1.80,.038,Color("aeb7ba"))
		box(-1.67,1.19,.14,.075,.047,.054,STEEL)
		box(-4.22,1.57,.02,.89,1.08,.078,STEEL.lightened(.18))
		box(-4.22,1.57,.085,.75,.92,.077,Color("545c5a"))
		for j in 6:
			box(-4.22,1.20+j*.15,.141,.74,.045,.048,STEEL)

func brace(a:Vector3,b:Vector3):
	var direction:=(b-a).normalized()
	var side:=normal.cross(direction)*.026
	var face:=normal*.042
	batch.kind=Vector2(4.,0.)
	batch.tint=STEEL
	batch.quad(a+side,b+side,b-side,a-side,normal)
	batch.tint=STEEL.darkened(.22)
	batch.quad(a-side-face,b-side-face,b-side,a-side,-side.normalized())

func roof(ring:PackedVector2Array):
	var a:=Vector3(ring[0].x,base_y+EAVES,ring[0].y)
	var b:=Vector3(ring[1].x,base_y+EAVES,ring[1].y)
	var c:=Vector3(ring[2].x,base_y+EAVES,ring[2].y)
	var d:=Vector3(ring[3].x,base_y+EAVES,ring[3].y)
	var south:=(a+d)*.5+Vector3.UP*(TOP-EAVES)
	var north:=(b+c)*.5+Vector3.UP*(TOP-EAVES)
	batch.kind=Vector2(4.,0.)
	batch.tint=ROOF
	batch.quad(b,a,south,north,(north-b).cross(a-b).normalized())
	batch.quad(north,south,d,c,(c-north).cross(south-north).normalized())
