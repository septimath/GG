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
