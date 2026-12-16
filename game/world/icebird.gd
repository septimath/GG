extends RefCounted
## ЛЦ «Синяя птица», Бестужевых 9Б. Energy annex seen on Esri, not in OSM shell.
const F=preload("res://world/street_frame.gd")
const CELL=Vector2i(-5,-1)
const OUTLINE=[-1266.9,-93.,-1273.3,-86.3,-1267.3,-81.,-1263.6,-74.3,-1239.5,-84.,-1212.,-93.7,-1255.9,-197.6,-1286.,-183.5,-1318.2,-158.]
const CENTER=Vector2(-1263.,-127.)
const TOWER=Vector2(-1248.,-80.5)
const TOP=11.20
const TOWER_TOP=14.85
const FINISH=Color("c4c8c0")
const BRICK=Color("88534a")
const BLUE=Color("4d798e")
const RED=Color("994c43")
const GLASS=Color("55707b")
const SLATE=Color("545b5d")
const IVORY=Color("d1d6d2")

static func matches(poly:Array)->bool:
	if poly[0]!=5. or poly[1]!=0. or poly[3].size()!=1 or int(poly[3][0])!=9 or poly[4].size()!=OUTLINE.size(): return false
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
	b.tint=SLATE
	for j in range(0,poly[5].size(),3):
		var a:=ring[int(poly[5][j])]
		var d:=ring[int(poly[5][j+1])]
		var e:=ring[int(poly[5][j+2])]
		b.tri(Vector3(a.x,base+TOP,a.y),Vector3(d.x,base+TOP,d.y),Vector3(e.x,base+TOP,e.y))
	var annex:=tower(b,region.altitude(TOWER),distant)
	# Get the independent structure checked first in the small overlapping part.
	entry.walls.append([[annex],key+":annex",IVORY,TOWER_TOP])
	entry.walls.append([[ring],key,paint,TOP])
	return true

static func wall(f,w:float,bottom:float,edge:int,paint:Color,distant:bool):
	f.panel(0.,(TOP+bottom)*.5,0.,w,TOP-bottom,paint)
	f.panel(0.,(3.75+bottom)*.5,.012,w,3.75-bottom,BRICK,4 if distant else 8,0.,Vector2(w,3.75-bottom))
	f.panel(0.,(.63+bottom)*.5,.019,w,.63-bottom,SLATE)
	f.panel(0.,TOP-.105,.020,w,.21,SLATE)
	if edge in [5,7,8]:
		f.panel(0.,5.72,.013,w-.8,1.77,GLASS.darkened(.13),4 if distant else 6)
		if not distant:
			var count:=roundi(w/2.10)
			for i in range(count+1):
				f.panel(w*(float(i)/count-.5)*.985,5.72,.025,.073,1.78,BLUE.darkened(.14))
			f.panel(0.,5.69,.029,w-.8,.064,BLUE.darkened(.17))
	if edge!=4: return
	# Dated entrance photos show a red framed glass low block under a long blue slab.
	f.panel(0.,2.47,.026,w*.92,3.79,RED)
	f.panel(0.,2.47,.044,w*.90,3.56,GLASS,4 if distant else 6)
	var depth:=3.40
	f.box(0.,4.77,depth*.44,w*.96,1.21,depth,BLUE)
	if distant: return
	f.word(1.0,4.78,depth*.94+.09,"ЛЕДОВЫЙ ЦЕНТР",.32,5.7,IVORY)
	for i in 15:
		f.panel((i-7)*w*.064,2.47,.060,.095,3.60,RED)
	for y in [1.45,2.59,3.66]:
		f.panel(0.,y,.065,w*.90,.084,RED)
	for x in [-w*.397,w*.404]:
		f.tube(Vector3(x,.32,depth*.89),Vector3(x,4.62,depth*.89),.189,RED)
		f.box(x,.33,depth*.89,.69,.66,.69,SLATE)
	f.box(1.0,.125,.72,3.76,.25,1.45,SLATE)
	f.box(1.0,.043,1.58,4.03,.086,.44,SLATE.lightened(.13))
	f.panel(1.0,1.45,.085,2.62,2.44,RED)
	f.panel(1.0,1.5,.099,2.39,2.19,GLASS.darkened(.18),6)
	f.panel(1.0,1.49,.107,.093,2.21,RED)
	f.panel(1.0,1.25,.108,2.4,.059,RED)

static func radial(i:int,n:int,r:float,datum:float)->Vector3:
	var a:=TAU*(float(i)+.5)/float(n)
	return Vector3(TOWER.x+cos(a)*r,datum,TOWER.y+sin(a)*r*.97)

static func tower(b,base:float,distant:bool)->PackedVector2Array:
	var segments:=14
	var ring:PackedVector2Array=[]
	for i in segments:
		var p:=radial(i,segments,11.82,base-.35)
		var q:=radial(i+1,segments,11.82,base-.35)
		var a:=radial(i,segments,14.95,base+2.92)
		var d:=radial(i+1,segments,14.95,base+2.92)
		var e:=radial(i+1,segments,9.85,base+TOWER_TOP)
		var f:=radial(i,segments,9.85,base+TOWER_TOP)
		ring.append(Vector2(p.x,p.z))
		var normal:=(a-tower_point(base+2.92)).normalized()
		var roof_normal:=(f-a).cross(d-a).normalized()
		b.kind=Vector2(4.,0.)
		b.tint=BRICK.darkened(.12)
		b.quad(p,q,q+Vector3.UP*3.27,p+Vector3.UP*3.27,normal)
		b.tint=IVORY.lightened(float(i%3)*.022)
		b.quad(a,d,e,f,roof_normal)
		b.tint=BLUE
		b.quad(a.lerp(d,.04).lerp(a,.003)+normal*.035,a.lerp(d,.30)+normal*.035,f.lerp(e,.058)+normal*.035,f+normal*.035,roof_normal)
		b.tint=SLATE
		b.tri(f,e,tower_point(base+TOWER_TOP))
		if not distant and i%2==0:
			var col:=radial(i,segments,12.05,base+1.47)
			b.box(col,Vector3(.48,2.94,.48),FINISH)
	for j in [-2.7,2.8]:
		b.box(tower_point(base+TOWER_TOP+.35)+Vector3(j,0.,-1.2),Vector3(2.45,.7,3.1),SLATE.lightened(.22))
	return ring

static func tower_point(y:float)->Vector3:
	return Vector3(TOWER.x,y,TOWER.y)
