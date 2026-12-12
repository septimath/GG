extends RefCounted
## Каргопольская, 11к1. Two clipped shop footprints and the slab behind them.
## Station s runs from the OZON corner towards the supermarket, in metres.
## Sources, observations and estimated dimensions: docs/kargopolskaya-11.md.
const District = preload("res://world/district.gd")
const UP = Vector3.UP
const NE = Vector2(-1771.5,738.2)
const CUT = Vector2(-1796.1,781.1)
const SW = Vector2(-1810.,805.9)
const BACK = Vector2(-1829.2,781.1)
const JOIN = Vector2(-1784.9,730.5)
const HIP = Vector2(-1808.,771.4)
const CAP = 4.67
const GREEN = Color("008353")
const RED = Color("d52b35")
const GRASS = Color("059347")
const MILK = Color("d3d3ce")
const METAL = Color("aab5bb")
const INK = Color("24353a")
const STONE = Color("9a9b97")
const FLOOR = Color("8b9095")
const ORANGE = Color("ee632d")
const WHITE = Color("f7f6ee")
var b
var entry
var region
var origin: Vector3
var along: Vector3
var out: Vector3
var yaw: float
var level: float
var tint: Color
var paint: bool

static func replaces_label(p:Vector2, text:String) -> bool:
	return (text=="Четыре лапы" and p.distance_squared_to(Vector2(-1783.6,753.3))<1.) or \
		(text=="Пятёрочка" and p.distance_squared_to(Vector2(-1798.7,777.8))<1.)

static func part(pts:PackedVector2Array, poly) -> int:
	if pts.is_empty() or (poly[0]!=5. and poly[0]!=63.) or poly[1]!=0.: return 0
	if not Rect2(-1836.,722.,66.,86.).has_point(pts[0]) or poly[3].size()!=1: return 0
	var slab:bool = poly[0]==63.
	var corners:Array
	if slab:
		corners = [JOIN,HIP,Vector2(-1819.8,764.7),Vector2(-1796.6,723.8)]
	elif pts.size()==6:
		corners = [NE,CUT,BACK,JOIN,HIP,Vector2(-1819.8,764.7)]
	else:
		corners = [SW,CUT,BACK,Vector2(-1835.2,791.5)]
	if pts.size()!=corners.size(): return 0
	for pin in corners:
		var found:=false
		for p in pts:
			if p.distance_squared_to(pin)<.25:
				found=true
				break
		if not found: return 0
	return 3 if slab else (1 if pts.size()==6 else 2)

static func build(batch, cell, pts:PackedVector2Array, poly, key, source, edits) -> bool:
	var id:=part(pts,poly)
	if id==0: return false
	var m=new()
	m.b=batch
	m.region=source
	m.entry=cell
	m.level=source.altitude(pts[0] if id==3 else NE)
	m.paint=edits.has(key)
	m.tint=Color(edits.get(key,GREEN if id==1 else MILK))
	# Preserve the original collision, altitude and paint record. Only the
	# visual mesh welds the 10 cm tile-rounding gap at the street corner.
	cell.walls.append([[pts],key,m.tint,poly[0]])
	var ring:=pts.duplicate()
	if id==2:
		for j in ring.size():
			if ring[j].distance_squared_to(CUT)<.25: ring[j]=CUT
	if id==3:
		m.residential(ring,poly[5])
	else:
		m.podium(ring,poly[5],id==1)
	return true

func align_wall(p:Vector2,q:Vector2,station:=0.) -> void:
	along=Vector3(q.x-p.x,0,q.y-p.y).normalized()
	out=UP.cross(along)
	yaw=atan2(out.x,out.z)
	origin=Vector3(p.x,level,p.y)-along*station

func at(s:float,y:float,d:float) -> Vector3:
	return origin+along*s+UP*y+out*d

func grade(s:float,d:float) -> float:
	var p:=at(s,0,d)
	return region.altitude(Vector2(p.x,p.z))-level

func box(s,y,d,w,h,depth,col,lit:=false) -> void:
	b.box(at(s,y,d),Vector3(w,h,depth),col,yaw,lit)

func face(s,y,d,w,h,col,kind:=Vector2(4,0),tiles:=Vector2.ONE,uv0:=Vector2.ZERO) -> void:
	b.tint=col
	b.kind=kind
	var a:=at(s-w*.5,y-h*.5,d)
	var z:Vector3=a+along*w
	b.quad(a,z,z+UP*h,a+UP*h,out,uv0,tiles)

