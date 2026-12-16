extends RefCounted
## Каргопольская 7 (OSM 37342699); two 2025 public panorama views.
const OUTLINE=[-1893.5,884.7,-1892.8,914.5,-1875.1,914.5,-1875.1,884.7]
const CENTER=Vector2(-1884.1,899.6)
const FINISH=Color("a58052")
const FRAME=Color("353936")
const METAL=Color("777b79")
const ROOF=Color("656765")
const CURTAIN=Color("7b6e68")
const GLASS=Color("3a4848")
const TOP=5.
const SHORT=4.12
const GOLD_SHARE=.645
var batch
var y:float
var origin:Vector3
var right:Vector3
var normal:Vector3
var yaw:float
var span:float

static func matches(poly:Array)->bool:
	if poly[0]!=TOP or poly[1]!=0. or poly[3].size()!=1 or int(poly[3][0])!=4 or poly[4].size()!=OUTLINE.size(): return false
	for i in OUTLINE.size():
		if absf(float(poly[4][i])-OUTLINE[i])>.045: return false
	return true

static func build(b,cell,points:PackedVector2Array,poly:Array,region,key:String,edits:Dictionary,letters,distant:bool)->bool:
	if not matches(poly): return false
	var m=new()
	m.batch=b
	m.y=region.altitude(CENTER)
	var gold:=Color(edits.get(key,FINISH.to_html(false)))
	var split_e:=points[2].lerp(points[3],GOLD_SHARE)
	var split_w:=points[1].lerp(points[0],GOLD_SHARE)
	m.roof(points[1],points[2],split_e,split_w,TOP,distant)
	m.roof(split_w,split_e,points[3],points[0],SHORT,distant)
	m.edge(split_w,split_e,Vector2.UP)
	m.flat(0.,SHORT,0.,m.span,TOP-SHORT,ROOF)
	m.edge(points[1],points[2],Vector2.DOWN)
	m.storefront(true,gold,distant,region,letters)
	m.edge(points[2],split_e,Vector2.RIGHT)
	m.storefront(false,gold,distant,region,letters)
	m.edge(split_e,points[3],Vector2.RIGHT)
	m.service(distant,region)
	if not distant:
		m.edge(points[2],points[3],Vector2.RIGHT)
		m.forecourt(region)
	m.edge(points[3],points[0],Vector2.UP)
	m.return_wall(SHORT,distant,region)
	m.edge(points[0],split_w,Vector2.LEFT)
	m.return_wall(SHORT,distant,region)
	m.edge(split_w,points[1],Vector2.LEFT)
	m.return_wall(TOP,distant,region)
	cell.walls.append([[points],key,gold,TOP])
	return true

func edge(a:Vector2,b:Vector2,out:Vector2):
	var d:=(b-a).normalized()
	var n:=d.orthogonal()
	if n.dot(out)<0.: n=-n
	normal=Vector3(n.x,0.,n.y)
	right=Vector3(n.y,0.,-n.x)
	var mid:=(a+b)*.5
	origin=Vector3(mid.x,y,mid.y)
	span=a.distance_to(b)
	yaw=atan2(n.x,n.y)

func at(x:float,h:float,z:float)->Vector3:
	return origin+right*x+Vector3.UP*h+normal*z

func flat(x:float,h:float,z:float,w:float,t:float,col:Color,kind:=4.,variant:=0.):
	batch.kind=Vector2(kind,variant)
	batch.tint=col
	var a:=at(x+w*.5,h,z)
	var b:=a-right*w
	var up:=Vector3.UP*t
	batch.quad(a,b,b+up,a+up,normal,Vector2(x-w*.5,h),Vector2(x+w*.5,h+t))

func box(x:float,h:float,z:float,w:float,t:float,d:float,col:Color):
	batch.box(at(x,h,z),Vector3(w,t,d),col,yaw)

func base(region)->float:
	var a:=at(-span*.5,0.,0.)
	var b:=at(span*.5,0.,0.)
	return minf(y,minf(region.altitude(Vector2(a.x,a.z)),region.altitude(Vector2(b.x,b.z))))-y-.16

