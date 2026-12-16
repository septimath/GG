extends RefCounted
## Chess clearing of the eastern festival park, distinct from its stage.
const Models=preload("res://art/models.gd")
const CENTER=Vector2(-1209.9,1002.7)
const TABLE=Vector2(-1216.15,1003.7)
const CELL=Vector2i(-5,3)
const ANGLE=.462
const LIGHT=Color("cfc4ab")
const GREY=Color("87827e")
const RIM=Color("ab806b")
const IVORY=Color("c6c2af")
const ONYX=Color("252828")
const GOLD=Color("9b773d")
const FIGURES=[
	Vector3(-4.55,-4.6,0),Vector3(1.55,-6.02,1),Vector3(5.8,-2.92,2),
	Vector3(5.7,3.55,0),Vector3(-.84,5.85,2),Vector3(-5.5,3.02,1)
]

static func clear(p:Vector2)->bool:
	return p.distance_squared_to(CENTER)<11.35*11.35

static func populate(park):
	var b=park.b
	var d=park.d
	# The bands seen at ground level fan between warm aggregate sectors.
	# Individual stone and sculpture positions are evaluated from photographs.
	var profile=[.0,.23,.50,.90,.975,1.]
	var shades=[GREY,Color("9f9690"),LIGHT,RIM,GREY]
	for j in 6:
		var a:float=ANGLE+j*TAU/6.
		for i in 9:
			var t0:=float(i)/9.
			var t1:=float(i+1)/9.
			var n0:=Vector2.RIGHT.rotated(a+lerpf(-PI/6.,PI/6.,t0))
			var n1:=Vector2.RIGHT.rotated(a+lerpf(-PI/6.,PI/6.,t1))
			var r0:=10.2+1.12*sin(PI*t0)
			var r1:=10.2+1.12*sin(PI*t1)
			for k in 5:
				b.tint=shades[k] if i not in [0,8] else (RIM if k==0 else Color("d7c8b6"))
				b.kind=Vector2(10,0)
				b.quad(park.pt(CENTER+n0*r0*profile[k],.080),park.pt(CENTER+n0*r0*profile[k+1],.080),park.pt(CENTER+n1*r1*profile[k+1],.080),park.pt(CENTER+n1*r1*profile[k],.080),Vector3.UP)
		park.strip(CENTER+Vector2.RIGHT.rotated(a-PI/6.)*5.16,PI*.5-a+PI/6.,.12,10.32,LIGHT.lightened(.12),.095)
	d.paved.append([CENTER,Vector2(7.56,7.56),0.])
	for i in FIGURES.size():
		var row:Vector3=FIGURES[i]
		var point:=CENTER+Vector2(row.x,row.y).rotated(ANGLE)
		var yaw:=atan2(row.x,row.y)-ANGLE
		var col:=IVORY if i%2 else ONYX
		var origin:Vector3=park.pt(point,.077)
		b.box(origin+Vector3.UP*.085,Vector3(.89,.17,.85),col.darkened(.19),yaw)
		Models.limb(b,origin+Vector3.UP*.17,origin+Vector3.UP*.39,.363,.347,col)
		Models.limb(b,origin+Vector3.UP*.37,origin+Vector3.UP*.44,.369,.369,col.lightened(.06))
		figure(b,origin,yaw,int(row.z),col)
		body(park,point,.465,"otradnoye-chess-statue-%d"%i,col,1.75)
	table(park)
	for ray in [PI*.23,PI*.9,PI*1.6]:
		var q:=CENTER+Vector2.RIGHT.rotated(ray)*10.52
		lamp(park,q)

static func v(origin:Vector3,yaw:float,x:float,y:float,z:float)->Vector3:
	return origin+Vector3(x,y,z).rotated(Vector3.UP,yaw)

static func limb(b,origin:Vector3,yaw:float,a:Vector3,q:Vector3,lo:float,hi:float,col:Color):
	Models.limb(b,origin+a.rotated(Vector3.UP,yaw),origin+q.rotated(Vector3.UP,yaw),lo,hi,col)

