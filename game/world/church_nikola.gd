extends RefCounted
## St Nicholas at Khachaturyana 6s2. Distinct from the Panteleimon chapel.
const F=preload("res://world/street_frame.gd")
const CELL=Vector2i(-8,6)
const CENTER=Vector2(-1847.48,1563.73)
const HEAD=[-1839.5,1555.1,-1855.3,1555.1]
const VIEW=Vector2(-1844.6,1542.0)
const EAST_VIEW=Vector2(-1825.4,1573.7)
const ENTRY_LOOK=Vector2(-1845.5,1555.4)
const EAST_LOOK=Vector2(-1846.0,1564.5)
const BRICK=Color("b9674d")
const MOULD=Color("a65745")
const STONE=Color("873e38")
const METAL=Color("485259")
const SHADE=Color("5d3933")
const GLASS=Color("333f46")
const BRASS=Color("9d8557")
const KEY="church-nikola-khachaturyana"

static func matches(p)->bool:
	return p[0]==5. and p[1]==0. and p[3].size()==1 and int(p[3][0])==4 and p[4].slice(0,4)==HEAD

static func apply(b,entry:Dictionary,polys:Array,region,distant:bool)->Array:
	var found:=polys.filter(matches)
	if found.size()!=1: return polys
	var p=found[0]
	var origin:Vector3=region.point(CENTER)
	draw(b,origin,distant)
	var ring:=PackedVector2Array()
	for i in range(0,p[4].size(),2): ring.append(Vector2(p[4][i],p[4][i+1]))
	entry.walls.append([[ring],KEY,BRICK,p[0]])
	return polys.filter(func(other):return other!=p)

static func draw(b,o:Vector3,far:bool):
	var nave:=o+Vector3(1.60,0.,0.)
	b.box(nave+Vector3(0.,-.10,0.),Vector3(12.83,1.23,16.90),STONE)
	for side in [-1.,1.]:
		var f=F.new(b,nave+Vector3(0.,0.,side*8.35),PI if side<0. else 0.)
		f.panel(0.,3.4,0.,12.80,6.80,BRICK,8,1,Vector2(12.8,6.8))
		f.panel(0.,.28,.022,12.80,.56,STONE)
		vault_front(f,0.,2.81,6.79,2.75,5.95,far)
		for x in [-4.39,4.39]: vault_front(f,x,1.63,5.51,1.59,4.90,far)
		portal(f,far)
		for x in [-4.38,4.38]:
			arch_patch(f,x,1.80,.087,.35,2.78,GLASS,far)
			f.box(x,1.78,.115,.48,.072,.15,METAL)
	for side in [-1.,1.]:
		var f=F.new(b,nave+Vector3(side*6.39,0.,0.),side*PI*.5)
		f.panel(0.,3.40,0.,16.70,6.8,BRICK,8,1,Vector2(16.7,6.8))
		f.panel(0.,.28,.023,16.70,.56,STONE)
		for x in [-5.33,0.,5.33]:
			vault_front(f,x,2.42 if x==0. else 1.99,6.79 if x==0. else 5.48,2.24 if x==0. else 1.76,3.2,far)
			if side<0. and x!=0.: arch_patch(f,x,1.73,.087,.48,2.86,GLASS,far)
	# Four lower round drums surround the central drum, all with blue-gray
	# hemispherical roofs, never the gilded onion domes of the other church.
	b.box(nave+Vector3(0.,8.37,0.),Vector3(5.48,3.27,5.48),BRICK)
	b.box(nave+Vector3(0.,10.017,0.),Vector3(5.58,.138,5.58),METAL)
	drum(b,nave+Vector3(0.,10.08,0.),2.54,4.44,2.46,far)
	for x in [-4.03,4.03]:
		for z in [-5.25,5.25]:
			drum(b,nave+Vector3(x,6.90,z),1.52,2.83,1.46,far)
	for z in [-5.34,0.,5.34]:
		apse(b,nave+Vector3(6.06,0.,z),2.16 if z==0. else 1.61,5.60 if z==0. else 4.58,far)
	belfry(b,o+Vector3(-5.76,0.,-.19),far)

