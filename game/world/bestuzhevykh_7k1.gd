extends RefCounted
## Бестужевых, 7к1. Independent low retail building with a curved western face.
const F=preload("res://world/street_frame.gd")
const CELL=Vector2i(-5,0)
const OUTLINE=[-1209.,19.9,-1212.3,29.9,-1213.,37.,-1212.7,44.7,-1211.,49.4,-1207.6,48.7,-1187.5,20.2,-1200.3,10.2]
const CENTER=Vector2(-1202.,29.7)
const TOP=6.75
const FINISH=Color("476653")
const BELT=Color("cd6d26")
const LOWER=Color("deddd2")
const PLINTH=Color("626564")
const ROOF=Color("586061")
const GLASS=Color("69818a")
const FRAME=Color("d1d6ce")

static func matches(poly:Array)->bool:
	if poly[0]!=5. or poly[1]!=0. or poly[3].size()!=1 or int(poly[3][0])!=8 or poly[4].size()!=OUTLINE.size(): return false
	for i in OUTLINE.size():
		if absf(float(poly[4][i])-OUTLINE[i])>.045: return false
	return true

static func build(b,entry,ring:PackedVector2Array,poly:Array,region,key:String,edits:Dictionary,distant:bool)->bool:
	if not matches(poly): return false
	var base:float=region.altitude(CENTER)
	var paint:=Color(edits.get(key,FINISH.to_html(false)))
	for i in ring.size():
		var a:=ring[i]
		var d:=ring[(i+1)%ring.size()]
		var dir:=(d-a).normalized()
		var n:=Vector2(-dir.y,dir.x)
		var f=F.new(b,Vector3((a.x+d.x)*.5,base,(a.y+d.y)*.5),atan2(n.x,n.y),null)
		var bottom:float=minf(region.altitude(a),region.altitude(d))-base-.28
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
	f.panel(0.,(.78+bottom)*.5,.005,w,.78-bottom,PLINTH)
	f.panel(0.,1.91,.008,w,2.26,LOWER)
	f.panel(0.,TOP-.106,.014,w,.212,LOWER)
	if edge in [3,4,5]:
		f.panel(0.,3.67,.03,w,1.18,BELT)
		f.panel(0.,3.075,.041,w,.03,BELT.darkened(.18))
	if edge!=5: return # Dated side view only; do not guess the doors behind the bend.
	for i in 7:
		var x:=(i-3)*w*.125
		f.panel(x,5.28,.028,.83,1.05,FRAME)
		f.panel(x,5.29,.043,.68,.89,GLASS,4 if distant else 6)
		if i in [1,4,6]:
			f.panel(x,2.39,.027,w*.08,1.22,FRAME)
			f.panel(x,2.41,.048,w*.08-.13,1.04,GLASS,4 if distant else 6)
			f.panel(x,1.56,.015,w*.102,.29,paint)
		else:
			f.panel(x,2.79,.02,w*.08,.19,paint)
		if not distant:
			f.panel(x,5.29,.052,.042,.91,FRAME)
			if i in [0,2,5]:
				f.box(x-.73,4.78,.164,.53,.33,.27,LOWER.darkened(.16))
				f.panel(x-.73,4.78,.303,.35,.20,PLINTH,8.,1.,Vector2(.35,.20))
	if not distant:
		for i in range(1,13):
			f.panel(w*(i/13.-.5),3.66,.034,.022,1.11,BELT.darkened(.12))
