extends RefCounted
## Exterior of the separate Darkey Shalom synagogue, Novovladykinsky 17.
const F=preload("res://world/street_frame.gd")
const Kit=preload("res://world/church_nikola.gd")
const CELL=Vector2i(-7,6)
const HEAD=[-1746.7,1646.6,-1745.7,1637.9]
const CENTER=Vector2(-1752.72,1637.95)
const VIEW=Vector2(-1757.9,1614.4)
const REAR_VIEW=Vector2(-1735.66,1663.10)
const KEY="synagogue-darkey-shalom"
const BRICK=Color("b67556")
const INFILL=Color("a95643")
const BASE=Color("97a2a4")
const STEEL=Color("4a4541")
const GLASS=Color("526870")
const ROOF=Color("68645e")
const H=13.20

static func matches(p)->bool:
	return p[0]==5. and p[1]==0. and p[3].size()==1 and int(p[3][0])==6 and p[4].slice(0,4)==HEAD

static func apply(b,entry:Dictionary,polys:Array,region,far:bool)->Array:
	var selected:=polys.filter(matches)
	if selected.size()!=1: return polys
	var p=selected[0]
	var ring:=PackedVector2Array()
	for i in range(0,p[4].size(),2): ring.append(Vector2(p[4][i],p[4][i+1]))
	entry.walls.append([[ring],KEY,BRICK,p[0]])
	draw(b,region.point(CENTER),far)
	return polys.filter(func(other):return other!=p)

static func draw(b,o:Vector3,far:bool):
	# Long axis follows the original outline; the lower volume is offset east.
	var yaw:=.105
	var frame=F.new(b,o,yaw)
	volume(frame,0.,0.,13.25,15.54,H,far,false)
	volume(frame,9.33,-4.25,5.56,7.04,5.70,far,true)
	var front=F.new(b,frame.at(0.,0.,-7.785),PI+yaw)
	var rear=F.new(b,frame.at(0.,0.,7.785),yaw)
	var east=F.new(b,frame.at(6.64,0.,0.),PI*.5+yaw)
	for side in [-1.,1.]:
		var s:float=side
		front.panel(s*4.69,6.60,.012,1.25,13.07,INFILL,8,1,Vector2(1.25,13.07))
		for y in [3.22,7.19,10.86]:
			window(front,s*4.69,y,1.20,1.65,far)
		window(front,s*1.06,7.26,1.23,1.57,far)
		front.box(s*5.72,13.145,.11,1.65,.32,.34,BRICK)
		rear.panel(s*4.24,6.64,.013,1.59,13.08,INFILL,8,1,Vector2(1.59,13.08))
		window(rear,s*4.24,8.55,1.47,5.01,far,3)
		window(rear,s*4.24,3.25,1.47,1.28,far)
	for x in [-2.7,.41,3.52]:
		east.panel(x,6.7,.011,1.12,10.93,BRICK.darkened(.09),8,1,Vector2(1.12,10.93))
		for y in [3.25,7.42,10.72]: window(east,x,y,.985,1.59,far)
	# Raised polygonal bay centred between the long rear windows, not the entrance.
	var p:=[Vector2(-1.71,0.),Vector2(-1.08,1.16),Vector2(1.14,1.16),Vector2(1.75,0.)]
	for i in 3:
		var a:Vector2=p[i]
		var d:Vector2=p[i+1]
		var n:Vector2=(d-a).orthogonal().normalized()*-1.
		var edge=F.new(b,rear.at((a.x+d.x)*.5,0.,(a.y+d.y)*.5),yaw+atan2(n.x,n.y))
		var w:=a.distance_to(d)
		edge.panel(0.,H*.5,0.,w,H,BRICK,8,1,Vector2(w,H))
		edge.panel(0.,.71,.010,w,1.40,BASE)
		edge.box(0.,H,.028,w+.015,.12,.17,ROOF)
		window(edge,0.,8.45,minf(w-.39,1.34),5.02,far,3)
		window(edge,0.,3.22,minf(w-.39,1.34),1.31,far)
	for i in range(1,p.size()-1):
		b.kind=Vector2(4,0)
		b.tint=ROOF
		b.tri(rear.at(p[0].x,H,p[0].y),rear.at(p[i+1].x,H,p[i+1].y),rear.at(p[i].x,H,p[i].y))
	entrance(front,far)

