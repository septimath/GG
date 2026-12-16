extends RefCounted
## Yurlovskiy 17B. The veterinary entrance uses the existing stepped footprint;
## it is not the grocery door or an opening through the building.
const F=preload("res://world/street_frame.gd")
const CELL=Vector2i(-1,-1)
const RING=[-85.9,-110.8,-96.9,-124.5,-99.3,-122.5,-104.0,-128.2,-111.3,-122.2,-96.3,-102.7]
const FLOOR=6.63
const TOP=8.17
const TILE=Color("b8b9b2")
const END=Color("9da19a")
const SILL=Color("515958")
const ROOF=Color("787e7b")
const GLASS=Color("73949f")
const WHITE=Color("e9e7de")
const GREEN=Color("41862d")
const FRAME=Color("326344")
const RED=Color("ae403e")
const YELLOW=Color("cfaa48")
const STEEL=Color("bcbfc0")
const SIGN=Color("40546f")

static func matches(p)->bool:
	if p[0]!=5 or p[1]!=0 or p[3].size()!=1 or p[3][0]!=6 or p[4].size()!=RING.size(): return false
	for i in RING.size():
		if not is_equal_approx(p[4][i],RING[i]): return false
	return true

static func replaces_label(pos:Vector2,label:String)->bool:
	return label=="Магнит" and pos.distance_squared_to(Vector2(-95.6,-114.8))<.0225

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
		var ground:float=region.altitude(center)
		var color:=Color(edits.get("-85.9,-110.8",TILE))
		entry.walls.append([[ring],"-85.9,-110.8",color,FLOOR])
		for i in ring.size():
			var a:=ring[i]
			var e:=ring[(i+1)%ring.size()]
			var mid:=(a+e)*.5
			var n:=Vector2(a.y-e.y,e.x-a.x).normalized()
			var f=F.new(b,Vector3(mid.x,ground,mid.y),atan2(n.x,n.y),letters if not distant else null)
			wall(f,a.distance_to(e),i,color,distant)
			if i==0 or i==2: footway(f,region,a.distance_to(e),i)
		roof(b,ring,p[5],ground+FLOOR,ROOF)
		var high:=PackedVector2Array([ring[2],ring[3],ring[4],ring[4].lerp(ring[5],.29),ring[2].lerp(ring[5],.69)])
		for i in high.size():
			var a:=high[i]
			var e:=high[(i+1)%high.size()]
			var mid:=(a+e)*.5
			var n:=Vector2(a.y-e.y,e.x-a.x).normalized()
			var f=F.new(b,Vector3(mid.x,ground,mid.y),atan2(n.x,n.y),letters if not distant else null)
			top_strip(f,a.distance_to(e),i,color,distant)
		roof(b,high,Geometry2D.triangulate_polygon(high),ground+TOP,ROOF.darkened(.10))
		# Keep the road and the polygon obstacle untouched. The adjacent ramp
		# and treads are standing surfaces (Batch emits their support faces).
		return polys.filter(func(other): return not matches(other))
	return polys

static func roof(b,ring:PackedVector2Array,indices,y:float,c:Color):
	b.kind=Vector2(4,0)
	b.tint=c
	for i in range(0,indices.size(),3):
		var a:=ring[indices[i]]
		var d:=ring[indices[i+1]]
		var e:=ring[indices[i+2]]
		if (d-a).cross(e-a)<0.:
			var temp=d
			d=e
			e=temp
		b.tri(Vector3(a.x,y,a.y),Vector3(d.x,y,d.y),Vector3(e.x,y,e.y))

