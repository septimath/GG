extends RefCounted
## Preschool 962 at 12А only; the neighboring 12к1 and 12Б are separate campuses.
const F=preload("res://world/street_frame.gd")
const CELL=Vector2i(-9,6)
const PARTS={
	"5.0:-2087.5,1668.0,-2067.4,1668.0": 0,
	"4.0:-2057.7,1667.7,-2067.4,1668.0": 1,
	"8.0:-2048.6,1658.6,-2087.5,1659.3": 2,
	"8.0:-2048.3,1720.0,-2088.1,1720.6": 3,
	"8.0:-2066.7,1699.2,-2067.0,1690.1": 4,
}
const VIEW=Vector2(-2099.,1640.)
const LOOK=Vector2(-2070.,1663.)
const SIDE_VIEW=Vector2(-2080.,1742.)
const SIDE_LOOK=Vector2(-2069.,1725.)
const SKYBLUE=Color("64adc5")
const WHITE=Color("dce1db")
const PLINTH=Color("303739")
const GLASS=Color("586b73")
const RAIL=Color("436e70")
const ASPHALT=Color("686865")
const FRAME=Color("d6e2de")

static func part(p)->int:
	if p[1]!=0. or p[3].size()!=1 or not (p[3][0]==4 or p[3][0]==16): return -1
	var q:Array=p[4]
	var k:="%0.1f:%0.1f,%0.1f,%0.1f,%0.1f" % [p[0],q[0],q[1],q[2],q[3]]
	if int(p[3][0])!=(16 if p[0]==5. else 4): return -1
	return PARTS.get(k,-1)

static func ring(p)->PackedVector2Array:
	var out:=PackedVector2Array()
	for i in range(0,p[4].size(),2):
		out.append(Vector2(p[4][i],p[4][i+1]))
	return out

static func frame(b,p,edge:int,y:float,letters=null):
	var poly:=ring(p)
	var a:=poly[edge]
	var d:=poly[(edge+1)%poly.size()]
	var m:=(a+d)*.5
	var axis:=a.direction_to(d)
	var n:=Vector2(axis.y,-axis.x)
	if Geometry2D.is_point_in_polygon(m+n*.12,poly): n=-n
	return F.new(b,Vector3(m.x,y,m.y),atan2(n.x,n.y),letters)

static func apply(b,entry:Dictionary,polys:Array,region,edits:Dictionary,distant:bool,letters)->Array:
	var found:={}
	for p in polys:
		var i:=part(p)
		if i<0: continue
		if found.has(i): return polys
		found[i]=p
	if found.size()!=PARTS.size(): return polys
	var ground:float=region.altitude(Vector2(-2072.,1663.))
	var owner:="-2087.5,1668.0"
	var blue:=Color(edits.get(owner,SKYBLUE))
	for i in [1,2,3,4]:
		var p:Array=found[i]
		var poly:=ring(p)
		var h:float=p[0]
		for edge in poly.size():
			var a:=poly[edge]
			var d:=poly[(edge+1)%poly.size()]
			var f=frame(b,p,edge,ground,null if distant else letters)
			var min_y:float=minf(region.altitude(a),region.altitude(d))-ground-.23
			var w:=a.distance_to(d)
			var main:bool=(i==2 and edge==0) or (i==3 and edge==2)
			var west:bool=f.normal.x<-.72
			var enclosed:bool=(i==1 and edge in [1,2,3])
			face(f,region,w,h,min_y,blue,west,main,main and i==2,enclosed,distant)
		b.kind=Vector2(4,0)
		b.tint=ASPHALT
		for t in range(0,p[5].size(),3):
			var a:=poly[int(p[5][t])]
			var d:=poly[int(p[5][t+1])]
			var c:=poly[int(p[5][t+2])]
			b.tri(Vector3(a.x,ground+h,a.y),Vector3(d.x,ground+h,d.y),Vector3(c.x,ground+h,c.y))
		var tag:="%.1f,%.1f" % [p[4][0],p[4][1]]
		entry.walls.append([[poly],tag,blue,h])
	# Keep the original union's containment/query semantics with the individually mapped heights.
	entry.walls.append([[ring(found[0])],owner,blue,5.])
	return polys.filter(func(p):return part(p)<0)

