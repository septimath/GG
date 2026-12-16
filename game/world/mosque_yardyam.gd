extends RefCounted
## Surveyed north entrance and rectangular minaret pair, not the round Inam tower.
const F=preload("res://world/street_frame.gd")
const Kit=preload("res://world/church_nikola.gd")
const CELL=Vector2i(-7,5)
const HEAD=[-1739.7,1505.9,-1739.7,1492.8]
const VIEW=Vector2(-1726.1,1424.0)
const PORTAL_VIEW=Vector2(-1687.2,1443.1)
const LOOK=Vector2(-1692.70,1476.37)
const MINARETS=[Vector2(-1701.0,1477.1),Vector2(-1684.81,1479.59)]
const HEIGHT=41.5
const BRICK=Color("b77456")
const BORDER=Color("a85b48")
const MASONRY=Color("8b5141")
const STONE=Color("76665e")
const GLASS=Color("3f5057")
const LEAD=Color("515951")
const BRASS=Color("b39a66")
const KEY="yardyam-north"

static func matches(p)->bool:
	return p[0]==5. and p[1]==0. and p[3].size()==1 and int(p[3][0])==20 and p[4].slice(0,4)==HEAD

static func apply(b,polys:Array,region,far:bool,letters)->void:
	var found:=polys.filter(matches)
	if found.size()!=1: return
	# Building outlines and the shared standard extrusion remain untouched.
	var o:Vector3=region.point(LOOK)
	portal(b,o,far,letters)
	for xy in MINARETS:
		minaret(b,Vector3(xy.x,o.y,xy.y),far)
	var west:Vector3=region.point(Vector2(-1710.2,1473.87))
	connector(b,west,far,letters)

static func portal(b,o:Vector3,far:bool,letters):
	var f=F.new(b,o,PI,null if far else letters)
	f.panel(0,4.51,.13,24.0,9.08,BRICK,8,1,Vector2(24.,9.08))
	f.box(0,.32,.17,24.,.637,.46,STONE)
	f.box(0,8.83,.32,24.13,.25,.61,BORDER)
	f.box(0,9.23,.25,24.19,.44,.55,BRICK)
	f.box(0,9.46,.25,24.31,.102,.70,LEAD)
	for x in [-12.00,12.00]:
		f.box(x,4.54,-4.12,.36,9.17,8.78,BRICK)
		f.box(x,9.24,-4.18,.48,.33,8.84,BORDER)
		f.box(x,9.43,-4.18,.66,.10,9.00,LEAD)
		for z in [-6.33,-3.30]:
			var a:float=PI*.5 if x<0. else -PI*.5
			var wing=F.new(b,f.at(x,0,z),a)
			pointed(wing,0.,1.50,.241,1.36,5.23,GLASS,far,.135)
	# Roof cap to the shared old structure, only within the surveyed frontage.
	b.box(o+Vector3(0.,9.435,4.25),Vector3(24.13,.17,8.67),LEAD)
	f.box(0,4.45,.31,7.20,8.90,.43,BRICK)
	pointed(f,0.,.50,.588,6.23,10.15,BORDER,far,.16)
	pointed(f,0.,.78,.612,5.79,9.70,MASONRY,far,.133)
	pointed(f,0.,.91,.667,5.11,9.14,BRICK,far,.157)
	pointed(f,0.,1.0,.700,4.20,8.52,BORDER,far,.138)
	pointed(f,0.,1.06,.728,3.77,8.23,BRICK,far,.145)
	pointed(f,0.,.46,.755,2.37,3.49,GLASS,far,.145)
	f.panel(0.,1.46,.788,.080,2.05,BORDER)
	for x in [-4.92,4.92,-8.66,8.66]:
		if absf(x)>8.: continue
		pointed(f,x,1.07,.227,1.36,5.32,GLASS,far,.124)
		f.panel(x,3.64,.258,.063,5.05,BORDER)
		f.panel(x,3.62,.258,1.20,.063,BORDER)
	f.box(0,.34,.89,4.07,.22,1.55,STONE)
	if not far:
		for i in 4: f.box(0,.041*(i+1),1.92-.30*i,4.01,.083*(i+1),.334,STONE.lightened(.1))
		var frame_size:=2.43
		f.panel(0.,6.68,.824,frame_size,.77,Color("5f635c"))
		f.word(0.,6.68,.856,"ЯРДЯМ",.317,1.97,Color("e1d6bf"))
	# The small ornamental cupola photographed above the portal,
	# not the official diameter of the mosque's main dome.
	var p:=o+Vector3(0.,9.10,3.13)
	Kit.turn(b,p,[[0.,3.63],[.17,3.69],[.30,3.55],[3.32,3.52],[3.42,3.69]],8,BRICK)
	for i in 8:
		var t:float=(i+.5)*TAU/8.
		var d:=Vector3(cos(t),0.,sin(t))
		var face=F.new(b,p+d*3.305,atan2(d.x,d.z))
		face.panel(0.,1.68,.018,.675,1.83,GLASS)
		face.panel(0.,1.58,.045,.052,1.64,BORDER)
	cupola(b,p+Vector3.UP*3.44,3.75,4.28,far)
	for x in [-5.80,5.80]:
		var cap:=f.at(x,9.02,-1.78)
		Kit.turn(b,cap,[[0.,1.09],[.19,1.11],[.80,1.04]],10,BRICK)
		cupola(b,cap+Vector3.UP*.80,1.105,1.40,far)