static func arch_patch(f:F,x:float,y:float,z:float,w:float,h:float,c:Color,far:bool):
	var radius:=w*.5
	var neck:=h-radius
	f.panel(x,y+neck*.5,z,w,neck,c)
	var mid:Vector3=f.at(x,y+neck,z)
	f.b.kind=Vector2(4,0)
	f.b.tint=c
	var n:=6 if far else 12
	for j in n:
		var a:=float(j)*PI/n
		var d:=float(j+1)*PI/n
		f.b.tri(mid,f.at(x+radius*cos(d),y+neck+radius*sin(d),z),f.at(x+radius*cos(a),y+neck+radius*sin(a),z))

static func arch_band(f:F,x:float,y:float,z:float,r:float,h:float,thick:float,c:Color,far:bool):
	var n:=8 if far else 18
	for j in n:
		var a:=float(j)*PI/n
		var d:=float(j+1)*PI/n
		q(f.b,c,
			f.at(x+r*cos(a),y+h*sin(a),z),f.at(x+r*cos(d),y+h*sin(d),z),
			f.at(x+(r+thick)*cos(d),y+(h+thick)*sin(d),z),f.at(x+(r+thick)*cos(a),y+(h+thick)*sin(a),z))

static func vault_front(f:F,x:float,r:float,y:float,h:float,depth:float,far:bool):
	var n:=9 if far else 18
	for j in n:
		var a:=float(j)*PI/n
		var d:=float(j+1)*PI/n
		var u:=f.at(x+r*cos(a),y+h*sin(a),.026)
		var v:=f.at(x+r*cos(d),y+h*sin(d),.026)
		q(f.b,BRICK,f.at(x+r*cos(a),y,.026),f.at(x+r*cos(d),y,.026),v,u,8,1,Vector2(u.distance_to(v),h))
		var metal:=METAL.lightened(.031 if j%2==0 else .0)
		var top_u:=u+Vector3.UP*.10
		var top_v:=v+Vector3.UP*.10
		q(f.b,metal,top_u,top_v,top_v-f.normal*depth,top_u-f.normal*depth)
		if not far:
			var edge:=f.right*(-sin(a)*.015)+Vector3.UP*(cos(a)*.015)
			var seam:=top_u+Vector3.UP*.019
			q(f.b,METAL.darkened(.15),seam+edge,seam-edge,seam-edge-f.normal*depth,seam+edge-f.normal*depth)
	for k in (1 if far else 3):
		var rr:=r-.134*float(k+1)
		var hh:=h-.135*float(k+1)
		arch_band(f,x,y,.070+(.031*k),rr,hh,.103,MOULD.lightened(.055*k),far)
		for side in [-1.,1.]:
			f.box(x+side*rr,y*.50,.069+(.03*k),.107,y,.127,MOULD.lightened(.055*k))

static func portal(f:F,far:bool):
	# Cross-shaped upper opening above the small arched double doors.
	f.panel(0.,5.93,.147,.26,2.49,SHADE)
	f.panel(0.,5.93,.181,.167,2.37,GLASS)
	f.panel(0.,6.24,.145,1.43,.26,SHADE)
	f.panel(0.,6.24,.185,1.33,.14,GLASS)
	arch_patch(f,0.,.54,.162,1.72,3.39,SHADE,far)
	arch_patch(f,0.,.58,.194,1.46,3.16,GLASS,far)
	arch_band(f,0.,2.91,.20,.88,.83,.15,MOULD,far)
	for x in [-.75,0.,.75]:
		f.box(x,1.70,.228,.049,2.26,.047,BRASS)
	for y in [.65,1.21,2.50,2.83]:
		f.box(0.,y,.233,1.52,.061,.045,BRASS)
	var count:=6 if far else 12
	for j in count:
		var a:=float(j)*PI/count
		var d:=float(j+1)*PI/count
		q(f.b,METAL,f.at(cos(d)*1.04,2.84+sin(d)*.99,.12),
			f.at(cos(a)*1.04,2.84+sin(a)*.99,.12),
			f.at(cos(a)*1.04,2.84+sin(a)*.99,1.06),
			f.at(cos(d)*1.04,2.84+sin(d)*.99,1.06))
	for j in 4:
		f.box(0.,.071*(j+1),1.65-.30*j,2.91,.142*(j+1),.32,STONE.lightened(.105))
	if far: return
	for side in [-1.,1.]:
		var x:float=side*1.40
		for j in 7:
			var z:=.48+j*.195
			var y:=1.25-j*.063
			f.tube(Vector3(x,y,z),Vector3(x,y-.72,z),.013,BRASS)
		f.tube(Vector3(x,1.25,.48),Vector3(x,.872,1.65),.032,BRASS)

