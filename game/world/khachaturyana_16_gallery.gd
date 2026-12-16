extends RefCounted
## Real west base gallery on the no. 16 slab. The north annex is separate.
const F=preload("res://world/street_frame.gd")
const CELL=Vector2i(-5,4)
const RING=[-1029.,1006.6,-1039.8,1000.6,-1102.1,1110.2,-1091.4,1116.2]
const KEY="-1029.0,1006.6"
const ORIGIN=Vector2(-1039.8,1000.6)
const END=Vector2(-1102.1,1110.2)
static var u=(END-ORIGIN).normalized()
static var n=Vector2(-u.y,u.x)
const NORTH=-13.05
const SOUTH=111.50
const DEPTH=8.68
const CANOPY=10.55
const LINTEL=2.60
const TOP=3.83
const IVORY=Color("c6c6be")
const BROWN=Color("766252")
const WHITE=Color("d3d3ca")
const GREY=Color("687078")
const BLUE=Color("557a96")
const DARK=Color("35393c")
const LIGHT=Color("aaaead")
const GLASS=Color("5f6d6c")
const MAGENTA=Color("925474")
const PAVE=Color("88817a")
const GREEN=Color("397153")
const LIMITS=[NORTH,48.8,61.8,74.4,88.0,SOUTH]

static func matches(p)->bool:
	if p[0]!=44. or p[1]!=0 or p[3].size()!=1 or p[3][0]!=4 or p[4].size()!=RING.size():return false
	for k in RING.size():
		if not is_equal_approx(p[4][k],RING[k]):return false
	return true

static func at(s:float,d:float)->Vector2:
	return ORIGIN+u*s+n*d

static func replaces_label(q:Vector2,name:String)->bool:
	if not name in ["Coffee Bean","Сбербанк","KDL","36,6","Тату"]: return false
	var v:=q-ORIGIN
	var s_:float=v.dot(u)
	var d_:float=v.dot(n)
	# Hide labels covered by this surveyed storefront only, not another
	# branch or the neighboring 18A retail. Physical signs replace them.
	return s_>=45. and s_<=96. and d_>=-9. and d_<=15.

static func edge(s:float)->float:
	# The surveyed north endpoint sits just east of the low blue-gray annex.
	return lerpf(7.58,DEPTH,smoothstep(NORTH,4.,s))

static func ground(r,s:float,d:float,h:float)->Vector3:
	return r.point(at(s,d),h)

static func frame(b,r,s:float,d:float,letters):
	return F.new(b,ground(r,s,d,0.),atan2(n.x,n.y),letters)

static func build(b,entry,p,region,key:String,letters,distant:bool):
	if key!=KEY or not matches(p):return
	var footprint=PackedVector2Array([at(NORTH,.03),at(SOUTH,.03),at(SOUTH,DEPTH),at(4.,DEPTH),at(NORTH,edge(NORTH))])
	entry.walls.append([[footprint],KEY+"-gallery",IVORY,TOP])
	for i in 5:
		var a:float=LIMITS[i]
		var c:float=LIMITS[i+1]
		var parts:=ceili((c-a)/(7.6 if distant else 4.2))
		for j in parts:
			var lo:=lerpf(a,c,float(j)/parts)
			var hi:=lerpf(a,c,float(j+1)/parts)
			bay_shell(b,region,lo,hi,i,distant)
		if i in [1,2,3]:unit(b,region,a,c,i,letters,distant)
		elif i==0:long_north(b,region,a,c,letters,distant)
		else:south(b,region,a,c,letters,distant)
	end_wall(b,region,NORTH,edge(NORTH),IVORY,true)
	end_wall(b,region,SOUTH,DEPTH,WHITE,false)
	if not distant:paving(b,region)