static func pointed(f:F,x:float,y:float,z:float,w:float,h:float,c:Color,far:bool,rise:float):
	var neck:=h*(1.-rise)
	f.panel(x,y+neck*.5,z,w,neck,c,8 if c==BRICK or c==BORDER or c==MASONRY else 4,1,Vector2(w,neck))
	var base:=f.at(x,y+neck,z)
	var n:=4 if far else 8
	f.b.kind=Vector2(4,0)
	f.b.tint=c
	for side in [-1.,1.]:
		for j in n:
			var a:=float(j)/n
			var d:=float(j+1)/n
			var p0:=f.at(x+side*w*.5*(1.-pow(a,1.55)),y+neck+a*h*rise,z)
			var p1:=f.at(x+side*w*.5*(1.-pow(d,1.55)),y+neck+d*h*rise,z)
			if side>0.: f.b.tri(base,p1,p0)
			else: f.b.tri(base,p0,p1)

static func connector(b,o:Vector3,far:bool,letters):
	var f=F.new(b,o,PI,null if far else letters)
	f.panel(0,3.52,.115,10.3,7.10,BRICK,8,1,Vector2(10.3,7.10))
	f.panel(0,2.08,.149,9.82,2.42,GLASS,6)
	f.panel(0,5.18,.151,9.82,2.40,GLASS.lightened(.115),6)
	f.box(0,6.86,.19,10.32,.22,.45,BORDER)
	for x in [-4.78,-3.59,-2.40,-1.21,0.,1.21,2.40,3.59,4.78]:
		for y in [2.08,5.18]:
			f.box(x,y,.190,.095,2.39,.095,MASONRY)
	f.panel(0.,6.65,.297,2.51,.61,DARK_BLUE)
	if not far: f.word(0.,6.63,.32,"МЕЧЕТЬ ЯРДЯМ",.23,2.25,Color("f0ddd0"))
	for j in (6 if far else 12):
		var n:=6 if far else 12
		var a:=float(j)*PI/n
		var d:=float(j+1)*PI/n
		var p0:=f.at(cos(a)*1.72,2.96+sin(a)*.91,.17)
		var p1:=f.at(cos(d)*1.72,2.96+sin(d)*.91,.17)
		Kit.q(b,MASONRY,p1,p0,p0+f.normal*2.47,p1+f.normal*2.47)
	for x in [-1.69,1.69]: f.box(x,1.5,2.59,.094,2.91,.094,MASONRY)
const DARK_BLUE=Color("344352")

static func cupola(b,p:Vector3,r:float,h:float,far:bool):
	var profile:=[]
	for row in [[0.,1.],[.20,1.01],[.42,.98],[.59,.82],[.73,.57],[.85,.33],[.94,.142],[1.,.02]]:
		profile.append([row[0]*h,row[1]*r])
	Kit.turn(b,p,profile,14 if far else 28,LEAD,true)
	crescent(b,p+Vector3.UP*h,.60 if r>2.0 else .265,far)

static func tower_wall(b,p:Vector3,bottom:float,top:float,width:float):
	for a in [0.,PI*.5,PI,-PI*.5]:
		var d:=Vector3(sin(a),0.,cos(a))
		var f=F.new(b,p+d*width*.5,a)
		f.panel(0.,(top+bottom)*.5,0.,width,top-bottom,BRICK,8,1,Vector2(width,top-bottom))
		for x in [-width*.38,width*.38]:
			f.box(x,(top+bottom)*.5,.031,.115,top-bottom,.121,BORDER)

