extends RefCounted
## Декабристов 22А, distinct from the adjoining low outbuildings.
const OUTLINE=[-905.1,928.2,-924.5,962.7,-917.1,967.1,-908.1,951.7,-894.4,959.4,-904.7,977.5,-896.4,982.2,-886.3,964.4,-872.2,972.1,-880.9,987.9,-872.9,992.2,-854.5,959.4,-862.2,955.,-867.9,964.7,-882.,956.7,-872.9,940.3,-880.6,935.9,-890.,952.,-903.4,944.3,-896.7,932.9]
const CENTER=Vector2(-887.7,961.3)
const FINISH=Color("c6b991")
const PLINTH=Color("6a6250")
const FRAME=Color("d4d6cb")
const GLASS=Color("68777a")
const ROOF=Color("63696a")
const CANOPY=Color("a66555")
const CANOPY_X=-4.8
const TOP=11.
var batch
var origin:Vector3
var right:Vector3
var normal:Vector3
var width:float
var yaw:float
var datum:float
var finish:Color

static func matches(poly:Array)->bool:
	if poly[0]!=TOP or poly[1]!=0. or poly[3].size()!=1 or int(poly[3][0])!=20 or poly[4].size()!=OUTLINE.size(): return false
	for i in OUTLINE.size():
		if absf(float(poly[4][i])-OUTLINE[i])>.045: return false
	return true

static func build(b,cell,ring:PackedVector2Array,poly:Array,region,key:String,edits:Dictionary,distant:bool)->bool:
	if not matches(poly): return false
	# Keep the exact existing obstacle outline including both open courtyards.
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
	# Exterior normal derives from the exact source winding, including reentrant edges.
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
	rect(l,r,b,t,0.,finish,4. if far else 8.,0.)


func frame(l:float,r:float,b:float,t:float,far:bool):
	if far:
		rect(l,r,b,t,.011,GLASS.darkened(.10))
		return
	rect(l,r,b,t,.016,FRAME)
	rect(l+.075,r-.075,b+.092,t-.085,.026,GLASS.darkened(.10),6.)
	var mid:=(l+r)*.5
	rect(mid-.027,mid+.027,b+.087,t-.083,.036,FRAME)
	rect(l-.045,r+.045,b-.06,b+.016,.045,FRAME.darkened(.18))

func wall(edge:int,far:bool,region):
	var half:=width*.5
	var pa:=at(-half,0.,0.)
	var pb:=at(half,0.,0.)
	var a:float=region.altitude(Vector2(pa.x,pa.z))-datum
	var b:float=region.altitude(Vector2(pb.x,pb.z))-datum
	batch.kind=Vector2(4.,0.)
	batch.tint=PLINTH
	batch.quad(at(half,b-.20,0.),at(-half,a-.20,0.),at(-half,a+.55,0.),at(half,b+.55,0.),normal)
	batch.tint=finish
	batch.quad(at(half,b+.55,0.),at(-half,a+.55,0.),at(-half,1.25,0.),at(half,1.25,0.),normal)
	masonry(-half,half,1.25,10.78,far)
	rect(-half,half,4.42,4.56,.003,finish.darkened(.09))
	rect(-half,half,10.78,TOP,.004,ROOF.lightened(.15))
	var n:=maxi(1,roundi(width/4.8))
	var step:=width/n
	for floor_ in 2:
		var bot:=1.25 if floor_==0 else 4.56
		var top:=4.42 if floor_==0 else 8.85
		for k in n:
			var x:=-half+(float(k)+.5)*step
			var entrance:bool=edge==6 and floor_==0 and absf(x-CANOPY_X)<step*.5
			var size:=minf(step-.65,2.45) if not entrance else minf(step-.55,2.78)
			if entrance: x=CANOPY_X
			var l:=x-size*.5
			var r:=x+size*.5
			var bottom:=bot+.51 if not entrance else maxf(.14,(a+b)*.5+.25)
			var above:=top-1.05 if floor_==0 else top-1.28
			frame(l,r,bottom,above,far)
	if edge==6: canopy(region,far)
	if not far:
		box(0.,10.912,.027,width,.12,.165,ROOF.lightened(.25))

func canopy(region,far:bool):
	# Only the independent southern inner canopy is matched to the
	# target building. The much larger east red roof is 22A c5.
	const X=CANOPY_X
	const W=5.75
	const D=3.35
	const Y=3.84
	batch.kind=Vector2(4.,0.)
	batch.tint=CANOPY
	batch.quad(at(X+W*.5,Y-.32,D),at(X-W*.5,Y-.32,D),at(X-W*.5,Y,.03),at(X+W*.5,Y,.03),Vector3.UP)
	rect(X-W*.5,X+W*.5,Y-.46,Y-.32,D+.007,CANOPY.darkened(.25))
	if far: return
	batch.tint=Color("aaa493")
	batch.quad(at(X-W*.5,Y-.45,D),at(X+W*.5,Y-.45,D),at(X+W*.5,Y-.12,.03),at(X-W*.5,Y-.12,.03),Vector3.DOWN)
	for side in [-1.,1.]:
		var x:=X+float(side)*2.5
		var p:=at(x,0.,D-.25)
		var g:float=region.altitude(Vector2(p.x,p.z))-datum
		var h:=Y-.41-g
		box(x,g+h*.5,D-.25,.14,h,.14,Color("777973"))
	var foot:=at(X,0.,D*.48)
	var ground:float=region.altitude(Vector2(foot.x,foot.z))-datum
	box(X,ground+.085,D*.52,W-.52,.16,D,Color("a29d8e"))
