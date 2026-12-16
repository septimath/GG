extends RefCounted
## Yurlovskiy 13, across from the Chermyanka park edge. A blue upper strip,
## two different bands of glazing, and a separately raised retail entrance.
const F=preload("res://world/street_frame.gd")
const CELL=Vector2i(0,0)
const RING=[149.7,257.8,172.5,251.8,158.4,198.5,135.6,204.5]
const HIGH=8.47
const MARQUEE_FACE=.73
const BLUE=Color("295c97")
const BLUE_RIB=Color("527cae")
const PALE=Color("c7cbca")
const DARK=Color("343c41")
const GLASS=Color("73898d")
const WHITE=Color("e1e0d8")
const GREEN=Color("348545")
const GREEN_FRAME=Color("448b55")
const RED=Color("b94146")
const YELLOW=Color("c4a74f")
const STEEL=Color("a2a9a9")
const BASE=Color("88857b")
const ROOF=Color("7b8386")

static func matches(p)->bool:
	if p[0]!=8 or p[1]!=0 or p[3].size()!=1 or p[3][0]!=4 or p[4].size()!=RING.size(): return false
	for i in RING.size():
		if not is_equal_approx(p[4][i],RING[i]): return false
	return true

static func replaces_label(pos:Vector2,label:String)->bool:
	return label=="Горздрав" and pos.distance_squared_to(Vector2(155.,209.2))<.0225

static func apply(b,entry:Dictionary,polys:Array,region,edits:Dictionary,distant:bool,letters)->Array:
	for p in polys:
		if not matches(p): continue
		var ring:=PackedVector2Array()
		var mid:=Vector2.ZERO
		for i in range(0,RING.size(),2):
			var v:=Vector2(RING[i],RING[i+1])
			ring.append(v)
			mid+=v
		mid/=ring.size()
		var ground:float=region.altitude(mid)
		var paint:=Color(edits.get("149.7,257.8",PALE))
		entry.walls.append([[ring],"149.7,257.8",paint,HIGH])
		for i in ring.size():
			var a:=ring[i]
			var e:=ring[(i+1)%ring.size()]
			var at:=(a+e)*.5
			var n:=Vector2(a.y-e.y,e.x-a.x).normalized()
			var f=F.new(b,Vector3(at.x,ground,at.y),atan2(n.x,n.y),letters if not distant else null)
			var w:=a.distance_to(e)
			f.panel(0.,3.52,0.,w,9.90,paint)
			f.panel(0.,.16,.018,w,.81,BASE)
			if i!=3: cornice(f,w,distant)
			match i:
				1:
					parade(f,region,w,distant)
					apron(f,region,w)
				3: rear(f,w,distant)
				2: north(f,w,distant)
				0:
					glazing(f,0.,5.46,w*.78,1.96,8,WHITE,distant)
					f.box(0.,3.76,.073,w,.46,.16,ROOF)
		b.kind=Vector2(4,0)
		b.tint=ROOF
		for i in range(0,p[5].size(),3):
			var a:=ring[p[5][i]]
			var c:=ring[p[5][i+1]]
			var d:=ring[p[5][i+2]]
			b.tri(Vector3(a.x,ground+HIGH,a.y),Vector3(c.x,ground+HIGH,c.y),Vector3(d.x,ground+HIGH,d.y))
		return polys.filter(func(other): return not matches(other))
	return polys

static func cornice(f,w:float,distant:bool):
	f.box(0.,7.61,.075,w+.08,1.73,.194,BLUE)
	f.box(0.,8.424,.091,w+.145,.084,.229,BLUE.darkened(.17))
	f.box(0.,6.79,.112,w+.155,.08,.219,BLUE_RIB.darkened(.11))
	if not distant:
		var count:=ceili(w/.205)
		for i in range(1,count):
			var x:=w*(i/float(count)-.5)
			f.panel(x,7.629,.175,.021,1.59,BLUE_RIB.darkened(.16))

