extends RefCounted
## Nativity church at Altufyevskoye 4s1. No chapel, fence or graves rebuilt here.
const F=preload("res://world/street_frame.gd")
const K=preload("res://world/church_nikola.gd")
const CELL=Vector2i(-9,9)
const HEAD=[-2251.3,2318.7,-2251.0,2322.0]
const WEST=Vector2(-2255.64,2315.98)
const WEST_VIEW=Vector2(-2273.54,2319.27)
const SIDE_VIEW=Vector2(-2233.02,2343.08)
const WEST_LOOK=Vector2(-2253.18,2315.66)
const SIDE_LOOK=Vector2(-2235.72,2314.19)
const YAW:=-1.481
const KEY="vladykino-nativity-alt4"
const RED=Color("bc6848")
const LIGHT=Color("ded2bc")
const LEDGE=Color("bcb3a1")
const STONE=Color("858276")
const ROOF=Color("606664")
const DARK=Color("454744")
const GOLD=Color("b59958")
const OAK=Color("60392d")
const GLASS=Color("455355")

static func matches(p)->bool:
	return p[0]==4. and p[1]==0. and p[2]=="ff0000" and p[3].size()==1 and int(p[3][0])==8 and p[4].slice(0,4)==HEAD

static func apply(b,entry:Dictionary,polys:Array,region,far:bool)->Array:
	var hit:=polys.filter(matches)
	if hit.size()!=1: return polys
	var old=hit[0]
	var ring:=PackedVector2Array()
	for i in range(0,old[4].size(),2): ring.append(Vector2(old[4][i],old[4][i+1]))
	entry.walls.append([[ring],KEY,RED,old[0]])
	var frame=F.new(b,region.point(WEST),YAW)
	lower(frame,far,region)
	tower(frame,far)
	return polys.filter(func(p):return p!=old)

static func lower(f:F,far:bool,region):
	# Shallow western hall, attic / tall eastern main square, and low apse.
	block(f,11.12,11.15,11.48,7.05,far,0)
	hip(f,11.12,11.43,11.77,7.02,8.20,8.01)
	block(f,21.50,13.00,11.56,10.04,far,1)
	hip(f,21.50,13.38,11.91,10.01,12.12,4.38)
	var east:=F.new(f.b,f.at(0.,0.,-26.68),f.yaw+PI)
	east.box(0.,3.16,.49,8.46,6.35,1.38,RED)
	east.box(0.,6.38,.43,8.58,.20,1.47,LEDGE)
	hip(f,27.09,8.78,1.55,6.46,7.07,.52)
	for s in [-1.,1.]:
		niche(east,float(s)*2.10,2.38,1.204,.92,2.91,far)
	var core:=f.at(0.,11.21,-21.71)
	dome(f.b,core,1.67,3.43,2.18,far,false)
	for x in [-3.78,3.78]:
		for d in [-18.46,-24.40]:
			var y:=10.62+.27*(1.-absf(float(x))/3.85)
			dome(f.b,f.at(x,y,d),.79,2.12,1.12,far,false)
	portal(f,far,region)

