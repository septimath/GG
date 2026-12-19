extends RefCounted
## The independently mapped №10, not the green hall opposite at №7.
const Forecourt=preload("res://world/yakushkina_forecourt.gd")
const F=preload("res://world/street_frame.gd")
const CELL=Vector2i(-2,4)
const RING=[-448.7,1058.6,-433.3,1031.8,-469.8,1011.0,-485.3,1037.8]
const KEY="-448.7,1058.6"
const H=4.
const SILVER=Color("aeb2af")
const BASE=Color("7d8688")
const GREEN=Color("368548")
const GREEN_DARK=Color("397746")
const WHITE=Color("e3e8dc")
const GLAZING=Color("65757a")
const METAL=Color("818789")
const RECESS=Color("656e69")
const RED=Color("aa403d")
const ROOF=Color("69706d")
const NOSING=Color("b5a05e")

static func matches(p)->bool:
	if p[0]!=H or p[1]!=0 or p[3].size()!=1 or p[3][0]!=4 or p[4].size()!=RING.size():return false
	for i in RING.size():
		if not is_equal_approx(p[4][i],RING[i]):return false
	return true

static func build(b,entry:Dictionary,ring:PackedVector2Array,p,region,key:String,edits:Dictionary,letters,distant:bool)->bool:
	if key!=KEY or not matches(p):return false
	var ground:float=region.altitude(Vector2(-459.275,1034.8))
	var finish:=Color(edits.get(key,SILVER))
	entry.walls.append([[ring],key,finish,H])
	Forecourt.new(b,region,ring,distant).build(ring[3].distance_to(ring[0]))
	for i in 4:
		var a:=ring[i]
		var d:=ring[(i+1)%4]
		var m:=(a+d)*.5
		var n:=Vector2(a.y-d.y,d.x-a.x).normalized()
		var f=F.new(b,Vector3(m.x,ground,m.y),atan2(n.x,n.y),letters)
		var w:=a.distance_to(d)
		var low:float=minf(ground,minf(region.altitude(a),region.altitude(d)))-ground-.36
		var paint:=finish if i==2 or i==3 else finish.darkened(.10)
		f.panel(0.,(H+low)*.5,.0,w,H-low,paint)
		f.panel(0.,(.21+low)*.5,.019,w,.21-low,BASE)
		f.box(0.,H-.389,.056,w+.11,.728,.17,GREEN if i in [2,3] else GREEN_DARK)
		f.box(0.,H-.037,.024,w+.12,.093,.193,GREEN_DARK)
		if not distant:
			var cols:=maxi(2,roundi(w/1.50))
			for j in range(1,cols):
				var x:=(float(j)/cols-.5)*w
				f.panel(x,1.684,.012,.020,2.99,paint.darkened(.14))
				f.panel(x,3.627,.146,.024,.70,GREEN_DARK.darkened(.16))
			for y in [.96,2.18,3.16]:
				f.panel(0.,float(y),.013,w-.06,.021,paint.darkened(.13))
		match i:
			2: public(f,w,distant,region)
			3:
				f.panel(-w*.092,1.587,.039,3.01,3.13,paint.lightened(.075))
				f.panel(-w*.092,1.60,.049,2.72,3.02,paint.lightened(.108))
				if not distant:f.panel(-w*.160,1.318,.060,.039,.27,METAL)
				for x in [w*.32,w*.416]:
					f.panel(float(x),1.99,.049,.75,1.41,BASE)
					f.panel(float(x),1.99,.058,.62,1.29,GLAZING.darkened(.30),6)
			1:
				# Older courtyard panorama confirms sparse narrow glazing, not store labels.
				for x in [-w*.29,w*.104,w*.373]:
					f.panel(float(x),1.95,.040,.83,1.42,BASE)
					f.panel(float(x),1.95,.049,.72,1.30,GLAZING.darkened(.29),6)
	var ix=p[5]
	b.kind=Vector2(4,0)
	b.tint=ROOF
	for k in range(0,ix.size(),3):
		var a:=ring[ix[k]]
		var d:=ring[ix[k+1]]
		var e:=ring[ix[k+2]]
		b.tri(Vector3(a.x,ground+H,a.y),Vector3(d.x,ground+H,d.y),Vector3(e.x,ground+H,e.y))
	return true