func roof(ring,ids,h) -> void:
	b.tint=Color("707879")
	b.kind=Vector2(17,3)
	for i in range(0,ids.size(),3):
		var tri:=[]
		for j in 3:
			var p:Vector2=ring[int(ids[i+j])]
			tri.append(Vector3(p.x,level+h,p.y))
		b.tri(tri[0],tri[1],tri[2])

# Batch each run of cassettes as one face and a few inset shadow lines.
# None of the opaque shop cladding is a generated apartment-window texture.
func cladding(a:float,z:float,wall:Color,band:Color,street:bool) -> void:
	var w:=z-a
	var mid:=(a+z)*.5
	var low:=minf(grade(a,0),grade(z,0))-.48
	var n:=maxi(1,roundi(w/1.27))
	var skin:=tint if paint else wall
	face(mid,(low+CAP)*.5,0,w,CAP-low,skin,Vector2(17,0),Vector2(n,CAP),Vector2(0.,low))
	# Dark reveals, recess under the overhang, metal drip edge.
	for y in [-1.12,.01,1.18,2.39,3.56]:
		if y>low: face(mid,y,.021,w,.036,skin.darkened(.37))
	face(mid,3.38,.015,w,.47,skin.darkened(.31))
	var depth:=1.11 if street else .41
	box(mid,4.1,depth*.5-.04,w,1.08,depth,band)
	box(mid,3.565,depth*.5-.02,w,.065,depth+.02,band.darkened(.48))
	box(mid,CAP,.04,w,.085,depth*2.-.1,METAL.darkened(.23))
	for j in range(1,n):
		face(a+w*j/n,4.10,depth-.028,.018,1.03,band.darkened(.48))

func podium(ring,ids,north:bool) -> void:
	var split:=NE.distance_to(CUT)
	# No wall, parapet, or fascia across the internal clipping plane. The
	# other two interior edges abut the residential tower, not the street.
	for i in ring.size():
		var p:Vector2=ring[i]
		var q:Vector2=ring[i-1]
		if absf(q.y-CUT.y)<.2 and absf(p.y-CUT.y)<.2: continue
		var n:=Vector2(q.y-p.y,p.x-q.x).normalized()
		if Geometry2D.is_point_in_polygon((p+q)*.5+n*.23,ring):
			var swap:=p
			p=q
			q=swap
		var w:=p.distance_to(q)
		if p.distance_squared_to(NE)<.25 or p.distance_squared_to(CUT)<.25: continue
		if north and (p.distance_squared_to(HIP)<.25 or q.distance_squared_to(HIP)<.25): continue
		align_wall(p,q)
		var endcap:=north and q.distance_squared_to(NE)<.25
		cladding(0.,w,GREEN if endcap else MILK,RED if endcap else GRASS,false)
		if endcap:
			# Carry the projecting corner around the return without a gap.
			box(w+.52,4.1,.16,1.06,1.10,.4,RED)
			box(w+.52,CAP,.16,1.08,.078,.45,METAL.darkened(.23))
	roof(ring,ids,CAP-.02)
	if north:
		align_wall(NE,CUT)
		cladding(0.,31.6,GREEN,RED,true)
		cladding(31.6,split,MILK,GRASS,true)
		apron(0.,split)
		shops()
		for s in [40.45,43.47,46.49]: display_window(s)
	else:
		align_wall(CUT,SW,split)
		cladding(split,split+CUT.distance_to(SW),MILK,GRASS,true)
		apron(split,split+CUT.distance_to(SW))
		market()

func apron(a:float,z:float) -> void:
	# All tessellated strips share one rectangular lawn exclusion.
	var masks=b.paving
	if masks!=null:
		var center:=at((a+z)*.5,0.,2.26)
		masks.append([Vector2(center.x,center.z),Vector2((z-a)*.5,2.26),yaw])
		b.paving=null
	var n:=ceili((z-a)/2.)
	for i in n:
		var l:=lerpf(a,z,float(i)/n)
		var r:=lerpf(a,z,float(i+1)/n)
		for j in 2:
			var d0:=2.26*j
			var d1:=d0+2.26
			b.kind=Vector2(10,0)
			b.tint=Color("a2a3a0")
			b.quad(at(l,grade(l,d0)+.12,d0),at(r,grade(r,d0)+.12,d0),
				at(r,grade(r,d1)+.12,d1),at(l,grade(l,d1)+.12,d1),UP)
	b.paving=masks

