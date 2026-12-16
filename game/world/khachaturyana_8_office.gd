extends RefCounted
## Хачатуряна, 8к3. See docs/khachaturyana-8-office.md for the exterior evidence.
const SHAPE=[-1773.2,1507.9,-1773.5,1471.7,-1792.0,1471.7,-1791.6,1507.9]
const CENTER=Vector2(-1782.53,1489.80)
const EAVES=7.26
const RIDGE=9.16
const LEDGE=.79
const FINISH=Color("b66d4c")
const ROOF=Color("743d41")
const SILL=Color("694b46")
const SASH=Color("4b3836")
const CONCRETE=Color("9f9380")
const GLAZING=[Color("566365"),Color("697577"),Color("4d5e62"),Color("798281")]
var mesh_batch
var floor_y:float
var o:Vector3
var side:Vector3
var out:Vector3
var yaw:float
var span:float
var brick:Color

static func matches(poly:Array)->bool:
	if poly[0]!=8. or poly[1]!=0. or poly[3].size()!=1 or int(poly[3][0])!=4 or poly[4].size()!=SHAPE.size(): return false
	for i in SHAPE.size():
		if absf(float(poly[4][i])-SHAPE[i])>.045: return false
	return true

static func build(b,entry,points:PackedVector2Array,poly:Array,region,key:String,edits:Dictionary,distant:bool)->bool:
	if not matches(poly): return false
	var model=new()
	model.mesh_batch=b
	model.floor_y=region.altitude(CENTER)
	model.brick=Color(edits.get(key,FINISH.to_html(false)))
	for edge in points.size():
		model.frame(points[edge],points[(edge+1)%4])
		model.wall(edge,region,distant)
		if edge==2 and not distant: model.steps(region)
	model.roof(points)
	# Use the source footprint and original obstruction height. The detailed
	# roof planes also contribute actual walkable support, as elsewhere.
	entry.walls.append([[points],key,model.brick,poly[0]])
	return true

func frame(a:Vector2,b:Vector2):
	var c:Vector2=(a+b)*.5
	var n:Vector2=(b-a).normalized().orthogonal()
	if n.dot(c-CENTER)<0.: n=-n
	o=Vector3(c.x,floor_y,c.y)
	out=Vector3(n.x,0.,n.y)
	side=Vector3(n.y,0.,-n.x)
	yaw=atan2(n.x,n.y)
	span=a.distance_to(b)

func at(x:float,h:float,z:float)->Vector3:
	return o+side*x+Vector3.UP*h+out*z

func box(x:float,h:float,z:float,w:float,y:float,d:float,c:Color):
	mesh_batch.box(at(x,h,z),Vector3(w,y,d),c,yaw)

func rect(a:float,b:float,h:float,t:float,z:float,col:Color,kind:=4,style:=0):
	if b-a<.015 or t-h<.012: return
	mesh_batch.kind=Vector2(kind,style)
	mesh_batch.tint=col
	var lower:=Vector2(b,h)
	var upper:=Vector2(a,t)
	mesh_batch.quad(at(b,h,z),at(a,h,z),at(a,t,z),at(b,t,z),out,lower,upper)

func masonry(a:float,b:float,h:float,t:float,distant:bool):
	rect(a,b,h,t,0.,brick,4 if distant else 8,0 if distant else 1)

