extends RefCounted
## The other Otradnaya campus. The only passage is the mapped south gallery.
const F=preload("res://world/street_frame.gd")
const CELL=Vector2i(-4,4)
const VIEW=Vector2(-938.,1136.)
const LOOK=Vector2(-937.4,1110.)
const RING=[-972.8,1108.1,-961.7,1107.8,-961.7,1114.8,-912.4,1114.5,-912.4,1108.1,-903.7,1108.1,-903.7,1065.3,-912.4,1065.3,-912.4,1051.2,-962.7,1051.5,-962.7,1065.6,-972.8,1065.6,-921.5,1104.5,-954.0,1104.5,-954.3,1070.0,-921.5,1069.6]
const GALLERY=[-929.5,1104.5,-945.3,1104.5,-945.3,1114.5,-929.5,1114.5]
const WHITE=Color("e3e2d5")
const INK=Color("465c69")
const GLASS=Color("728f92")
const COLORS=[Color("d99a3c"),Color("ba452c"),Color("8b63a1"),Color("405c9d"),Color("4994a8"),Color("77a749")]

static func matches(p,i:int)->bool:
	if p[0]!=11.: return false
	return p[1]==0. and p[4]==RING if i==0 else p[1]==3. and p[4]==GALLERY

static func apply(b,entry:Dictionary,polys:Array,region,edits:Dictionary,distant:bool,letters)->Array:
	var main:=[]
	var gallery:=[]
	for p in polys:
		if matches(p,0): main=p
		elif matches(p,1): gallery=p
	if main.is_empty() or gallery.is_empty(): return polys
	var points:=PackedVector2Array()
	for i in range(0,RING.size(),2): points.append(Vector2(RING[i],RING[i+1]))
	var outer:=points.slice(0,12)
	var court:=points.slice(12)
	var base:float=region.altitude(LOOK)
	var key:="%.1f,%.1f"%[RING[0],RING[1]]
	var paint:=Color(edits.get(key,WHITE))
	walls(b,region,outer,false,base,paint,distant)
	walls(b,region,court,true,base,paint,distant)
	# Notch from the courtyard through the south slab. Pedestrians may pass
	# at ground level, unlike an intact generic OSM extrusion.
	var room:=PackedVector2Array([Vector2(-954.1,1104.9),Vector2(-954.3,1070.),Vector2(-921.5,1069.6),Vector2(-921.5,1104.9),Vector2(-929.45,1104.9),Vector2(-929.45,1116.),Vector2(-945.35,1116.),Vector2(-945.35,1104.9)])
	var shape:=Geometry2D.clip_polygons(outer,room)
	if shape.size()==1: entry.walls.append([[shape[0]],key,paint,11.])
	else: entry.walls.append([[outer,court],key,paint,11.])
	var indices:Array=main[5]
	b.kind=Vector2(4,0)
	b.tint=Color("727d7b")
	for i in range(0,indices.size(),3):
		var p:=points[int(indices[i])]
		var q:=points[int(indices[i+1])]
		var r:=points[int(indices[i+2])]
		b.tri(Vector3(p.x,base+11.,p.y),Vector3(q.x,base+11.,q.y),Vector3(r.x,base+11.,r.y))
	var frame=F.new(b,Vector3(LOOK.x,base,LOOK.y),0.,letters if not distant else null)
	frame.box(0.,3.03,-.67,15.93,.23,10.25,paint)
	for row in [-4.8,3.5]:
		for j in 6:
			var x:=float(j-2.5)*2.76
			frame.box(x,1.53,row,.39,3.07,.39,COLORS[j])
			frame.box(x,.30,row,.44,.60,.44,Color("8b9490"))
			if not distant:
				var pole:=frame.at(x,0.,row)
				preload("res://world/street_solids.gd").put(entry.solids,Vector2(pole.x,pole.z),.23)
	if not distant:
		var m:=F.new(b,Vector3(LOOK.x,base,1069.87),0.,letters)
		for x in [-8.,8.]:
			m.box(x,1.68,.32,3.87,3.2,.56,Color("4c7da1"))
			m.panel(x,1.47,.64,2.25,2.38,INK,6,0.)
			m.box(x,3.46,1.02,4.21,.22,2.05,Color("d9a454"))
			for k in 3: m.box(x,.45-k*.14,.60+k*.35,4.3,.2,.48,Color("8e9391"))
		m.word(0.,3.91,.11,"ШКОЛА № 950",.37,5.4,INK)
		for i in 8:
			var z:=1070.1+i*4.8
			b.kind=Vector2(22,0)
			b.tint=Color("87827a")
			var a:=Vector2(-953.9,z)
			var d:=Vector2(-921.6,z)
			b.quad(region.point(a,.115),region.point(d,.115),region.point(d+Vector2(0.,4.82),.115),region.point(a+Vector2(0.,4.82),.115),Vector3.UP)
			if b.paving!=null: b.paving.append([Vector2(-937.75,z+2.41),Vector2(16.15,2.41),0.])
		for i in 12:
			var z:=1108.4+i*2.63
			var half:=7.7 if i<5 else 3.7
			var a:=Vector2(-937.4-half,z)
			var d:=Vector2(-937.4+half,z)
			var u:=d+Vector2(0.,2.65)
			var v:=a+Vector2(0.,2.65)
			b.kind=Vector2(22,0)
			b.tint=Color("837e73")
			b.quad(region.point(a,.14),region.point(d,.14),region.point(u,.14),region.point(v,.14),Vector3.UP)
			if b.paving!=null: b.paving.append([Vector2(-937.4,z+1.32),Vector2(half,1.33),0.])
		for side in [-1.,1.]:
			var point:=Vector2(-937.4+side*6.35,1120.3)
			var bench=F.new(b,region.point(point),.03)
			var slat:=Color("9d6542") if side<0. else Color("343c48")
			b.seat_line(bench.at(0.,.523,.061),bench.yaw+PI,3,.595)
			for x in [-.79,.79]: bench.box(x,.25,0.,.18,.47,.49,Color("c7cac4"))
			for k in 3:
				bench.box(0.,.49,-.16+k*.13,1.86,.066,.11,slat)
				bench.box(0.,.69+k*.11,-.245,1.86,.079,.055,slat)
	return polys.filter(func(p):return p!=main and p!=gallery)