static func minaret(b,p:Vector3,far:bool):
	tower_wall(b,p,-.27,10.84,5.68)
	tower_wall(b,p,10.96,19.32,4.31)
	tower_wall(b,p,19.52,31.33,3.31)
	tower_wall(b,p,32.41,35.22,3.09)
	for mh in [[10.86,5.87],[11.0,4.55],[19.36,4.44],[19.54,3.52],[35.15,3.19]]:
		b.box(p+Vector3.UP*float(mh[0]),Vector3(mh[1],.158,mh[1]),BORDER)
	var balcony:=[]
	for v in [[-2.67,-1.72],[-1.72,-2.67],[1.72,-2.67],[2.67,-1.72],[2.67,1.72],[1.72,2.67],[-1.72,2.67],[-2.67,1.72]]:
		balcony.append(Vector2(v[0],v[1]))
	for i in balcony.size():
		var a:Vector2=balcony[i]
		var d:Vector2=balcony[(i+1)%balcony.size()]
		var q:=p+Vector3(a.x,31.32,a.y)
		var s:=p+Vector3(d.x,31.32,d.y)
		var u:=Vector3.UP*1.11
		if (d-a).length()>1.9:
			var f=F.new(b,(q+s)*.5,atan2(a.y-d.y,d.x-a.x))
			f.box(0.,1.015,.012,q.distance_to(s),.18,.115,LEAD)
		Kit.q(b,BORDER,q,s,s+u,q+u,8,1,Vector2(q.distance_to(s),1.11))
		b.kind=Vector2(4,0)
		b.tint=MASONRY
		b.tri(p+Vector3.UP*31.32,s,q)
		b.tri(p+Vector3.UP*32.43,q+u,s+u)
		if not far:
			var m:=q.lerp(s,.5)+Vector3.UP*.16
			b.box(m,Vector3(.26,.33,.25),STONE)
	var roof_base:=35.10
	var top:=39.94
	var k:=1.98
	var roof:=[Vector2(-k,-k),Vector2(k,-k),Vector2(k,k),Vector2(-k,k)]
	for i in 4:
		var a:Vector2=roof[i]
		var d:Vector2=roof[(i+1)%4]
		var q:=p+Vector3(a.x,roof_base,a.y)
		var s:=p+Vector3(d.x,roof_base,d.y)
		b.kind=Vector2(4,0)
		b.tint=LEAD.lightened(.045 if i%2==0 else .0)
		b.tri(q,s,p+Vector3.UP*top)
		if not far:
			for j in range(1,8):
				var v:=float(j)/9.
				var u:=p+Vector3.UP*top
				var r:=q.lerp(u,v)
				var t:=s.lerp(u,v)
				Kit.q(b,LEAD.darkened(.16),r+Vector3.UP*.016,t+Vector3.UP*.016,t,r)
	b.box(p+Vector3.UP*35.09,Vector3(k*2.05,.26,k*2.05),LEAD)
	crescent(b,p+Vector3.UP*(HEIGHT-1.62),.59,far)

static func crescent(b,p:Vector3,r:float,far:bool):
	Kit.turn(b,p,[[0.,.092],[r*.22,.107],[r*.31,.14],[r*.54,.105],[r*.67,.073]],7,BRASS,true)
	var n:=9 if far else 17
	for axis in [0.,PI*.5]:
		var f=F.new(b,p,axis)
		for j in n:
			var a:=.83+4.63*j/n
			var d:=.83+4.63*(j+1)/n
			var gap:=r*.42+.38*r*absf(j-(n-1)*.5)/(n-1)
			var gap1:=r*.42+.38*r*absf(j+1-(n-1)*.5)/(n-1)
			var q:=f.at(cos(a)*r,r*1.66+sin(a)*r,0.)
			var s:=f.at(cos(d)*r,r*1.66+sin(d)*r,0.)
			var q1:=f.at(cos(a)*(r-gap)+r*.30,r*1.66+sin(a)*(r-gap),0.)
			var s1:=f.at(cos(d)*(r-gap1)+r*.30,r*1.66+sin(d)*(r-gap1),0.)
			Kit.q(b,BRASS,q,s,s1,q1)
			Kit.q(b,BRASS,q1,s1,s,q)