static func figure(b,o:Vector3,yaw:float,mode:int,col:Color):
	var shade:=col.darkened(.12)
	var hi:=col.lightened(.15)
	if mode==2:
		# Broad animal silhouette and short curved trunk, not a generic pawn.
		for x in [-.19,.19]:
			for z in [-.21,.23]:
				limb(b,o,yaw,Vector3(x,.42,z),Vector3(x,.79,z-.025),.089,.102,shade)
		b.box(v(o,yaw,0,.84,.02),Vector3(.52,.43,.72),col,yaw)
		b.box(v(o,yaw,0,.91,-.389),Vector3(.32,.36,.27),col,yaw)
		for x in [-.155,.155]:
			b.box(v(o,yaw,x,.935,-.354),Vector3(.09,.31,.26),hi,yaw)
		limb(b,o,yaw,Vector3(0,.88,-.48),Vector3(0,.65,-.56),.069,.061,col)
		limb(b,o,yaw,Vector3(0,.65,-.56),Vector3(0,.695,-.71),.061,.036,col)
		b.box(v(o,yaw,0,1.082,.067),Vector3(.365,.16,.36),shade,yaw)
		b.box(v(o,yaw,0,1.180,.067),Vector3(.333,.041,.34),hi,yaw)
	else:
		# Simplified seated figure and upright shield-like carving; shallow
		# trim gives the contrasting stone a legible silhouette at ground level.
		limb(b,o,yaw,Vector3(0,.43,0),Vector3(0,.84,0),.224,.191,shade)
		b.box(v(o,yaw,0,.925,.10),Vector3(.44,.29,.35),col,yaw)
		limb(b,o,yaw,Vector3(0,1.012,.07),Vector3(0,1.32,.102),.204,.145,col)
		limb(b,o,yaw,Vector3(0,1.305,.102),Vector3(0,1.52,.081),.121,.102,hi)
		limb(b,o,yaw,Vector3(0,1.51,.081),Vector3(0,1.642,.081),.116,.029,GOLD if mode==1 else shade)
		for side in [-1.,1.]:
			limb(b,o,yaw,Vector3(side*.177,1.245,.11),Vector3(side*.262,.978,-.09),.062,.073,col)
			limb(b,o,yaw,Vector3(side*.262,.978,-.09),Vector3(side*.151,.968,-.25),.072,.051,hi)
		if mode==1:
			b.box(v(o,yaw,0,1.19,.318),Vector3(.46,.84,.135),shade,yaw)
			b.box(v(o,yaw,0,1.626,.318),Vector3(.407,.057,.175),hi,yaw)
		else:
			limb(b,o,yaw,Vector3(0,.785,-.211),Vector3(0,1.17,-.25),.131,.16,shade)

static func body(park,p:Vector2,r:float,key:String,col:Color,height:float):
	var outline=[]
	for i in 12: outline.append(p+Vector2.RIGHT.rotated(i*TAU/12)*r)
	park.blocker(outline,key,col,height)

static func table(park):
	var b=park.b
	var o:Vector3=park.pt(TABLE,.074)
	var a:=ANGLE-PI*.5
	var top:=Color("cbc8bd")
	b.box(o+Vector3.UP*.406,Vector3(.385,.81,.44),Color("88877d"),a)
	b.box(o+Vector3.UP*.82,Vector3(.96,.112,.90),top,a)
	b.box(o+Vector3.UP*.88,Vector3(.654,.012,.654),ONYX,a)
	for j in 8:
		for i in 8:
			if (i+j)%2==0:
				b.box(v(o,a,(i-3.5)*.074,.889,(j-3.5)*.074),Vector3(.074,.006,.074),LIGHT,a)
	body(park,TABLE,.455,"otradnoye-chess-table",top,.9)
	for s in [-1.,1.]:
		var q:=TABLE+Vector2(s*1.00,0).rotated(-a)
		var a0:float=a+PI*.5*s
		var p:Vector3=park.pt(q,.074)
		b.box(p+Vector3.UP*.211,Vector3(.365,.422,.41),Color("8f8d82"),a0)
		for i in 4:
			b.box(v(p,a0,(i-1.5)*.126,.46,0.),Vector3(.117,.084,.48),top,a0)
		b.seat_line(p+Vector3.UP*.502,a0)
		body(park,q,.242,"otradnoye-chess-seat-%d"%int(s),top,.51)

static func lamp(park,q:Vector2):
	var b=park.b
	var o:Vector3=park.pt(q,.075)
	Models.limb(b,o,o+Vector3.UP*.32,.183,.129,GREY)
	Models.limb(b,o+Vector3.UP*.30,o+Vector3.UP*.64,.129,.075,GREY)
	Models.limb(b,o+Vector3.UP*.61,o+Vector3.UP*3.23,.091,.062,Color("9d8f75"))
	b.box(o+Vector3.UP*3.42,Vector3(.332,.47,.332),Color("ead1a0"),ANGLE,true)
	for x in [-.163,.163]:
		for z in [-.163,.163]:
			b.box(v(o,ANGLE,x,3.42,z),Vector3(.037,.49,.038),GOLD,ANGLE)
	for h in [3.18,3.668]:
		b.box(o+Vector3.UP*h,Vector3(.405,.062,.405),GOLD,ANGLE)
	Models.limb(b,o+Vector3.UP*3.68,o+Vector3.UP*3.84,.151,.109,GOLD)
	Models.limb(b,o+Vector3.UP*3.84,o+Vector3.UP*3.967,.108,.023,GOLD)
	body(park,q,.20,"otradnoye-chess-lamp-%s"%q,GOLD,3.96)
