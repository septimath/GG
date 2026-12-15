extends RefCounted
## Cross sections and details for the four original vehicle silhouettes.
## Geometry stays on the body surface or the existing shared wheel surface.
const UP=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const INK=Color("121921")
const BLACK=Color("0d1118")
const ALLOY=Color("b9c3cd")
const EDGE=Color("d7e3e7")
const STEEL=Color("637281")
const RUBBER=Color("1e242b")
const LIGHT=Color("d2ecff")
const RED=Color("ba1225")
const IVORY=Color("f2f0e9")

# Smooth shading is restricted to a single panel. A wheel arch, a door seam
# or the edge of the bonnet can still have a sharp lip.
static func normal_at(c:Array,i:int,side:float,gradient:Vector2)->Vector3:
	var left:Vector3=c[maxi(0,i-1)]
	var right:Vector3=c[mini(c.size()-1,i+1)]
	var dir:Vector3=right-left
	if i==c.size()-1: dir=-X*side
	var n=dir.cross(Vector3(side*gradient.x,gradient.y,1.))*side
	if i==0: n=side*X+Vector3(0,-.72,-gradient.x)
	return n.normalized()

static func ruled(b,vertices:Array,normals:Array,tint:Color,tag:float):
	var start=b.count
	b.st.set_color(tint)
	b.st.set_uv2(Vector2(tag,0.))
	for i in 4:
		var n:Vector3=normals[i]
		b.st.set_normal(n)
		b.st.set_tangent(Plane(Vector3.RIGHT if absf(n.x)<.98 else Vector3.FORWARD,1))
		b.st.set_uv(Vector2(1. if i in [1,2] else 0.,1. if i>1 else 0.))
		b.st.add_vertex(vertices[i])
	var rev=(vertices[2]-vertices[0]).cross(vertices[1]-vertices[0]).dot(normals[0]+normals[2])<0.
	for j in ([0,2,1,0,3,2] if rev else [0,1,2,0,2,3]): b.st.add_index(start+j)
	b.count+=4

static func panel(v,c:Array,prev:Array,i:int,side:float,tint:Color,tag:float,last_slope:Vector2,slope:Vector2):
	ruled(v.shell,[prev[i-1],prev[i],c[i],c[i-1]],
		[normal_at(prev,i-1,side,last_slope),normal_at(prev,i,side,last_slope),
		normal_at(c,i,side,slope),normal_at(c,i-1,side,slope)],tint,tag)

# A bevelled oblong with a small return lip. 'right' and 'up' span its face.
static func pod(v,b,p:Vector3,right:Vector3,up:Vector3,outward:Vector3,depth:float,tint:Color,tag:int,edge:Color,steps:=16,exponent:=.48):
	var old=right
	for j in range(1,steps+1):
		var a=TAU*j/steps
		var q=right*signf(cos(a))*pow(absf(cos(a)),exponent)+up*signf(sin(a))*pow(absf(sin(a)),exponent)
		var normal=(right.normalized()*cos(a-PI/steps)+up.normalized()*sin(a-PI/steps)).normalized()
		var cap=p+outward*depth
		v.face(b,p+old,p+q,cap+q*.905,cap+old*.905,edge,tag,(normal+outward*.29).normalized())
		b.tint=tint
		b.kind=Vector2(tag,0.)
		if q.cross(old).dot(outward)>0.: b.tri(cap,cap+old*.905,cap+q*.905)
		else: b.tri(cap,cap+q*.905,cap+old*.905)
		old=q

# Curved glass blends the horizon across both halves of the windshield.
static func pane(v,a:Vector3,b:Vector3,c:Vector3,d:Vector3,n:Vector3,curve:float):
	var rows=3
	var cols=6
	for j in rows:
		for i in cols:
			var points=[]
			var normals=[]
			for k in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]:
				var u=(i+k.x)/cols
				var t=(j+k.y)/rows
				var p=a.lerp(d,t).lerp(b.lerp(c,t),u)
				var across=(b-a).lerp(c-d,t)
				var along=(d-a).lerp(c-b,u)
				var bend=4.*u*(1.-u)*4.*t*(1.-t)
				points.append(p+n*curve*bend)
				var du=4.*(1.-2.*u)*4.*t*(1.-t)
				var dt=4.*(1.-2.*t)*4.*u*(1.-u)
				normals.append((n-(across.normalized()*du/across.length()+along.normalized()*dt/along.length())*curve).normalized())
			ruled(v.panes,points,normals,Color("183645"),1.)