static func block(f:F,dist:float,w:float,l:float,h:float,far:bool,type:int):
	for q in [[-1.,-PI*.5],[1.,PI*.5]]:
		var side:float=q[0]
		var wall=F.new(f.b,f.at(w*.5*side,0.,-dist),f.yaw+float(q[1]))
		wall.panel(0.,(h-.20)*.5,.01,l,h+.20,RED,8,1,Vector2(l,h))
		wall.panel(0.,.28,.018,l,.58,STONE)
		cornice(wall,l,h,far)
		for e in [-1.,1.]:
			var x:float=e*(l*.5-.45)
			columns(wall,x,.46,h-.91,.135,far,2 if type==0 else 3)
			if type==1: wall.box(x,h-.22,.188,.55,.20,.32,LIGHT)
		if type==0:
			for x in [-3.44,0.,3.44]: niche(wall,x,2.11,.049,1.13,2.94,far)
		else:
			for x in [-3.10,3.10]: niche(wall,x,2.64,.052,1.27,3.96,far)
			K.arch_patch(wall,0.,5.36,.057,1.70,2.64,LIGHT,far)
			K.arch_patch(wall,0.,5.51,.079,1.53,2.31,Color("57666a"),far)
			var count:=12 if far else 17
			for j in count:
				var x:float=(j+.5-count*.5)*(l-.72)/count
				scallop(wall,x,h-.95,.083,(l-.72)/count*.459,.285,far)
	for side in [-1.,1.]:
		var rear:float=side
		var a:=f.yaw+(0. if rear<0. else PI)
		var r=F.new(f.b,f.at(0.,0.,-dist-rear*l*.5),a)
		r.panel(0.,(h-.20)*.5,.011,w,h+.20,RED,8,1,Vector2(w,h))
		r.panel(0.,.28,.027,w,.56,STONE)
		cornice(r,w,h,far)
		if type==1:
			for x in [-w*.39,w*.39]:
				columns(r,x,.46,h-.91,.133,far,3)

static func hip(f:F,d:float,w:float,l:float,y:float,h:float,ridge:float):
	var q0:=f.at(-w*.5,y,-d+l*.5)
	var q1:=f.at(w*.5,y,-d+l*.5)
	var q2:=f.at(w*.5,y,-d-l*.5)
	var q3:=f.at(-w*.5,y,-d-l*.5)
	var r0:=f.at(0.,h,-d+ridge*.5)
	var r1:=f.at(0.,h,-d-ridge*.5)
	K.q(f.b,ROOF,q0,q3,r1,r0)
	K.q(f.b,ROOF.lightened(.035),q2,q1,r0,r1)
	f.b.kind=Vector2(4,0)
	f.b.tint=ROOF
	f.b.tri(q1,q0,r0)
	f.b.tri(q3,q2,r1)
	f.tube(Vector3(0.,h+.018,-d-ridge*.5),Vector3(0.,h+.018,-d+ridge*.5),.048,DARK)

static func columns(f:F,x:float,lo:float,top:float,r:float,far:bool,count:int):
	if far:
		var width:=2.10*r*count
		f.box(x,(lo+top)*.5,.094,width,top-lo,.143,LIGHT)
		f.panel(x,top-.076,.178,width+.08,.122,LEDGE)
		return
	for j in count:
		var u:float=x+(j+.5-count*.5)*r*2.10
		K.turn(f.b,f.at(u,lo,.092),[[0.,r*1.33],[.11,r*1.33],[.17,r*1.13],[.25,r],[top-lo-.30,r],[top-lo-.23,r*1.17],[top-lo-.09,r*1.33],[top-lo,r*1.35]],9,LIGHT)
		f.box(u,top+.025,.095,r*2.62,.09,r*1.64,LIGHT)

static func cornice(f:F,w:float,h:float,far:bool):
	var rows:=[[-.45,.16,.23,LIGHT],[-.13,.18,.42,ROOF]] if far else [[-.65,.10,.12,LIGHT],[-.43,.15,.22,LEDGE],[-.31,.10,.32,LIGHT],[-.16,.17,.42,ROOF],[-.04,.079,.45,DARK]]
	for row in rows:
		f.box(0.,h+row[0],.045,w+.19,row[1],row[2],row[3])

static func scallop(f:F,x:float,y:float,z:float,r:float,h:float,far:bool):
	if not far:
		K.arch_band(f,x,y,z,r,h,.056,LIGHT,false)
		return
	for j in 3:
		var a:=PI*j/3.
		var d:=PI*(j+1)/3.
		f.bar(x+cos(a)*r,y+sin(a)*h,x+cos(d)*r,y+sin(d)*h,z,.058,LIGHT)