static func glazing(f,x:float,y:float,w:float,h:float,count:int,trim:Color,distant:bool,bar:=.24):
	f.box(x,y,.038,w+.155,h+.117,.152,trim.darkened(.10))
	f.panel(x,y,.127,w,h,GLASS,6,0.,Vector2(w*.315,1.))
	for i in range(1,count):
		if distant and i%2==0: continue
		f.panel(x+w*(i/float(count)-.5),y,.145,.061,h,trim)
	if bar>0.: f.panel(x,y+h*bar,.153,w,.073,trim)
	f.box(x,y-h*.5,.094,w+.14,.066,.224,trim.darkened(.20))

static func parade(f,region,w:float,distant:bool):
	var start_red:float=w*.265
	var red_w:float=w*.5-start_red
	var green_w:float=w-red_w
	var green_x:float=-red_w*.5
	var red_x:float=start_red+red_w*.5
	var entrance:float=start_red+red_w*.47
	f.box(0.,3.68,.291,w+.124,.86,.67,DARK)
	f.box(green_x,3.778,MARQUEE_FACE-.098,green_w,.871,.196,GREEN)
	f.box(red_x,3.778,MARQUEE_FACE-.098,red_w,.871,.196,RED)
	f.box(red_x,1.61,.101,red_w,3.71,.222,DARK)
	if not distant:
		for i in range(1,10):
			f.panel(red_x,(-.15+i*.34),.219,red_w,.011,DARK.lightened(.20))
		for i in range(1,35):
			f.panel(w*(i/35.-.5),3.791,MARQUEE_FACE+.006,.016,.80,GREEN.darkened(.28) if w*(i/35.-.5)<start_red else RED.darkened(.18))
	# Upper curtain wall and the solid silver return panel beside the blue
	# soffit. Frosted rectangles signal glazing with display backing without
	# reproducing posters, product photos or interiors.
	var upper:float=w*.865
	glazing(f,-w*.064,5.40,upper,2.55,29,WHITE,distant,.208)
	for j in [1,3,6,9]:
		var x:float=upper*(j/11.-.5)-w*.064
		f.panel(x,5.05,.140,upper*.073,1.32,PALE.darkened(.09))
	f.box(w*.438,5.41,.048,w*.119,2.58,.16,PALE)
	# Main shops have visually continuous lower panels; the recessed
	# entrances are legible within, not a second repeated housing row.
	glazing(f,green_x,1.63,green_w-.56,2.97,25,GREEN_FRAME,distant,.19)
	for rel in [-.26,.16]:
		var x:float=green_x+green_w*rel
		f.box(x,1.429,.161,1.91,2.66,.158,GREEN_FRAME)
		f.panel(x,1.47,.246,1.71,2.53,GLASS.darkened(.21),6)
		f.panel(x,1.478,.259,.061,2.47,GREEN_FRAME)
		f.panel(x,1.49,.263,1.54,.072,WHITE)
	if not distant:
		for j in range(1,23):
			var x:float=green_x+green_w*(j/23.-.5)
			f.bar(x-.19,.37,x+.091,.68,.163,.031,WHITE.darkened(.27))
			f.bar(x+.064,.37,x+.345,.68,.164,.026,WHITE.darkened(.27))
	var clinic_x:float=green_x-green_w*.302
	var pyx:float=green_x+green_w*.19
	f.word(clinic_x,3.815,MARQUEE_FACE+.014,"ГОРЗДРАВ",.274,4.21,WHITE)
	f.disc(pyx-2.67,3.822,MARQUEE_FACE+.011,.266,WHITE,22)
	f.disc(pyx-2.67,3.822,MARQUEE_FACE+.021,.229,RED,20)
	f.word(pyx-2.67,3.848,MARQUEE_FACE+.036,"5",.329,.35,WHITE)
	f.word(pyx+.04,3.828,MARQUEE_FACE+.014,"Пятёрочка",.345,4.54,WHITE)
	for i in 3:
		f.disc(red_x-3.10+i*.262,3.825,MARQUEE_FACE+.020,.113,[RED.lightened(.22),YELLOW,GREEN.lightened(.14)][i],14)
	f.word(red_x+.33,3.838,MARQUEE_FACE+.020,"СВЕТОФОР",.443,5.47,WHITE)
	landing(f,region,entrance,distant)
	f.plate(start_red+.71,3.49,MARQUEE_FACE+.024,"13","ЮРЛОВСКИЙ ПРОЕЗД")