static func mirror(v,p:Vector3,s:float):
	var axis=X.rotated(UP,s*.26)
	var n=Z.rotated(UP,s*.26)
	pod(v,v.shell,p+n*.011,axis*.112,UP*.06,n,.045,INK,4,INK)
	pod(v,v.shell,p+n*.055,axis*.096,UP*.046,n,.006,Color("687b87"),1,BLACK)
	pod(v,v.shell,p+n*.012,axis*.114,UP*.061,-n,.078,v.paint,0,v.paint)
	v.stroke(p-axis*s*.103-UP*.013,p+axis*s*.089-UP*.008,.014,INK)
	pod(v,v.shell,p-n*.068,axis*.086,UP*.007,-n,.003,LIGHT,3,ALLOY,10)
	v.stroke(p-n*.065+axis*s*.083,p-n*.025+axis*s*.109,.013,LIGHT,3)

static func handle(v,p:Vector3,s:float):
	var n=X*s
	pod(v,v.shell,p+n*.001,Z*.109,UP*.032,n,.008,v.paint.darkened(.42),0,v.paint.darkened(.25),12,.71)
	pod(v,v.shell,p+n*.012,Z*.096,UP*.014,n,.019,ALLOY if v.kind!=2 else INK,2,STEEL,12)
	for d in [-1,1]: v.box(p+Z*(.076*d)+n*.015,.024,.021,.026,STEEL)

static func trim(v,s:float):
	var low=[.248,.356,.198,.335,0.,0.,.246][v.kind]
	var high=v.cab[4]-.092
	var x=v.w*s
	var ts=[0.,.13,.43,.79,.955,1.]
	var start=v.axles[0]+v.radius+.114
	var finish=v.axles[1]-v.radius-.113
	var div=[.125,.054,.6,.16,0.,0.,.307][v.kind]
	var end=finish-.021 if v.kind!=3 else .661
	for z in ([start,div,end] if v.kind!=2 else [start,.172]):
		var last=Vector3.ZERO
		for t in ts:
			var at=z+(1.-t)*(.092 if z<0 else -.066)
			var flare=1.-smoothstep(v.radius+.008,v.radius+.342,minf(absf(at-v.axles[0]),absf(at-v.axles[1])))
			var reach=lerpf(.995,1.009,minf(1.,t*1.56))+.027*flare
			var pt=Vector3(s*v.shape(at).x*reach,lerpf(low,high,t),at)
			if not last.is_zero_approx(): v.stroke(last,pt,.006,INK)
			last=pt
	var rear=v.axles[1]+v.radius+.055
	if s>0:
		var ctr=Vector3(s*v.shape(rear).x,high-.075,rear)
		pod(v,v.shell,ctr,Z*.083,UP*.069,X*s,.006,INK,4,INK,16)
		pod(v,v.shell,ctr+X*s*.006,Z*.077,UP*.063,X*s,.005,v.paint,0,v.paint,16)
	for j in range(10):
		var a=lerpf(start,finish,j/10.)
		var b=lerpf(start,finish,(j+1)/10.)
		var p=Vector3(s*v.shape(a).x*.987,low,a)
		var q=Vector3(s*v.shape(b).x*.987,low,b)
		v.stroke(p,q,.014,STEEL if v.kind==3 else v.paint.darkened(.31),2)
	# The rally car already has a separate bolted widebody return.
	if v.kind==6: return
	# Body-coloured treatment and a bright edge on the raised wheel lip.
	for z in v.axles:
		var arc=v.radius+(.109 if v.kind in [1,3] else .073)
		var prev=UP.rotated(X,-PI*.5)
		for i in range(1,29):
			var next=UP.rotated(X,(i/28.-.5)*PI)
			var a=Vector3(x,v.radius,z)+prev*arc
			var b=Vector3(x,v.radius,z)+next*arc
			v.face(v.shell,a,b,b-X*s*.028+next*.008,a-X*s*.028+prev*.008,
				RUBBER if v.kind in [1,3] else v.paint,4 if v.kind in [1,3] else 0,(next+X*s*.55).normalized())
			prev=next

