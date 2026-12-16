extends RefCounted
## Chapel at Каргопольская, 9А, OSM 37342804. Exterior only.
const OUTLINE=[-1849.6,841.4,-1849.9,845.8,-1846.9,845.8,-1846.9,847.8,-1836.5,848.5,-1835.8,840.4,-1846.6,839.8,-1846.6,841.8]
const CENTER=Vector2(-1843.3,844.1)
const WOOD=Color("a96855")
const TIMBER=Color("685046")
const BLACK=Color("473a31")
const WHITE=Color("d3d2c6")
const BRICK=Color("8b655b")
const ROOF=Color("4d5f55")
const GOLD=Color("ba893b")
const GOLD_LIT=Color("c9984d")
const MAIN=Vector2(-1841.15,844.18)
const BELFRY=Vector2(-1839.95,841.22)
const TOP=11.38
var batch
var floor_y:float
var origin:Vector3
var n:Vector3
var r:Vector3
var yaw:float
var width:float
var finish:Color

static func matches(poly:Array)->bool:
	if poly[0]!=5. or poly[1]!=0. or poly[3].size()!=1 or int(poly[3][0])!=8 or poly[4].size()!=OUTLINE.size(): return false
	for i in OUTLINE.size():
		if absf(float(poly[4][i])-OUTLINE[i])>.045: return false
	return true

static func build(b,cell,ring:PackedVector2Array,poly:Array,region,key:String,edits:Dictionary,distant:bool)->bool:
	if not matches(poly): return false
	var c=new()
	c.batch=b
	c.floor_y=region.altitude(CENTER)+.18
	c.finish=Color(edits.get(key,WOOD.to_html(false)))
	for i in ring.size():
		c.edge(ring[i],ring[(i+1)%8])
		c.wall(i,distant,region)
	# Follow the source outline's narrower western vestibule and full nave.
	c.gable([ring[6],ring[3],ring[4],ring[5]],2.86,4.67,ROOF,distant)
	c.gable([ring[0],ring[1],ring[2],ring[7]],2.27,3.15,ROOF.darkened(.085),distant)
	c.drum(distant)
	c.belfry(distant)
	# Keep the original ground footprint and painting support. Upper walk
	# surfaces remain contributed by actual mesh faces, not a taller box.
	cell.walls.append([[ring],key,c.finish,5.])
	return true

func edge(a:Vector2,b:Vector2):
	var mid:=(a+b)*.5
	var normal:=(b-a).normalized().orthogonal()
	if normal.dot(mid-CENTER)<0.: normal=-normal
	n=Vector3(normal.x,0.,normal.y)
	r=Vector3(normal.y,0.,-normal.x)
	yaw=atan2(n.x,n.z)
	width=a.distance_to(b)
	origin=Vector3(mid.x,floor_y,mid.y)

func p(q:Vector2,h:float)->Vector3:
	return Vector3(q.x,floor_y+h,q.y)

func at(x:float,h:float,z:float)->Vector3:
	return origin+r*x+Vector3.UP*h+n*z

func box(x:float,h:float,z:float,w:float,t:float,d:float,col:Color):
	batch.box(at(x,h,z),Vector3(w,t,d),col,yaw)

func rect(l:float,r_:float,b:float,t:float,z:float,col:Color,kind:=4.,spec:=0.):
	if r_-l<=.001 or t-b<=.001: return
	batch.kind=Vector2(kind,spec)
	batch.tint=col
	if kind==8. and spec==3.:
		# Point the shared fine-rib material along the height, so the timber
		# is horizontal without a new branch in the world-wide shader.
		batch.quad(at(l,b,z),at(l,t,z),at(r_,t,z),at(r_,b,z),n,Vector2(b,-l),Vector2(t,-r_))
	else:
		batch.quad(at(r_,b,z),at(l,b,z),at(l,t,z),at(r_,t,z),n,Vector2(-r_,b),Vector2(-l,t))

func board(l:float,r_:float,b:float,t:float,far:bool):
	rect(l,r_,b,t,0.,finish,4. if far else 8.,3.)