static func wall(f,w:float,i:int,paint:Color,distant:bool):
	var c:Color=paint if i in [0,1,2] else paint.lerp(END,.63)
	f.panel(0.,2.93,0.,w,7.40,c)
	f.panel(0.,.23,.014,w,.94,SILL)
	f.box(0.,6.60,.054,w+.035,.105,.142,ROOF)
	if i in [0,1,2] and not distant: joints(f,w,.69,6.49,0.,c)
	match i:
		0:
			# The grocery shop is further along this front, not in the
			# recessed veterinary doors. The sign is text/geometry.
			f.box(-w*.19,3.76,.073,w*.51,.44,.16,WHITE.darkened(.24))
			f.word(-w*.19,3.83,.160,"ПЯТЁРОЧКА",.31,w*.45,RED)
			f.word(w*.328,3.77,.036,"ВЕТКЛИНИКА",.27,w*.31,WHITE)
			f.disc(-w*.438,3.76,.163,.27,RED,18)
			f.word(-w*.438,3.80,.171,"5",.36,.30,WHITE)
			opening(f,-w*.378,1.68,2.58,2.62,WHITE,3)
			for x in [-w*.135,w*.064,w*.255]: opening(f,x,1.90,1.97,1.63,WHITE,2)
			for j in 5: opening(f,w*(j/5.-.4),4.98,1.51,1.00,WHITE,2)
		1:
			opening(f,-.06,2.24,1.71,2.32,GREEN,2)
			for j in 7:
				var width:=1.77
				var yy:=.99-float(j)*.148
				f.box(0.,(yy-.26)*.5,1.09+float(j)*.209,width,yy+.26,.212,SILL)
				f.box(0.,yy+.007,1.153+float(j)*.209,width+.004,.036,.067,YELLOW)
			f.box(0.,.47,.48,w+.30,1.06,1.07,SILL)
		2:
			# Pale door and a real tall glass slot on this side of the notch.
			var xdoor:float=-w*.279
			var slot:float=w*.144
			opening(f,xdoor,2.43,1.52,2.69,WHITE,2)
			f.panel(xdoor,3.39,.051,1.37,.042,WHITE)
			opening(f,slot,3.45,1.05,4.48,WHITE,1)
			for j in 5: f.panel(slot,1.60+j*.74,.054,1.014,.055,WHITE)
			f.panel(slot,5.57,.073,.66,.257,SIGN)
			f.word(slot,5.59,.087,"КОРМА",.122,.65,WHITE)
			porch(f,w,distant)
		3:
			# Blank upper end with a few unevenly placed utility openings.
			opening(f,-w*.35,1.46,.81,.77,WHITE,1)
			opening(f,w*.11,2.21,1.71,.61,WHITE,2)
			f.panel(w*.26,1.67,.026,.94,2.17,SILL)
			f.disc(-w*.295,3.38,.052,.25,RED,16)
			f.word(-w*.295,3.427,.061,"5",.30,.31,WHITE)
		4,5:
			# Not in the dated views; do not invent extra shop entrances.
			for j in roundi(w/4.):
				opening(f,w*((j+.5)/roundi(w/4.)-.5),4.89,1.49,.97,WHITE,2)

static func footway(f,region,w:float,i:int):
	# Only pavement directly visible on the public frontage; don't claim
	# parking marks, curbs or paths beyond the photographed building.
	var l:float=-w*.5-(.31 if i==2 else .11)
	var r:float=w*.5+(.95 if i==2 else .35)
	var inner:=.19
	var outer:=3.39 if i==2 else 2.41
	var a:Vector3=f.at(l,0.,inner)
	var b:Vector3=f.at(r,0.,inner)
	var c:Vector3=f.at(r,0.,outer)
	var d:Vector3=f.at(l,0.,outer)
	a.y=region.altitude(Vector2(a.x,a.z))+.036
	b.y=region.altitude(Vector2(b.x,b.z))+.036
	c.y=region.altitude(Vector2(c.x,c.z))+.036
	d.y=region.altitude(Vector2(d.x,d.z))+.036
	f.b.kind=Vector2(10,0)
	f.b.tint=Color("827e74")
	f.b.quad(a,b,c,d,Vector3.UP,Vector2.ZERO,Vector2(r-l,outer-inner))

static func joints(f,w:float,lo:float,hi:float,z:float,c:Color):
	var cols:=ceili(w/.82)
	var rows:=ceili((hi-lo)/.58)
	var shade:=c.darkened(.16)
	for j in range(1,cols):
		f.panel(w*(j/float(cols)-.5),(hi+lo)*.5,z+.009,.012,hi-lo,shade)
	for j in range(1,rows):
		f.panel(0.,lerpf(lo,hi,j/float(rows)),z+.011,w,.012,shade)