func signboard(s:float,y:float,d:float,text:String,h:float,color:Color) -> void:
	District.sign_text(entry.node,at(s,y,d),yaw,text,h,color,90.)

func dot(s:float,y:float,d:float,r:float,col:Color) -> void:
	var center:=at(s,y,d)
	b.kind=Vector2(4,0)
	b.tint=col
	for j in 8:
		var a:=along.rotated(out,TAU*j/8.)*r
		var z:=along.rotated(out,TAU*(j+1)/8.)*r
		b.tri(center,center+z,center+a)

func shops() -> void:
	# Read left-to-right from the opposite pavement. The first three signs
	# share the same vestibule; there is no separate Lamoda storefront.
	signboard(24.05,4.12,1.15,"FIX price",.56,WHITE)
	signboard(18.32,4.12,1.15,"четыре лапы",.57,WHITE)
	box(21.48,4.13,1.109,.64,.65,.075,ORANGE)
	# Simple original paw motif, not a photograph or copied logotype.
	dot(21.48,4.055,1.155,.126,INK)
	for k in [-1.,0.,1.]: dot(21.48+k*.136,4.225-.058*absf(k),1.155,.049,INK)
	signboard(13.18,4.12,1.15,"lamoda",.55,WHITE)
	signboard(7.47,4.12,1.15,"АПТЕКА  РИГЛА",.47,Color("50cc77"))
	signboard(1.54,4.12,1.15,"OZON",.39,WHITE)
	for wh in [Vector2(.55,.18),Vector2(.18,.55)]:
		box(11.02,4.14,1.28,wh.x,wh.y,.13,Color("19ad55"),true)
	# Two-tone surround of the shared shop door and a wider pharmacy door.
	box(19.68,1.95,.077,2.12,2.55,.17,Color("51ac37"))
	portal(19.68,.82,1.44,ORANGE,2)
	portal(7.86,.77,2.02,Color("0d5e48"),2)
	landing(19.68,.82,3.02,4.23)
	landing(7.86,.77,3.58,4.83)
	for s in [22.94,13.26,2.04]: bin_at(s,1.96)

func portal(s:float,y:float,w:float,frame:Color,panes:int) -> void:
	box(s,y+1.12,.15,w+.35,2.28,.27,frame)
	face(s,y+1.07,.293,w,2.11,INK,Vector2(16,5),Vector2(panes,1))
	for u in range(1,panes):
		box(s-w*.5+w*u/panes,y+1.05,.316,.064,2.11,.067,Color("17634e"))
	for d in [-.104,.104]:
		box(s+d,y+.92,.388,.036,.54,.045,METAL)
		for h in [.67,1.17]: box(s+d,y+h,.351,.033,.033,.1,METAL)
	box(s,y+.05,.32,w+.12,.086,.12,INK)

func display_window(s:float) -> void:
	face(s,1.93,.025,2.04,2.40,STONE)
	face(s,1.93,.047,1.895,2.24,INK,Vector2(16,5))
	box(s,.77,.12,2.05,.084,.3,METAL)
	for u in [-.96,.96]: box(s+u,1.93,.074,.084,2.33,.15,WHITE)

# Four-sided rail with proper sloping cross section, not an upright box.
func beam(a:Vector3,z:Vector3,size:float,col:Color) -> void:
	var x:=(z-a).normalized()
	var r:=UP.cross(x).normalized()*size*.5
	var v:=x.cross(r).normalized()*size*.5
	b.tint=col
	b.kind=Vector2(4,0)
	for pair in [[r,v],[v,-r],[-r,-v],[-v,r]]:
		var p:Vector3=pair[0]
		var q:Vector3=pair[1]
		b.quad(a+p+q,z+p+q,z+p-q,a+p-q,p.normalized())

func rail(a:Vector3,z:Vector3) -> void:
	var n:=maxi(1,ceili(a.distance_to(z)/1.4))
	for j in n:
		b.box(a.lerp(z,float(j)/n)+UP*.453,Vector3(.043,.925,.043),METAL,yaw)
	for h in [.30,.57,.90]:
		beam(a+UP*h,z+UP*h,.048 if h>.8 else .03,METAL)