func wall(i:int,far:bool,region):
	var half:=width*.5
	var side_y:=2.86 if i in [2,3,4,5,6] else 2.27
	var pt:=Vector2(origin.x,origin.z)
	var ground:=minf(0.,region.altitude(pt)-floor_y)-.22
	rect(-half,half,ground,.105,0.,BRICK)
	var openings:Array=[]
	if i==3: openings=[[-1.54,.90,.75,2.32,false],[.12,.90,.75,2.32,false]]
	if i==1: openings=[[.04,.78,.64,1.99,false]]
	if i==5: openings=[[.97,.78,.76,2.16,false],[-.73,.78,.76,2.16,false]]
	if i==0: openings=[[0.,1.18,.11,2.08,true]]
	var x0:=-half
	for hole in openings:
		var x:float=hole[0]
		var l:=x-float(hole[1])*.5
		var r_:=x+float(hole[1])*.5
		var b:float=hole[2]
		var t:float=hole[3]
		board(x0,l,.105,side_y,far)
		board(l,r_,.105,b,far)
		board(l,r_,t,side_y,far)
		if hole[4]: rect(l,r_,b,t,-.068,BLACK)
		else: window(l,r_,b,t,far)
		x0=r_
	board(x0,half,.105,side_y,far)
	if not far:
		for s in [-1.,1.]:
			box(float(s)*(half-.057),side_y*.51,.021,.128,side_y-.12,.115,finish.lightened(.095))
		if i==0:
			# Dated entrance view: a little roof visor and plain dark doorway.
			entry_visor()
			for j in 3:
				box(0.,-.02+float(j)*.061,.53-float(j)*.143,1.6,.072,.19,Color("8b8980"))
		if i==4:
			box(.69,1.63,.043,.425,.635,.078,Color("bed0a0"))
			box(.69,1.63,.088,.335,.505,.035,Color("ad824b"))
			box(.69,1.82,.106,.147,.031,.018,GOLD_LIT)

func window(l:float,r_:float,b:float,t:float,far:bool):
	if far:
		rect(l,r_,b,t,-.029,Color("5d615b"))
		return
	const D=-.09
	rect(l,r_,b,b+.085,D,WHITE)
	rect(l,r_,t-.077,t,D,WHITE)
	rect(l,l+.083,b+.085,t-.077,D,WHITE)
	rect(r_-.083,r_,b+.085,t-.077,D,WHITE)
	rect(l+.083,r_-.083,b+.085,t-.077,D,Color("526360"),6.)
	box((l+r_)*.5,(b+t)*.5,-.055,.056,t-b,.058,WHITE)
	box((l+r_)*.5,b+.017,.004,r_-l+.063,.063,.162,WHITE)

func tri(a:Vector3,b:Vector3,c:Vector3,color:Color,facing:=Vector3.ZERO):
	batch.kind=Vector2(4.,0.)
	batch.tint=color
	if facing!=Vector3.ZERO and (c-a).cross(b-a).dot(facing)<0.: batch.tri(b,a,c)
	else: batch.tri(a,b,c)

func top(a:Vector3,b:Vector3,c:Vector3,d:Vector3,color:Color,uv_size:=Vector2.ONE,sheet:=false):
	var normal:=(d-a).cross(b-a).normalized()
	batch.kind=Vector2(8.,2.) if sheet else Vector2(4.,0.)
	batch.tint=color
	if normal.y<0.: batch.quad(b,a,d,c,-normal,Vector2.ZERO,uv_size)
	else: batch.quad(a,b,c,d,normal,Vector2.ZERO,uv_size)

func gable(ring:Array,eaves:float,high:float,color:Color,far:bool):
	var w:Vector2=(ring[0]+ring[1])*.5
	var e:Vector2=(ring[2]+ring[3])*.5
	var axis:=(e-w).normalized()
	var left:=(Vector2(ring[1])-Vector2(ring[0])).normalized()
	var right_:=(Vector2(ring[2])-Vector2(ring[3])).normalized()
	var a:=p(ring[0],eaves)
	var b:=p(ring[1],eaves)
	var c:=p(ring[2],eaves)
	var d:=p(ring[3],eaves)
	var w_mid:=p(w,high)
	var e_mid:=p(e,high)
	var x:=Vector3(axis.x,0.,axis.y)
	var z0:=Vector3(left.x,0.,left.y)
	var z1:=Vector3(right_.x,0.,right_.y)
	tri(a,b,w_mid,TIMBER,-x)
	tri(c,d,e_mid,TIMBER,x)
	var w0:=w_mid-x*.29
	var e0:=e_mid+x*.32
	var an:=a-x*.31-z0*.37
	var bn:=b-x*.31+z0*.37
	var cn:=c+x*.31+z1*.37
	var dn:=d+x*.31-z1*.37
	var v:=Vector2(w.distance_to(e)+.63,an.distance_to(w0))
	top(an,dn,e0,w0,color,v,not far)
	top(w0,e0,cn,bn,color,v,not far)
	beam(an,dn,.105,color.darkened(.28))
	beam(bn,cn,.105,color.darkened(.28))
	beam(an,w0,.105,color.darkened(.24))
	beam(bn,w0,.105,color.darkened(.24))
	beam(dn,e0,.105,color.darkened(.24))
	beam(cn,e0,.105,color.darkened(.24))
	if far: return
	for row in [[an,w0],[bn,w0],[dn,e0],[cn,e0]]:
		var count:=mini(14,roundi(row[0].distance_to(row[1])/.30))
		for i in count:
			var mid:Vector3=row[0].lerp(row[1],(i+.5)/count)-Vector3.UP*.10
			batch.box(mid,Vector3(.065,.087,.071),WHITE.darkened(.38))

