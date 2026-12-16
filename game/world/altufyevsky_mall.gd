extends RefCounted
## Две застеклённые части и оранжевая сторона ТЦ со стороны шоссе.
## Индексы рёбер: [i-1, i] в сохранённом контуре OSM 28079956.
const F=preload("res://world/street_frame.gd")
const CELL=Vector2i(-9,7)
const KEY="-2153.1,1872.1"
const HEAD=[-2153.1,1872.1,-2159.2,1875.8]
const RED=Color("a83239")
const SLATE=Color("52595a")
const STEEL=Color("a7aea8")
const CROWN=Color("c6b9a8")
const ORANGE=Color("ad6d49")
const STOREFRONT=Color("616e6d")
const N_GLAZING=[Color("586c70"),Color("627980"),Color("6a858a"),Color("748b8f")]
const CENTRE=Vector2(-2140.0,1917.0)
const WIDE=Vector2(-2220.0,1925.0)
const CORNER=Vector2(-2195.0,1906.0)

static func matches(p:Array)->bool:
	return float(p[0])==19. and float(p[1])==0. and p[3].size()==1 and int(p[3][0])==17 and p[4].slice(0,4)==HEAD

static func face(b,p:Vector2,q:Vector2,edge:int,ground:float,base:float,h:float,far:bool,letters=null)->bool:
	if edge<1 or edge>8:return false
	if edge==4:
		var split:=p.lerp(q,(1906.-p.y)/(q.y-p.y))
		glaze(frame(b,p,split,base,letters),p.distance_to(split),ground-base,h,true,far,edge)
		cassettes(frame(b,split,q,base,letters),split.distance_to(q),ground-base,h,far,false)
	elif edge==6:
		var split:=p.lerp(q,(1932.-p.y)/(q.y-p.y))
		cassettes(frame(b,p,split,base,letters),p.distance_to(split),ground-base,h,far,false)
		var span:=split.distance_to(q)
		glaze(frame(b,split,q,base,letters),span,ground-base,h,false,far,edge)
		pylon(frame(b,split,q,base,letters),span)
	elif edge==5:
		var f=frame(b,p,q,base,letters)
		var span:=p.distance_to(q)
		cassettes(f,span,ground-base,h,far,true)
		letter_a(f,-span*.24,10.4,.43,9.35,.5)
		sign_text(f,span)
	else:
		glaze(frame(b,p,q,base,letters),p.distance_to(q),ground-base,h,edge<=3,far,edge)
	return true

static func frame(b,p:Vector2,q:Vector2,base:float,letters=null):
	var mid:=(p+q)*.5
	var n:=Vector2(p.y-q.y,q.x-p.x).normalized()
	return F.new(b,Vector3(mid.x,base,mid.y),atan2(n.x,n.y),letters)

static func glaze(f,w:float,ground:float,h:float,north:bool,far:bool,edge:int):
	f.panel(0.,(h+ground)*.5,0.,w,h-ground,SLATE)
	f.panel(0.,.53,.020,w,1.07,CROWN.darkened(.25))
	f.panel(0.,2.48,.021,w,2.72,STOREFRONT,6 if not far else 4)
	f.box(0.,4.18,.093,w,.28,.35,SLATE)
	f.box(0.,4.43,.09,w,.13,.32,STEEL.darkened(.22))
	var cap:=15.70 if north else 16.94
	var cols:=maxi(1,roundi(w/(3.15 if far else 2.48)))
	var rows:=3 if far else 7
	var dx:=w/cols
	var dy:=(cap-4.55)/rows
	# Multiple material values keep the broad glass readable without a baked street texture.
	for row in rows:
		for col in cols:
			var x:=(col+.5)*dx-w*.5
			var color:Color=N_GLAZING[(row*3+(col+edge)*7)%4]
			if row%3==0: color=color.darkened(.13)
			f.panel(x,4.55+(row+.5)*dy,.037,maxf(.05,dx-.055),dy-.068,color,6 if not far else 4)
			if not far and row==0:
				f.panel(x,2.41,.046,maxf(.05,dx-.26),2.36,color.darkened(.26),6)
		f.panel(0.,4.55+row*dy,.057,w,.06,SLATE)
	for col in range(1,cols):
		f.panel(col*dx-w*.5,4.55+(cap-4.55)*.5,.069,.10,cap-4.55,STEEL.darkened(.19))
	f.box(0.,cap,.09,w,.27,.29,STEEL.darkened(.22))
	if north:
		f.panel(0.,(cap+h)*.5,.038,w,h-cap,CROWN)
		var ties:=maxi(1,roundi(w/3.9))
		for i in ties:
			var x:=(i+.66)*w/ties-w*.5
			f.bar(maxf(-w*.5+.03,x-.42),cap+.12,minf(w*.5-.03,x+.19),h-.30,.066,.145,SLATE)
		f.box(0.,h-.28,.13,w,.40,.42,RED)
	else:
		f.panel(0.,(cap+h)*.5,.045,w,h-cap,STEEL)
		f.box(0.,h-.31,.058,w,.27,.21,SLATE)

