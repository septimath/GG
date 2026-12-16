extends RefCounted
## Бестужевых, вл11А. Compact one-storey pharmacy/grocer; retain the original L plan.
const F=preload("res://world/street_frame.gd")
const CELL=Vector2i(-5,-1)
const OUTLINE=[-1107.1,-23.7,-1101.7,-9.6,-1072.3,-21.,-1080.6,-43.8,-1090.,-40.1,-1087.,-31.4]
const CENTER=Vector2(-1090.,-22.45)
const TOP=4.65
const FINISH=Color("a8aaa5")
const FASCIA=Color("9f3538")
const GREEN=Color("42835c")
const PLINTH=Color("535959")
const ROOF=Color("626465")
const METAL=Color("b0b7b2")
const GLASS=Color("526771")
const WHITE=Color("eeeae0")

static func matches(poly:Array)->bool:
	if poly[0]!=4. or poly[1]!=0. or poly[3].size()!=1 or int(poly[3][0])!=6 or poly[4].size()!=OUTLINE.size(): return false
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
	f.panel(0.,(TOP+bottom)*.5,0.,w,TOP-bottom,paint,4 if distant else 8,3.,Vector2(w,TOP-bottom))
	f.panel(0.,(.52+bottom)*.5,.005,w,.52-bottom,PLINTH)
	f.panel(0.,TOP-.45,.021,w,.90,FASCIA)
	f.panel(0.,TOP-.92,.032,w,.07,PLINTH)
	if edge==0:
		var x:=w*.327
		f.panel(x,1.899,.032,w*.34,3.704,GREEN)
		door(f,x,2.88,GREEN.darkened(.18),distant)
		f.panel(0.,1.65,.031,3.28,3.20,paint.darkened(.09))
		door(f,0.,2.48,METAL,distant)
		var l:=-w*.331
		f.panel(l,1.88,.025,2.28,2.47,PLINTH.darkened(.28))
		f.panel(l+.22,3.1,.033,1.16,.52,GLASS,4 if distant else 6)
		if not distant:
			f.box(l,3.34,.54,2.47,.107,1.25,PLINTH.darkened(.24))
			f.word(0.,TOP-.47,.038,"АПТЕКА",.34,2.22,WHITE)
			badge(f,x,TOP-.45)
	elif edge==1:
		f.panel(0.,2.16,.018,w-.24,3.17,PLINTH.darkened(.24))
		var spacing:=(w-.32)/14.
		for j in 14:
			var x:=(j-6.5)*spacing
			f.panel(x,2.16,.034,spacing-.075,3.04,GLASS,4 if distant else 6)
			if not distant:
				f.panel(x,1.74,.045,spacing-.16,2.12,GLASS.lightened(.15+float(j%3)*.032))
				f.panel(x,2.81,.057,spacing-.062,.055,METAL)
				f.panel(x-spacing*.5,2.16,.052,.060,3.11,METAL)
		if not distant:
			badge(f,w*.10,TOP-.45)
			f.word(w*.215,TOP-.47,.043,"ПЯТЁРОЧКА",.32,w*.18,WHITE)
			f.box(0.,.58,.084,w-.12,.086,.21,METAL)
	if not distant and edge in [0,1]:
		var count:=roundi(w/1.7)
		for i in range(1,count): f.panel(w*(float(i)/count-.5),TOP-.45,.024,.022,.87,FASCIA.darkened(.14))

static func door(f,x:float,w:float,c:Color,distant:bool):
	f.panel(x,1.375,.039,w,2.61,c)
	f.panel(x,1.56,.057,w-.16,2.08,GLASS.darkened(.19),4 if distant else 6)
	if distant: return
	f.panel(x,1.42,.072,.068,2.36,c)
	f.panel(x,2.10,.072,w-.10,.086,c)
	f.panel(x,1.10,.074,w-.11,.054,c)
	for shift in [-.16,.16]:
		f.panel(x+shift,1.20,.078,.029,.36,METAL)

static func badge(f,x:float,y:float):
	f.disc(x,y,.049,.294,WHITE,16)
	f.disc(x,y,.056,.244,FASCIA,16)
	f.word(x,y-.02,.062,"5",.38,.27,WHITE)
	f.bar(x+.04,y+.23,x+.23,y+.29,.065,.050,GREEN.lightened(.16))
