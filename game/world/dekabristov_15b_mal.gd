extends RefCounted
## Exact standalone ТЦ МАЛ footprint. Neither the market nor Baykonur shares it.
const F=preload("res://world/street_frame.gd")
const CELL=Vector2i(-4,2)
const RING=[-982.5,581.8,-968.7,558.,-1002.6,538.6,-1016.3,562.3]
const KEY="-982.5,581.8"
const HIGH=11.6 # three floors; approximate exterior scale, not a surveyed elevation
const PODIUM=3.52
const GLASS=Color("a79d9b")
const FRAME=Color("869eaa")
const STONE=Color("a18272")
const TRIM=Color("656975")
const INTERIOR=Color("3e4648")
const ROOF=Color("666b6e")
const RED=Color("a44945")
const BLUE=Color("507f9e")

static func matches(p)->bool:
	if p[0]!=5. or p[1]!=0 or p[3].size()!=1 or p[3][0]!=4 or p[4].size()!=RING.size():return false
	for i in RING.size():
		if not is_equal_approx(p[4][i],RING[i]):return false
	return true

static func apply(b,entry:Dictionary,polys:Array,region,edits:Dictionary,distant:bool,letters=null)->Array:
	for p in polys:
		if not matches(p):continue
		var ring:=PackedVector2Array()
		for i in range(0,RING.size(),2):ring.append(Vector2(RING[i],RING[i+1]))
		var ground:float=region.altitude(Vector2(-992.525,560.175))
		var stone:=Color(edits.get(KEY,STONE))
		entry.walls.append([[ring],KEY,stone,HIGH])
		for i in ring.size():
			var a:=ring[i]
			var d:=ring[(i+1)%ring.size()]
			var m:=(a+d)*.5
			var n:=Vector2(a.y-d.y,d.x-a.x).normalized()
			var f=F.new(b,Vector3(m.x,ground,m.y),atan2(n.x,n.y),letters)
			var w:=a.distance_to(d)
			f.panel(0.,(HIGH-.4)*.5,.0,w,HIGH+.4,stone)
			f.box(0.,HIGH-.1,.0,w+.02,.20,.18,TRIM)
			if i==3:
				street(f,w,stone,distant)
			elif i==0:
				# A narrow, mostly solid brownish corner return is visible at the alley;
				# align its upper piers to the curtain-wall head without inventing a door.
				for column in 3:
					var x:=(column-1.)*w*.23
					f.panel(x,HIGH*.64,.014,.86,HIGH*.50,stone.darkened(.12))
				f.panel(0.,.22,.018,w,.47,TRIM)
		b.kind=Vector2(4,0)
		b.tint=ROOF
		for i in range(0,p[5].size(),3):
			var a:=ring[p[5][i]]
			var d:=ring[p[5][i+1]]
			var e:=ring[p[5][i+2]]
			b.tri(Vector3(a.x,ground+HIGH,a.y),Vector3(d.x,ground+HIGH,d.y),Vector3(e.x,ground+HIGH,e.y))
		return polys.filter(func(other):return not matches(other))
	return polys