static func public(f,w:float,distant:bool,region):
	var x:=w*.255
	var entry_w:=5.35
	# Centre of this sloped footprint is 0.64 m above the west doorway.
	# Keep the surveyed roof fixed but place steps, sill and rail feet at
	# local grade. Stretch the jambs/door lights upward to the old head.
	var toe:Vector3=f.at(x,0.,1.69)
	var grade:float=region.altitude(Vector2(toe.x,toe.z))-f.origin.y
	f.panel(x,1.696+grade*.5,.050,entry_w,3.121-grade,RECESS)
	f.panel(x,1.550+grade*.5,.067,entry_w-.62,2.752-grade,GLAZING.darkened(.15),6)
	f.box(x,3.574,.781,entry_w+.58,.813,1.62,GREEN)
	f.box(x,3.148,.772,entry_w+.34,.106,1.58,METAL)
	for side in [-1.,1.]:
		var x0:float=x+side*(entry_w*.50-.045)
		f.box(x0,1.72+grade*.5,.77,.232,2.87-grade,1.56,WHITE)
	for at_ in [-.345,-.096,.148,.356]:
		f.panel(x+float(at_)*(entry_w-.62),1.556+grade*.5,.084,.085,2.75-grade,METAL)
	f.panel(x,2.508,.092,entry_w-.62,.073,METAL)
	if not distant:
		for i in 14:
			var x0:=x-entry_w*.423+float(i)*.307
			f.bar(x0,.58+grade,x0+.293,.91+grade,.092,.074,WHITE)
		for of_ in [-.21,.155]:
			f.panel(x+float(of_),1.369+grade,.110,.061,.31,WHITE)
	var nor:=x-entry_w*.372
	var sign_front:=1.608
	brand(f,nor,3.591,sign_front,.315,distant)
	f.word(x+.36,3.6,sign_front+.021,"Пятёрочка",.394,3.72,WHITE)
	brand(f,-w*.456,3.608,.156,.247,distant)
	var rx:=-w*.156
	f.panel(rx,1.462,.062,3.3,2.72,GLAZING.darkened(.19),6)
	f.panel(rx,1.462,.077,.078,2.74,METAL)
	f.panel(rx,2.243,.091,3.32,.078,METAL)
	f.word(rx,3.605,.166,"ГОРЗДРАВ",.326,3.8,WHITE)
	for x_ in [-w*.428,-w*.313,w*.444]:
		var win_x:=float(x_)
		f.panel(win_x,1.631,.043,2.63,2.29,METAL)
		f.panel(win_x,1.631,.055,2.50,2.15,GLAZING,6)
		if not distant:f.panel(win_x,1.632,.072,.062,2.17,METAL)
	var stair_frame=F.new(f.b,f.origin+Vector3.UP*grade,f.yaw)
	steps(stair_frame,x,entry_w,distant)

static func brand(f,x:float,y:float,z:float,r:float,distant:bool):
	f.disc(x,y,z,r,WHITE,13 if distant else 22)
	f.disc(x,y,z+.013,r*.86,RED,13 if distant else 22)
	f.word(x,y+.027,z+.024,"5",r*1.27,r*1.48,WHITE)

static func steps(f,x:float,w:float,distant:bool):
	f.box(x,.229,.49,w+.25,.464,1.00,BASE)
	for row in 3:
		var h:=.116*(3.-float(row))
		var z:=1.13+float(row)*.24
		f.box(x,h*.5,z,w+.25,h,.260,BASE.lightened(.14))
		f.box(x,h-.007,z+.105,w+.255,.027,.045,NOSING)
	if distant:return
	for side in [-1.,1.]:
		var x0:float=x+side*(w*.50+.044)
		f.tube(Vector3(x0,.473,.47),Vector3(x0,1.318,.47),.027,METAL)
		f.tube(Vector3(x0,.232,1.315),Vector3(x0,1.087,1.315),.027,METAL)
		f.tube(Vector3(x0,.04,1.79),Vector3(x0,.894,1.79),.027,METAL)
		f.tube(Vector3(x0,1.318,.436),Vector3(x0,1.289,.952),.031,METAL)
		f.tube(Vector3(x0,1.289,.952),Vector3(x0,.894,1.819),.031,METAL)