# Compact vector alphabet on a white, embossed fictional registration plate.
const SEGMENTS={"0":"abcdef","1":"bc","2":"abdeg","3":"abcdg","4":"bcfg","5":"acdfg",
	"6":"acdefg","7":"abc","8":"abcdefg","9":"abcdfg","A":"abcefg","E":"adefg",
	"H":"bcefg","C":"adef","P":"abefg","T":"ah","Y":"bcdfg","B":"abcdefg"}
static func registration(v,y:float,z:float,s:float):
	var serial=["A482HC","C619PA","T073EC","P264EH","T014ET","C840HC","P077BA"][v.kind]+"77"
	for i in serial.length():
		var region=i>=6
		var scale=.70 if region else 1.
		var center=.182+(i-6)*.04 if region else -.204+i*.061
		var baseline=.016 if region else -.002
		var pt=Vector3(s*center,y+baseline,z+s*.028)
		for mark in SEGMENTS[serial[i]]:
			var j="abcdefgh".find(mark)
			var local=[Vector2(0,1),Vector2(1,.5),Vector2(1,-.5),Vector2(0,-1),Vector2(-1,-.5),Vector2(-1,.5),Vector2.ZERO,Vector2.ZERO][j]
			var q=pt+Vector3(s*local.x*.016,local.y*.036,0)*scale
			var horizontal=j in [0,3,6]
			v.lens(q.x,q.y,q.z,(.036 if horizontal else .009)*scale,(.008 if horizontal else (.074 if j==7 else .036))*scale,BLACK,4,s)
	v.lens(s*.134,y,z+s*.028,.004,.104,INK,4,s)
	for i in 3: v.lens(s*.211,y-.025-i*.008,z+s*.029,.045,.008,[IVORY,Color("135fa9"),RED][i],4,s)
	for side in [-1.,1.]: v.lens(.244*side,y,z+s*.028,.009,.009,STEEL,4,s)

static func optics(v,p:Vector3,w:float,h:float,s:float,d:float):
	var n=Z*d
	var pos=p-n*.021
	var tag=3 if d<0. else 5
	var glow=LIGHT if d<0. else Color("f11931")
	pod(v,v.shell,pos,X*w*.515,UP*h*.56,n,.037,BLACK,4,INK,20)
	pod(v,v.shell,pos+n*.038,X*w*.464,UP*h*.464,n,.004,
		Color("283848") if d<0. else Color("610d1a"),4,STEEL if d<0. else RED,20)
	var front=pos+n*.044
	if d<0.:
		var r=h*.252
		for i in 2:
			var q=front+X*(s*w*(.216*i-.251))-UP*h*.085
			pod(v,v.shell,q,X*r*1.18,UP*r,n,.009,INK,2,ALLOY,16,1.)
			pod(v,v.shell,q+n*.01,X*r*.77,UP*r*.76,n,.004,Color("9db6ce"),tag,STEEL,12,1.)
			v.lens(q.x,q.y+r*.23,q.z-.015,1.05*r,.23*r,LIGHT,tag,d)
		for i in 5:
			var q=front+X*(s*w*(.131+.037*i))-UP*h*.123
			v.lens(q.x,q.y,q.z-.005,w*.03,h*.29,LIGHT,tag,d)
	else:
		for i in 10:
			var q=front+X*(s*w*(.073*i-.32))-UP*h*.096
			v.lens(q.x,q.y,q.z+.006,w*.051,h*.29,glow if i>1 else IVORY,tag if i>1 else 7,d)
	var path=[Vector2(-.397,.16),Vector2(-.262,.235),Vector2(.325,.235),Vector2(.393,.095),Vector2(.372,-.139),Vector2(.245,-.256)]
	var last=Vector3.ZERO
	for mark in path:
		var point=front+Vector3(s*w*mark.x,h*mark.y,d*.014)
		if not last.is_zero_approx(): v.stroke(last,point,.012,glow,tag)
		last=point