static func walls(b,region,ring:PackedVector2Array,inside:bool,base:float,paint:Color,distant:bool):
	for i in ring.size():
		var p:=ring[i-1]
		var q:=ring[i]
		var d:=q-p
		var w:=d.length()
		if w<.12: continue
		var mid:=(p+q)*.5
		var out:=Vector2(d.y,-d.x)/w
		if Geometry2D.is_point_in_polygon(mid+out*.15,ring)!=inside: out=-out
		var f=F.new(b,Vector3(mid.x,base,mid.y),atan2(out.x,out.y))
		var bottom:float=minf(region.altitude(p),region.altitude(q))-base-.25
		var open:bool=mid.y>1103. and absf(p.y-q.y)<.8 and w>26. and mid.x>-962. and mid.x<-912.
		var bays:=maxi(1,roundi(w/3.08))
		var span:=w/bays
		var top:=11.
		if open:
			var center:float=(-937.4-mid.x)*f.right.x
			var half:=7.9
			var left:=center-half
			var right:=center+half
			f.panel(0.,(top+3.)*.5,0.,w,top-3.,paint)
			f.panel((-w*.5+left)*.5,(3.+bottom)*.5,0.,left+w*.5,3.-bottom,paint)
			f.panel((w*.5+right)*.5,(3.+bottom)*.5,0.,w*.5-right,3.-bottom,paint)
		else:
			f.panel(0.,(top+bottom)*.5,0.,w,top-bottom,paint)
			f.panel(0.,(.37+bottom)*.5,.036,w,.37-bottom,Color("838e87"))
		f.box(0.,10.94,.07,w,.14,.25,paint)
		if w<7.5: continue
		for j in bays:
			var x:=span*(j+.5-bays*.5)
			var border:=x-span*.49
			var color:Color=COLORS[posmod(j+i*2,COLORS.size())]
			for r in 3:
				var y:=1.63+r*3.04
				if open and r==0 and absf(f.at(x,0.,0.).x+937.4)<8.2: continue
				f.panel(x,y,.092,span*.80,1.96,paint.lightened(.06))
				f.panel(x,y,.157,span*.707,1.83,GLASS,6,0.)
				for fraction in [-.18,.055,.255]:
					f.panel(x+span*fraction,y,.218,.043,1.84,paint)
				f.panel(x,y+.46,.220,span*.723,.047,paint)
				if (inside or open or i%2==0) and (r!=0 or not open):
					fin(f,border,y+.02,color,distant,inside or open)
			f.panel(x,10.29,.042,span*.76,.40,Color("a5b8b6"))

static func fin(f,x:float,y:float,color:Color,distant:bool,observed:=false):
	# The exact south/courtyard photo shows the colored insert occupying
	# roughly one fifth of a window bay. Do not transfer the wider profile
	# to the unsupported side and rear elevations.
	var half:=.30 if observed else .18
	var tip:=.37 if observed else .30
	if distant:
		f.panel(x,y,.09,.37 if observed else .21,2.44,color)
		return
	var a:Vector3=f.at(x,y+1.40,.04)
	var d:Vector3=f.at(x,y-1.39,.04)
	f.b.kind=Vector2(4,0)
	f.b.tint=color.lightened(.10)
	f.b.tri(a,d,f.at(x-half,y,tip))
	f.b.tint=color.darkened(.14)
	f.b.tri(d,a,f.at(x+half,y,tip))
