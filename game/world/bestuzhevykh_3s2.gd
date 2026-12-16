extends RefCounted
## Yandex 3с2; OSM way 94433464 retains the historic number 5.
const F=preload("res://world/street_frame.gd")
const CELL=Vector2i(-6,0)
const OUTLINE=[-1394.9,55.7,-1411.3,62.1,-1407.3,73.5,-1390.6,67.1]
const CENTER=Vector2(-1401.025,64.6)
const TOP=5.
const FINISH=Color("bec3be")
const TOP_BAND=Color("859298")
const PLINTH=Color("585a56")
const DOOR=Color("403e3b")
const ROOF=Color("64676a")

static func matches(poly:Array)->bool:
	if poly[0]!=TOP or poly[1]!=0. or poly[3].size()!=1 or int(poly[3][0])!=4 or poly[4].size()!=OUTLINE.size(): return false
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
		var bottom:float=minf(region.altitude(a),region.altitude(d))-base-.30
		wall(f,a.distance_to(d),bottom,i,paint,distant)
	b.kind=Vector2(4.,0.)
	b.tint=ROOF
	for j in range(0,poly[5].size(),3):
		var a:=ring[int(poly[5][j])]
		var d:=ring[int(poly[5][j+1])]
		var e:=ring[int(poly[5][j+2])]
		b.tri(Vector3(a.x,base+TOP,a.y),Vector3(d.x,base+TOP,d.y),Vector3(e.x,base+TOP,e.y))
	entry.walls.append([[ring],key,paint,TOP])
	return true

static func wall(f,w:float,bottom:float,edge:int,paint:Color,distant:bool):
	f.panel(0.,(TOP+bottom)*.5,0.,w,TOP-bottom,paint)
	f.panel(0.,(.36+bottom)*.5,.008,w,.36-bottom,PLINTH)
	f.panel(0.,TOP-.077,.024,w,.154,ROOF)
	if edge!=2: return
	f.panel(0.,4.25,.011,w,1.35,TOP_BAND,4 if distant else 8,3.,Vector2(w,1.35))
	f.panel(0.,3.55,.018,w,.09,paint.darkened(.12))
	var x:=w*.225
	f.panel(x,1.93,.016,3.76,3.28,PLINTH.darkened(.41))
	f.panel(x,1.92,.032,3.48,3.06,DOOR)
	if distant: return
	f.panel(x,1.93,.042,.035,3.07,PLINTH.lightened(.18))
	f.panel(x,3.57,.030,3.94,.062,paint.lightened(.10))
	f.disc(x-.74,4.11,.036,.303,paint.lightened(.06),14)
	f.disc(x-.74,4.11,.044,.25,DOOR.darkened(.45),14)
	f.panel(-w*.32,3.31,.036,1.6,.33,Color("41637f"))
	f.word(-w*.32,3.31,.045,"3С2",.15,.47,Color("e1e8e4"))
	for j in [-.448,-.139,.122,.382]:
		f.panel(w*j,2.03,.014,.019,3.03,paint.darkened(.095))