static func street(f,w:float,stone:Color,distant:bool):
	var span:=w-1.24
	var bottom:=PODIUM+.16
	var top:=HIGH-.29
	var h:=top-bottom
	var cols:=15 # counted on the 2021 ГлавАПУ cross-check
	var rows:=10
	var cw:=span/cols
	var rh:=h/rows
	f.panel(0.,(top+bottom)*.5,.035,span,h,FRAME.darkened(.18))
	# The two upper floors are a continuous glazed wall, not two residential ribbons.
	# Simplified distance mesh preserves its same value/palette, direction and slab break.
	if distant:
		for j in rows:
			var glass:=GLASS.lightened(.12-float(j)*.021) if j<5 else GLASS.darkened(float(j-4)*.014)
			f.panel(0.,bottom+(j+.5)*rh,.055,span-.055,rh-.095,glass,6,0.,Vector2(14.,1.5))
		for k in range(1,cols):
			var x:=(float(k)/cols-.5)*span
			f.panel(x,(top+bottom)*.5,.089,.131,h,FRAME.darkened(.08))
	else:
		for j in rows:
			for k in cols:
				var variation:=sin(float(k)*1.17+float(j)*1.87)*.044
				var tone:=GLASS.lightened(.12-float(j)*.021+variation) if j<5 else GLASS.darkened(float(j-4)*.014+absf(variation))
				var x:=-span*.5+(k+.5)*cw
				var y:=bottom+(j+.5)*rh
				f.panel(x,y,.058,cw-.126,rh-.088,tone,6,0.,Vector2(1.1,.83))
		for k in range(1,cols):
			var x:=(float(k)/cols-.5)*span
			f.panel(x,(top+bottom)*.5,.089,.129,h,FRAME.lightened(.05))
	f.box(0.,bottom,.085,span+.035,.14,.11,TRIM)
	f.box(0.,bottom+h*.50,.065,span,.11,.074,FRAME)
	f.panel(0.,.272,.078,w,.64,TRIM.darkened(.24))
	var bays:=5
	var bw:=span/bays
	for k in bays:
		var x:=-span*.5+(k+.5)*bw
		var glass:=GLASS.darkened(.30+float(k%3)*.027)
		f.panel(x,1.66,.083,bw-.41,2.42,glass,6,0.,Vector2(2.,1.1))
		f.panel(x,3.12,.103,bw-.24,.59,INTERIOR.lightened(.10) if (k%3)==0 else INTERIOR)
		if distant:continue
		f.box(x-bw*.50,.5+PODIUM*.44,.062,.39,PODIUM,.154,stone.darkened(.075))
		for q in [-.29,.05,.29]:
			f.panel(x+bw*q,1.65,.103,.075,2.47,TRIM.lightened(.05))
		f.panel(x,.54,.107,bw-.50,.071,FRAME.darkened(.25))
		if k==0:
			f.word(x-bw*.19,3.13,.11,"АПТЕКА",.31,bw*.42,Color("a5c593"))
			f.word(x+bw*.20,3.13,.11,"ОПТИКА",.30,bw*.41,Color("b9c9d8"))
		if k==3:f.word(x,3.13,.11,"OFFPRICE",.32,bw-.48,Color("cfadb0"))
	for x in [-span*.5,span*.5]:
		f.box(x,(HIGH-.2)*.5,.075,.39,HIGH-.2,.23,stone)
	f.panel(0.,HIGH-.202,.118,span,.075,FRAME)
	roof_word(f)
	if not distant:
		for x in [-w*.24,w*.25]:
			f.box(x,HIGH+.26,-.44,6.61,.066,.065,BLUE.darkened(.3))
			f.word(x,HIGH+.52,-.388,"ТОРГОВЫЙ ЦЕНТР",.43,6.6,BLUE)

static func roof_word(f):
	# Original schematic lettering, separate physical red sign and slender steel brackets.
	var y:=HIGH+.105
	var x:=-2.75
	for local_x in [-2.30,-.57,1.17,2.68]:
		f.box(local_x,y+.47,-.453,.051,.962,.077,TRIM)
	var strokes=[
		[[.0,0.,.0,1.63],[.0,1.63,.64,.60],[.64,.60,1.29,1.63],[1.29,1.63,1.29,0.]],
		[[.0,0.,.65,1.63],[.65,1.63,1.31,0.],[.23,.51,1.08,.51]],
		[[.0,0.,.58,1.63],[.58,1.63,1.27,1.63],[1.27,1.63,1.27,0.]]
	]
	for letter in strokes:
		for segment in letter:
			f.bar(x+segment[0],y+segment[1],x+segment[2],y+segment[3],-.34,.181,RED)
		x+=1.78
