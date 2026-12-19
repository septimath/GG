extends RefCounted
## Only the facade and right-hand return visible from the 2022 courtyard view.
const F=preload("res://world/street_frame.gd")
const CELL=Vector2i(-3,3)
const KEY="-539.9,1015.7"
const RING=[-539.9,1015.7,-527.5,993.9,-565.7,972.4,-578.1,994.2]
const GREEN=Color("466c5a")
const STEEL=Color("717d79")
const BASE=Color("757b73")
const WHITE=Color("c9d1ca")
const GLAZING=Color("627d81")
const SHADOW=Color("405653")
const DARK=Color("344a43")

static func matches(poly)->bool:
	if poly[0]!=4. or poly[1]!=0 or poly[3].size()!=1 or poly[3][0]!=4 or poly[4].size()!=RING.size():return false
	for j in RING.size():
		if not is_equal_approx(poly[4][j],RING[j]):return false
	return true

static func face(b,p:Vector2,q:Vector2,base:float,bottom:float,h:float,front:bool,distant:bool):
	var m:=(p+q)*.5
	var n:=Vector2(p.y-q.y,q.x-p.x).normalized()
	var f=F.new(b,Vector3(m.x,base,m.y),atan2(n.x,n.y))
	var w:=p.distance_to(q)
	var low:=bottom-base
	f.panel(0.,(h+low)*.5,.0,w,h-low,GREEN)
	f.panel(0.,(.59+low)*.5,.025,w,.59-low,BASE)
	f.panel(0.,3.50,.025,w-.05,.98,STEEL)
	f.box(0.,h-.054,.028,w+.10,.11,.14,DARK)
	f.panel(0.,3.007,.036,w,.039,GREEN.darkened(.09))
	f.panel(0.,.59,.044,w,.064,GREEN.darkened(.10))
	if front: glass(f,w,distant)
	elif not distant:
		for x in [-w*.32,-w*.26,-w*.20,-w*.14,-w*.08]:
			f.panel(float(x),.45,.050,.31,.24,BASE.darkened(.14))
	var cols:=maxi(4,roundi(w/(.31 if distant else .138)))
	for j in range(1,cols):
		var x:=(float(j)/cols-.5)*w
		f.panel(x,3.52,.038,.030 if distant else .031,.887,STEEL.darkened(.135))
		# Do not draw dark grooves across the actual front glazing.
		if not front or x> w*.334 or x< -w*.464:
			f.panel(x,1.789,.039,.027,2.367,GREEN.darkened(.143))

static func glass(f,w:float,distant:bool):
	var x:=-w*.067
	var s:=w*.799
	f.panel(x,1.721,.048,s+.13,1.956,WHITE)
	f.panel(x,1.725,.057,s,1.822,GLAZING.darkened(.14),6,0.,Vector2(7.5,1.))
	f.box(x,.730,.084,s+.19,.091,.193,GREEN.darkened(.26))
	f.panel(x,2.142,.071,s,.083,WHITE)
	for i in range(1,10):
		var u:=x+(float(i)/10.-.5)*s
		f.panel(u,1.72,.075,.081,1.870,WHITE)
		if distant:continue
		f.panel(u-s*.05,2.362,.064,s*.092,.356,GLAZING.lightened(.10),6)
	f.box(x,2.694,.078,s+.20,.096,.146,WHITE.darkened(.14))

# At №7 the paved apron joins an existing narrow path, not Yakushkina Drive.
# Three vertices of the mapped footway (city.bin); the ground-level 2022
# camera is over the missing asphalt, while the 2025 street camera sees lawn.
const WALK_LINE=[Vector2(-541.9,1034.4),Vector2(-529.5,1012.3),Vector2(-508.8,973.5)]
const ASPHALT=Color("8a8882")
const NORTH_RETURN=4.2 # Only the visible corner; not the hidden service yard.

static func apron(b,ring:PackedVector2Array,region,distant:bool):
	var o:Vector2=(ring[0]+ring[1])*.5
	var u:Vector2=ring[0].direction_to(ring[1])
	var n:=Vector2(-u.y,u.x)
	var hw:=ring[0].distance_to(ring[1])*.5
	# Split at the mapped T junction, since the sidewalk bends slightly here.
	var sections=[-hw,(WALK_LINE[1]-o).dot(u),hw,hw+NORTH_RETURN]
	var masks=b.paving
	b.paving=null
	for k in range(3):
		var lo:float=sections[k]
		var hi:float=sections[k+1]
		var start:=0. if k<2 else -5.5
		var z0:=path_offset(o,u,n,lo,k)
		var z1:=path_offset(o,u,n,hi,k)
		# Mask the overlap all the way to the path center: the difference
		# due to the bend is still within its already paved 1.9 m width.
		if masks!=null:
			var end:=maxf(z0,z1)
			masks.append([o+u*(lo+hi)*.5+n*(start+end)*.5,
				Vector2(hi-lo,end-start)*.5,-u.angle()])
		var nx:=maxi(1,ceili((hi-lo)/(4.5 if distant else 2.35)))
		var nz:=maxi(1,ceili((maxf(z0,z1)-start)/(4.5 if distant else 2.35)))
		b.kind=Vector2(1,4)
		b.tint=ASPHALT
		for i in nx:
			var t:=float(i)/nx
			var tt:=float(i+1)/nx
			var a:=o+u*lerpf(lo,hi,t)
			var d:=o+u*lerpf(lo,hi,tt)
			var za:=lerpf(z0,z1,t)
			var zd:=lerpf(z0,z1,tt)
			for j in nz:
				var f:=float(j)/nz
				var g:=float(j+1)/nz
				b.quad(region.point(a+n*lerpf(start,za,f),.048),region.point(d+n*lerpf(start,zd,f),.048),
					region.point(d+n*lerpf(start,zd,g),.048),region.point(a+n*lerpf(start,za,g),.048),
					Vector3.UP,Vector2(.46,0),Vector2(.46,1))
	b.paving=masks

static func path_offset(o:Vector2,u:Vector2,n:Vector2,x:float,k:int)->float:
	var seg:=mini(k,1)
	var a:Vector2=WALK_LINE[seg]-o
	var d:Vector2=WALK_LINE[seg+1]-WALK_LINE[seg]
	return (a+d*((x-a.dot(u))/d.dot(u))).dot(n)
