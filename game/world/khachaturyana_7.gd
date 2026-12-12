extends RefCounted
## Address-specific shop wall; the original city footprint remains in charge of collision.
const LOCATION=Vector2(-1643.2,1319.75)
const CAMERA=Vector2(-1629.5,1334.7)
const YAW=.2685
const SIGN=5.7
const GREY=Color("a7adb0")
const FRAME=Color("484f54")
const GLASS=Color("263a41")
const STEEL=Color("b2b9ba")
const CREAM=Color("f3e8d6")
const GREEN=Color("438532")
const RED=Color("b2202b")
const UP=Vector3.UP
var d
var b
var node
var origin:Vector3
var axis:=Vector3.RIGHT.rotated(Vector3.UP,YAW)
var out:=Vector3.BACK.rotated(Vector3.UP,YAW)

static func populate(district,batch,parent):
	var m=new()
	m.d=district
	m.b=batch
	m.node=parent
	m.origin=district.region.point(LOCATION)
	m.storefront()

func pt(s:float,y:float,z:float)->Vector3:
	return origin+axis*s+UP*y+out*z

func grade(s:float,z:float)->float:
	var p:=pt(s,0.,z)
	return d.region.altitude(Vector2(p.x,p.z))-origin.y

func box(s,y,z,w,h,depth,col):
	b.box(pt(s,y,z),Vector3(w,h,depth),col,YAW)

func face(s:float,y:float,z:float,w:float,h:float,col,kind:=Vector2(4,0),tiles:=Vector2.ONE):
	b.kind=kind
	b.tint=col
	var p:=pt(s-w*.5,y-h*.5,z)
	b.quad(p,p+axis*w,p+axis*w+UP*h,p+UP*h,out,Vector2.ZERO,tiles)

func label(s,y,z,what,h,col):
	d.sign_text(node,pt(s,y,z),YAW,what,h,col,105.)

func disk(s,y,z,r,col):
	var c:=pt(s,y,z)
	b.kind=Vector2(4,0)
	b.tint=col
	for i in 24:
		var a:Vector3=axis.rotated(out,TAU*i/24.)*r
		var q:Vector3=axis.rotated(out,TAU*(i+1)/24.)*r
		b.tri(c,c+q,c+a)

func beam(a:Vector3,z:Vector3,thick:float,col:Color):
	var center:=(a+z)*.5
	var dir:=(z-a).normalized()
	var x:=out.cross(dir).normalized()*thick*.5
	var axial:=(z-a)*.5
	b.kind=Vector2(4,0)
	b.tint=col
	b.quad(center-axial-x,center+axial-x,center+axial+x,center-axial+x,out)
	var delta:=out*thick
	b.quad(center-axial-x+delta,center-axial-x,center-axial+x,center-axial+x+delta,-dir)
	b.quad(center-axial+x,center+axial+x,center+axial+x+delta,center-axial+x+delta,x.normalized())
	b.quad(center+axial-x,center-axial-x,center-axial-x+delta,center+axial-x+delta,-x.normalized())

func rail(a:float,z:float,za:float,ya:float,yz:float):
	var n:=ceili(absf(z-a)/1.38)
	for i in n+1:
		var t:=float(i)/n
		box(lerpf(a,z,t),lerpf(ya,yz,t)+.43,za,.054,.88,.054,STEEL)
	for h in [.29,.57,.87]:
		beam(pt(a,ya+h,za),pt(z,yz+h,za),.047,STEEL)

func deck(s0:float,s1:float,z0:float,z1:float,y0:float,y1:float,col):
	b.kind=Vector2(10,0)
	b.tint=col
	b.quad(pt(s0,y0,z0),pt(s1,y1,z0),pt(s1,y1,z1),pt(s0,y0,z1),UP)
	b.kind=Vector2(4,0)
	b.tint=col.darkened(.23)
	var q:=pt(s0,y0,z1)
	var p:=pt(s1,y1,z1)
	b.quad(q-UP*.48,p-UP*.48,p,q,out)

func glazing(s:float,w:float,door:bool,level:float):
	var bottom:=level+.12 if door else .52
	var top:=3.06
	var height:=top-bottom
	var y:=(top+bottom)*.5
	box(s,y,.43,w+.13,height+.13,.095,FRAME)
	face(s,y,.493,w,height,GLASS,Vector2(16,5),Vector2(1,1))
	for post in [-w*.5,0.,w*.5]:
		box(s+post,y,.54,.06,height+.09,.12,STEEL.darkened(.23))
	for h in [bottom,top-.34,top]:
		box(s,h,.54,w+.08,.055,.12,FRAME)
	if door:
		for a in [-.11,.11]:
			box(s+a,bottom+.91,.625,.033,.40,.04,STEEL)
	else:
		box(s,bottom-.03,.56,w+.19,.07,.17,STEEL)
		if absf(s-SIGN)<15.:
			face(s-.34,bottom+.81,.504,.35,.51,CREAM)
			face(s+.35,bottom+.61,.506,.29,.37,GREEN.darkened(.14))