func wall(edge:int,region,distant:bool):
	var l:float=-span*.5
	var r:float=span*.5
	var probe:=at(0.,0.,0.)
	var grade:=minf(-.34,float(region.altitude(Vector2(probe.x,probe.z)))-floor_y-.30)
	rect(l,r,grade,LEDGE,0.,CONCRETE)
	masonry(l,r,LEDGE,1.32,distant)
	masonry(l,r,3.33,4.58,distant)
	masonry(l,r,6.40,EAVES,distant)
	var n:=12 if edge in [0,2] else 6
	var step:float=span/n
	for i in n:
		var a:=l+i*step
		var c:=a+step*.5
		# 2022 panorama documents the west access doors. The side shown
		# by the brochure has an entrance near the west corner.
		var door:=edge==2 and i in [3,6,9] or edge==1 and i==4
		bay(a,a+step,c,1.32,3.33,i,distant,door,edge==2)
		bay(a,a+step,c,4.58,6.40,i+1,distant,false,edge==2)
		if not distant:
			if i in [2,4,7,10]:
				pilaster(a)
			if edge in [1,2] and i in [1,5,8]:
				ac_unit(c,3.59,i)
	if edge==2 and not distant:
		# Dedicated lower doorway leaves intersect a doorway recess,
		# not the glass layer; shops and resident branding can change.
		for i in [3,6,9]:
			var x:float=l+(float(i)+.5)*step
			rect(x-.73,x+.73,LEDGE,1.32,.153,SASH)
			rect(x-.57,x+.57,LEDGE+.03,1.30,.191,Color("645047"))
	# Deep red metal fascia reads from eye level even where the shallow
	# roof planes are hidden by the near eave.
	box(0.,EAVES-.09,.27,span+.79,.308,.77,ROOF.darkened(.078))

func bay(lo:float,hi:float,x:float,bottom:float,top:float,index:int,distant:bool,door:bool,street:bool):
	var width:=minf((hi-lo)*.734,2.26) if not door else 1.47
	var a:=x-width*.5
	var b:=x+width*.5
	masonry(lo,a,bottom,top,distant)
	masonry(b,hi,bottom,top,distant)
	var pane:Color=GLAZING[index%GLAZING.size()]
	if distant:
		rect(a,b,bottom,top,0.,pane.darkened(.19),6)
		return
	var surround:=.085
	# Coplanar disjoint rectangles avoid WebGL depth fighting between
	# the dark handles, frame, glass and brick seams.
	rect(a,b,bottom,bottom+surround,0.,SASH)
	rect(a,b,top-surround,top,0.,SASH)
	rect(a,a+surround,bottom+surround,top-surround,0.,SASH)
	rect(b-surround,b,bottom+surround,top-surround,0.,SASH)
	var parts:=2 if door or not street else 3
	var dw:float=(width-2.*surround)/parts
	for j in parts:
		var p:=a+surround+j*dw
		var q:=p+dw
		var thickness:=.068 if j<parts-1 else 0.
		rect(p,q-thickness,bottom+surround,top-surround,0.,pane.darkened(float(j)*.045),6)
		if thickness>0.: rect(q-thickness,q,bottom+surround,top-surround,0.,SASH)
	if not door:
		var l:=x-width*.5-.08
		var r:=x+width*.5+.08
		rect(l,r,bottom-.092,bottom-.006,.124,SILL)
		mesh_batch.kind=Vector2(4,0)
		mesh_batch.tint=SILL.lightened(.13)
		mesh_batch.quad(at(r,bottom-.006,.124),at(l,bottom-.006,.124),at(l,bottom-.006,0.),at(r,bottom-.006,0.),Vector3.UP)

func pilaster(x:float):
	var l:=x-.105
	var r:=x+.105
	var y0:=LEDGE
	var y1:=EAVES
	rect(l,r,y0,y1,.132,brick.darkened(.075),8,1)
	mesh_batch.kind=Vector2(8,1)
	mesh_batch.tint=brick.darkened(.095)
	mesh_batch.quad(at(l,y0,.132),at(l,y0,0.),at(l,y1,0.),at(l,y1,.132),-side,Vector2(0.,y0),Vector2(.132,y1))
	mesh_batch.quad(at(r,y0,0.),at(r,y0,.132),at(r,y1,.132),at(r,y1,0.),side,Vector2(0.,y0),Vector2(.132,y1))

func ac_unit(x:float,h:float,idx:int):
	box(x+.79,h,.174,.57,.42,.33,Color("bac0ba"))
	for stripe in 4:
		rect(x+.56,x+1.02,h-.133+stripe*.051,h-.115+stripe*.051,.361,Color("626d6c"))
	box(x+1.11,h-.24,.17,.036,.19,.35,SASH)