static func grille(v,height:float,width:float,y:float,z:float):
	# Two outlines give the opening a separate edge and a recessed core.
	var center=Vector3(0,y,z-.011)
	pod(v,v.shell,center,X*(width+.044)*.534,UP*(height+.036)*.54,-Z,.029,ALLOY,2,STEEL,28,.33)
	pod(v,v.shell,center-Z*.03,X*width*.537,UP*height*.541,-Z,.011,BLACK,4,INK,28,.33)
	for i in range(1,7):
		var ry=y-height*.5+height*i/7.
		var half=width*(.454-.003*pow(absf(i-3.5),2.))
		var a=Vector3(-half,ry,z-.055)
		var b=Vector3(half,ry,z-.055)
		v.stroke(a,b,.021 if v.kind==3 else .009,STEEL if v.kind in [0,2] else ALLOY,2)
	for i in range(-10,11,2 if v.kind==3 else 1):
		var delta=height*(.447 if abs(i)<9 else .372)
		var p=Vector3(i*width*.043,y,z-.057)
		var rake=.027 if v.kind==2 else 0.
		v.stroke(p-UP*delta-X*rake,p+UP*delta+X*rake,.019 if v.kind==1 else .007,INK if v.kind in [0,2] else STEEL,2)
	pod(v,v.shell,center-Z*.061+UP*(height*.293),X*.082,UP*.045,-Z,.009,INK,2,STEEL,20,.82)

static func wheel(v):
	var b=v.wheel
	var radius=v.radius
	var alloy=radius*[.663,.603,.747,.611,.716,.594,.705][v.kind]
	var steel=alloy*.844
	var step_count=36
	var sidewall=[Vector2(0.,1.),Vector2(.089,1.),Vector2(.109,.987),Vector2(.122,.956),
		Vector2(.128,.905),Vector2(.125,.86),Vector2(.122,alloy/radius+.053),Vector2(.118,alloy/radius)]
	for s in [-1.,1.]:
		var n=X*s
		var head=.128*n
		for i in step_count:
			var u=UP.rotated(X,i*TAU/step_count)
			var d=UP.rotated(X,(i+1)*TAU/step_count)
			var rad=(u+d).normalized()
			for j in range(1,sidewall.size()):
				var a=sidewall[j-1]
				var c=sidewall[j]
				var normal=(rad*(c.x-a.x)+n*(a.y-c.y)*radius).normalized()
				v.face(b,n*a.x+u*(a.y*radius),n*a.x+d*(a.y*radius),n*c.x+d*(c.y*radius),n*c.x+u*(c.y*radius),
					RUBBER if j!=5 else Color("252b31"),9 if j<4 else 4,normal)
			for a in [alloy,alloy-.012,steel]:
				var pt=head-n*(.028 if a==steel else .004 if a==alloy else .009)
				var inner=a-(.083 if a==steel else .012)
				v.face(b,pt+u*a,pt+d*a,pt+d*inner,pt+u*inner,STEEL if a==steel else (ALLOY if a==alloy else INK),2,n)
			var pt=head-n*.037
			v.face(b,pt,pt+u*(alloy-.009),pt+d*(alloy-.009),pt,INK,4,n)
			v.face(b,head+u*(alloy-.017),head+d*(alloy-.017),pt+d*(alloy-.017),pt+u*(alloy-.017),BLACK,4,-rad)
			if i%3==0:
				var barb=head+n*.001+rad*(alloy-.006)
				var tangent=n.cross(rad)*.005
				v.face(b,barb-rad*.002-tangent,barb+rad*.002-tangent,barb+rad*.002+tangent,barb-rad*.002+tangent,EDGE,2,n)
			if i%2==0:
				var bolt=head-n*.026+rad*(steel-.016)
				v.face(b,bolt+Z*.005,bolt+UP*.005,bolt-Z*.005,bolt-UP*.005,BLACK,4,n)
		if v.kind in [4,6]:
			for k in 32:
				var p=UP.rotated(X,k*TAU/32.)*radius*.835
				var q=UP.rotated(X,(k+1)*TAU/32.)*radius*.835
				var at=head+n*.002
				v.face(b,at+p,at+q,at+q*.974,at+p*.974,Color("f4b834") if v.kind==4 else IVORY,4,n)
		var count=[8,6,5,6,7,10,10][v.kind]
		for k in count:
			var radial=UP.rotated(X,k*TAU/count)
			var is_split=not v.kind in [3,5,6]
			for sign_ in ([-1.,1.] if is_split else [1.]):
				var angle=.176*sign_ if is_split else 0.
				var ray=radial.rotated(X,angle+(.14 if v.kind==2 else .075 if v.kind==0 else .0))
				var perp=ray.cross(X)
				var l=head+n*.006+radial*.048
				var r=head-n*.003+ray*(alloy-.011)
				var p=perp*(.018 if is_split else .031 if v.kind==5 else .018)
				var q=perp*(.010 if is_split else .045 if v.kind==5 else .014)
				var crest=(n+ray*.081).normalized()
				v.face(b,l,l+p,r+q,r,ALLOY if v.kind not in [2,4] else Color("768493"),2,(crest+perp*.25).normalized())
				v.face(b,l-p,l,r,r-q,EDGE if v.kind not in [2,4] else STEEL,2,(crest-perp*.25).normalized())
				for sign2 in [-1.,1.]:
					var a=l+p*sign2
					var c=r+q*sign2
					v.face(b,a,c,c-n*.014,a-n*.023,STEEL,2,perp*sign2)
		pod(v,b,head-n*.011,UP*.066,Z*.066,n,.026,ALLOY,2,STEEL,20,1.)
		pod(v,b,head+n*.016,UP*.032,Z*.032,n,.006,INK,2,STEEL,16,1.)
		for k in 5:
			var bolt=head+UP.rotated(X,k*TAU/5.)*.043+n*.016
			pod(v,b,bolt,Z*.008,UP*.008,n,.006,STEEL,2,INK,6,1.)
		for k in [-1.,1.]:
			v.stroke(head+n*.024-UP*.008,head+n*.024+UP*.009+Z*k*.018,.005,EDGE,2,b)