static func cassettes(f,w:float,ground:float,h:float,far:bool,main:bool):
	f.panel(0.,(ground+h)*.5,0.,w,h-ground,ORANGE)
	f.panel(0.,.40,.026,w,.82,SLATE)
	f.panel(0.,2.28,.036,w,3.07,STOREFRONT,6 if not far else 4)
	f.box(0.,4.12,.125,w,.23,.46,SLATE)
	var course:=2.32
	for row in 5:
		var y:=5.55+row*course
		var patch:=ORANGE.lightened(.09 if row%2==0 else .20)
		f.panel(0.,y,.04,w,1.82,patch)
		f.box(0.,y+.99,.08,w,.16,.22,STEEL)
		if not far:
			var bays:=maxi(1,roundi(w/2.9))
			for i in range(1,bays):
				f.panel((float(i)/bays-.5)*w,y,.061,.043,1.80,ORANGE.darkened(.16))
			if main and row<4:
				f.panel(w*.28,y-.22,.069,w*.24,.20,SLATE,6)
	f.box(0.,h-.38,.06,w,.20,.22,STEEL.darkened(.13))
	if not far:
		for j in 4:
			f.panel((j-1.5)*w*.246,2.11,.067,.112,3.10,STEEL.darkened(.19))

static func letter_a(f,x:float,y:float,z:float,h:float,weight:float):
	var low:=y-h*.5
	var high:=y+h*.5
	var dx:=h*.245
	f.bar(x-dx,low,x,high,z+.008,weight,RED.darkened(.21))
	f.bar(x+dx,low,x,high,z+.008,weight,RED.darkened(.21))
	f.bar(x-dx+.09,low+.16,x+.09,high,z+.013,weight*.64,RED.lightened(.12))
	f.bar(x+dx+.09,low+.16,x+.09,high,z+.013,weight*.64,RED.lightened(.12))
	f.bar(x-dx*.63,low+h*.345,x+dx*.66,low+h*.345,z+.014,weight*.56,RED)

static func pylon(f,w:float):
	var x:=-w*.5+.71
	f.box(x,7.42,.58,1.51,14.84,.96,Color("b6ae9e"))
	f.box(x,14.88,.58,1.61,.17,1.02,CROWN)
	for i in 5:
		var c:Color=[Color("c2a260"),Color("4a674e"),RED,Color("d5d1c2"),Color("98555a")][i]
		f.panel(x,12.67-i*2.13,1.085,1.22,.53,c)
		f.panel(x,12.67-i*2.13,1.091,.20,.20,CROWN)

static func sign_text(f,w:float):
	# The freestanding metal frame, rather than a label pasted on the cassette wall.
	# Only the sign projects above the unchanged 19 m building volume.
	var span:=w*1.77
	var x:=w*.54
	for i in 7:
		f.box(x+(i-3)*span*.155,18.92,1.17,.108,2.12,.15,SLATE)
	f.box(x,18.84,1.16,span,.093,.16,SLATE)
	f.box(x,19.77,1.16,span,.074,.14,STEEL.darkened(.23))
	f.word(x+.34,19.65,1.29,"АЛТУФЬЕВСКИЙ",1.78,span-1.11,RED)
