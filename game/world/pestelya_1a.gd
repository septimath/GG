extends RefCounted
## Pestelya 1A: two-storey chamfered brick pavilion. The entrance faces
## the inner driveway, not the road (Yandex address entrance map).
const Frame=preload("res://world/street_frame.gd")
const CELL=Vector2i(-2,3)
const RING=[-445.7,874.6,-444.7,878.6,-440.7,881.0,-436.3,879.6,-429.0,866.6,-430.3,862.9,-434.3,860.5,-438.0,861.5]
const BASE=Color("79716b")
const BRICK=Color("944739")
const PARAPET=Color("92999b")
const DARK=Color("5c6266")
const TRIM=Color("e1dfd7")
const GLASS=Color("82999c")
const BLUE=Color("276495")
const HEIGHT=7.05
const VIEW_XZ=Vector2(-456.5,862.)
const STREET_XZ=Vector2(-423.3,882.)

static func matches(p)->bool:
	if p[0]!=4 or p[1]!=0 or p[3].size()!=1 or p[3][0]!=8 or p[4].size()!=RING.size(): return false
	for i in RING.size():
		if not is_equal_approx(p[4][i],RING[i]): return false
	return true

static func apply(b,entry:Dictionary,polys:Array,region,edits:Dictionary,distant:bool,letters)->Array:
	for p in polys:
		if not matches(p): continue
		var ring:=PackedVector2Array()
		for i in range(0,RING.size(),2): ring.append(Vector2(RING[i],RING[i+1]))
		var brick:=Color(edits.get("-445.7,874.6",BRICK))
		entry.walls.append([[ring],"-445.7,874.6",brick,HEIGHT])
		var center:=Vector2.ZERO
		for pt in ring: center+=pt
		center/=ring.size()
		var ground:float=region.altitude(center)
		for i in ring.size():
			var a:=ring[i]
			var e:=ring[(i+1)%ring.size()]
			var mid:=(a+e)*.5
			var n:=Vector2(a.y-e.y,e.x-a.x).normalized()
			var f=Frame.new(b,Vector3(mid.x,ground,mid.y),atan2(n.x,n.y),letters if not distant else null)
			facade(f,a.distance_to(e),i,brick,distant)
		b.kind=Vector2(4,0)
		b.tint=DARK
		for i in range(0,p[5].size(),3):
			var a:=ring[p[5][i]]
			var c:=ring[p[5][i+1]]
			var d:=ring[p[5][i+2]]
			b.tri(Vector3(a.x,ground+HEIGHT,a.y),Vector3(c.x,ground+HEIGHT,c.y),Vector3(d.x,ground+HEIGHT,d.y))
		return polys.filter(func(other): return not matches(other))
	return polys

static func facade(f,w:float,i:int,brick:Color,distant:bool):
	f.panel(0.,3.03,0.,w,8.04,brick,4 if distant else 8,0. if distant else 1.,Vector2(w,8.04))
	f.panel(0.,.18,.009,w,.91,BASE,8,0.,Vector2(w*.52,.65))
	f.box(0.,.65,.025,w+.032,.042,.066,BASE.lightened(.11))
	var front:=i==7
	var street:=i==3
	if front or street:
		var ww:=w-1.48
		f.box(0.,6.51,.069,ww,1.08,.21,PARAPET)
		f.box(0.,7.03,.076,ww+.092,.071,.227,PARAPET.lightened(.14))
		f.box(0.,5.97,.085,ww+.13,.104,.186,DARK)
		f.panel(0.,4.98,.098,ww,1.91,TRIM)
		f.panel(0.,4.98,.106,ww-.106,1.78,GLASS,6,0.,Vector2(5.,1.))
		var count:=roundi(ww/.82)
		for j in range(1,count):
			if distant and j%2==0: continue
			var x:float=ww*(float(j)/count-.5)
			f.panel(x,4.98,.116,.067,1.85,TRIM)
		f.panel(0.,5.57,.124,ww,.07,TRIM)
		if not distant:
			for j in range(1,6):
				f.panel(ww*(j/6.-.5),6.48,.18,.018,1.015,DARK.lightened(.10))
		if front:
			f.box(0.,3.48,.095,ww,1.04,.196,BLUE)
			for x in [-w*.34,-w*.22,w*.24,w*.37]:
				small_window(f,x,1.85,.82,.63)
			entryway(f,-.16,distant)
		else:
			for j in 5: small_window(f,w*(j/5.-.4),1.94,.9,.64)
	elif i==1 or i==5:
		f.box(0.,6.13,.053,w,1.63,.112,PARAPET)
		small_window(f,0.,4.98,maxf(w-.83,1.),1.71)
	else:
		f.panel(0.,6.63,.015,w,.82,brick.lightened(.06))

static func small_window(f,x:float,y:float,w:float,h:float):
	f.panel(x,y,.024,w+.121,h+.10,TRIM)
	f.panel(x,y,.031,w,h,GLASS.darkened(.25),6)
	f.box(x,y-h*.52,.051,w+.15,.062,.134,BASE.lightened(.27))

static func entryway(f,x:float,distant:bool):
	var rise:=1.00
	var slab:=2.32
	var start:=2.75
	var landing:=1.28
	f.box(x,.31,landing*.5,slab,rise+.21,landing,BASE)
	f.box(x,.79,landing*.50,slab+.085,.071,landing+.08,TRIM.darkened(.27))
	# Each run has true step relief and a continuous grey stone stringer.
	for side in [-1,1]:
		for j in 7:
			var xx:float=x+float(side)*(slab*.5+(j+.5)*.25)
			var y:=rise*(1.-j/7.)-.22
			f.box(xx,(y-.24)*.5,landing*.59,.255,y+.24,landing*.81,BASE)
			f.box(xx,y+.011,landing*.59,.256,.038,landing*.84,TRIM.darkened(.32))
		if not distant:
			for zz in [landing*.14,landing*.99]:
				var a:=Vector3(x+float(side)*slab*.46,1.54,zz)
				var b:=Vector3(x+float(side)*start,.60,zz)
				f.tube(a,b,.020,TRIM)
				f.tube(a-Vector3.UP*.30,b-Vector3.UP*.30,.014,TRIM)
				for j in 4:
					var t:=float(j)/3.
					var p:=a.lerp(b,t)
					f.tube(p,p-Vector3.UP*.75,.018,TRIM)
	f.box(x,3.48,.94,2.83,.92,1.90,TRIM)
	f.box(x,3.46,1.90,2.79,.87,.068,BLUE)
	f.panel(x,3.90,1.948,2.78,.042,TRIM.lightened(.08))
	for side in [-1,1]:
		f.box(x+float(side)*1.26,1.93,1.54,.069,2.29,.072,TRIM)
	f.box(x,1.94,.096,2.47,2.24,.21,TRIM)
	f.panel(x,1.98,.205,2.32,2.05,GLASS.darkened(.34),6)
	for j in [-1,0,1]: f.box(x+j*.58,1.94,.22,.041,2.18,.041,TRIM)
	f.panel(x,2.44,.249,2.37,.05,TRIM)
	f.panel(x,1.73,.255,1.97,.046,TRIM)
	f.panel(x+.33,1.64,.264,.036,.129,TRIM)
	f.word(x,3.73,1.947,"ЦЕНТР",.156,2.33)
	f.word(x,3.46,1.947,"ЗДОРОВЬЯ",.162,2.36)
	f.word(x,3.22,1.947,"И КРАСОТЫ",.143,2.38)
