extends RefCounted
## The green court south of 20к2, distinct from the mapped playground just north.
const Batch=preload("res://world/batch.gd")
const Solids=preload("res://world/street_solids.gd")
const CELL=Vector2i(-3,3)
const CENTER=Vector2(-750.8,883.0)
const ROT=.515
const A=13.40
const B=6.65
const GATE=7.8
const GREEN=Color("34714e")
const PALE=Color("dadccb")

static func pos(x:float,z:float)->Vector2:
	return CENTER+Vector2(x,z).rotated(ROT)

static func clear(p:Vector2)->bool:
	var q:Vector2=(p-CENTER).rotated(-ROT).abs()
	return q.x<A+.35 and q.y<B+.35

static func pt(d,x:float,h:float,z:float)->Vector3:
	return d.region.point(pos(x,z),h)

static func line(d,b:Batch,a:Vector2,c:Vector2,w:float,col:Color,h:=.109):
	var side:Vector2=(c-a).orthogonal().normalized()*w*.5
	b.kind=Vector2(4,0)
	b.tint=col
	b.quad(pt(d,a.x+side.x,h,a.y+side.y),pt(d,c.x+side.x,h,c.y+side.y),
		pt(d,c.x-side.x,h,c.y-side.y),pt(d,a.x-side.x,h,a.y-side.y),Vector3.UP)

# Ground-following fence, batch geometry and continuous narrow collision.
# No wall collision in the photographed entrance.
static func rod(d,b:Batch,p:Vector2,height:float,angle:float):
	var q:=pt(d,p.x,.13,p.y)
	var line_a:=Vector3(.014,0.,0.).rotated(Vector3.UP,angle)
	b.kind=Vector2(4,0)
	b.tint=GREEN
	for j in 3:
		var line_b:=line_a.rotated(Vector3.UP,-TAU/3.)
		b.quad(q+line_a,q+line_b,q+line_b+Vector3.UP*height,q+line_a+Vector3.UP*height,
			(line_a+line_b).normalized())
		line_a=line_b

static func fence(d,b:Batch,solids:Dictionary,a:Vector2,c:Vector2,height:=2.98):
	var len:=a.distance_to(c)
	var angle:float=-(c-a).angle()-ROT
	for h in [.23,1.48 if height>2.4 else 1.04,height]:
		var n:=ceili(len/2.4)
		for i in n:
			var pp:=a.lerp(c,(float(i)+.5)/n)
			b.box(pt(d,pp.x,h,pp.y),Vector3(len/n+.011,.051,.051),GREEN,angle)
	var rods:=ceili(len/.21)
	for i in range(rods+1):
		var pp:=a.lerp(c,float(i)/rods)
		var heavy:=i%10==0 or i==rods
		if heavy:
			b.box(pt(d,pp.x,(height+.13)*.5,pp.y),Vector3(.075,height-.13,.075),GREEN.lightened(.11),angle)
		else:
			rod(d,b,pp,height-.13,angle)
	var bins:=ceili(len/.36)
	for i in range(bins+1):
		var pp:=a.lerp(c,float(i)/bins)
		Solids.put(solids,pos(pp.x,pp.y),.23)

static func build(d,b:Batch,solids:Dictionary):
	d.paving(b,CENTER,-ROT,Vector2(2*A,2*B),Color("39664c"),.085,4)
	const M=12.32
	const N=5.85
	var corners:=[Vector2(-M,-N),Vector2(M,-N),Vector2(M,N),Vector2(-M,N)]
	for i in 4:
		line(d,b,corners[i],corners[(i+1)%4],.052,PALE)
	line(d,b,Vector2(0,-N),Vector2(0,N),.054,PALE)
	for i in 36:
		line(d,b,Vector2(1.7,0).rotated(TAU*i/36),Vector2(1.7,0).rotated(TAU*(i+1)/36),.055,PALE)
	for k in [-1.,1.]:
		# End-zone arcs and small backboards; line radii estimated from the photo.
		for i in 18:
			var a:=Vector2(k*M,0)+Vector2(-k*cos(PI*(float(i)/18.-.5)),sin(PI*(float(i)/18.-.5)))*3.05
			var c:=Vector2(k*M,0)+Vector2(-k*cos(PI*(float(i+1)/18.-.5)),sin(PI*(float(i+1)/18.-.5)))*3.05
			line(d,b,a,c,.047,PALE)
		b.box(pt(d,k*(A-.49),1.56,0.),Vector3(.111,3.0,.111),GREEN,-ROT)
		b.box(pt(d,k*(A-.91),3.01,0.),Vector3(.84,.079,.079),GREEN,-ROT)
		b.box(pt(d,k*(A-1.31),3.04,0.),Vector3(.063,.82,1.16),PALE,-ROT)
		var ring_x:float=k*(A-1.63)
		for i in 12:
			var v:=Vector2(.25,0).rotated(TAU*i/12.)
			var angle:=TAU*(float(i)+.5)/12.+PI*.5
			b.box(pt(d,ring_x+v.x,2.76,v.y),Vector3(.138,.024,.024),Color("a95337"),-ROT-angle)
		Solids.put(solids,pos(k*(A-.49),0.),.24)
	fence(d,b,solids,Vector2(-A,-B),Vector2(A,-B))
	fence(d,b,solids,Vector2(A,-B),Vector2(A,B))
	fence(d,b,solids,Vector2(-A,-B),Vector2(-A,B))
	fence(d,b,solids,Vector2(-A,B),Vector2(GATE-.66,B))
	fence(d,b,solids,Vector2(GATE+.66,B),Vector2(A,B))
	# Fixed open leaf, swung toward the field and away from the pedestrian route.
	fence(d,b,solids,Vector2(GATE-.66,B),Vector2(GATE-1.19,B-1.10),2.12)