func steps(region):
	var center:=at(0.,0.,0.)
	var ground:float=float(region.altitude(Vector2(center.x,center.z)))-floor_y
	for i in 5:
		var high:=lerpf(ground,LEDGE,float(i+1)/5.)
		var low:=lerpf(ground,LEDGE,float(i)/5.)-.045
		var z:=1.84-float(i)*.37
		box(0.,(high+low)*.5,z,span*.79,high-low,.39,CONCRETE.darkened(float(i%3)*.033))
		rect(-span*.395,span*.395,high-.024,high+.004,z+.197,Color("c7b9a2"))
	for sign in [-1.,1.]:
		# Muted brick cheek and coping, kept below the window.
		box(sign*span*.398,(LEDGE+ground)*.5,.89,.24,LEDGE-ground+.046,1.88,brick)
		box(sign*span*.398,LEDGE+.030,.89,.30,.07,1.91,Color("88513d"))
	# A short existing concrete/asphalt forecourt, not an invented parking
	# layout or extension over the service lane.
	for i in 6:
		var l:=lerpf(-span*.402,span*.402,float(i)/6.)
		var r:=lerpf(-span*.402,span*.402,float(i+1)/6.)
		var p:=at(r,0.,1.88)
		var q:=at(l,0.,1.88)
		var a:=at(l,0.,8.30)
		var b:=at(r,0.,8.30)
		mesh_batch.kind=Vector2(22,0.)
		mesh_batch.tint=Color("83827a")
		mesh_batch.quad(region.point(Vector2(p.x,p.z),.053),region.point(Vector2(q.x,q.z),.053),
			region.point(Vector2(a.x,a.z),.053),region.point(Vector2(b.x,b.z),.053),Vector3.UP)
	if mesh_batch.paving!=null:
		var mark:=at(0.,0.,4.1)
		mesh_batch.paving.append([Vector2(mark.x,mark.z),Vector2(span*.403,4.19),yaw])

func roof(points:PackedVector2Array):
	# Follow the existing building orientation. Two low hips, a single
	# longitudinal ridge and the deep red perimeter seen in the photographs.
	var e: Array[Vector3]=[]
	for p in points:
		var dir:Vector2=(p-CENTER).normalized()
		e.append(Vector3(p.x+dir.x*.55,floor_y+EAVES+.035,p.y+dir.y*.55))
	var a:Vector3=e[0].lerp(e[3],.5)
	var d:Vector3=e[1].lerp(e[2],.5)
	var v:Vector3=(d-a).normalized()
	var near_end:Vector3=a+v*6.2+Vector3.UP*(RIDGE-EAVES-.035)
	var far_end:Vector3=d-v*6.2+Vector3.UP*(RIDGE-EAVES-.035)
	var col:=ROOF
	roof_face(e[0],e[1],far_end,near_end,col)
	roof_face(e[2],e[3],near_end,far_end,col)
	roof_tri(e[1],e[2],far_end,col.darkened(.05))
	roof_tri(e[3],e[0],near_end,col.lightened(.06))
	var mid:=near_end.lerp(far_end,.5)
	mesh_batch.box(mid+Vector3.UP*.035,Vector3(.17,.11,near_end.distance_to(far_end)+.22),Color("8a5657"),atan2(v.x,v.z))

func roof_face(a:Vector3,b:Vector3,c:Vector3,d:Vector3,color:Color):
	var norm:Vector3=(d-a).cross(b-a).normalized()
	mesh_batch.kind=Vector2(8,2.)
	mesh_batch.tint=color
	if norm.y<0.: mesh_batch.quad(b,a,d,c,-norm,Vector2.ZERO,Vector2(a.distance_to(b),a.distance_to(d)))
	else: mesh_batch.quad(a,b,c,d,norm,Vector2.ZERO,Vector2(a.distance_to(b),a.distance_to(d)))

func roof_tri(a:Vector3,b:Vector3,c:Vector3,color:Color):
	mesh_batch.tint=color
	mesh_batch.kind=Vector2(4,0.)
	if (c-a).cross(b-a).y<0.: mesh_batch.tri(b,a,c)
	else: mesh_batch.tri(a,b,c)