static func bay_shell(b,r,a:float,c:float,zone:int,distant:bool):
	var out=Vector3(n.x,0.,n.y)
	var wall:Color=IVORY if zone!=1 else DARK
	var band:Color=BLUE if zone==0 else [DARK,Color("dce0d4"),MAGENTA,GREY][zone-1]
	b.kind=Vector2(4,0)
	b.tint=wall
	b.quad(ground(r,a,edge(a),-.26),ground(r,c,edge(c),-.26),ground(r,c,edge(c),LINTEL),ground(r,a,edge(a),LINTEL),out)
	b.tint=BROWN if zone!=1 else DARK.darkened(.13)
	b.quad(ground(r,a,edge(a)+.020,-.20),ground(r,c,edge(c)+.020,-.20),ground(r,c,edge(c)+.020,.58),ground(r,a,edge(a)+.020,.58),out)
	var da:=edge(a)+CANOPY-DEPTH
	var dc:=edge(c)+CANOPY-DEPTH
	b.tint=band
	b.kind=Vector2(8,3) if zone==0 else Vector2(4,0)
	b.quad(ground(r,a,da,LINTEL),ground(r,c,dc,LINTEL),ground(r,c,dc,TOP),ground(r,a,da,TOP),out,Vector2(a,0.),Vector2(c,TOP-LINTEL))
	b.kind=Vector2(4,0)
	b.tint=band.darkened(.41) if zone in [0,1] else Color("afb1a8")
	b.quad(ground(r,c,edge(c),LINTEL),ground(r,a,edge(a),LINTEL),ground(r,a,da,LINTEL),ground(r,c,dc,LINTEL),Vector3.DOWN)
	b.tint=Color("707577")
	b.quad(ground(r,c,.02,TOP),ground(r,a,.02,TOP),ground(r,a,da,TOP),ground(r,c,dc,TOP),Vector3.UP)

static func end_wall(b,r,s:float,d:float,color:Color,north:bool):
	var normal=Vector3(u.x,0.,u.y)*( -1. if north else 1.)
	b.kind=Vector2(4,0)
	b.tint=color
	b.quad(ground(r,s,.02,-.22),ground(r,s,d,-.22),ground(r,s,d,TOP),ground(r,s,.02,TOP),normal)
	b.tint=color.darkened(.29)
	b.quad(ground(r,s,d,LINTEL),ground(r,s,d+CANOPY-DEPTH,LINTEL),ground(r,s,d+CANOPY-DEPTH,TOP),ground(r,s,d,TOP),normal)

static func unit(b,r,a:float,c:float,k:int,letters,distant:bool):
	var center:=(a+c)*.5
	var width:=c-a
	var f=frame(b,r,center,CANOPY,letters)
	if k==1:
		f.word(-.10,3.233,.025,"Coffee Bean",.59,width-.7,WHITE)
	elif k==2:
		for side in [-1.,1.]:
			for i in range( (6 if distant else 15)):
				var count:=6 if distant else 15
				var t:=float(i)/float(count)
				var x:float=side*(width*.5-2.5+2.5*(t+.5/count))
				var color:=Color("dce0d4").lerp(GREEN.lightened(.36),pow(t,.94))
				f.panel(x,3.214,.022,2.5/float(count)+.007,1.17,color)
		f.word(.53,3.22,.045,"СБЕР",.595,width-3.6,GREEN)
		f.disc(-2.37,3.23,.055,.362,GREEN,20)
		f.disc(-2.37,3.23,.062,.281,Color("d4dfcd"),20)
		f.bar(-2.54,3.23,-2.410,3.118,.072,.06,GREEN)
		f.bar(-2.41,3.118,-2.20,3.342,.072,.06,GREEN)
	else:
		f.word(.02,3.228,.027,"KDL  МЕДИЦИНСКИЕ АНАЛИЗЫ",.31,width-.6,WHITE)
	f=frame(b,r,center,DEPTH,letters)
	if k==1:
		window(f,-3.94,3.11,1.39,1.81,DARK,false,distant)
		window(f,-.47,3.45,1.39,1.81,DARK,false,distant)
		door(f,2.44,DARK,1.35,distant)
		window(f,4.84,2.37,1.39,1.81,DARK,false,distant)
		if not distant:
			for j in 13:
				f.box((float(j)-6.)*.87,2.553,.631,.068,.069,.068,Color("d6bea2"),true)
	elif k==2:
		door(f,-2.78,LIGHT,1.61,distant)
		window(f,.72,2.43,1.44,1.70,LIGHT,false,distant)
		window(f,2.41,.80,1.44,1.70,LIGHT,false,distant)
		window(f,3.58,.94,1.43,1.70,LIGHT,false,distant)
		f.panel(3.58,2.23,.035,.903,.18,GREY)
	else:
		door(f,-1.91,LIGHT,1.23,distant)
		window(f,.95,1.06,1.53,1.39,LIGHT,false,distant)
		f.box(2.147,2.21,.20,.69,.51,.34,GREY.lightened(.28))