static func cockpit(v):
	var front=v.cab[0]
	var sill=v.cab[4]
	var back=v.cab[3]
	var hub=v.steering_center()
	var dark=Color("1b252f")
	var surface=Color("303d48")
	var warm=Color("724934") if v.kind==1 else Color("394651")
	# Fitted door cards close the hollow passenger compartment.
	for s in [-1.,1.]:
		v.box(Vector3(s*v.w*.868,sill-.282,(front+back)*.5),.129,.532,back-front,dark)
		v.box(Vector3(s*v.w*.812,sill-.049,(front+back)*.5),.047,.039,back-front,STEEL)
		v.box(Vector3(s*v.w*.801,sill-.239,-.11),.114,.062,.694,warm)
		v.box(Vector3(s*v.w*.78,sill-.156,-.357),.038,.033,.187,ALLOY)
		v.box(Vector3(s*.381,sill-.412,.046),.481,.137,.488,warm)
		var at=Vector3(s*.381,sill-.073,.133)
		pod(v,v.shell,at,X*.225,UP*.268,-Z,.071,warm,4,surface,16)
		pod(v,v.shell,at+UP*.286,X*.148,UP*.091,-Z,.027,warm,4,BLACK)
		for k in [-1.,1.]:
			v.stroke(at+X*k*.126-UP*.141-Z*.072,at+X*k*.126+UP*.139-Z*.072,.007,STEEL)
	v.box(Vector3(0,sill-.236,front+.177),1.682,.367,.43,surface)
	v.box(Vector3(0,sill-.09,front+.389),1.53,.035,.065,STEEL)
	v.box(Vector3(0,sill-.27,-.342),.255,.172,.793,dark)
	var center=Vector3(0,sill+.033,front+.395)
	pod(v,v.shell,center,X*.162,UP*.097,Z,.026,BLACK,4,dark,16,.22)
	v.lens(center.x,center.y,center.z+.028,.264,.142,Color("264c66"),12,1.)
	# Instrument binnacle, knurled controls, rotating steering rim and spokes.
	var meter=Vector3(hub.x,sill+.018,front+.413)
	pod(v,v.shell,meter,X*.239,UP*.105,Z,.033,INK,4,surface,18)
	for s in [-1.,1.]:
		var at=meter+X*s*.079+Z*.034
		pod(v,v.shell,at,X*.066,UP*.066,Z,.006,BLACK,2,ALLOY,28,1.)
		for j in 17:
			var dir=UP.rotated(Z,(j-8)*.292)
			v.stroke(at+dir*(.044 if j%4==0 else .048)+Z*.008,at+dir*.055+Z*.008,.003,RED if j<3 else IVORY,3)
		v.stroke(at+Z*.012,at+UP.rotated(Z,2.24)*.047+Z*.012,.005,Color("ff4938"),10)
		pod(v,v.shell,center+Vector3(s*.081,-.138,0),X*.026,UP*.026,Z,.044,INK,2,ALLOY,16,1.)
	for j in 48:
		var a=UP.rotated(Z,TAU*j/48)
		var b=UP.rotated(Z,TAU*(j+1)/48)
		for k in 8:
			var t0=TAU*k/8
			var t1=TAU*(k+1)/8
			var normals=[a*cos(t0)+Z*sin(t0),b*cos(t0)+Z*sin(t0),b*cos(t1)+Z*sin(t1),a*cos(t1)+Z*sin(t1)]
			ruled(v.shell,[hub+a*.153+normals[0]*.016,hub+b*.153+normals[1]*.016,
				hub+b*.153+normals[2]*.016,hub+a*.153+normals[3]*.016],
				normals,Color("202831") if j not in [0,47] else ALLOY,11)
		v.stroke(hub+a*.136,hub+b*.136,.004,STEEL,11)
	for d in [X,-X,-UP]:
		v.stroke(hub,hub+d*.143,.035,dark,11)
		v.stroke(hub+d*.065+Z*.02,hub+d*.125+Z*.02,.008,ALLOY,11)
	pod(v,v.shell,hub,X*.078,UP*.059,Z,.037,surface,11,dark)
	for s in [-1.,1.]: v.stroke(hub+Z*.038-UP*.01,hub+Z*.038+UP*.013+X*s*.027,.004,EDGE,11)
	# Centre mirror, visors and the rubber gasket.
	var rear=Vector3(0,v.cab[5]-.117,v.cab[1]-.105)
	v.stroke(rear,rear+UP*.074-Z*.039,.015,BLACK)
	pod(v,v.shell,rear,X*.129,UP*.042,Z,.036,Color("536775"),1,INK)
	for s in [-1.,1.]:
		v.box(Vector3(s*.441,v.cab[5]-.044,v.cab[1]+.06),.387,.024,.15,surface)

