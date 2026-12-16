extends RefCounted
## Бестужевых, 14А. Long brick retail strip with actual hipped roof.
const F=preload("res://world/street_frame.gd")
const CELL=Vector2i(-3,-1)
const OUTLINE=[-509.,-4.6,-519.8,-42.1,-529.1,-39.4,-518.8,-1.9]
const CENTER=Vector2(-519.15,-22.)
const TOP=5.80
const EAVES=3.79
const FINISH=Color("b5a07f")
const ROOF=Color("77535c")
const EDGE=Color("bcbab1")
const FRAME=Color("909895")
const PLINTH=Color("76736a")
const GLASS=Color("586d74")
const FASCIA=Color("444d41")
const GREEN=Color("71904a")
const WHITE=Color("e5e8df")

static func matches(poly:Array)->bool:
	if poly[0]!=5. or poly[1]!=0. or poly[3].size()!=1 or int(poly[3][0])!=4 or poly[4].size()!=OUTLINE.size(): return false
	for i in OUTLINE.size():
		if absf(float(poly[4][i])-OUTLINE[i])>.045: return false
	return true

static func build(b,entry,ring:PackedVector2Array,poly:Array,region,key:String,edits:Dictionary,letters,distant:bool)->bool:
	if not matches(poly): return false
	var base:float=region.altitude(CENTER)
	var paint:=Color(edits.get(key,FINISH.to_html(false)))
	for i in ring.size():
		var a:=ring[i]
		var d:=ring[(i+1)%ring.size()]
		var dir:=(d-a).normalized()
		var n:=Vector2(-dir.y,dir.x)
		var f=F.new(b,Vector3((a.x+d.x)*.5,base,(a.y+d.y)*.5),atan2(n.x,n.y),null if distant else letters)
		var bottom:float=minf(region.altitude(a),region.altitude(d))-base-.26
		wall(f,a.distance_to(d),bottom,i,paint,distant)
	roof(b,ring,base)
	entry.walls.append([[ring],key,paint,TOP])
	return true

static func wall(f,w:float,bottom:float,edge:int,paint:Color,distant:bool):
	f.panel(0.,(EAVES+bottom)*.5,0.,w,EAVES-bottom,paint)
	f.panel(0.,(.35+bottom)*.5,.01,w,.35-bottom,PLINTH)
	f.box(0.,EAVES-.055,.22,w+.67,.11,.48,EDGE)
	if edge!=0: return
	if not distant:
		for y in [.73,1.06,2.96]:
			f.panel(0.,y,.011,w,.028,paint.darkened(.095))
	f.panel(.25,3.34,.033,w-.8,.64,FASCIA)
	f.panel(-5.9,3.15,.041,17.1,.075,GREEN)
	f.panel(-5.9,3.49,.041,17.1,.075,GREEN)
	for x_ in [-16.,-11.3,-7.2,-3.9,1.85,6.1,10.2,16.3]:
		var x:=float(x_)
		var ww:=2.82 if x<12. else 2.22
		f.panel(x,1.99,.019,ww+.14,1.73,FRAME)
		f.panel(x,2.02,.035,ww,1.53,GLASS,4 if distant else 6)
		if not distant:
			f.box(x,1.15,.099,ww+.27,.085,.21,FRAME)
			f.panel(x,2.02,.041,.052,1.53,FRAME)
	for x_ in [-14.,-1.2,13.4]:
		door(f,float(x_),distant)
	if not distant:
		f.word(-8.6,3.34,.054,"СУПЕРМАРКЕТ",.34,6.0,WHITE)
		f.word(-1.2,3.37,.054,"ЯРЧЕ!",.32,1.80,GREEN.lightened(.22))
		f.word(13.3,3.34,.054,"АПТЕКА",.33,2.37,WHITE)

static func door(f,x:float,distant:bool):
	f.panel(x,1.37,.019,1.54,2.6,FRAME)
	f.panel(x,1.38,.035,1.34,2.41,GLASS.darkened(.21),4 if distant else 6)
	if not distant:
		f.panel(x,2.10,.053,1.38,.058,FRAME)
		f.panel(x+.46,1.32,.059,.034,.37,WHITE)
		f.box(x,.08,.37,1.91,.16,.78,PLINTH)
		f.box(x,.029,.87,2.05,.058,.31,PLINTH.lightened(.10))

static func roof(b,ring:PackedVector2Array,base:float):
	var corners:PackedVector3Array=[]
	for i in 4:
		var a:=ring[i]
		var outward:=(a-CENTER).normalized()*.57
		corners.append(Vector3(a.x+outward.x,base+EAVES,a.y+outward.y))
	var s:=(corners[0]+corners[3])*.5
	var n:=(corners[1]+corners[2])*.5
	var axis:=(n-s).normalized()
	s+=Vector3.UP*(TOP-EAVES)+axis*4.25
	n+=Vector3.UP*(TOP-EAVES)-axis*4.25
	var a:=corners[0]
	var d:=corners[1]
	var e:=corners[2]
	var f:=corners[3]
	b.kind=Vector2(4.,0.)
	b.tint=ROOF
	b.tri(a,s,d)
	b.tri(d,s,n)
	b.tint=ROOF.darkened(.06)
	b.tri(d,n,e)
	b.tri(e,n,f)
	b.tri(f,n,s)
	b.tint=ROOF.darkened(.11)
	b.tri(f,s,a)
