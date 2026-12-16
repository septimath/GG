extends RefCounted
## Бестужевых, вл2Б: actual one-storey grocer, not adjoining киоск or вл2Г.
const F=preload("res://world/street_frame.gd")
const Solids=preload("res://world/street_solids.gd")
const CELL=Vector2i(-6,1)
const OUTLINE=[-1465.3,272.9,-1475.7,267.5,-1482.7,280.6,-1473.,286.6]
const CENTER=Vector2(-1474.2,276.9)
const TOP=4.18
const FINISH=Color("c8a185")
const FASCIA=Color("aab3b5")
const PLINTH=Color("777c77")
const STONE=Color("858981")
const WHITE=Color("d4d8d2")
const GLASS=Color("5d7179")
const ROOF=Color("5b6064")

static func matches(poly:Array)->bool:
	if poly[0]!=4. or poly[1]!=0. or poly[3].size()!=1 or int(poly[3][0])!=4 or poly[4].size()!=OUTLINE.size(): return false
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
		if i==1:
			for x in [-5.72,.50,4.98]:
				var p:Vector3=f.at(x,0.,1.27)
				var foot:float=region.altitude(Vector2(p.x,p.z))-base
				if distant:
					f.box(x,(3.37+foot)*.5,1.27,.14,3.37-foot,.14,FASCIA)
				else:
					f.tube(Vector3(x,foot,1.27),Vector3(x,3.39,1.27),.070,FASCIA)
				if entry.has("solids"): Solids.put(entry.solids,Vector2(p.x,p.z),.115)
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
	f.panel(0.,(.79+bottom)*.5,.01,w,.79-bottom,PLINTH,4 if distant else 8,0.,Vector2(w,.79-bottom))
	var depth:=1.54 if edge==1 else .34
	f.box(0.,TOP-.405,depth*.45,w+.19,.81,depth,FASCIA)
	f.panel(0.,TOP-.04,depth*.953,w+.15,.08,ROOF)
	if edge==1:
		for x_ in [-5.27,-3.12,-.16,2.78,4.56]:
			var x:=float(x_)
			window(f,x,1.73,distant)
		door(f,1.65,distant)
		door(f,6.0,distant)
		if not distant: f.word(-.50,TOP-.393,depth*.957,"ПРОДУКТЫ",.43,3.68,Color("824f4b"))
	elif edge==0:
		f.panel(2.27,2.055,.023,4.73,2.46,FASCIA.darkened(.13))
		if not distant: f.panel(2.27,2.05,.031,.041,2.41,STONE)
		window(f,-2.28,1.79,distant)
	elif edge==2:
		for x in [-3.74,-1.79,.16]: window(f,x,1.84,distant)
		if not distant:
			f.box(3.45,2.59,.155,1.15,.77,.31,FASCIA.darkened(.061))
			for y in [2.40,2.76]:
				f.disc(3.42,y,.318,.146,STONE.darkened(.30),10)
				f.panel(3.42,y,.327,.27,.025,FASCIA)
	if not distant and edge<3:
		for col in [-w*.46,w*.44]:
			for j in 9:
				f.panel(col+.06*(j%2),.92+j*.251,.019,.197+.079*(j%2),.112,STONE)

static func window(f,x:float,w:float,distant:bool):
	f.panel(x,2.05,.027,w+.12,2.34,WHITE)
	f.panel(x,2.06,.044,w,2.17,GLASS,4 if distant else 6)
	if not distant:
		f.panel(x,2.71,.052,w,.047,WHITE)
		f.panel(x,1.64,.055,w-.13,1.17,GLASS.lightened(.12))
		f.box(x,.88,.078,w+.16,.087,.14,WHITE)

static func door(f,x:float,distant:bool):
	f.panel(x,1.49,.078,1.26,2.79,WHITE)
	f.panel(x,1.58,.089,1.08,2.25,GLASS.darkened(.22),4 if distant else 6)
	if not distant:
		f.panel(x,1.13,.099,1.08,.048,WHITE)
		f.panel(x,2.14,.099,1.08,.061,WHITE)
		f.panel(x+.41,1.37,.103,.034,.321,FASCIA)