static func opening(f,x:float,y:float,w:float,h:float,trim:Color,splits:int):
	f.box(x,y,.029,w+.12,h+.12,.088,trim)
	f.panel(x,y,.077,w,h,GLASS,6,0.,Vector2(w,maxf(h,1.)))
	for j in range(1,splits): f.panel(x+w*(j/float(splits)-.5),y,.087,.063,h,trim)
	f.box(x,y-h*.5-.064,.054,w+.16,.038,.139,SILL.lightened(.10))

static func top_strip(f,w:float,i:int,c:Color,distant:bool):
	f.panel(0.,(TOP+FLOOR)*.5,.015,w,TOP-FLOOR,c.darkened(.085))
	f.box(0.,TOP-.016,.067,w+.10,.095,.158,ROOF)
	if i==0:
		f.box(0.,7.08,.035,w*.76,.72,.122,SIGN)
		f.panel(0.,6.96,.105,w*.72,.22,WHITE.darkened(.05))
		f.word(0.,7.25,.108,"ВЕТКЛИНИКА «ВЫСОТА»",.204,w*.72,WHITE)
		if not distant: f.word(0.,6.984,.112,"КРУГЛОСУТОЧНО",.111,w*.65,SIGN)

static func porch(f,w:float,distant:bool):
	var x:float=-w*.342
	var y:=1.01
	var inner:=.18
	var outer:=2.52
	var start:=x+1.20
	var end:=w*.5+1.36
	var floor_z:=2.08
	f.box(x,.36,1.18,2.36,1.30,2.37,SILL)
	f.box(x,1.013,1.19,2.38,.052,2.39,SILL.lightened(.25))
	# Sloped opaque translucent-looking red roof without alpha overdraw.
	f.b.kind=Vector2(4,0)
	f.b.tint=RED
	var a:Vector3=f.at(x-1.59,3.88,outer)
	var b:Vector3=f.at(x+1.53,3.88,outer)
	var c:Vector3=f.at(x+1.53,4.41,inner)
	var d:Vector3=f.at(x-1.59,4.41,inner)
	f.b.quad(a,d,c,b,(c-a).cross(d-a).normalized())
	f.box(x,3.87,outer,3.13,.10,.12,FRAME)
	for i in [-1,1]:
		var xx:float=x+(1.40 if i==1 else -1.49)
		f.box(xx,2.44,outer-.08,.105,2.86,.104,FRAME)
		if not distant: f.tube(Vector3(xx,3.21,outer-.10),Vector3(xx,4.10,1.51),.037,FRAME)
	if not distant:
		for j in 7:
			var xx:=x-1.43+j*.47
			f.tube(Vector3(xx,3.87,outer),Vector3(xx,4.395,inner),.026,FRAME)
	# Path slopes down parallel to the wall; guardrails follow the actual
	# slope. Use triangles for actual height queries, not a decorative box.
	var low:=.075
	if end<=start: return
	var aa:Vector3=f.at(start,y,floor_z+1.02)
	var bb:Vector3=f.at(end,low,floor_z+1.02)
	var cc:Vector3=f.at(end,low,floor_z-.51)
	var dd:Vector3=f.at(start,y,floor_z-.51)
	f.b.kind=Vector2(4,0)
	f.b.tint=SILL.lightened(.23)
	f.b.quad(aa,dd,cc,bb,(cc-aa).cross(dd-aa).normalized())
	f.b.tint=SILL
	f.b.quad(aa,aa-Vector3.UP*(y+.24),bb-Vector3.UP*(low+.24),bb,f.normal)
	f.b.quad(dd,cc,cc-Vector3.UP*(low+.24),dd-Vector3.UP*(y+.24),-f.normal)
	if distant: return
	for zz in [floor_z-.47,floor_z+.96]:
		var from:=Vector3(start,y,zz)
		var to:=Vector3(end,low,zz)
		f.tube(from+Vector3.UP*.98,to+Vector3.UP*.98,.029,STEEL)
		f.tube(from+Vector3.UP*.58,to+Vector3.UP*.58,.017,STEEL)
		f.tube(from+Vector3.UP*.31,to+Vector3.UP*.31,.015,STEEL)
		for j in 7:
			var p:=from.lerp(to,j/6.)
			f.tube(p,p+Vector3.UP*.98,.019,STEEL)