func storefront():
	# Render the full grey cassette run in front of the old generic glass
	# shell. The red perpendicular return frames the north-east corner.
	var front:=Vector2(pt(0.,0.,3.15).x,pt(0.,0.,3.15).z)
	d.paving(b,front,YAW,Vector2(85.,6.3),Color("a69f96"),.095,10)
	var bottom:=minf(grade(-42.,0.),grade(42.,0.))-.53
	box(0.,(bottom+4.18)*.5,.29,85.,4.18-bottom,.28,GREY)
	for i in range(-32,33):
		face(i*1.285,1.70,.436,.018,4.31,FRAME.lightened(.15))
	for y in [.17,.54,1.54,2.55,3.30]:
		face(0.,y,.439,84.95,.022,FRAME.lightened(.08))
	box(0.,.02,.45,84.9,.39,.1,FRAME)
	box(0.,3.40,.75,85.,.14,1.16,FRAME.darkened(.36))
	box(0.,3.91,.82,85.,.87,1.24,GREEN)
	box(0.,4.37,.82,85.1,.10,1.31,STEEL.darkened(.09))
	for i in range(-24,25):
		face(i*1.71,3.91,1.448,.016,.85,GREEN.darkened(.21))

	var y:=maxf(.18,grade(SIGN,2.44)+.57)
	for i in range(-13,14):
		var s:=i*3.07
		if absf(s-SIGN)<3.0: continue
		glazing(s,2.23,i in [-10,-4,0,8,11],y if i==0 else .12)
	glazing(SIGN,3.82,true,y)
	glazing(SIGN+3.77,2.40,false,y)
	box(SIGN,3.92,1.448,9.4,.83,.075,CREAM)
	disk(SIGN-3.56,3.925,1.489,.331,RED)
	disk(SIGN-3.56,3.945,1.494,.206,Color("fcf3e8"))
	disk(SIGN-3.469,4.097,1.497,.078,Color("4f8e35"))
	label(SIGN-3.56,3.905,1.509,"5",.34,RED)
	label(SIGN+.1,3.92,1.506,"Пятёрочка",.54,Color("ae2333"))
	label(-6.5,3.91,1.465,"СБЕР",.43,CREAM)
	label(-19.4,3.89,1.465,"ВИНЛАБ",.41,CREAM)
	label(25.2,3.90,1.464,"НОВАDЕНТ",.36,CREAM)
	box(SIGN+2.15,1.64,.491,.37,.56,.03,CREAM)
	disk(SIGN+2.15,1.78,.512,.104,RED)
	label(SIGN+2.15,1.78,.518,"5",.104,CREAM)

	# Front landing, transverse steps, and gently sloping rail run
	# along the wall. Artwork stops at the door: no implied interior.
	deck(SIGN-2.85,SIGN+2.79,.51,2.43,y,y,Color("888b8b"))
	var foot:=grade(SIGN,3.72)+.10
	for i in 4:
		var t:=(i+1)/4.
		box(SIGN,lerpf(y,foot,t)-.11,2.53+i*.29,4.66,.23,.31,Color("a5a4a1"))
	var start:=SIGN-12.1
	var end:=SIGN-2.85
	var lowest:=grade(start,1.45)+.105
	deck(start,end,.74,2.42,lowest,y,Color("858989"))
	rail(start,end,2.35,lowest,y)
	rail(start,end,.80,lowest,y)
	rail(SIGN+2.79,SIGN+1.92,2.36,y,y)
	for s in [SIGN-2.22,SIGN+2.22]:
		beam(pt(s,y+.88,2.45),pt(s,foot+.88,3.59),.044,STEEL)
		box(s,foot+.43,3.58,.051,.86,.05,STEEL)
		box(s,y+.43,2.45,.051,.86,.05,STEEL)

	# The red cladding on the return, not a second green marquee.
	var corner:=pt(42.02,0.,.47)
	for index in range(6):
		var p:Vector3=corner-out*(.85+1.73*index)
		b.box(p+UP*1.96,Vector3(.24,4.0,1.704),Color("a95549") if index%2==0 else Color("b35e4c"),YAW)
	b.box(corner-out*5.13+UP*4.02,Vector3(.31,.22,10.42),FRAME,YAW)
	for index in [2,4]:
		var p:Vector3=corner-out*(.9+1.73*index)+UP*2.46
		b.box(p+axis*.21,Vector3(.25,1.38,1.18),CREAM.darkened(.17),YAW)
		b.box(p+axis*.215+UP*.84,Vector3(.49,.37,.53),GREY,YAW)