static func face(f,region,w:float,h:float,lo:float,blue:Color,west:bool,main:bool,ramp:bool,blank:bool,distant:bool):
	f.panel(0.,(h+lo)*.5,0.,w,h-lo,WHITE if west else blue)
	f.panel(0.,(.46+lo)*.5,.031,w,.46-lo,PLINTH)
	f.box(0.,h-.04,.01,w,.118,.136,Color("505c5d"))
	if west:
		# The broad light border is visible on the address-photo corner.
		f.panel(0.,h*.505,.015,w-.93,h-1.39,blue.lightened(.19))
		f.panel(0.,h*.57,.021,maxf(.10,w-3.5),h-3.3,blue.lightened(.095))
		if not distant and w>=8. and ramp==false and h>7. and f.origin.z<1680.:
			f.plate(-w*.29,2.5,.07,"12А")
		return
	if blank: return
	if not distant:
		for y in range(1,int(h/.34)):
			f.panel(0.,y*.34,.012,w,.012,blue.darkened(.11))
	var cx:=3.8 if ramp else 6.1
	if main:
		for row in 2:
			var y:=2.44+3.36*row
			for x in [-15.4,-9.3,10.8,16.6]:
				window(f,x,y,4.55,1.80,3,distant)
			for x in [-4.5,-1.8,.85,3.5,6.2]:
				if row==0 and absf(x-cx)<3.25: continue
				window(f,x,y,1.32,1.80,1,distant)
		porch(f,region,cx,ramp,distant)
		return
	if w<3.: return
	var count:=maxi(1,roundi(w/4.65))
	var pitch:=w/count
	for row in (2 if h>6. else 1):
		for i in count:
			var x:=pitch*(i+.5-count*.5)
			window(f,x,2.44+3.36*row,minf(3.92,pitch*.78),1.76,3 if pitch>3.8 else 2,distant)

static func window(f,x:float,y:float,w:float,h:float,n:int,distant:bool):
	f.panel(x,y,.03,w+.16,h+.15,Color("394e51"))
	f.panel(x,y,.08,w+.042,h+.046,FRAME)
	f.panel(x,y,.108,w-.131,h-.123,GLASS,6)
	for i in range(1,n):
		f.panel(x-w*.50+w*i/n,y,.13,.074,h-.05,FRAME)
	f.panel(x,y+h*.30,.13,w-.038,.070,FRAME)
	if not distant:
		f.box(x,y-h*.51,.14,w+.18,.066,.21,FRAME)
		for i in range(n):
			if i%2==0:
				var a:=x-w*.50+w*(i+.5)/n
				f.panel(a,y-h*.096,.113,w*.57/n,h*.62,Color("8d8d82"),6)

static func porch(f,region,x:float,ramp:bool,distant:bool):
	var z0:=.06
	var z1:=2.55
	var top:=.56
	f.box(x,3.23,1.25,6.77,.225,2.61,WHITE)
	f.box(x,3.346,1.26,6.81,.066,2.65,Color("555d5c"))
	for q in [-2.87,2.87]:
		f.box(x+q,1.86,2.18,.222,2.64,.222,FRAME)
	f.box(x,top-.12,1.28,6.37,.24,2.56,PLINTH.lightened(.13))
	f.panel(x,1.75,z0,4.16,2.48,Color("437e84"))
	for q in [-1.20,0.,1.20]:
		f.panel(x+q,1.79,.093,1.05,2.31,FRAME)
		f.panel(x+q,1.91,.112,.90,1.83,GLASS.darkened(.27),6)
		f.panel(x+q,1.48,.13,.91,.094,FRAME)
	if ramp:
		slope(f,region,x+3.15,x+12.65,.55,2.07,top,distant)
	if distant: return
	var p:Vector3=f.at(x,0.,3.56)
	var ground:float=region.altitude(Vector2(p.x,p.z))-f.origin.y
	for i in 3:
		var y:float=lerpf(top,ground,float(i+1)/4.)
		f.box(x,y-.085,z1+.14+float(i)*.278,2.77,.17,.28,ASPHALT)
		f.box(x,y+.009,z1+.263+float(i)*.278,2.77,.028,.034,Color("ab9b56"))
	for q in [-1.50,1.50]:
		f.tube(Vector3(x+q,1.37,z1),Vector3(x+q,ground+.89,z1+.88),.032,RAIL)
		f.box(x+q,ground+.47,z1+.88,.054,.94,.048,RAIL)

static func slope(f,region,left:float,right:float,inside:float,outside:float,top:float,distant:bool):
	var landing_start:Vector3=f.at(right,0.,(inside+outside)*.5)
	var floor_y:float=region.altitude(Vector2(landing_start.x,landing_start.z))-f.origin.y+.029
	var a:Vector3=f.at(left,top,inside)
	var b:Vector3=f.at(right,floor_y,inside)
	var c:Vector3=f.at(right,floor_y,outside)
	var d:Vector3=f.at(left,top,outside)
	f.b.kind=Vector2(10,0)
	f.b.tint=ASPHALT
	var n:Vector3=(b-a).cross(d-a).normalized()
	if n.y<0.:
		f.b.quad(b,a,d,c,-n,Vector2.ZERO,Vector2(right-left,outside-inside))
	else:
		f.b.quad(a,b,c,d,n,Vector2.ZERO,Vector2(right-left,outside-inside))
	if distant: return
	f.b.kind=Vector2(4,0)
	f.b.tint=PLINTH.lightened(.12)
	f.b.quad(d,c,c-Vector3.UP*.15,d-Vector3.UP*.15,f.normal)
	for z in [inside+.036,outside-.034]:
		for dy in [.50,.89]:
			f.tube(Vector3(left,top+dy,z),Vector3(right,floor_y+dy,z),.030,RAIL)
		for i in 9:
			var t:=float(i)/8.
			f.box(lerpf(left,right,t),lerpf(top,floor_y,t)+.423,z,.052,.854,.052,RAIL)
