extends RefCounted
## Metal paired shelter documented on the courtyard north of 20A.
const F=preload("res://world/street_frame.gd")
const CELL:=Vector2i(-4,3)
const KEY="-808.9,844.8"
const RING=[-808.9,844.8,-804.6,847.5,-800.5,839.8,-804.9,837.4]
const EAVE:=2.23
const RIDGE:=2.56
const GREEN=Color("455b4c")
const GRAY=Color("75807e")
const CREST=Color("4e6e5c")
const FRAME=Color("4b5553")

static func matches(p:Array)->bool:
	if p[0]!=4. or p[1]!=0. or p[3].size()!=1 or p[3][0]!=4 or p[4].size()!=RING.size():return false
	for i in RING.size():
		if absf(float(p[4][i])-RING[i])>.045:return false
	return true

static func build(b,entry,ring:PackedVector2Array,p:Array,region,key:String,edits:Dictionary,far:bool)->bool:
	if key!=KEY or not matches(p):return false
	var base:float=region.altitude((ring[0]+ring[2])*.5)
	var green:=Color(edits.get(KEY,GREEN.to_html(false)))
	for i in 4:
		var a:=ring[i]
		var d:=ring[(i+1)%4]
		var n:=Vector2(a.y-d.y,d.x-a.x).normalized()
		var q:=(a+d)*.5
		var f:=F.new(b,Vector3(q.x,base,q.y),atan2(n.x,n.y))
		var w:=a.distance_to(d)
		var lo:float=minf(region.altitude(a),region.altitude(d))-base-.18
		var wall:=GRAY if i==2 else green
		f.panel(0.,(EAVE+lo)*.5,0.,w,EAVE-lo,wall)
		f.panel(0.,(.12+lo)*.5,.017,w,.12-lo,FRAME)
		f.box(0.,EAVE-.021,.049,w+.075,.052,.121,FRAME)
		if i==3:
			f.panel(-w*.278,(EAVE+lo)*.5,.016,w*.444,EAVE-lo,GRAY.darkened(.15))
			f.panel(-w*.061,1.09,.023,.051,2.14,FRAME)
		if i==2:
			f.panel(0.,1.095,.025,w-.55,2.12,FRAME)
			f.panel(0.,1.081,.043,w-.69,2.04,GRAY)
			f.panel(0.,1.081,.059,.043,2.04,FRAME)
			if not far:
				f.box(.094,1.086,.069,.052,.16,.05,FRAME)
				f.panel(.63,1.93,.062,.22,.11,GRAY.lightened(.23))
		if not far and i in [2,3]:
			for j in range(1,ceili(w/.80)):
				var x:float=(float(j)/ceili(w/.80)-.5)*w
				f.panel(x,1.211,.019,.019,1.96,wall.darkened(.13))
	for i in 2:
		var t0:=float(i)*.5
		var t1:=float(i+1)*.5
		var a:=ring[3].lerp(ring[0],t0)
		var d:=ring[3].lerp(ring[0],t1)
		var c:=ring[2].lerp(ring[1],t0)
		var e:=ring[2].lerp(ring[1],t1)
		roof(b,a,d,c,e,base,i)
	entry.walls.append([[ring],key,green,RIDGE])
	return true

static func roof(b,a:Vector2,d:Vector2,c:Vector2,e:Vector2,base:float,i:int):
	var m:=a.lerp(c,.45)
	var n:=d.lerp(e,.45)
	var av:=Vector3(a.x,base+EAVE,a.y)
	var dv:=Vector3(d.x,base+EAVE,d.y)
	var cv:=Vector3(c.x,base+EAVE,c.y)
	var ev:=Vector3(e.x,base+EAVE,e.y)
	var mv:=Vector3(m.x,base+RIDGE-.055*i,m.y)
	var nv:=Vector3(n.x,base+RIDGE-.055*i,n.y)
	b.kind=Vector2(4,0)
	b.tint=CREST
	b.quad(av,dv,nv,mv,(dv-av).cross(mv-av).normalized())
	b.tint=CREST.darkened(.19)
	b.quad(mv,nv,ev,cv,(nv-mv).cross(cv-mv).normalized())
	b.tint=FRAME
	b.tri(av,mv,cv)
	b.tri(dv,ev,nv)