func incline(a:float,z:float,hi:float,lo:float,d:float,w:float) -> void:
	var p:=at(a,hi,d)
	var q:=at(z,lo,d)
	b.kind=Vector2(4,0)
	b.tint=FLOOR
	b.quad(p,q,q+out*w,p+out*w,UP)
	for offset in [0.,w]:
		var t:Vector3=out*offset
		b.quad(p+t,q+t,q+t-UP*.96,p+t-UP*.96,out if offset>.1 else -out)
		rail(p+t,q+t)
		b.box(q+t+UP*.45,Vector3(.043,.91,.043),METAL,yaw)

func landing(s:float,y:float,w:float,ramp:float) -> void:
	var a:=s+w*.5
	var z:=s-w*.5
	var bottom:=grade(a+1.42,1.73)+.12
	box(s,y-.51,.96,w,1.02,1.91,FLOOR)
	var n:=maxi(2,roundi((y-bottom)/.153))
	for j in n:
		var h:=lerpf(y,bottom,float(j+1)/n)
		box(a+.17+j*.34,h-.29,.96,.35,.58,1.91,STONE)
	rail(at(a+.34*n,bottom,1.89),at(a,y,1.89))
	rail(at(a,y,1.89),at(z,y,1.89))
	incline(z,z-ramp,y,grade(z-ramp,1.8)+.12,.34,1.55)

func bin_at(s:float,d:float) -> void:
	var p:=at(s,grade(s,d)+.11,d)
	b.tint=STONE
	b.kind=Vector2(4,0)
	for j in 10:
		var a:=Vector3.RIGHT.rotated(UP,TAU*j/10.)
		var z:=Vector3.RIGHT.rotated(UP,TAU*(j+1)/10.)
		b.quad(p+a*.24,p+z*.24,p+z*.26+UP*.63,p+a*.26+UP*.63,(a+z).normalized())
		b.quad(p+a*.26+UP*.63,p+z*.26+UP*.63,p+z*.201+UP*.63,p+a*.201+UP*.63,UP)
		b.tint=INK
		b.tri(p+UP*.56,p+z*.26+UP*.56,p+a*.26+UP*.56)
		b.tint=STONE

func market() -> void:
	const S=53.78
	const Y=.48
	box(S,1.99,.043,7.23,3.2,.22,GRASS.darkened(.22))
	portal(S,Y,5.96,Color("167553"),6)
	box(S,Y-.67,1.26,7.2,1.34,2.49,FLOOR)
	for i in 7:
		box(S,Y-.16*(i+1)-.34,2.65+i*.32,7.2,.68,.33,STONE)
	for d in [-3.54,0.,3.54]:
		rail(at(S+d,Y,2.46),at(S+d,Y-1.12,4.77))
	incline(S-3.6,S-10.9,Y,grade(S-10.9,2.4)+.12,.55,1.9)
	# Raised supermarket canopy. The front and ends flare at the top;
	# perimeter columns stand free of the green strip on the shop wall.
	for s in [S-6.22,S+6.22]:
		for d in [1.38,4.61]:
			var lo:=grade(s,d)
			box(s,(4.86+lo)*.5,d,.19,4.86-lo,.19,METAL)
			box(s,lo+.26,d,.31,.52,.31,STONE)
			if entry.has("solids"):
				var p:=at(s,0,d)
				District.StreetSolids.put(entry.solids,Vector2(p.x,p.z),.27)
	box(S,5.38,2.94,13.6,1.14,4.19,GRASS)
	for side in [-1.,1.]:
		var a:=at(S+side*6.8,4.81,5.035)
		var z:=at(S+side*7.4,5.95,5.035)
		b.kind=Vector2(4,0)
		b.tint=GRASS
		b.tri(a,z,z-along*side*.6)
		b.quad(a,z,z-out*4.19,a-out*4.19,side*along)
		b.tri(a-out*4.19,z-out*4.19,z-along*side*.6-out*4.19)
	signboard(S,5.40,5.116,"Пятёрочка",.57,WHITE)
	dot(S+2.48,5.4,5.091,.372,WHITE)
	dot(S+2.48,5.4,5.109,.303,RED)
	bin_at(S+4.16,3.85)
	bin_at(S-4.09,3.83)