static func niche(f:F,x:float,y:float,z:float,w:float,h:float,far:bool):
	K.arch_patch(f,x,y-.11,z,w+.22,h+.21,LIGHT,far)
	K.arch_patch(f,x,y,z+.029,w,h,GLASS,far)
	f.box(x,y+.008,z+.038,w+.20,.095,.154,LEDGE)
	if not far:
		f.panel(x,y+h*.48,z+.058,.043,h*.90,Color("8d948e"))
		f.panel(x,y+h*.67,z+.056,w,.043,Color("8d948e"))

static func portal(f:F,far:bool,region):
	const W:=6.38
	const H:=7.59
	# Tower foot projects from nave and is the visible western doorway.
	for i in 3:
		var a:=f.yaw+(float(i)-1.)*PI*.5
		var d:=Vector3(sin(a),0.,cos(a))
		var center:=f.at(0.,0.,-2.09)
		var g=F.new(f.b,center+d*(2.09 if i==1 else W*.5),a)
		var width:=W if i==1 else 4.18
		g.panel(0.,(H-.19)*.5,.018,width,H+.19,RED,8,1,Vector2(width,H))
		g.panel(0.,.33,.031,width,.67,STONE)
		cornice(g,width,H,far)
		for side in [-1.,1.]:
			columns(g,float(side)*(width*.5-.46),.61,H-.81,.204 if i==1 else .151,far,2)
	for side in [-1.,1.]:
		var x:float=side*1.66
		f.panel(x,2.91,.054,.73,1.28,Color("665a51"))
		f.panel(x,2.91,.073,.58,1.10,Color("9c8f78"))
		if not far:
			f.panel(x,2.71,.084,.159,.55,Color("82504f"))
			f.disc(x,3.13,.086,.109,GOLD,10)
	K.arch_patch(f,0.,.65,.057,2.62,3.98,LIGHT,far)
	K.arch_patch(f,0.,.75,.095,2.19,3.62,OAK,far)
	K.arch_patch(f,0.,3.15,.134,1.84,1.16,GLASS,far)
	f.box(0.,2.03,.147,.053,2.48,.065,OAK.darkened(.27))
	for side in [-1.,1.]:
		var x:float=side*.52
		for y in [1.16,1.97,2.76]:
			f.panel(x,y,.132,.74,.59,OAK.darkened(.12))
			f.panel(x,y,.147,.63,.47,OAK.lightened(.07))
		f.panel(side*.145,2.03,.162,.049,.27,GOLD)
	awning(f,far)
	var h:=.81
	var sample:=f.at(0.,0.,3.25)
	var ground:float=region.altitude(Vector2(sample.x,sample.z))
	h+=f.origin.y-ground
	for i in 5:
		var y:=.135*(i+1)
		f.box(0.,ground-f.origin.y+y*.5,2.96-i*.454,4.75,y,.454,STONE)
		f.box(0.,ground-f.origin.y+y-.021,2.96-i*.454,4.78,.058,.46,STONE.lightened(.06))
	f.box(0.,h*.46,.664,4.14,h*.95,.99,STONE)
	if not far:
		for x in [-2.18,2.18]:
			f.tube(Vector3(x,.76,2.71),Vector3(x,1.57,.65),.035,LEDGE)
			for j in 4:
				f.box(x,.52+.20*j,2.64-.65*j,.046,.87,.049,LEDGE)

static func awning(f:F,far:bool):
	var count:=7 if far else 16
	for j in count:
		var u:=-1.+2.*j/count
		var v:=-1.+2.*(j+1)/count
		var a:=f.at(u*2.65,3.54+1.31*sqrt(maxf(0.,1.-u*u)),.06)
		var d:=f.at(v*2.65,3.54+1.31*sqrt(maxf(0.,1.-v*v)),.06)
		var shift:=f.normal*2.49
		K.q(f.b,ROOF,a,d,d+shift,a+shift)
		K.q(f.b,DARK,d+shift,a+shift,a+shift+Vector3.DOWN*.087,d+shift+Vector3.DOWN*.087)
		if not far and j%2==0:
			var local:=u*2.65
			var high:=3.49+1.27*sqrt(maxf(0.,1.-u*u))
			curl(f,local,high,2.574,.125)
	for s in [-1.,1.]:
		var x:float=s*2.55
		f.box(x,1.98,2.48,.087,3.96,.092,DARK)
		if not far:
			for y in [1.20,2.26,3.19]: curl(f,x,y,2.483,.157)

