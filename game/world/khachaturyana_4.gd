extends RefCounted
## Exact staggered P-43/16 tower; only the street-facing wings are surveyed.
const F=preload("res://world/street_frame.gd")
const CELL=Vector2i(-8,6)
const HEAD=[-1940.7,1607.0,-1940.7,1624.8]
const CENTER=Vector2(-1929.42,1606.42)
const VIEW=Vector2(-1887.25,1621.75)
const ENTRY_VIEW=Vector2(-1907.0,1600.95)
const ENTRY=Vector2(-1920.50,1601.24)
const TARGET=Vector2(-1924.52,1606.11)
const SAGE=Color("859385")
const PALE=Color("a9b5ba")
const SEAM=Color("b4b9a7")
const RED=Color("975052")
const GLASS=Color("627578")
const CROWN=Color("8e9793")
const FRAME=Color("bcc6c3")
const DOOR=Color("45575c")
const NEUTRAL_WINDOW_STYLE=11.

static func matches(p)->bool:
	return p[0]==59. and p[1]==0. and p[3].size()==1 and int(p[3][0])==8 and p[4].slice(0,4)==HEAD

static func facade(b,a:Vector3,d:Vector3,n:Vector3,ring:PackedVector2Array,base:float,h:float,tint:Color,far:bool,region):
	var c:=(a+d)*.5
	var w:=a.distance_to(d)
	if Geometry2D.is_point_in_polygon(Vector2(c.x,c.z)+Vector2(n.x,n.z)*.14,ring): n=-n
	var f=F.new(b,Vector3(c.x,base,c.z),atan2(n.x,n.z))
	var lo:=a.y-base
	var step:=h/16.
	var tile:=PALE if tint.is_equal_approx(SAGE) else tint.lerp(PALE,.69)
	var entry_face:=n.x>.85 and c.x>-1922.
	var east_south:=n.x>.85 and c.x<-1922. and c.z>1612.
	# Use the photographed palette where visible. Unobserved faces remain
	# quiet gray/cream with a plain window cadence, not copied entrance details.
	var body:=tint if entry_face or east_south or n.z>.80 and c.z<1611. else tile
	f.panel(0.,(h+lo)*.5,0.,w,h-lo,body,26,4.,Vector2(maxf(1.,w/3.3),16.))
	f.panel(0.,(.93+lo)*.5,.020,w,.93-lo,RED)
	f.box(0.,h-.185,.040,w,.25,.27,CROWN)
	if w<3.: return
	var rows_start:=step*.92
	var rows_h:=h-rows_start-.56
	var rows_y:=rows_start+rows_h*.5
	if entry_face:
		var tiled_w:=w*.27
		var tiled_x:=w*.5-tiled_w*.5
		var core_w:=w-tiled_w
		# Image-right panel is cool facade tile, not another window stack.
		var tile_h:=h-1.49
		f.panel(tiled_x,.93+tile_h*.5,.043,tiled_w,tile_h,tile,8,4.,Vector2(tiled_w,tile_h))
		f.box(tiled_x-tiled_w*.5,rows_y,.038,.063,rows_h,.097,SEAM)
		f.panel(-tiled_w*.50,rows_y,.048,core_w-.072,rows_h,tint,26,NEUTRAL_WINDOW_STYLE,Vector2(4.,15.))
		f.panel(-tiled_w*.50,step*.60,.037,core_w-.08,step*.72,tint,26,NEUTRAL_WINDOW_STYLE,Vector2(4.,1.))
		var e:float=(Vector3(ENTRY.x,base,ENTRY.y)-f.origin).dot(f.right)
		var landing:Vector3=f.at(e,0.,2.46)
		var surface:float=region.altitude(Vector2(landing.x,landing.z))
		porch(F.new(b,f.at(e,surface-base,.051),f.yaw),far,region)
	elif east_south:
		var section:=w*.48
		var x:=w*.245
		f.panel(x,rows_y,.046,section-.08,rows_h,tint,26,NEUTRAL_WINDOW_STYLE,Vector2(2.,15.))
		f.panel(x,step*.62,.039,section-.12,step*.75,tint,26,NEUTRAL_WINDOW_STYLE,Vector2(2.,1.))
		loggia(f,-w*.23,w*.43,step,h,far,tile)
	else:
		if w>9.:
			f.panel(0.,rows_y,.025,w,rows_h,body,26,NEUTRAL_WINDOW_STYLE,Vector2(maxi(1,roundi(w/3.4)),15.))
			f.panel(0.,step*.59,.031,w,step*.78,body,26,NEUTRAL_WINDOW_STYLE,Vector2(maxi(1,roundi(w/3.4)),1.))
		elif n.z>.80:
			f.panel(0.,rows_y,.024,w-.07,rows_h,body,26,NEUTRAL_WINDOW_STYLE,Vector2(2.,15.))

static func loggia(f:F,x:float,w:float,step:float,h:float,far:bool,tile:Color):
	# Full-height gray balcony stack keeps its mass at distance.
	var y:=(step+h)*.5
	f.box(x,y,.53,w,h-step,1.06,tile)
	f.panel(x,y,1.063,w-.22,h-step-.27,tile,27,NEUTRAL_WINDOW_STYLE,Vector2(3.,15.))
	f.box(x,h-.168,.589,w+.095,.198,1.24,CROWN)
	for side in [-1.,1.]:
		f.box(x+float(side)*(w*.5-.071),y,1.10,.14,h-step,.103,FRAME)
	if not far:
		for j in range(1,16):
			f.box(x,step*j+.192,1.09,w,.297,.157,tile.lightened(.10))
			if j%4==1: f.box(x+w*.368,step*j+1.38,1.158,.47,.318,.182,FRAME)

static func porch(f:F,far:bool,region):
	const W:=4.35
	const Z:=1.61
	f.box(0.,1.27,Z*.48,W,2.56,Z,Color("abaaa0"))
	f.panel(0.,1.34,Z+.034,1.29,2.25,DOOR)
	f.panel(0.,2.64,Z+.032,W-.24,.50,Color("9ca69b"),6)
	f.panel(.47,1.22,Z+.045,.086,.299,Color("858f84"))
	f.box(0.,2.94,Z*.53,W+.49,.211,Z+.53,CROWN)
	f.box(0.,2.84,Z*.54,W+.29,.101,Z+.43,Color("786f65"))
	for i in 3:
		var y:=.105*(i+1)
		f.box(0.,y*.5,2.50-i*.295,W-.17,y,.31,Color("8b8b81"))
	if far: return
	for x in [-1.90,1.90]:
		f.box(x,.475,2.23,.040,.66,.041,Color("70746e"))
		f.tube(Vector3(x,.776,1.68),Vector3(x,.634,2.33),.026,Color("737b71"))
	var e:=[f.at(-2.21,0.,2.45),f.at(2.21,0.,2.45),f.at(2.21,0.,4.37),f.at(-2.21,0.,4.37)]
	var p:=PackedVector3Array()
	for q:Vector3 in e: p.append(region.point(Vector2(q.x,q.z),.082))
	f.b.kind=Vector2(22,0)
	f.b.tint=Color("838174")
	f.b.quad(p[0],p[1],p[2],p[3],Vector3.UP)
	if f.b.paving!=null:
		var m:Vector3=(p[0]+p[2])*.5
		f.b.paving.append([Vector2(m.x,m.z),Vector2(2.21,.96),f.yaw])