static func q(b,c:Color,a:Vector3,d:Vector3,e:Vector3,v:Vector3,kind:=4,style:=0,uv:=Vector2.ONE):
	b.kind=Vector2(kind,style)
	b.tint=c
	b.quad(a,d,e,v,(e-a).cross(d-a).normalized(),Vector2.ZERO,uv)

static func radial(o:Vector3,r:float,t:float)->Vector3:
	return o+Vector3(cos(t)*r,0.,sin(t)*r)

static func turn(b,o:Vector3,profile:Array,n:int,c:Color,metal:=false,half:=false):
	var lim:=PI if half else TAU
	var start:=-PI*.5 if half else 0.
	for j in range(profile.size()-1):
		var t0:=Vector2(profile[j][0],profile[j][1])
		var t1:=Vector2(profile[j+1][0],profile[j+1][1])
		var lo:=o+Vector3.UP*t0.x
		var hi:=o+Vector3.UP*t1.x
		for i in n:
			var a:=start+lim*float(i)/n
			var d:=start+lim*float(i+1)/n
			var tint:=c.lightened(.032 if (i+j*2)%5==1 else .0)
			q(b,tint,radial(lo,t0.y,a),radial(lo,t0.y,d),radial(hi,t1.y,d),radial(hi,t1.y,a),
				4 if metal else 8,0 if metal else 1,Vector2(t0.y*lim/n,maxf(.078,t1.x-t0.x)))
			if metal and n>=24 and j>0:
				var g:=Vector3(cos(a),0.,sin(a))
				var p0:=lo+g*(t0.y+.012)
				var p1:=hi+g*(t1.y+.012)
				var v:=Vector3(-g.z,0.,g.x)*.013
				q(b,c.darkened(.16),p0-v,p0+v,p1+v,p1-v)

static func cap_profile(y:float,r:float,h:float,count:int)->Array:
	var out:=[]
	for j in count+1:
		var a:=PI*.5*float(j)/count
		out.append([y+h*sin(a),maxf(.012,r*cos(a))])
	return out

static func drum(b,p:Vector3,r:float,h:float,cap:float,far:bool):
	var n:=14 if far else 28
	turn(b,p,[[0.,r+.085],[.22,r+.085],[.33,r],[h-.26,r],[h-.10,r+.09],[h+.03,r+.11]],n,BRICK)
	var slots:=5 if far else 8
	for j in slots:
		var a:=TAU*(j+.5)/slots
		var d:=Vector3(cos(a),0.,sin(a))
		var f=F.new(b,p+d*(r+.019),atan2(d.x,d.z))
		arch_patch(f,0.,.55,.025,.41 if r<2. else .57,h-1.11,SHADE,far)
		if j%3!=1: arch_patch(f,0.,.61,.060,.27 if r<2. else .41,h-1.27,GLASS,far)
		if not far: f.box(0.,.58,.07,.52 if r<2. else .70,.060,.148,MOULD)
	if not far:
		for j in (32 if r>2. else 25):
			var a:=float(j)*TAU/(32 if r>2. else 25)
			b.box(radial(p+Vector3.UP*(h-.26),r+.014,a),Vector3(.138,.179,.13),MOULD,-a+PI*.5)
	turn(b,p,cap_profile(h+.034,r+.14,cap,5 if far else 9),n,METAL,true)
	crosspiece(b,p+Vector3.UP*(h+cap+.07),.98 if r<2. else 1.45,far)