# Distant cars retain their wheelbase, roofline, lights and paint colour.
# Reuse the same surface and material; switch just the index list in the GPU.
static func traffic_lods(v):
	var b=v.shell
	var full=b.st.commit_to_arrays()[Mesh.ARRAY_INDEX].size()
	var sill=[.215,.294,.167,.288,0.,0.,.189][v.kind]
	var belt=v.cab[4]
	var roof=v.cab[5]
	var shape=[[-v.zmax,v.w*.84,v.profile[0][2]],[v.cab[0],v.w,belt],[v.cab[3],v.w,belt],[v.zmax,v.w*.89,v.profile[-1][2]]]
	for i in 4:
		var pt=shape[i]
		var a=Vector3(pt[1],pt[2],pt[0])
		var bottom=Vector3(pt[1]*.968,sill,pt[0])
		var reflect=Vector3(-1.,1.,1.)
		if i==0 or i==3:
			var n=signf(pt[0])
			v.face(b,a,a*reflect,bottom*reflect,bottom,v.paint,0,Z*n)
			for side in [-1.,1.]:
				v.lens(side*pt[1]*.71,pt[2]-.103,pt[0]+.009*n,.36,.107,LIGHT if n<0. else RED,3 if n<0. else 5,n)
			v.lens(0.,pt[2]-.19,pt[0]+.009*n,.54,.134,BLACK if n<0. else IVORY,4,n)
		if i==0: continue
		var prev=shape[i-1]
		var p=Vector3(prev[1],prev[2],prev[0])
		var q=Vector3(prev[1]*.968,sill,prev[0])
		v.face(b,a,p,p*reflect,a*reflect,v.paint.darkened(.56) if v.kind==3 and i==3 else v.paint,0,UP)
		v.face(b,a,bottom,q,p,v.paint,0,X)
		v.face(b,a*reflect,bottom*reflect,q*reflect,p*reflect,v.paint,0,-X)
	var a=Vector3(v.w*.94,belt,v.cab[0])
	var d=Vector3(v.w*.94,belt,v.cab[3])
	var p=Vector3(v.w*.79,roof,v.cab[1])
	var q=Vector3(v.w*.79,roof,v.cab[2])
	var flip=Vector3(-1.,1.,1.)
	v.face(b,a,p,p*flip,a*flip,v.GLASS,1,Vector3(0,.67,-.75))
	v.face(b,d,q,q*flip,d*flip,v.GLASS,1,Vector3(0,.62,.785))
	v.face(b,p,q,q*flip,p*flip,v.paint,0,UP)
	for s in [-1.,1.]:
		var reflect=Vector3(s,1.,1.)
		v.face(b,a*reflect,d*reflect,q*reflect,p*reflect,v.GLASS,1,X*s)
		var pillar=(a+d)*.5
		var head=(p+q)*.5
		v.face(b,(pillar-Z*.06)*reflect+X*s*.014,(pillar+Z*.06)*reflect+X*s*.014,
			(head+Z*.06)*reflect+X*s*.014,(head-Z*.06)*reflect+X*s*.014,INK,4,X*s)
		for axle in v.axles:
			var center=Vector3(s*(v.w+.011),v.radius,axle)
			for i in 8:
				var u=UP.rotated(X,TAU*i/8)
				var r=UP.rotated(X,TAU*(i+1)/8)
				var edge=center-X*s*.19
				b.tint=BLACK
				b.kind=Vector2(4,0)
				if s<0.: b.tri(center,center+u*v.radius,center+r*v.radius)
				else: b.tri(center,center+r*v.radius,center+u*v.radius)
				v.face(b,center+u*v.radius,center+r*v.radius,edge+r*v.radius,edge+u*v.radius,BLACK,4,(u+r).normalized())
			var at=center+X*s*.003
			v.face(b,at-UP*v.radius*.48,at+Z*v.radius*.48,at+UP*v.radius*.48,at-Z*v.radius*.48,STEEL,2,X*s)
	if v.kind==6:
		v.box(Vector3(0.,roof+.039,1.279),1.59,.081,.341,INK)
		v.box(Vector3(0.,roof+.067,.014),.46,.118,.435,v.paint)
	var arrays=b.st.commit_to_arrays()
	var distant=arrays[Mesh.ARRAY_INDEX].slice(full)
	arrays[Mesh.ARRAY_INDEX]=arrays[Mesh.ARRAY_INDEX].slice(0,full)
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{.063:distant})
	mesh.surface_set_material(0,v.material())
	mesh.set_meta(&"distant_faces",distant.size()/3)
	return mesh