static func curl(f:F,x:float,y:float,z:float,r:float):
	var a:=Vector2(x+r,y)
	for j in range(1,11):
		var t:=float(j)/10.
		var angle:=t*TAU*.87
		var d:=Vector2(x+cos(angle)*r*(1.-t*.66),y+sin(angle)*r*(1.-t*.66))
		f.bar(a.x,a.y,d.x,d.y,z,.031,DARK)
		a=d

static func tower(f:F,far:bool):
	var center:=f.at(0.,0.,-2.03)
	const W:=6.15
	for j in 4:
		var angle:=f.yaw+PI*.5*j
		var side:=Vector3(sin(angle),0.,cos(angle))
		var mid=F.new(f.b,center+side*W*.5,angle)
		mid.panel(0.,8.51,.028,W,2.26,RED,8,1,Vector2(W,2.26))
		cornice(mid,W,9.89,far)
		for x in [-2.67,2.67]: columns(mid,x,7.55,9.37,.183,far,2)
		var scallops:=7 if far else 10
		for i in scallops:
			var x:=(4.64/scallops)*(i+.5-scallops*.5)
			scallop(mid,x,9.07,.071,2.18/scallops,.240,far)
		var up=F.new(f.b,center+side*2.48,angle)
		# Real aperture: jambs, curve framing and a low pierced rail, no opaque fill.
		for s in [-1.,1.]:
			var x:float=s*1.890
			up.box(x,11.65,-.096,1.25,3.76,.49,RED)
			up.panel(x,11.98,.164,.61,1.72,LIGHT)
			up.panel(x,11.98,.187,.43,1.53,RED.darkened(.11))
			up.panel(x,10.45,.168,.55,.59,LIGHT)
			up.panel(x,10.45,.189,.40,.43,RED)
			up.box(float(s)*1.201,11.78,.187,.129,4.01,.26,LIGHT)
			up.box(float(s)*2.46,12.80,.073,.61,.125,.57,LEDGE)
		up.box(0.,10.004,-.066,5.16,.207,.44,LEDGE)
		up.box(0.,10.61,.107,2.39,.084,.184,RED)
		up.box(0.,10.08,.107,2.39,.084,.185,RED)
		if far:
			up.panel(0.,10.35,.116,2.36,.54,RED.darkened(.16))
		else:
			for i in 16: up.box((float(i)-7.5)*.146,10.367,.122,.083,.490,.093,RED)
		var spring:=13.20
		K.arch_band(up,0.,spring,.158,1.239,1.18,.174,LIGHT,far)
		K.arch_band(up,0.,spring,.073,1.397,1.30,.374,RED,far)
		K.arch_band(up,0.,spring,.193,1.757,1.63,.091,LEDGE,far)
		up.box(0.,12.93,-.58,2.76,.134,.204,DARK)
		if j%2==0: up.box(0.,13.01,-.27,2.67,.142,.21,OAK)
		var eye=F.new(f.b,center+side*1.56,angle)
		eye.disc(0.,18.20,.018,.508,LIGHT,14 if far else 24)
		eye.disc(0.,18.20,.035,.360,RED,12 if far else 21)
		eye.disc(0.,18.20,.053,.234,DARK,12 if far else 18)
	f.b.box(center+Vector3.UP*9.94,Vector3(5.54,.15,5.38),LEDGE,f.yaw)
	steep(f,center,far)
	bell(f.b,center+Vector3.UP*10.87,.75,1.76,far)
	if not far:
		for offset in [-1.03,.92]:
			bell(f.b,center+f.right*float(offset)+Vector3.UP*12.05,.268,.68,far)
	dome(f.b,center+Vector3.UP*21.43,.51,.80,.83,far,true)

