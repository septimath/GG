extends RefCounted
## Otradnaya 17: brick shop pavilion, maroon profiled eaves and a recessed
## public doorway. Dated photo references and uncertain surfaces in docs.
const F=preload("res://world/street_frame.gd")
const CELL=Vector2i(-1,6)
const RING=[-86.9,1702.5,-88.6,1705.2,-82.5,1708.9,-80.8,1705.5,-75.8,1708.6,-63.8,1687.5,-79.8,1678.4,-91.9,1699.5]
const BRICK=Color("ac5744")
const FASCIA=Color("66333d")
const EAVE=Color("492a31")
const BAND=Color("6b5147")
const CREAM=Color("c4bfb0")
const CEMENT=Color("8d8980")
const RUST=Color("a84838")
const SILVER=Color("b6bcbb")
const GLASS=Color("69777a")
const LIME=Color("d8df75")
const OLIVE=Color("bfbf67")
const INK=Color("519796")
const LOGO=Color("d26e4a")
const YELLOW=Color("baa253")
const HEIGHT=4.24

static func matches(p)->bool:
	if p[0]!=4 or p[1]!=0 or p[3].size()!=1 or p[3][0]!=8 or p[4].size()!=RING.size(): return false
	for i in RING.size():
		if not is_equal_approx(p[4][i],RING[i]): return false
	return true

static func replaces_label(pos:Vector2,label:String)->bool:
	return label=="Авокадо" and pos.distance_squared_to(Vector2(-80.5,1699.5))<.0225

static func apply(b,entry:Dictionary,polys:Array,region,edits:Dictionary,distant:bool,letters)->Array:
	for p in polys:
		if not matches(p): continue
		var ring:=PackedVector2Array()
		var center:=Vector2.ZERO
		for i in range(0,RING.size(),2):
			var pt:=Vector2(RING[i],RING[i+1])
			ring.append(pt)
			center+=pt
		center/=ring.size()
		var h:float=region.altitude(center)
		var tint:=Color(edits.get("-86.9,1702.5",BRICK))
		entry.walls.append([[ring],"-86.9,1702.5",tint,HEIGHT])
		for i in ring.size():
			var a:=ring[i]
			var e:=ring[(i+1)%ring.size()]
			var mid:=(a+e)*.5
			var n:=Vector2(a.y-e.y,e.x-a.x).normalized()
			var f=F.new(b,Vector3(mid.x,h,mid.y),atan2(n.x,n.y),letters if not distant else null)
			var w:=a.distance_to(e)
			if i==1:
				shop(f,w,distant)
			elif i in [3,7]:
				wings(f,w,i,tint,distant)
			else:
				rear(f,w,i,tint,distant)
			eave(f,w,i,distant)
			if i in [1,3,7]: paving(f,region,w)
		b.kind=Vector2(4,0)
		b.tint=EAVE
		for i in range(0,p[5].size(),3):
			var a:=ring[p[5][i]]
			var c:=ring[p[5][i+1]]
			var d:=ring[p[5][i+2]]
			b.tri(Vector3(a.x,h+HEIGHT,a.y),Vector3(c.x,h+HEIGHT,c.y),Vector3(d.x,h+HEIGHT,d.y))
		return polys.filter(func(other): return not matches(other))
	return polys

static func rear(f,w:float,i:int,brick:Color,distant:bool):
	f.panel(0.,1.15,0.,w,4.32,brick,4 if distant else 8,0. if distant else 1.,Vector2(w,4.32))
	f.panel(0.,.17,.019,w,.43,brick.darkened(.31))
	if i in [4,6] and w>7.:
		# Narrow band under the eaves, not two stacked rows of shop windows.
		var run:float=w*.74 if i==6 else w*.46
		f.box(0.,2.80,.065,run,.42,.14,BAND)
		for j in 4:
			f.panel(run*((j+.5)*.25-.5),2.79,.141,run*.233,.295,OLIVE.darkened(.26),6)
	if i==5:
		f.panel(0.,1.13,.028,1.27,2.19,EAVE.darkened(.13))

static func wings(f,w:float,i:int,brick:Color,distant:bool):
	f.panel(0.,1.11,0.,w,4.22,brick)
	f.panel(0.,1.51,.014,w,2.84,CREAM)
	f.panel(0.,.12,.023,w,.41,BAND)
	if not distant:
		for j in range(1,ceili(w/.78)):
			f.panel(w*(j/float(ceili(w/.78))-.5),1.38,.021,.011,2.53,CREAM.darkened(.13))
		for j in 4: f.panel(0.,.55+j*.54,.024,w,.012,CREAM.darkened(.13))
	if i==7:
		f.panel(0.,2.58,.038,w,.63,BAND)
		for j in 3:
			f.panel(w*((j+.5)/3.-.5),2.60,.053,w*.302,.395,GLASS.darkened(.47),6)
	else:
		f.box(0.,1.99,.052,w-.55,1.54,.13,BAND)
		for s in [-1,1]: f.panel(s*(w-.64)*.25,1.99,.129,(w-.78)*.477,1.33,CREAM.lightened(.2))
		f.plate(w*.32,3.89,.63,"17","ОТРАДНАЯ")

