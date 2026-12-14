extends RefCounted
## School 956, Zapovednaya 22. The documented inner courtyard is not solid.
const F=preload("res://world/street_frame.gd")
const CELL=Vector2i(5,1)
const VIEW=Vector2(1418.,276.)
const LOOK=Vector2(1410.15,244.55)
const WALL=Color("e4e6df")
const BAND=Color("a2c1c9")
const BASE=Color("3f4747")
const GLASS=Color("718986")
const ROOF=Color("777f7d")
const STEEL=Color("9ea8a5")
const SIGNATURE=[1392.0,286.6,1393.4,292.6]
const HOLE=[1433.3,277.9,1399.1,283.6,1393.1,247.4,1427.2,241.7]

static func matches(p)->bool:
	return p[0]==11. and p[1]==0. and p[3].size()==2 and int(p[3][0])==12 and int(p[3][1])==4 and p[4].slice(0,4)==SIGNATURE and p[4].slice(24)==HOLE

static func apply(b,entry:Dictionary,polys:Array,region,edits:Dictionary,distant:bool,letters)->Array:
	for poly in polys:
		if not matches(poly): continue
		var points:=PackedVector2Array()
		for i in range(0,poly[4].size(),2): points.append(Vector2(poly[4][i],poly[4][i+1]))
		var rings:Array=[points.slice(0,12),points.slice(12)]
		var key:="%.1f,%.1f"%[points[0].x,points[0].y]
		var paint:=Color(edits.get(key,WALL))
		var base:float=region.altitude(LOOK)
		walls(b,region,rings[0],false,base,paint,distant,letters)
		walls(b,region,rings[1],true,base,paint,distant,letters)
		entry.walls.append([rings,key,paint,11.])
		b.kind=Vector2(4,0)
		b.tint=ROOF
		var indices:Array=poly[5]
		for i in range(0,indices.size(),3):
			var a:=points[int(indices[i])]
			var c:=points[int(indices[i+1])]
			var d:=points[int(indices[i+2])]
			b.tri(Vector3(a.x,base+10.77,a.y),Vector3(c.x,base+10.77,c.y),Vector3(d.x,base+10.77,d.y))
		if not distant: court(b,region,rings[1])
		return polys.filter(func(p):return p!=poly)
	return polys

static func walls(b,region,ring:PackedVector2Array,inner:bool,base:float,paint:Color,distant:bool,letters):
	for i in ring.size():
		var p:=ring[i-1]
		var q:=ring[i]
		var d:=q-p
		var w:=d.length()
		if w<.1: continue
		var mid:=(p+q)*.5
		var n:=Vector2(d.y,-d.x)/w
		if Geometry2D.is_point_in_polygon(mid+n*.18,ring)!=inner: n=-n
		var f=F.new(b,Vector3(mid.x,base,mid.y),atan2(n.x,n.y),letters if not distant else null)
		var lo:float=minf(region.altitude(p),region.altitude(q))-base-.25
		var bays:=13 if inner and i==3 else maxi(1,roundi(w/2.79))
		var span:=w/bays
		f.panel(0.,(lo+11.)*.5,0.,w,11.-lo,paint)
		f.panel(0.,(lo+.42)*.5,.026,w,.42-lo,BASE)
		f.box(0.,10.91,.06,w,.19,.28,paint)
		if w<7.: continue
		f.panel(0.,10.22,.039,w,.73,BAND)
		for j in bays:
			var x:=span*(j+.5-bays*.5)
			if inner or not distant:
				f.panel(x-span*.47,5.78,.10,.116,10.18,paint.lightened(.041))
			for k in 3:
				var y:=1.86+k*3.18
				f.panel(x,y,.105,span*.77,1.98,Color("d5ddce"))
				f.panel(x,y,.147,span*.674,1.79,GLASS,6,0.)
				for fraction in [-.14,.143]:
					f.panel(x+span*fraction,y,.223,.044,1.8,paint.lightened(.072))
				f.panel(x,y+.215,.226,span*.683,.042,paint.lightened(.072))
			f.panel(x-span*.47,10.23,.073,.134,.78,paint)
		if inner and i==3:
			portal(f,-w*.292,4.6,true,distant)
			portal(f,w*.255,4.8,false,distant)
			if not distant:
				f.box(0.,3.73,3.32,.055,7.16,.055,STEEL)
				for k in 3:
					f.panel(.49,6.87-k*.26,3.32,.99,.26,[Color.WHITE,Color("24578d"),Color("af3d3c")][k])

static func portal(f,x:float,width:float,left:bool,distant:bool):
	f.box(x,2.64,.43,width,.57,1.04,WALL)
	f.box(x,2.92,.48,width+.12,.08,1.14,Color("eef0e7"))
	f.panel(x,1.58,.73,width-.71,2.04,Color("44595c"),6,0.)
	for offset in [-.30,0.,.30]:
		f.panel(x+width*offset,1.58,.761,.081,2.09,WALL)
	for k in 4:
		f.box(x,.59-k*.148,.79+k*.36,width+.16,.22,.48,Color("868a84"))
	if distant: return
	if not left: f.plate(x+width*.24,3.12,1.095,"22")
	var rail_end:float=x-5.8 if left else x+2.2
	var rail_start:float=x-width*.48 if left else x+width*.48
	for z in [1.10,2.44]:
		for k in range(4 if left else 2):
			var t:float=float(k)/(3. if left else 1.)
			f.box(lerpf(rail_start,rail_end,t),lerpf(1.18,.56,t),z,.043,1.02,.043,STEEL)
		f.tube(Vector3(rail_start,1.67,z),Vector3(rail_end,1.07,z),.032,STEEL)
		f.tube(Vector3(rail_start,1.44,z),Vector3(rail_end,.84,z),.024,STEEL)
	if left:
		var a:Vector3=f.at(rail_start,.62,1.10)
		var c:Vector3=f.at(rail_end,.061,1.10)
		f.b.kind=Vector2(4,0)
		f.b.tint=ROOF
		f.b.quad(a,a+f.normal*1.34,c+f.normal*1.34,c,Vector3.UP)

static func court(b,region,ring:PackedVector2Array):
	# Split the yard along its mapped sides so it follows the terrain without
	# a flat slab cutting through the perimeter. Foliage mask uses this surface.
	for i in 8:
		var lo:=i/8.
		var hi:=(i+1)/8.
		var p:=ring[0].lerp(ring[3],lo)
		var q:=ring[1].lerp(ring[2],lo)
		var u:=ring[1].lerp(ring[2],hi)
		var v:=ring[0].lerp(ring[3],hi)
		b.kind=Vector2(22,0)
		b.tint=Color("89867a")
		for j in 8:
			var a:=p.lerp(q,j/8.)
			var d:=p.lerp(q,(j+1)/8.)
			var e:=v.lerp(u,(j+1)/8.)
			var g:=v.lerp(u,j/8.)
			b.quad(region.point(a,.13),region.point(d,.13),region.point(e,.13),region.point(g,.13),Vector3.UP)
		if b.paving!=null:
			var center:=(p+q+u+v)*.25
			b.paving.append([center,Vector2(p.distance_to(q)*.52,p.distance_to(v)*.54),-(q-p).angle()])