static func long_north(b,r,a:float,c:float,letters,distant:bool):
	for s in [-4.,2.45,10.7,18.5,26.6,32.4,39.0,44.4]:
		var f=frame(b,r,s,edge(s),letters)
		window(f,0.,1.21,1.53,1.93,LIGHT,true,distant)
		if not distant and s in [10.7,39.]:
			f.box(.78,2.297,.209,.70,.49,.35,GREY.lightened(.22))
	for row in [[-9.85,""],[6.71,""],[22.17,""]]:
		var s:float=row[0]
		var f=frame(b,r,s,edge(s),letters)
		door(f,0.,BROWN.darkened(.23),1.04,distant)

static func south(b,r,a:float,c:float,letters,distant:bool):
	# Only the repetitive street rhythm is recoverable further south.
	for j in 5:
		var s:=lerpf(a,c,(float(j)+.5)/5.)
		var f=frame(b,r,s,DEPTH,letters)
		if j==0 or j==3:door(f,0.,LIGHT,1.10,distant)
		else:window(f,0.,1.45,1.43,1.63,LIGHT,false,distant)

static func window(f,x:float,w:float,y:float,h:float,frame_col:Color,mesh:bool,distant:bool):
	f.panel(x,y,.025,w,h,frame_col)
	f.panel(x,y,.044,w-.09,h-.10,GLASS,6)
	f.box(x,y-.48,.062,w-.059,.046,.061,frame_col)
	if w>1.5:
		f.box(x,y,.063,.053,h-.063,.061,frame_col)
	f.box(x,y-h*.50,.105,w+.058,.071,.245,frame_col)
	if mesh and not distant:
		var halfx:=w*.42
		var halfy:=h*.42
		for i in range(-4,5):
			var start:=float(i)*.25
			for side in [-1.,1.]:
				var x0:=clampf(start-side*.85,-halfx,halfx)
				var x1:=clampf(start+side*.85,-halfx,halfx)
				if absf(x0-x1)<.03:continue
				f.bar(x+x0,y-halfy,x+x1,y+halfy,.082,.014,frame_col)

static func door(f,x:float,c:Color,w:float,distant:bool):
	f.panel(x,1.19,.024,w,2.36,c)
	f.panel(x,1.14,.040,w-.080,2.16,GLASS.darkened(.18),6)
	f.box(x,1.21,.052,.054,2.31,.076,c)
	f.box(x,.043,.237,w+.154,.126,.51,c.lightened(.25))
	if not distant:
		for dx in [-.153,.153]:f.box(x+float(dx),1.142,.10,.032,.271,.048,LIGHT)

static func paving(b,r):
	for j in 46:
		var a:=lerpf(NORTH,SOUTH,float(j)/46.)
		var c:=lerpf(NORTH,SOUTH,float(j+1)/46.)
		for k in 3:
			var fa:=float(k)/3.
			var fc:=float(k+1)/3.
			var a0:=lerpf(edge(a),DEPTH+6.8,fa)
			var a1:=lerpf(edge(a),DEPTH+6.8,fc)
			var c0:=lerpf(edge(c),DEPTH+6.8,fa)
			var c1:=lerpf(edge(c),DEPTH+6.8,fc)
			b.kind=Vector2(1,4)
			b.tint=PAVE
			b.quad(ground(r,a,a0,.079),ground(r,c,c0,.079),ground(r,c,c1,.079),ground(r,a,a1,.079),Vector3.UP,Vector2(.46,0.),Vector2(.46,1.))
		if b.paving!=null:
			b.paving.append([at((a+c)*.5,DEPTH+3.32),Vector2((c-a)*.50,3.42),-u.angle()])
