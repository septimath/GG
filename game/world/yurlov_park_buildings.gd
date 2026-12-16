extends RefCounted
## The red small hall and the detached 10с1 service box are separate sites.
const F=preload("res://world/street_frame.gd")
const HALL=[372.5,264.1,378.2,214.6,357.1,211.9,351.4,261.8]
const SERVICE=[241.5,12.5,240.8,2.8,227.4,4.1,228.4,13.9]
const HALL_KEY="372.5,264.1"
const SERVICE_KEY="241.5,12.5"
const EAVES=4.43
const CREST=7.92
const RED=Color("a34136")
const INSET=Color("84382f")
const DARK=Color("494a49")
const ROOF=Color("656561")
const FRAME=Color("424c4d")
const GLASS=Color("4b5758")
const UPPER=Color("666b69")
const LOWER=Color("a8a69a")
const COPING=Color("a2a5a0")
const WHITE=Color("e1e3db")

static func matches(p,ring:Array,h:float)->bool:
	if p[0]!=h or p[1]!=0 or p[3].size()!=1 or p[3][0]!=4 or p[4].size()!=ring.size():return false
	for i in ring.size():
		if not is_equal_approx(p[4][i],ring[i]):return false
	return true

static func draw_hall(b,e:Dictionary,ring:PackedVector2Array,p,region,key:String,edits:Dictionary,letters,distant:bool)->bool:
	if key!=HALL_KEY or not matches(p,HALL,8.):return false
	var centre:=(ring[0]+ring[1]+ring[2]+ring[3])*.25
	var base:float=region.altitude(centre)
	var red:=Color(edits.get(key,RED))
	e.walls.append([[ring],key,red,CREST])
	for i in range(4):
		var a:=ring[i]
		var d:=ring[(i+1)%4]
		var m:=(a+d)*.5
		var n:=Vector2(a.y-d.y,d.x-a.x).normalized()
		var f=F.new(b,Vector3(m.x,base,m.y),atan2(n.x,n.y),letters)
		var w:=d.distance_to(a)
		var low:float=minf(region.altitude(a),minf(base,region.altitude(d)))-base-.33
		f.panel(0.,(EAVES+low)*.5,0.,w,EAVES-low,red)
		f.panel(0.,(.18+low)*.5,.026,w,.18-low,DARK.darkened(.2))
		var end:bool=i==1 or i==3
		if end:
			gable(f,w,red)
		else:
			f.box(0.,EAVES-.032,.013,w+.06,.157,.30,DARK)
		corrugation(f,w,red,end,distant)
		if i==3:south(f,w,distant)
	roof(b,ring,base)
	return true

static func gable(f,w:float,red:Color):
	var l:Vector3=f.at(-w*.5,EAVES,.001)
	var r:Vector3=f.at(w*.5,EAVES,.001)
	var peak:Vector3=f.at(0.,CREST,.001)
	f.b.kind=Vector2(4,0)
	f.b.tint=red
	f.b.quad(r,l,peak,peak,f.normal)
	f.bar(-w*.5,EAVES,0.,CREST,.031,.184,DARK)
	f.bar(0.,CREST,w*.5,EAVES,.031,.184,DARK)

static func corrugation(f,w:float,red:Color,end:bool,distant:bool):
	var count:=maxi(2,roundi(w/(.53 if distant else .181)))
	var ink:=red.lerp(INSET,.69)
	for i in range(1,count):
		var x:=(float(i)/count-.5)*w
		var top:=EAVES+(CREST-EAVES)*(1.-absf(x*2./w)) if end else EAVES
		f.panel(x,(top+.21)*.5,.016,.033 if distant else .040,top-.22,ink)
		if not distant and i%3==0:
			f.panel(x-.054,(top+.2)*.5,.017,.031,top-.23,red.lightened(.064))