static func apse(b,p:Vector3,r:float,h:float,far:bool):
	var n:=9 if far else 16
	turn(b,p,[[0.,r],[.52,r],[.58,r-.018],[h-.13,r-.018],[h,r+.085]],n,BRICK,false,true)
	turn(b,p,[[0.,r+.021],[.54,r+.019]],n,STONE,false,true)
	turn(b,p,cap_profile(h+.017,r+.09,r*.66,5 if far else 8),n,METAL,true,true)
	for a in [-.58,.54] if r>2. else [.0]:
		var d:=Vector3(cos(a),0.,sin(a))
		var f=F.new(b,p+d*(r+.023),atan2(d.x,d.z))
		arch_patch(f,0.,1.30,.025,.42,2.94,SHADE,far)
		arch_patch(f,0.,1.37,.055,.29,2.72,GLASS,far)

static func crosspiece(b,p:Vector3,h:float,far:bool):
	b.box(p+Vector3.UP*.201,Vector3(.14,.39,.14),BRASS)
	for angle in [0.,PI*.5] if far else [0.]:
		b.box(p+Vector3.UP*(h*.66+.14),Vector3(.081,h*.95,.083),BRASS,angle)
		b.box(p+Vector3.UP*(h*.74),Vector3(h*.60,.078,.078),BRASS,angle)
		if not far:
			var f=F.new(b,p,angle)
			f.bar(-h*.17,h*.42,h*.17,h*.37,.018,.044,BRASS)
			f.disc(0.,h*.74,.050,.089,BRASS,10)

static func belfry(b,p:Vector3,far:bool):
	var w:=4.35
	b.box(p+Vector3.UP*3.51,Vector3(w,7.02,w),BRICK)
	b.box(p+Vector3.UP*.285,Vector3(w+.13,.57,w+.13),STONE)
	b.box(p+Vector3.UP*7.00,Vector3(w+.17,.205,w+.17),MOULD)
	var n:=7 if far else 15
	for a in [0.,PI*.5,PI,-PI*.5]:
		var d:=Vector3(sin(a),0.,cos(a))
		var f=F.new(b,p+d*(w*.5),a)
		f.panel(0.,3.60,.023,w,6.34,BRICK,8,1,Vector2(w,6.34))
		arch_patch(f,0.,3.812,.058,.365,1.39,GLASS,far)
		f.panel(0.,10.61,.024,w,.43,BRICK,8,1,Vector2(w,.43))
		for j in n:
			var t:=PI*j/n
			var u:=PI*(j+1)/n
			var v:=f.at(cos(t)*1.60,9.22+sin(t)*1.19,.053)
			var c:=f.at(cos(u)*1.60,9.22+sin(u)*1.19,.053)
			q(b,BRICK,v,c,Vector3(c.x,f.origin.y+10.42,c.z),Vector3(v.x,f.origin.y+10.42,v.z),8,1,Vector2(v.distance_to(c),1.1))
		for side in [-1.,1.]:
			f.box(side*1.89,9.84,-.024,.53,1.26,.39,BRICK)
			if far: f.box(side*1.87,8.15,-.132,.39,2.22,.37,BRICK)
			else: f.tube(Vector3(side*1.87,7.11,-.13),Vector3(side*1.87,9.22,-.13),.166,MOULD)
		f.box(0.,7.86,.012,3.21,.052,.055,BRASS)
		for j in (5 if far else 13):
			var x:=.238*(j-(6. if not far else 2.))*(1. if not far else 2.8)
			f.box(x,7.46,.014,.041,.81,.046,BRASS)
		var left:Vector3=f.at(-w*.5-.19,10.93,.16)
		var right:Vector3=f.at(w*.5+.19,10.93,.16)
		b.kind=Vector2(4,0)
		b.tint=METAL
		b.tri(left,p+Vector3.UP*14.91,right)
		if not far:
			f.box(0.,10.94,.144,w+.29,.105,.30,METAL.darkened(.13))
	# The bell is under the open arcade, not a decal behind the opening.
	var bell:=p+Vector3.UP*8.35
	turn(b,bell,[[0.,.43],[.10,.40],[.18,.28],[.52,.228],[.58,.16]],9 if far else 15,BRASS,true)
	crosspiece(b,p+Vector3.UP*14.89,1.08,far)