# Continuous two-direction roof crown, with a recessed glass panel determined by
# the same patch. No separate floating lid. Pillars close against the patch edge.
static func crown(p:Vector3,q:Vector3,r:Vector3,t:Vector3,u:float,w:float,arch:float)->Vector3:
	var at=p.lerp(q,u).lerp(t.lerp(r,u),w)
	at.y+=arch*(1.-pow(1.-u,3.))+.058*w*(1.-w)*(1.+u)
	return at

static func roof(v,b:Vector3,f:Vector3,g:Vector3,c:Vector3,side:float):
	var arch=.048 if v.kind!=2 else .068
	var us=[0.,.062,.30,.328,.55,.79,1.]
	var ws=[0.,.18,.195,.387,.601,.82,.836,1.]
	for j in range(1,ws.size()):
		var left=ws[j-1]
		var right=ws[j]
		var rail=crown(b,f,g,c,0.,left,arch)
		var next=crown(b,f,g,c,0.,right,arch)
		v.stroke(rail,next,.052,v.paint,0)
		var inlay=v.kind in [0,1,2] and left>=.195 and right<=.82
		for i in range(1,us.size()):
			var start=us[i-1]
			var end=us[i]
			var pts=[]
			var norms=[]
			for w in [Vector2(start,left),Vector2(end,left),Vector2(end,right),Vector2(start,right)]:
				pts.append(crown(b,f,g,c,w.x,w.y,arch))
				norms.append(Vector3(side*.55*(1.-w.x)*(1.-w.x),1.,(w.y-.5)*.17).normalized())
			var glazed=inlay and start>=.315
			var seal=(inlay and i==3 or j in [2,6] and start>=.30) and v.kind in [0,1,2]
			ruled(v.shell,pts,norms,Color("1a2e3e") if glazed else (INK if seal else v.paint),1 if glazed else (4 if seal else 0))
			if j==1: v.face(v.shell,pts[0],pts[1],b.lerp(f,end)-UP*.02,b.lerp(f,start)-UP*.02,v.paint,0,-Z)
			if j==ws.size()-1: v.face(v.shell,pts[2],pts[3],c.lerp(g,start)-UP*.02,c.lerp(g,end)-UP*.02,v.paint,0,Z)