func storefront(south:bool,gold:Color,distant:bool,region,letters):
	var bottom:=base(region)
	flat(0.,bottom,0.,span,.25-bottom,FRAME)
	flat(0.,.25,0.,span,.36,FRAME.lightened(.07))
	flat(0.,3.29,0.,span,.16,FRAME)
	# The solid belt is genuinely raised in the 2025 street views. No photo
	# decal; metre-scale rib relief is filtered to its mean at distance.
	var fascia:=gold.darkened(.065)
	flat(0.,3.45,0.,span,1.55,fascia.darkened(.14))
	flat(0.,3.45,.13,span,1.49,fascia,4. if distant else 8.,0. if distant else 3.)
	if not distant:
		box(0.,3.465,.046,span,.071,.174,FRAME)
		box(0.,4.94,.038,span,.105,.20,gold.darkened(.2))
	if distant:
		flat(0.,.61,0.,span,2.68,GLASS.lerp(FRAME,.35))
		return
	# Dark mullion grid with the doors and low curtains separated from the glass.
	var bays:=10 if not south else 8
	var pitch:=span/float(bays)
	var active_door:=4 if not south else -1
	for i in bays:
		var x:=-span*.5+pitch*i
		var pier:=.09 if i%3 else .19
		var width:=pitch-pier
		var mid:=x+pier+width*.5
		flat(x+pier*.5,.61,0.,pier,2.68,FRAME)
		var pane:=GLASS.lightened(float((i*3)%5)*.031)
		if i==active_door:
			flat(mid,.61,-.1,width,2.68,FRAME)
			flat(mid,.69,-.089,width*.77,2.04,pane.darkened(.15),6.)
			box(mid,1.64,-.048,.048,1.74,.039,METAL)
			box(mid+.24,1.5,-.032,.075,.24,.045,METAL.lightened(.3))
		else:
			flat(mid,.61,-.043,width,2.68,pane,6.)
			if (i+int(south))%3!=2:
				var drape:=width*.28
				flat(mid-width*.32,.66,.023,drape,2.26,CURTAIN.darkened(.04*(i%4)),8.,3.)
				flat(mid+width*.32,.66,.024,drape,2.26,CURTAIN.darkened(.035*((i+2)%4)),8.,3.)
			box(mid,2.83,.013,width,.064,.08,FRAME)
	if not south and letters:
		letters.line(at(-2.7,4.38,.186),yaw,"ЧАЙХАНА",.34,4.2,Color("e8e0ce"))

func service(distant:bool,region):
	var bottom:=base(region)
	flat(0.,bottom,0.,span,.31-bottom,FRAME)
	flat(0.,3.36,0.,span,SHORT-3.36,ROOF)
	if distant:
		flat(0.,.31,0.,span,3.05,METAL.darkened(.2))
		return
	# Frontmost service panel has a projecting hood; no guessed business sign.
	var link:=span*.33
	flat(-span*.5+link*.5,.31,0.,link,3.05,METAL,8.,3.)
	var storefront_width:=span-link
	var center:=link*.5
	flat(center,.31,0.,storefront_width,3.05,FRAME)
	for i in 3:
		var x:=center+(float(i)-1.)*storefront_width/3.
		flat(x,.48,.057,storefront_width*.27,2.32,GLASS.darkened(.13 if i==0 else .03),6.)
		box(x,2.92,.063,storefront_width*.28,.061,.094,METAL)
	box(center,3.25,.105,storefront_width,.15,.275,METAL)

func return_wall(h:float,distant:bool,region):
	var bottom:=base(region)
	flat(0.,bottom,0.,span,.39-bottom,FRAME)
	# Trees hide the rear; keep it plain and do not invent doors.
	flat(0.,.39,0.,span,h-.49,METAL.darkened(.15),4. if distant else 8.,0. if distant else 3.)
	flat(0.,h-.10,0.,span,.10,ROOF)

# Taper toward the south where the street comes closer. The authored
# footprint ends short of the mapped carriageway and preserves the lawn.
func forecourt(region):
	var masks=batch.paving
	batch.paving=null
	var cols:=8
	var rows:=4
	for i in cols:
		var x0:=-span*.49+span*.98*float(i)/cols
		var x1:=-span*.49+span*.98*float(i+1)/cols
		var depth0:=lerpf(10.7,22.6,float(i)/cols)
		var depth1:=lerpf(10.7,22.6,float(i+1)/cols)
		for j in rows:
			var u0:=float(j)/rows
			var u1:=float(j+1)/rows
			var corners:=[at(x1,0.,lerpf(.04,depth1,u0)),at(x0,0.,lerpf(.04,depth0,u0)),
				at(x0,0.,lerpf(.04,depth0,u1)),at(x1,0.,lerpf(.04,depth1,u1))]
			var p:=PackedVector3Array()
			for q in corners:
				p.append(region.point(Vector2(q.x,q.z),.057))
			batch.kind=Vector2(4.,0.)
			batch.tint=Color("62615c")
			batch.quad(p[3],p[2],p[1],p[0],Vector3.UP,Vector2(x0,u0*22.6),Vector2(x1,u1*22.6))
		if masks!=null:
			var midpoint:=at((x0+x1)*.5,0.,depth0*.5)
			masks.append([Vector2(midpoint.x,midpoint.z),Vector2((x1-x0)*.5,depth0*.5),yaw])
	batch.paving=masks

func roof(a:Vector2,b:Vector2,c:Vector2,d:Vector2,h:float,distant:bool):
	batch.kind=Vector2(4.,0.) if distant else Vector2(8.,2.)
	batch.tint=ROOF
	var pos:=func(p:Vector2):return Vector3(p.x,y+h,p.y)
	batch.quad(pos.call(b),pos.call(a),pos.call(d),pos.call(c),Vector3.UP,Vector2.ZERO,Vector2(a.distance_to(b),b.distance_to(c)))
