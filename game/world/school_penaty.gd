extends RefCounted
## Profile only for Penaty (12Б), not the separate campus of school 962 at 12к1.
const F=preload("res://world/street_frame.gd")
const CELL=Vector2i(-8,6)
const HEAD=[-2004.4,1756.1,-2003.4,1779.9]
const VIEW=Vector2(-2018.2,1775.5)
const LOOK=Vector2(-2005.4,1763.8)
const STREET_VIEW=Vector2(-2040.37,1810.48)
const STREET_LOOK=Vector2(-2008.6,1754.8)
const RED=Color("8f373e")
const FRAME=Color("e0dcd1")
const BASE=Color("746c65")
const METAL=Color("a5aaa6")
const GLASS=Color("556a73")

static func matches(p)->bool:
	return p[0]==15. and p[1]==0. and p[3].size()==1 and int(p[3][0])==14 and p[4].slice(0,4)==HEAD

static func apply(b,entry:Dictionary,polys:Array,region,edits:Dictionary,distant:bool,letters)->Array:
	var found:=polys.filter(matches)
	if found.size()!=1: return polys
	var body=found[0]
	var ring:=PackedVector2Array()
	for i in range(0,body[4].size(),2):
		ring.append(Vector2(body[4][i],body[4][i+1]))
	var y:float=region.altitude(Vector2(-2001.2,1752.6))
	var key:="-2004.4,1756.1"
	var paint:=Color(edits.get(key,RED))
	for i in ring.size():
		var a:=ring[i]
		var d:=ring[(i+1)%ring.size()]
		var m:=(a+d)*.5
		var axis:=a.direction_to(d)
		var n:=Vector2(axis.y,-axis.x)
		if Geometry2D.is_point_in_polygon(m+n*.16,ring): n=-n
		var f=F.new(b,Vector3(m.x,y,m.y),atan2(n.x,n.y),null if distant else letters)
		var bottom:float=minf(region.altitude(a),region.altitude(d))-y-.38
		face(f,region,a.distance_to(d),i,bottom,paint,distant)
	b.kind=Vector2(4,0)
	b.tint=Color("626565")
	for j in range(0,body[5].size(),3):
		var a:=ring[int(body[5][j])]
		var c:=ring[int(body[5][j+1])]
		var d:=ring[int(body[5][j+2])]
		b.tri(Vector3(a.x,y+15.,a.y),Vector3(c.x,y+15.,c.y),Vector3(d.x,y+15.,d.y))
	entry.walls.append([[ring],key,paint,15.])
	return polys.filter(func(p):return p!=body)

static func face(f,region,w:float,edge:int,bottom:float,paint:Color,distant:bool):
	var shade:=paint.darkened(.07 if edge in [1,3,8,13] else .0)
	f.panel(0,(15.+bottom)*.5,0,w,15.-bottom,shade)
	f.panel(0,(.52+bottom)*.5,.023,w,.52-bottom,BASE)
	f.box(0,14.97,.021,w,.11,.119,Color("685759"))
	if not distant:
		for j in range(1,83):
			f.panel(0,.52+j*.173,.010,w,.019,shade.darkened(.18))
		var runs:=maxi(1,roundi(w/4.6))
		for j in range(1,runs):
			f.panel(w*(float(j)/runs-.5),7.76,.020,.054,14.48,shade.darkened(.09))
	if w<6.: return
	var south_blank:=edge in [1,3,5,13]
	var count:=maxi(1,roundi((w-(3.6 if south_blank else .9))/2.48))
	var pitch:=w/(count+.3)
	for i in count:
		var x:=pitch*(i+.5-count*.5)
		var narrow:=i%5==3 and count>4
		var bank:=i==count/2 and count>7
		for row in 4:
			var yy:float=[1.77,5.04,8.37,11.62][row]
			if edge==0 and row==0 and absf(x+4.2)<3.33: continue
			if south_blank and (row==3 and i==0 or row==1 and count==2 and i==1): continue
			var width:=minf(pitch*.77, .85 if narrow else (1.73 if i%3!=1 else 1.24))
			if bank and row>=2:
				for k in [-1.,1.]: window(f,x,yy+k*.52,.87,.74,i+row,distant)
			else:
				window(f,x,yy,width,1.57 if row<2 else 1.34,i+row,distant)
	if edge==0:
		portico(f,region,distant)

static func window(f,x:float,y:float,w:float,h:float,seed:int,distant:bool):
	f.panel(x,y,.045,w+.19,h+.156,FRAME.darkened(.19))
	f.panel(x,y,.087,w+.10,h+.078,FRAME)
	f.panel(x,y,.122,w-.08,h-.084,GLASS.lightened(float(seed%4)*.032),6)
	if not distant:
		f.box(x,y-h*.51,.142,w+.16,.047,.165,FRAME)
	if w>1.11:
		f.panel(x+w*.053,y,.147,.073,h,FRAME)
	f.panel(x,y-h*.28,.147,w-.02,.057,FRAME)
	if not distant and seed%5==0:
		f.panel(x+w*.31,y,.142,w*.19,h-.12,Color("777c70"),6)

static func portico(f,region,distant:bool):
	# The aerial canopy sits near the north end of the long west return.
	# Keep its measured location approximate; the column/front rhythm comes from the photos.
	f=F.new(f.b,f.at(-4.20,0.,0.),f.yaw,f.letters)
	f.box(.15,3.57,1.50,12.92,.61,3.03,METAL)
	f.box(.15,3.88,1.51,13.03,.087,3.11,Color("747e7e"))
	f.box(.15,.10,1.62,12.85,.22,3.30,BASE)
	for x in [-5.89,-3.08,-.37,2.29,5.79]:
		if distant:
			f.box(x,1.75,2.53,.39,3.06,.38,FRAME)
		else:
			f.tube(Vector3(x,.21,2.53),Vector3(x,3.30,2.53),.203,FRAME)
	f.panel(.32,1.35,.031,3.08,2.57,RED.darkened(.40))
	for x in [-.48,1.1]:
		f.panel(x,1.32,.066,1.34,2.45,FRAME)
		f.panel(x,1.32,.082,1.21,2.32,GLASS.darkened(.25),6)
		f.panel(x,1.10,.094,1.23,.066,FRAME)
	f.panel(.32,2.83,.062,3.0,.41,GLASS,6)
	if distant: return
	for j in 66:
		f.box(.15+(j-32.5)*.193,3.60,3.024,.044,.52,.045,METAL.lightened(.08))
	for j in 3:
		f.box(.32,.08*(j+1),1.34-j*.23,3.33,.16*(j+1),.28,BASE.darkened(.11))
	for x in [-1.49,2.14]:
		f.tube(Vector3(x,1.21,.20),Vector3(x,.89,1.52),.021,Color("535858"))
		f.box(x,.71,1.48,.044,.78,.046,Color("535858"))
	f.panel(2.73,2.04,.061,.79,.32,Color("a28f7b"))
	f.word(2.73,2.04,.073,"ПЕНАТЫ",.118,.57,Color("6d443f"))
	var limits:=[Vector2(-6.60,2.94),Vector2(6.90,2.94),Vector2(6.90,5.85),Vector2(-6.60,5.85)]
	var path:=[]
	for p in limits:
		var v:Vector3=f.at(p.x,0.,p.y)
		path.append(region.point(Vector2(v.x,v.z),.07))
	f.b.kind=Vector2(1,0)
	f.b.tint=Color("77756e")
	f.b.quad(path[0],path[1],path[2],path[3],Vector3.UP,Vector2.ZERO,Vector2(13.5,2.9))