# Roll the lower valance around both corners with a recessed dark diffuser,
# a body-coloured shoulder and a polished return rather than a straight slab.
static func valance(v,s:float,y:float,half:float):
	var z=v.zmax*s
	var high=v.kind in [1,3]
	var ys=[y-.009,y+.025,y+.067,y+.116,y+.178 if high else y+.153]
	var depths=[.01,.093,.095,.07,.0]
	var xs=[0.,.30,.53,.72,.845,.928,.977,1.,1.028]
	for sign_x in [-1.,1.]:
		var last=[]
		for u in xs:
			var row=[]
			var bend=pow(u,9.)*.127
			for j in ys.size():
				var swell=1.-.007*pow(j-2.,2.)
				row.append(Vector3(sign_x*half*u*swell,ys[j],z+s*(depths[j]-bend)))
			if last:
				for j in range(1,row.size()):
					var tint=INK if j<=2 else (STEEL if high and j==3 else v.paint)
					if s>0 and u<.72 and j==3: tint=BLACK
					var n=Vector3(sign_x*pow(u,7.)*1.55,[-.8,-.34,0.,.26,.57][j],s).normalized()
					v.face(v.shell,last[j-1],row[j-1],row[j],last[j],tint,0 if tint==v.paint else 4,n)
			last=row

# Fit a closed liner behind the rotating tyre. The arch silhouette stays put
# while the front wheel turns and the springs compress.
static func liner(v,s:float,z:float,r:float,sill:float):
	var base=Vector3(s*(v.w-.331),v.radius,z)
	var outer=Vector3(s*(v.w-.011),v.radius,z)
	var center=base+UP*.012
	for i in 18:
		var a=UP.rotated(X,PI*(i/18.-.5))
		var b=UP.rotated(X,PI*((i+1)/18.-.5))
		v.shell.tint=BLACK
		v.shell.kind=Vector2(4,0)
		v.shell.tri(center,base+a*r,base+b*r)
		v.face(v.shell,base+a*r,outer+a*r,outer+b*r,base+b*r,INK,4,-(a+b).normalized())
	for d in [-1.,1.]:
		var lower=Vector3(0,sill-v.radius-.034,0)
		var a=base+Z*d*r
		var b=outer+Z*d*r
		v.face(v.shell,a,a+lower,b+lower,b,INK,4,-Z*d)
	v.face(v.shell,base-Z*r,base+Z*r,base+Z*r-UP*(v.radius-sill),base-Z*r-UP*(v.radius-sill),BLACK,4,X*s)
