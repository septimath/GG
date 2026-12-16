extends RefCounted
## Rounded white arena, not the neighboring red Yauza Hockey hall.
const F=preload("res://world/street_frame.gd")
const CELL=Vector2i(1,0)
const RING=[316.9,227.0,317.9,218.2,305.8,216.9,303.8,236.3,315.9,237.7,315.9,236.,318.5,236.3,315.5,261.8,344.7,265.2,350.7,211.9,321.6,208.9,319.5,227.3]
const KEY="316.9,227.0"
const CENTRE=Vector2(332.7,236.9)
const EAVES=3.78
const TOP=11.24
const ANNEX_HIGH=3.91
const WALL=Color("676f75")
const SKIRT=Color("444d53")
const CLIP=Color("838d93")
const MEMBRANE=Color("d7d9d6")
const SEAM=Color("b9c0c1")
const RED=Color("9f4841")
const FRAME=Color("494e52")
const GLASS=Color("586a70")
const ENAMEL=Color("c3c5be")

static func matches(p)->bool:
	if p[0]!=4. or p[1]!=0 or p[3].size()!=1 or p[3][0]!=12 or p[4].size()!=RING.size():return false
	for i in RING.size():
		if not is_equal_approx(p[4][i],RING[i]):return false
	return true

static func build(b,entry:Dictionary,ring:PackedVector2Array,p,region,key:String,edits:Dictionary,distant:bool)->bool:
	if key!=KEY or not matches(p):return false
	var base:float=region.altitude(CENTRE)
	var finish:=Color(edits.get(KEY,WALL))
	entry.walls.append([[ring],KEY,finish,TOP])
	for i in ring.size():
		var a:=ring[i]
		var d:=ring[(i+1)%ring.size()]
		var m:=(a+d)*.5
		var n:=Vector2(a.y-d.y,d.x-a.x).normalized()
		var f=F.new(b,Vector3(m.x,base,m.y),atan2(n.x,n.y))
		var w:=a.distance_to(d)
		var low:float=minf(region.altitude(a),region.altitude(d))-base-.37
		var top:=EAVES if i in [6,7,8,9,10] else ANNEX_HIGH
		f.panel(0.,(top+low)*.5,0.,w,top-low,finish)
		f.panel(0.,(.27+low)*.5,.017,w,.27-low,SKIRT)
		f.box(0.,top-.058,.034,w+.03,.123,.143,CLIP)
		if i in [6,7,8,9,10] and not distant:
			for j in range(1,maxi(2,roundi(w/1.36))):
				var x:=(float(j)/maxi(2,roundi(w/1.36))-.5)*w
				f.panel(x,2.047,.018,.029,3.32,finish.darkened(.135))
			f.panel(0.,2.35,.021,w,.038,finish.darkened(.075))
		if i==2:
			entry_door(f,w,distant)
	annex_roof(b,ring,base)
	arched_roof(b,ring,base,distant)
	return true

static func entry_door(f,w:float,distant:bool):
	# Only the observed west entry receives red facing and doors.
	var x:=.09
	var ww:=5.70
	f.panel(x,3.178,.046,ww,1.08,RED)
	f.box(x,2.58,.181,ww+.54,.27,.57,CLIP)
	f.panel(x,1.355,.047,ww,2.53,FRAME)
	f.panel(x,1.356,.067,ww-.29,2.33,GLASS.darkened(.17),6,0.,Vector2(3.,1.))
	f.panel(x,1.36,.085,.095,2.31,FRAME)
	for i in [-1.,1.]:
		var x0:float=x+i*.60
		f.panel(x0,1.32,.088,1.03,2.15,ENAMEL)
		oval(f,x0,1.56,.100,.258,.393)
		if not distant:
			f.panel(x0-i*.322,1.07,.115,.040,.33,FRAME)
			f.panel(x+i*1.21,1.33,.092,.076,2.31,FRAME)
	f.box(x,.062,.295,ww-.11,.13,.64,SKIRT)
	if not distant:
		f.panel(x,2.27,.091,ww-.30,.076,CLIP)
		f.box(x,2.472,.265,.27,.12,.13,FRAME)

static func oval(f,x:float,y:float,z:float,r:float,v:float):
	var center:Vector3=f.at(x,y,z)
	var a:Vector3=f.at(x+r,y,z)
	f.b.kind=Vector2(4,0)
	f.b.tint=GLASS.darkened(.31)
	for i in range(1,13):
		var angle:=TAU*float(i)/12.
		var d:Vector3=f.at(x+cos(angle)*r,y+sin(angle)*v,z)
		f.b.tri(center,d,a)
		a=d

static func annex_roof(b,ring:PackedVector2Array,base:float):
	var section:=PackedVector2Array()
	for i in [0,1,2,3,4,5,6,11]:section.append(ring[i])
	var triangles:=Geometry2D.triangulate_polygon(section)
	b.kind=Vector2(4,0)
	b.tint=SKIRT
	for i in range(0,triangles.size(),3):
		var a:=section[triangles[i]]
		var d:=section[triangles[i+1]]
		var e:=section[triangles[i+2]]
		b.tri(Vector3(a.x,base+ANNEX_HIGH,a.y),Vector3(d.x,base+ANNEX_HIGH,d.y),Vector3(e.x,base+ANNEX_HIGH,e.y))

static func spool(a:Vector2,d:Vector2,base:float,s:float)->Vector3:
	var mid:=a.lerp(d,s)
	return Vector3(mid.x,base+EAVES+(TOP-EAVES)*pow(maxf(0.,sin(PI*s)),.82),mid.y)

static func arched_roof(b,ring:PackedVector2Array,base:float,distant:bool):
	var a:=ring[7]
	var d:=ring[8]
	var e:=ring[9]
	var f:=ring[10]
	var segments:=10 if distant else 20
	var south:=Vector2(a.y-d.y,d.x-a.x).normalized()
	var north:=Vector2(e.y-f.y,f.x-e.x).normalized()
	var mid_y:=base+EAVES
	for i in segments:
		var s:=float(i)/segments
		var t:=float(i+1)/segments
		var s0:=spool(a,d,base,s)
		var s1:=spool(a,d,base,t)
		var n0:=spool(f,e,base,s)
		var n1:=spool(f,e,base,t)
		var n:=(s1-s0).cross(n0-s0).normalized()
		n=n if n.y>0. else -n
		b.kind=Vector2(4,0)
		b.tint=MEMBRANE.darkened(.024 if i%2 else .012)
		b.quad(s0,s1,n1,n0,n)
		b.tint=MEMBRANE.darkened(.084)
		b.quad(Vector3(s0.x,mid_y,s0.z),Vector3(s1.x,mid_y,s1.z),s1,s0,Vector3(south.x,0.,south.y))
		b.quad(Vector3(n1.x,mid_y,n1.z),Vector3(n0.x,mid_y,n0.z),n0,n1,Vector3(north.x,0.,north.y))
		if distant:continue
		# Faint tension bands run across the convex membrane, not glazing.
		for j in [2,4,6,8,10]:
			var u:=float(j)/12.
			var delta:=.0014
			var lift:=n*.012
			b.tint=SEAM
			b.quad(s0.lerp(n0,u)+lift,s1.lerp(n1,u)+lift,s1.lerp(n1,u+delta)+lift,s0.lerp(n0,u+delta)+lift,n)