func entry_visor():
	var a:=at(-width*.49,2.13,.84)
	var b:=at(width*.49,2.13,.84)
	var c:=at(width*.49,2.27,.01)
	var d:=at(-width*.49,2.27,.01)
	var peak:=at(0.,2.67,.01)
	tri(a,b,peak,ROOF,Vector3.UP)
	tri(b,c,peak,ROOF,Vector3.UP)
	tri(a,peak,d,ROOF,Vector3.UP)
	beam(a,b,.086,ROOF.darkened(.18))
	for side in [-1.,1.]:
		beam(at(float(side)*width*.43,1.74,.03),at(float(side)*width*.43,2.18,.71),.105,TIMBER)

func beam(a:Vector3,b:Vector3,t:float,color:Color):
	var unit:=(b-a).normalized()
	var side:=unit.cross(Vector3.UP)
	if side.length_squared()<.1: side=Vector3.RIGHT
	side=side.normalized()*t*.5
	var u:=unit.cross(side).normalized()*t*.5
	batch.kind=Vector2(4.,0.)
	batch.tint=color
	var ring:=[side+u,-side+u,-side-u,side-u]
	for i in 4:
		var n0:Vector3=ring[i]
		var n1:Vector3=ring[(i+1)%4]
		var h:=(n0+n1).normalized()
		if (n1-n0).cross(b-a).dot(h)<0.:
			batch.quad(a+n1,b+n1,b+n0,a+n0,h)
		else:
			batch.quad(a+n0,b+n0,b+n1,a+n1,h)

func lathe(center:Vector2,rows:Array,parts:int,color:Color,shaded:=false):
	for i in rows.size()-1:
		var a:Array=rows[i]
		var b:Array=rows[i+1]
		for j in parts:
			var q0:=Vector2.from_angle(TAU*float(j)/parts+TAU/16.)
			var q1:=Vector2.from_angle(TAU*float(j+1)/parts+TAU/16.)
			var v0:=p(center+q0*float(a[1]),a[0])
			var v1:=p(center+q1*float(a[1]),a[0])
			var v2:=p(center+q1*float(b[1]),b[0])
			var v3:=p(center+q0*float(b[1]),b[0])
			var n0:=(v3-v0).cross(v1-v0).normalized()
			batch.kind=Vector2(4.,0.)
			batch.tint=color.lightened(.025*float((j*3+i)%4)) if shaded else color
			if n0.dot(Vector3(q0.x+q1.x,0.,q0.y+q1.y))<0.:
				batch.quad(v1,v0,v3,v2,-n0)
			else:
				batch.quad(v0,v1,v2,v3,n0)

func dome(center:Vector2,y:float,s:float,far:bool):
	var profile:=[[0.,.28],[.49,.28],[.59,.38],[.74,.48],[.88,.43],[1.05,.26],[1.28,.045],[1.37,.034]]
	var rows:=[]
	for a in profile: rows.append([y+float(a[0])*s,float(a[1])*s])
	lathe(center,rows,8 if far else 14,GOLD,not far)
	var stem:=p(center,y+1.34*s)
	var end:=p(center,y+2.55*s)
	beam(stem,end,.056*s,GOLD_LIT)
	var along:=Vector3(1.,0.,-.19).normalized()*s
	for cross in [[2.43,.22,0.],[2.24,.44,0.],[1.69,.25,.14]]:
		var mid:=p(center,y+float(cross[0])*s)
		var x:=along*float(cross[1])+Vector3.UP*(float(cross[2])*s)
		beam(mid-x,mid+x,.045*s,GOLD_LIT)

func drum(far:bool):
	lathe(MAIN,[[4.30,1.05],[6.68,1.05],[6.86,1.22]],8,TIMBER,not far)
	lathe(MAIN,[[6.82,1.43],[7.03,1.46],[8.77,.27]],8,ROOF,not far)
	dome(MAIN,8.83,1.,far)
	if far: return
	for j in 16:
		var d:=Vector2.from_angle(float(j)*TAU/16.)
		var a:=p(MAIN+d*1.16,6.75)
		var b:=p(MAIN+d*1.65,6.69)
		beam(a,b,.051,TIMBER.darkened(.26))
	for i in 8:
		var h:=4.72+i*.259
		lathe(MAIN,[[h,1.055],[h+.038,1.059]],8,TIMBER.darkened(.17),false)

func belfry(far:bool):
	var h:=4.16
	for x in [-.56,.56]:
		for z in [-.56,.56]:
			batch.box(p(BELFRY+Vector2(x,z),h+.73),Vector3(.145,1.46,.145),TIMBER)
			if not far:
				beam(p(BELFRY+Vector2(x,z),h+.91),p(BELFRY+Vector2(x*.49,z),h+1.40),.09,TIMBER)
	batch.box(p(BELFRY,h+.17),Vector3(1.35,.38,1.35),TIMBER)
	lathe(BELFRY,[[h+1.46,1.10],[h+1.56,1.12],[h+2.18,.19]],4,ROOF,not far)
	dome(BELFRY,h+2.16,.45,far)
	if not far: lathe(BELFRY,[[h+.79,.29],[h+.95,.24],[h+1.17,.15],[h+1.27,.06]],10,Color("75613f"),false)