static func south(f,w:float,distant:bool):
	for x_ in [-.095,.071]:
		var x:float=w*x_
		f.box(x,1.69,.048,1.49,2.75,.104,DARK)
		f.panel(x,1.69,.108,1.30,2.55,GLASS.darkened(.19),6)
		if not distant:
			f.panel(x,1.17,.117,1.29,.071,FRAME)
	var door:=w*.258
	f.panel(door,1.343,.081,1.47,2.69,DARK)
	f.panel(door,1.35,.093,1.28,2.48,GLASS.darkened(.25),6)
	f.panel(door,1.35,.107,.056,2.49,FRAME)
	if not distant:
		f.panel(door-.24,1.06,.115,.041,.28,WHITE.darkened(.2))
		f.box(door,.03,.198,1.73,.061,.44,DARK)
	var a:=w*.345
	var d:=w*.467
	var front:=.067
	var low:=.43
	var edge_left:=EAVES+(CREST-EAVES)*(1.-a*2./w)-.44
	var edge_right:=EAVES+(CREST-EAVES)*(1.-d*2./w)-.38
	f.b.kind=Vector2(6,0)
	f.b.tint=GLASS.darkened(.24)
	f.b.quad(f.at(d,low,front),f.at(a,low,front),f.at(a,edge_left,front),f.at(d,edge_right,front),f.normal)
	f.bar(d,low,a,low,front+.014,.095,FRAME)
	f.bar(a,low,a,edge_left,front+.014,.098,FRAME)
	f.bar(d,low,d,edge_right,front+.014,.098,FRAME)
	f.bar(a,edge_left,d,edge_right,front+.014,.104,FRAME)
	f.bar((a+d)*.5,low,(a+d)*.5,(edge_left+edge_right)*.5,front+.013,.070,FRAME)
	for r in [1.55,2.62]:
		f.bar(a,r,d,r,front+.014,.072,FRAME)
	f.word(-w*.283,3.53,.041,"Я У З А",.71,w*.23,WHITE)
	f.word(-w*.258,2.66,.041,"ХОККЕЙ",.73,w*.27,WHITE)

static func roof(b,ring:PackedVector2Array,base:float):
	var corners:=PackedVector3Array()
	var centre:=(ring[0]+ring[1]+ring[2]+ring[3])*.25
	for i in 4:
		var edge:Vector2=ring[i]+(ring[i]-centre).normalized()*.37
		corners.append(Vector3(edge.x,base+EAVES,edge.y))
	var south:=(corners[3]+corners[0])*.5+Vector3.UP*(CREST-EAVES)
	var north:=(corners[2]+corners[1])*.5+Vector3.UP*(CREST-EAVES)
	b.kind=Vector2(4,0)
	b.tint=ROOF
	var east_n:=(corners[1]-corners[0]).cross(south-corners[0]).normalized()
	b.quad(corners[0],corners[1],north,south,east_n if east_n.y>0. else -east_n)
	b.tint=ROOF.darkened(.11)
	var west_n:=(corners[2]-north).cross(south-north).normalized()
	b.quad(north,corners[2],corners[3],south,west_n if west_n.y>0. else -west_n)
	b.tint=DARK
	b.quad(Vector3(south.x,base+CREST-.09,south.z),south,north,Vector3(north.x,base+CREST-.09,north.z),Vector3.LEFT)

static func service_front(b,p:Vector2,q:Vector2,base:float,bottom:float,h:float,distant:bool):
	var m:=(p+q)*.5
	var n:=Vector2(p.y-q.y,q.x-p.x).normalized()
	var w:=p.distance_to(q)
	var f=F.new(b,Vector3(m.x,base,m.y),atan2(n.x,n.y))
	var low:=bottom-base
	f.panel(0.,(h+low)*.5,0.,w,h-low,LOWER)
	f.panel(0.,(h+1.82)*.5,.018,w,h-1.82,UPPER)
	f.box(0.,h-.069,.047,w+.11,.138,.189,COPING)
	f.panel(0.,.105,.024,w,.25,LOWER.darkened(.15))
	f.panel(w*.432,2.069,.032,.39,.47,Color("a6babc"))
	f.panel(w*.432,2.069,.045,.27,.35,WHITE)
	if distant:return
	for x in [-.292,-.072,.151,.323]:
		f.panel(w*x,1.015,.023,.026,1.63,LOWER.darkened(.11))
		f.panel(w*x,2.972,.030,.036,1.83,UPPER.darkened(.12))
	f.panel(0.,3.547,.031,w,.033,UPPER.darkened(.11))