static func eave(f,w:float,i:int,distant:bool):
	var over:=.30 if i in [1,3,7] else .16
	var base:=3.12
	var a:Vector3=f.at(-w*.5-.048,base,over)
	var b:Vector3=f.at(w*.5+.048,base,over)
	var c:Vector3=f.at(w*.5+.048,HEIGHT,.028)
	var d:Vector3=f.at(-w*.5-.048,HEIGHT,.028)
	f.b.kind=Vector2(4,0)
	f.b.tint=FASCIA
	f.b.quad(a,d,c,b,(c-a).cross(d-a).normalized())
	f.box(0.,base-.035,over-.073,w+.11,.115,.32,EAVE)
	f.box(0.,HEIGHT-.019,.043,w+.12,.068,.17,FASCIA.darkened(.22))
	if not distant:
		for j in 5:
			var t:float=(j+.4)/5.
			var y:float=lerpf(base,HEIGHT,t)
			var z:float=lerpf(over,.028,t)+.017
			f.box(0.,y,z,w+.09,.043,.063,FASCIA.lightened(.13))

static func shop(f,w:float,distant:bool):
	const LEFT=-.97
	const RIGHT=1.88
	var left_edge:float=RIGHT-.91
	var right_edge:float=RIGHT+.91
	# Omit the wall across the visible recessed doorway. Rear and jambs are
	# scenery only; retain the original building obstruction.
	var left_w:float=left_edge+w*.5
	f.panel((-w*.5+left_edge)*.5,1.13,0.,left_w,4.26,BAND)
	f.panel((w*.5+right_edge)*.5,1.13,0.,w*.5-right_edge,4.26,BAND)
	f.panel(RIGHT,3.15,.004,1.83,.65,BAND)
	f.panel(RIGHT,1.48,-.52,1.82,2.66,RUST,8,1.,Vector2(1.82,2.66))
	for s in [-1,1]:
		f.box(RIGHT+s*.93,1.49,-.25,.14,2.68,.57,RUST)
	f.box(RIGHT,1.46,-.47,1.23,2.39,.07,SILVER)
	f.panel(RIGHT,1.58,-.428,1.08,1.93,GLASS,6)
	var hinge:Vector3=f.at(RIGHT+.87,1.47,.37)
	f.b.box(hinge,Vector3(1.42,2.41,.083),SILVER.darkened(.28),f.yaw-1.11,false)
	f.box(LEFT,1.61,.072,3.65,2.57,.19,SILVER)
	f.panel(LEFT,1.75,.18,3.52,2.10,GLASS.darkened(.19),6,0.,Vector2(2.,1.))
	f.panel(LEFT,2.93,.179,3.48,.27,GLASS.lightened(.25),6)
	for u in [-1.77,-.69,.48,1.25,1.75]:
		f.panel(LEFT+u,1.77,.196,.054,2.46,SILVER)
	f.box(LEFT-.19,1.27,.268,3.26,.091,.47,SILVER)
	f.panel(LEFT-.24,.55,.186,2.99,.43,SILVER.darkened(.24))
	f.panel(LEFT+1.38,1.98,.195,.62,.57,EAVE.darkened(.23))
	f.word(LEFT+1.38,2.16,.206,"ШАУРМА",.101,.56,CREAM)
	for j in 2:
		var xx:=LEFT-.99+j*.79
		f.panel(xx,.945,.20,.53,.118,Color("c4a770"))
	f.box(0.,.04,.83,w-.43,.642,1.68,CEMENT)
	for j in 2:
		var yy:float=.24-j*.129
		f.box(0.,yy*.5-.095,1.78+j*.28,w-.44,yy+.22,.286,CEMENT)
		f.box(0.,yy+.006,1.917+j*.28,w-.44,.048,.02,YELLOW)
	# October 2026 photograph: new separate coral and blue-green letters
	# on the same projecting pale-yellow fascia; no retired Avocado decal.
	f.box(0.,3.84,.684,w+.34,1.05,1.47,LIME)
	f.box(0.,3.294,.55,w+.37,.114,1.11,EAVE)
	f.word(-w*.22,3.91,1.429,"ПРОДУКТЫ",.29,w*.47,INK)
	f.word(w*.251,3.96,1.432,"ОКОЛО",.49,w*.40,LOGO)
	if not distant:
		for j in 5:
			f.box(w*(j/5.-.4),3.205,.91,.17,.086,.15,CEMENT.lightened(.26))

static func paving(f,region,w:float):
	var a:Vector3=f.at(-w*.5-.07,0.,.12)
	var b:Vector3=f.at(w*.5+.07,0.,.12)
	var c:Vector3=f.at(w*.5+.07,0.,3.48)
	var d:Vector3=f.at(-w*.5-.07,0.,3.48)
	a.y=region.altitude(Vector2(a.x,a.z))+.04
	b.y=region.altitude(Vector2(b.x,b.z))+.04
	c.y=region.altitude(Vector2(c.x,c.z))+.04
	d.y=region.altitude(Vector2(d.x,d.z))+.04
	f.b.kind=Vector2(10,0)
	f.b.tint=CEMENT
	f.b.quad(a,b,c,d,Vector3.UP,Vector2.ZERO,Vector2(w,3.36))