static func volume(f:F,x:float,z:float,w:float,d:float,h:float,far:bool,wing:bool):
	f.box(x,h-.075,z,w,.15,d,ROOF)
	for i in 4:
		var a:=PI*.5*i
		var n:=Vector3(sin(a),0.,cos(a))
		var edge:=f.at(x,0.,z)+f.right*n.x*w*.5+f.normal*n.z*d*.5
		var g=F.new(f.b,edge,f.yaw+a)
		var width:=w if i%2==0 else d
		g.panel(0.,h*.5,0.,width,h,BRICK,8,1,Vector2(width,h))
		g.panel(0.,.71,.012,width,1.42,BASE)
		g.box(0.,h,.023,width+.026,.105,.115,ROOF)
		if wing and i!=3:
			for ox in [-width*.246,width*.246]:
				window(g,ox,3.83,minf(width*.23,1.06),1.31,far)
				if not far: window(g,ox,1.92,minf(width*.23,1.06),.84,far)
			if i!=0:
				for ox in [-width*.46,0.,width*.46]:
					g.box(ox,h+.27,.025,.25,.55,.25,BRICK)
				g.panel(0.,h+.26,.02,width*.90,.060,STEEL)
				if not far:
					for j in 12: g.panel(width*(float(j)/11.-.5)*.88,h+.17,.023,.032,.40,STEEL)

static func window(f:F,x:float,y:float,w:float,h:float,far:bool,panes:=1):
	f.panel(x,y,.027,w+.11,h+.13,STEEL)
	f.panel(x,y,.041,w,h,GLASS,6)
	if not far or h>3.:
		f.panel(x,y,.054,.045,h,STEEL)
		for j in range(1,panes):
			f.panel(x,y-h*.5+j*h/panes,.054,w,.047,STEEL)
	f.box(x,y-h*.5-.04,.061,w+.12,.078,.15,BRICK.darkened(.19))

static func entrance(f:F,far:bool):
	var window_y:=10.56
	f.panel(0.,9.74,.026,3.66,1.64,GLASS)
	f.disc(0.,window_y,.032,1.88,STEEL,18 if far else 36)
	f.disc(0.,window_y,.049,1.77,Color("526d79"),18 if far else 36)
	# Glazed six-point geometry pulled from the actual window, not an applied logo.
	f.disc(0.,window_y,.061,.951,Color("a8c3cc"),6)
	var pts:Array[Vector2]=[]
	for j in 6:
		var a:=PI*.5+TAU*j/6.
		pts.append(Vector2(cos(a),sin(a))*1.655)
	for j in 6:
		var a:=pts[j]
		var d:=pts[(j+2)%6]
		f.bar(a.x,a.y+window_y,d.x,d.y+window_y,.083,.052,STEEL)
		var q:=a.lerp(d,1./3.)+Vector2(0.,window_y)
		var r:=a.lerp(pts[(j+4)%6],1./3.)+Vector2(0.,window_y)
		var c:=a+Vector2(0.,window_y)
		f.b.kind=Vector2(4,0)
		f.b.tint=Color("a8c3cc")
		f.b.tri(f.at(c.x,c.y,.065),f.at(r.x,r.y,.065),f.at(q.x,q.y,.065))
	f.box(0.,2.93,.095,3.12,2.76,.22,STEEL)
	f.panel(0.,2.95,.219,2.96,2.58,GLASS,6)
	for x in [-.91,0.,.91]: f.panel(x,2.95,.241,.085,2.58,STEEL)
	f.panel(0.,3.60,.242,2.98,.080,STEEL)
	for s in [-1.,1.]: f.bar(0.,2.22,s*.89,3.58,.244,.078,STEEL)
	f.panel(1.98,3.21,.026,.94,.54,Color("afaba0"))
	var n:=6 if far else 14
	for j in n:
		var a:=-3.67+7.34*j/n
		var d:=-3.67+7.34*(j+1)/n
		var y:=4.65+.68*(1.-pow(a/3.67,2))
		var h:=4.65+.68*(1.-pow(d/3.67,2))
		var q:=f.at(a,y,.11)
		var s:=f.at(d,h,.11)
		var u:=f.normal*2.86
		Kit.q(f.b,ROOF,q,s,s+u,q+u)
		var shell:=Vector3.DOWN*.092
		Kit.q(f.b,STEEL,q+u+shell,s+u+shell,s+shell,q+shell)
		Kit.q(f.b,STEEL,s+u,q+u,q+u-Vector3.UP*.092,s+u-Vector3.UP*.092)
	for j in 9:
		var y:=.168*(j+1)
		var z:=3.69-j*.40
		f.box(0.,y*.5,z,6.32,y,.413,BASE.darkened(.14))
		f.box(0.,y-.019,z,6.34,.043,.438,BASE.lightened(.072))
	f.box(0.,.754,.30,6.33,1.51,.71,BASE)
	for s in [-1.,1.]:
		var x:float=s*3.10
		f.box(s*3.21,3.22,2.82,.083,3.11,.085,STEEL)
		f.tube(Vector3(x,1.07,3.88),Vector3(x,2.42,.26),.043,STEEL)
		for j in (4 if far else 11):
			var t:=float(j)/(3. if far else 10.)
			f.box(x,.53+t*1.37,3.86-t*3.56,.038,1.07,.041,STEEL)
