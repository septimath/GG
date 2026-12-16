extends RefCounted
## Limit overrides to the two east-facing walls visible in the 2022 panorama.
const F=preload("res://world/street_frame.gd")
const CELL=Vector2i(-1,7)
const MAIN=[-151.9,1885.8,-138.8,1862.7,-151.5,1855.3,-148.2,1849.6,-162.6,1841.2,-175.7,1864.4,-175.7,1872.3]
const ANNEX=[-136.5,1863.7,-133.4,1858.0,-148.2,1849.6,-151.5,1855.3]
const LIGHT=Color("c2c4bc")
const ANNEX_LIGHT=Color("dbd9cd")
const GROUT=Color("a1a79f")
const SLATE=Color("69737b")
const FRAME=Color("c5cac4")
const GLASS=Color("6b7a7f")
const DOOR=Color("655653")
const ROOF=Color("6c4842")

static func match_ring(p,ring:Array,h:float)->bool:
	if p[0]!=h or p[1]!=0 or p[3].size()!=1 or p[4].size()!=ring.size():return false
	for i in ring.size():
		if not is_equal_approx(p[4][i],ring[i]):return false
	return true

static func kind(p)->int:
	if match_ring(p,MAIN,8.):return 1
	if match_ring(p,ANNEX,4.):return 2
	return 0

static func draw(b,p:Vector2,q:Vector2,base:float,bottom:float,h:float,mode:int,distant:bool,letters):
	var m:=(p+q)*.5
	var n:=Vector2(p.y-q.y,q.x-p.x).normalized()
	var f=F.new(b,Vector3(m.x,base,m.y),atan2(n.x,n.y),letters)
	var w:=p.distance_to(q)
	if mode==1: main(f,w,bottom-base,h,distant)
	else: annex(f,w,bottom-base,h,distant)

static func main(f,w:float,b:float,h:float,distant:bool):
	f.panel(0.,(h+b)*.5,0.,w,h-b,LIGHT)
	f.panel(0.,(.48+b)*.5,.020,w,.48-b,SLATE)
	f.box(0.,h-.058,.039,w+.035,.12,.16,SLATE.darkened(.3))
	f.box(0.,3.81,.047,w,.13,.145,FRAME)
	f.panel(0.,6.37,.028,w-.02,2.72,LIGHT.lightened(.04))
	var count:=7
	var step:=w/count
	for i in count:
		var x:=-w*.5+(i+.5)*step
		var width:=step*.66
		window(f,x,5.16,width,1.94,distant)
		if i!=0:window(f,x,2.33,width,1.91,distant)
		if not distant:
			f.panel(x-step*.5,6.64,.039,.032,2.46,GROUT)
	for y in [3.93,6.19,7.29]:
		f.panel(0.,float(y),.045,w-.04,.038,GROUT)
	var x:=w*(-.405)
	f.panel(x,1.364,.057,2.10,2.72,FRAME)
	f.panel(x,1.342,.073,1.78,2.54,GLASS.darkened(.18),6)
	f.panel(x,1.342,.086,.076,2.54,FRAME)
	porch(f,x,1.38,2.69,.74,1.12,distant)

static func annex(f,w:float,b:float,h:float,distant:bool):
	f.panel(0.,(h+b)*.5,0.,w,h-b,ANNEX_LIGHT)
	f.panel(0.,(.78+b)*.5,.029,w,.78-b,SLATE)
	f.box(0.,h-.063,.087,w+.04,.14,.258,FRAME.darkened(.21))
	var x:=-w*.293
	f.panel(x,1.132,.063,.91,2.26,DOOR)
	f.panel(x+.28,1.04,.079,.071,.25,SLATE.lightened(.22))
	porch(f,x,1.21,2.34,.64,.91,distant)
	var service:=w*.339
	f.panel(service,1.63,.049,w*.32,2.39,Color("acaaa0"))
	f.panel(service,1.003,.071,w*.253,2.02,DOOR.darkened(.10))
	if distant:return
	for y in [.195,.405,.632]:
		f.panel(0.,float(y),.042,w,.016,FRAME.darkened(.05))
	for i in range(1,16):
		var k:=(float(i)/16.-.5)*w
		f.panel(k,.40,.045,.015,.777,FRAME)
	f.panel(w*.002,1.20,.063,.88,.72,DOOR)
	f.panel(w*.002,1.20,.072,.73,.56,SLATE.darkened(.16))
	f.plate(w*.049,2.965,.067,"15А","Олонецкая")

static func window(f,x:float,y:float,w:float,h:float,distant:bool):
	f.panel(x,y,.063,w+.12,h+.12,FRAME)
	f.panel(x,y,.078,w,h,GLASS,6,0.,Vector2(1.7,1.))
	if not distant:
		f.panel(x,y,.094,.072,h,FRAME)
		f.panel(x,y+h*.171,.094,w,.056,FRAME)
		f.box(x,y-h*.5-.046,.093,w+.18,.099,.242,SLATE.lightened(.19))

static func porch(f,x:float,half:float,y:float,rise:float,depth:float,distant:bool):
	var a:Vector3=f.at(x-half,y,depth)
	var d:Vector3=f.at(x+half,y,depth)
	var r:Vector3=f.at(x,y+rise,depth)
	var a0:Vector3=f.at(x-half,y,.021)
	var d0:Vector3=f.at(x+half,y,.021)
	var r0:Vector3=f.at(x,y+rise,.021)
	f.b.kind=Vector2(4,0)
	f.b.tint=FRAME
	f.b.tri(a,d,r)
	f.b.tint=ROOF
	f.b.tri(a,r,r0)
	f.b.tri(a,r0,a0)
	f.b.tri(r,d,d0)
	f.b.tri(r,d0,r0)
	f.bar(x-half,y,x,y+rise,depth+.009,.110,FRAME.lightened(.11))
	f.bar(x,y+rise,x+half,y,depth+.009,.110,FRAME.lightened(.11))
	if not distant:
		f.box(x,.043,depth*.50,half*1.55,.098,depth,SLATE)