static func landing(f,region,x:float,distant:bool):
	var foot:Vector3=f.at(x,0.,4.01)
	var base_y:float=region.altitude(Vector2(foot.x,foot.z))-f.origin.y
	var h:=.836
	# Yellow-edged steps lead to the raised entrance, ending at the public
	# pavement. The two narrow sloping rails are guides, not a ramp.
	f.box(x+.56,base_y+.16,1.25,7.32,1.31,2.63,BASE)
	f.box(x+.56,base_y+h,1.25,7.39,.079,2.65,BASE.lightened(.16))
	for j in 6:
		var y:=h-j*.135
		f.box(x,base_y+y*.5-.12,2.699+j*.251,3.28,y+.23,.257,BASE)
		f.box(x,base_y+y+.012,2.823+j*.251,3.23,.048,.024,YELLOW)
	if not distant:
		for s in [1.19,1.62]:
			f.tube(Vector3(x+s,base_y+h+.06,2.538),Vector3(x+s,base_y+.073,4.074),.04,STEEL)
		for s in [-3.18,4.41]:
			f.box(x+s,base_y+.64,1.35,.14,1.3,2.54,BASE)
	f.box(x,base_y+h+1.21,.14,2.29,2.43,.31,WHITE.darkened(.19))
	f.panel(x,base_y+h+1.15,.304,2.15,2.18,GLASS.darkened(.38),6)
	f.panel(x,base_y+h+1.12,.319,.064,2.13,WHITE)
	f.panel(x,base_y+h+2.26,.322,2.15,.26,RED)
	f.word(x,base_y+h+2.30,.330,"СВЕТОФОР",.134,1.97,WHITE)

static func rear(f,w:float,distant:bool):
	# The 2022 courtyard photograph shows differing upper and lower long
	# bands, not a mirrored storefront. Technical bays remain approximate.
	f.box(0.,7.92,.070,w+.092,1.09,.191,ROOF.lightened(.17))
	f.box(0.,8.432,.093,w+.131,.072,.222,ROOF)
	for side in [-1,1]:
		glazing(f,float(side)*w*.247,5.30,w*.446,1.44,12,STEEL,distant,0.)
	glazing(f,-w*.041,2.57,w*.856,.78,21,ROOF,distant,0.)
	f.box(w*.39,1.05,.091,1.41,2.18,.18,ROOF.darkened(.29))

static func north(f,w:float,distant:bool):
	f.box(0.,1.81,.056,w,4.42,.157,DARK)
	f.box(0.,5.44,.051,w,2.48,.148,PALE)
	if not distant:
		for j in range(1,9): f.panel(0.,j*.439,.152,w,.014,DARK.lightened(.21))

static func apron(f,region,w:float):
	var a:Vector3=f.at(-w*.5,0.,.06)
	var b:Vector3=f.at(w*.5,0.,.06)
	var c:Vector3=f.at(w*.5,0.,4.72)
	var d:Vector3=f.at(-w*.5,0.,4.72)
	a.y=region.altitude(Vector2(a.x,a.z))+.044
	b.y=region.altitude(Vector2(b.x,b.z))+.044
	c.y=region.altitude(Vector2(c.x,c.z))+.044
	d.y=region.altitude(Vector2(d.x,d.z))+.044
	f.b.kind=Vector2(10,0)
	f.b.tint=BASE.lightened(.12)
	f.b.quad(a,b,c,d,Vector3.UP,Vector2.ZERO,Vector2(w,4.66))