# P-44: the shops occupy one storey, then 16 complete window courses. Keep
# the existing 63 m world ceiling for flight/collision and distant geometry.
const FIRST=4.7
const EAVE=62.
const ROWS=16
const STOREY=(EAVE-FIRST)/ROWS
const LODGE=Color("97a6ad")
const OCHRE=Color("c4ac79")

func residential(ring,ids) -> void:
	var wall:=tint if paint else Color("d1d6d5")
	var width:=JOIN.distance_to(HIP)
	for i in ring.size():
		var p:Vector2=ring[i]
		var q:Vector2=ring[i-1]
		var n:=Vector2(q.y-p.y,p.x-q.x).normalized()
		if Geometry2D.is_point_in_polygon((p+q)*.5+n*.23,ring):
			var swap:=p
			p=q
			q=swap
		align_wall(p,q)
		var w:=p.distance_to(q)
		var base:=minf(grade(0,0),grade(w,0))-.43
		face(w*.5,(63.+base)*.5,0,w,63.-base,wall,Vector2(8,0),Vector2(roundf(w/3.2)*3.25,64.05))
		box(w*.5,62.88,.04,w+.08,.24,.24,LODGE)
		if w<20.: continue
		if p.distance_squared_to(JOIN)<.25: continue
		# The courtyard elevation is an approximation; do not carry the
		# projecting street galleries around the ends of the house.
		face(w*.5,(FIRST+EAVE)*.5,.03,w,EAVE-FIRST,wall,Vector2(16,0),Vector2(16,ROWS))
		face(w*.5,2.07,.024,w,4.14,wall.darkened(.27),Vector2(16,1),Vector2(16,1))
	align_wall(JOIN,HIP)
	roof(ring,ids,63.)
	var blocks:=[[4.6,10.5],[21.,26.25],[26.25,31.5],[42.,width]]
	for pair in blocks:
		balcony(pair[0],pair[1])
	for start in [10.5,31.5]:
		var bay:=10.5/4.
		for j in 4:
			var mid:float=start+bay*(j+.5)
			face(mid,(FIRST+EAVE)*.5,.037,bay,EAVE-FIRST,wall,Vector2(16,1 if j in [1,2] else 0),Vector2(1,ROWS))
			if j in [1,2]:
				for row in ROWS:
					face(mid,FIRST+STOREY*row+.34,.062,1.39,.69,OCHRE)
	# A few individually offset compressor boxes in the lower courses, as
	# seen over the green street fascia. No nodes or per-frame processing.
	for ac in [[10.74,0],[19.06,1],[32.14,0],[41.48,1],[10.91,4],[32.0,3]]:
		var y:float=FIRST+STOREY*ac[1]+.62
		box(ac[0],y,.25,.8,.55,.4,MILK)
		face(ac[0]+.085,y,.465,.46,.4,INK)
		for k in 4: face(ac[0]+.085,y-.15+k*.10,.478,.46,.045,METAL)

func balcony(a:float,z:float) -> void:
	var points:=[at(a,FIRST,.04),at(a+.72,FIRST,1.04),at(z-.72,FIRST,1.04),at(z,FIRST,.04)]
	for j in 3:
		var p:Vector3=points[j]
		var q:Vector3=points[j+1]
		var n:=UP.cross(q-p).normalized()
		b.tint=LODGE
		b.kind=Vector2(16,3)
		b.quad(p,q,q+UP*(EAVE-FIRST),p+UP*(EAVE-FIRST),n,Vector2.ZERO,Vector2(4 if j==1 else 1,ROWS))
		b.kind=Vector2(4,0)
		for row in ROWS:
			var left:=p+UP*(STOREY*row+.08)+n*.031
			var right:=q+UP*(STOREY*row+.08)+n*.031
			b.tint=Color("596979")
			b.quad(left,right,right+UP*.118,left+UP*.118,n)
			b.tint=METAL
			b.quad(left+UP*.48,right+UP*.48,right+UP*.58,left+UP*.58,n)
	# Close the two ends of each projecting bay at roof and podium level.
	for h in [0.,EAVE-FIRST]:
		b.tint=FLOOR
		b.quad(points[0]+UP*h,points[1]+UP*h,points[2]+UP*h,points[3]+UP*h,UP if h>0 else -UP)