static func steep(f:F,center:Vector3,far:bool):
	var stages:=[[14.69,2.59],[15.19,2.46],[16.48,1.99],[18.25,1.44],[20.00,.86],[21.36,.45]]
	for j in range(stages.size()-1):
		var low:Array=stages[j]
		var high:Array=stages[j+1]
		for s in 4:
			var a:=PI*.25+PI*.5*s-f.yaw
			var d:=a+PI*.5
			var u:=K.radial(center+Vector3.UP*float(low[0]),float(low[1])*sqrt(2.),a)
			var v:=K.radial(center+Vector3.UP*float(low[0]),float(low[1])*sqrt(2.),d)
			var w:=K.radial(center+Vector3.UP*float(high[0]),float(high[1])*sqrt(2.),d)
			var k:=K.radial(center+Vector3.UP*float(high[0]),float(high[1])*sqrt(2.),a)
			K.q(f.b,ROOF.lightened(.019*(s%2)),u,v,w,k)
			if not far:
				var L:=u.lerp(k,.51)+Vector3.UP*.017
				var R:=v.lerp(w,.51)+Vector3.UP*.017
				K.q(f.b,ROOF.darkened(.12),L,R,R-Vector3.UP*.043,L-Vector3.UP*.043)
	f.b.box(center+Vector3.UP*21.39,Vector3(1.08,.14,1.08),LEDGE,f.yaw)

static func bell(b,p:Vector3,r:float,h:float,far:bool):
	var n:=12 if far else 24
	K.turn(b,p,[[0.,r],[h*.10,r*1.02],[h*.18,r*.87],[h*.43,r*.62],[h*.77,r*.54],[h*.91,r*.39],[h,r*.15]],n,Color("4c4d42"),true)
	K.turn(b,p+Vector3.UP*h,[[0.,r*.16],[h*.08,r*.16],[h*.17,r*.10]],7,DARK)
	if not far: K.turn(b,p-Vector3.UP*h*.13,[[0.,r*.16],[h*.08,r*.16],[h*.16,r*.096]],9,DARK)

static func dome(b,p:Vector3,r:float,h:float,cap:float,far:bool,west:bool):
	var n:=10 if far else 24
	var drum_profile:=[[0.,r*1.07],[.21,r*.94],[h-.11,r*.94],[h,r*1.06]] if far else [[0.,r*1.06],[.13,r*1.08],[.22,r*.94],[h-.19,r*.94],[h-.085,r*1.02],[h,r*1.06]]
	K.turn(b,p,drum_profile,n,RED)
	if not west:
		var slots:=4 if far else 8
		for j in slots:
			var a:=TAU*(j+.5)/slots
			var toward:=Vector3(cos(a),0.,sin(a))
			var k=F.new(b,p+toward*r*.953,atan2(toward.x,toward.z))
			if far: k.panel(0.,h*.51,.031,r*.401,h*.59,LIGHT)
			else:
				niche(k,0.,h*.248,.025,r*.395,h*.57,false)
				k.panel(r*.298,h*.49,.046,.056,h*.64,LIGHT)
	var rim:=[[0.,r*1.03],[.19,r*1.15],[.27,r*1.10]] if far else [[0.,r*1.02],[.115,r*1.135],[.20,r*1.16],[.27,r*1.10]]
	K.turn(b,p+Vector3.UP*(h-.18),rim,n,LIGHT,true)
	var profile:=[]
	var bulb:=[[0.,.83],[.28,1.17],[.54,.98],[.79,.40],[1.,.095]] if far else [[0.,.83],[.13,1.11],[.31,1.18],[.50,1.02],[.67,.70],[.80,.37],[.90,.20],[1.0,.095]]
	for item in bulb:
		profile.append([float(item[0])*cap,float(item[1])*r])
	K.turn(b,p+Vector3.UP*h,profile,n,GOLD,true)
	K.crosspiece(b,p+Vector3.UP*(h+cap-.015),(1.77 if west else (1.48 if r>1. else .94)),far)
