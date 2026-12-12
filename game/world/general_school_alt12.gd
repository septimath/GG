extends RefCounted
## Школа № 962, Алтуфьевское шоссе, 12к1. Three OSM parts, not a 5 m podium.
## The east entrance and gym glazing follow photos; see docs/general-school-alt12.md.
const District=preload("res://world/district.gd")
const Models=preload("res://art/models.gd")
const DOOR=Vector2(-1974.55,1652.4)
const ROSE=Color("da9c90")
const IVORY=Color("d9d9cf")
const TRIM=Color("ebeae4")
const METAL=Color("929fa8")
const PLINTH=Color("826c66")
const IRON=Color("343c44")
const GOLD=Color("f7c343")
const TAN=Color("b89b7b")
const BLUE=Color("385c9b")
const UP=Vector3.UP
# Signature = vertex count plus distributed control points. Check no other
# building against the individual corners until it passes the distance test.
const PARTS={
	5:[16,Vector2(-2023.5,1627.5),Vector2(-2022.1,1681.1),Vector2(-1973.9,1686.4),Vector2(-1975.2,1618.4)],
	4:[4,Vector2(-1992.7,1655.3),Vector2(-1992.7,1651.6),Vector2(-2009.1,1651.9),Vector2(-2008.7,1655.6)],
	8:[8,Vector2(-2011.4,1627.1),Vector2(-2023.5,1627.5),Vector2(-2022.1,1681.1),Vector2(-2008.7,1656.6)],
	11:[4,Vector2(-1992.,1686.8),Vector2(-1973.9,1686.4),Vector2(-1975.2,1618.4),Vector2(-1993.3,1618.8)]}
var b
var level:float
var tint:Color
var side:Vector3
var out:Vector3
var origin:Vector3
var yaw:float

static func matches(pts:PackedVector2Array,poly)->bool:
	if pts.is_empty() or pts[0].distance_squared_to(DOOR)>66.*66.: return false
	var kind=int(poly[0])
	if poly[1]!=0 or poly[3].size()!=1 or not PARTS.has(kind): return false
	var ref=PARTS[kind]
	if pts.size()!=ref[0]: return false
	for i in range(1,ref.size()):
		var seen=false
		for p in pts:
			if p.distance_squared_to(ref[i])<.81:
				seen=true
				break
		if not seen: return false
	return true

static func build(batch,entry,pts,poly,key,region,edits)->bool:
	if not matches(pts,poly): return false
	var kind=int(poly[0])
	# The outer duplicate otherwise protrudes 1 m through the glazed gallery.
	if kind==5: return true
	var m=new()
	m.b=batch
	m.level=region.altitude(DOOR)
	m.tint=Color(edits.get(key,edits.get("-2010.4,1680.8",ROSE)))
	var h:float={11:11.72,8:8.04,4:4.15}[kind]
	for i in pts.size():
		var a:Vector2=pts[i-1]
		var d:Vector2=pts[i]
		var n=Vector2(d.y-a.y,a.x-d.x).normalized()
		var mid=(a+d)*.5
		if Geometry2D.is_point_in_polygon(mid+n*.2,pts): n=-n
		m.origin=Vector3(mid.x,m.level,mid.y)
		m.yaw=atan2(n.x,n.y)
		m.out=Vector3(n.x,0,n.y)
		m.side=Vector3(n.y,0,-n.x)
		var low=minf(-.35,minf(region.altitude(a),region.altitude(d))-m.level-.36)
		m.wall(a.distance_to(d),low,h,kind)
		if kind==11 and n.x>.96: m.entrance(entry,key,region)
	m.roof(pts,poly[5],h)
	entry.walls.append([[pts],key,m.tint,h])
	return true

func at(x,y,z)->Vector3:
	return origin+side*x+UP*y+out*z

func box(x,y,z,w,h,depth,c,light=false):
	b.box(at(x,y,z),Vector3(w,h,depth),c,yaw,light)

# Camera-facing rectangles for repeating profiles: don't emit a box for
# each glazing bead. Only projecting sill, reveals and portal have depth.
func face(x,y,z,w,h,color,material=Vector2(4,0),tiles=Vector2.ONE):
	b.kind=material
	b.tint=color
	var a=at(x+w*.5,y-h*.5,z)
	var d=a-side*w
	b.quad(a,d,d+UP*h,a+UP*h,out,Vector2.ZERO,tiles)

func window(x,y,w,h,upper=false):
	face(x,y,.031,w+.20,h+.21,IRON)
	face(x,y,.049,w+.14,h+.14,TRIM)
	face(x,y,.062,w,h,IRON,Vector2(16,5))
	var mull=x+w*.183
	face(mull,y,.076,.073,h+.025,TRIM)
	if not upper: face(x,y+.24*h,.082,w,.066,TRIM)
	box(x,y-h*.5-.088,.098,w+.24,.08,.28,METAL)

func wall(w,lo,h,part):
	var long_wall=w>22.
	var front=out.x>.96 and part==11
	face(0,(lo+h)*.5,0,w,h-lo,tint,Vector2(16,4))
	face(0,(lo+.65)*.5,.008,w,.65-lo,PLINTH)
	face(0,2.50,.009,w,3.7,IVORY,Vector2(16,4))
	box(0,h-.19,.025,w,.31,.25,IVORY)
	box(0,h,.024,w+.10,.103,.38,METAL)
	if part==4:
		if w<10.: return
		face(0,2.15,.023,w-.9,2.41,IRON,Vector2(16,5),Vector2(10,1))
		for j in 11: box((j-5)*(w-.9)/10.,2.15,.077,.102,2.52,.153,TRIM)
		for y in [.92,2.86,3.38]: box(0,y,.10,w-.77,.09,.19,TRIM)
		return
	if not long_wall:
		# School stairs stop short of the blank end walls of the gym.
		if part==11 and w>16.:
			for x in [-5.95,5.95]:
				for k in 3: window(x,2.56+k*3.48,1.47,1.85)
		return
	var count=22 if part==11 else 16
	var step=w/count
	for j in count:
		var x=(j+.5-count*.5)*step
		if out.x<-.96 and part==11 and absf(x)<2.: continue
		var hall=part==8 and at(x,0.,0.).z>1654.
		var ww=2.06 if part==8 else 1.77
		face(x,.997,.019,ww+.2,.71,tint)
		if part==11: face(x,7.36,.018,ww+.2,.67,IVORY)
		if not (front and absf(x)<3.05):
			window(x,2.69 if hall else 2.45,ww,2.76 if hall else 2.1)
		window(x,5.99,ww,1.5 if hall else 2.13,hall)
		if part==11: window(x,9.45,ww,2.13)
	for s in [-1,1]:
		var px=s*(w*.5-.42)
		box(px,h*.5,.105,.112,h-.26,.116,METAL)
		for k in 3: box(px,1.34+k*2.85,.115,.17,.078,.164,IRON)

func roof(pts,ids,h):
	b.tint=Color("626b71")
	b.kind=Vector2(17,3)
	for j in range(0,ids.size(),3):
		var cap=[]
		for k in 3:
			var p=pts[int(ids[j+k])]
			cap.append(Vector3(p.x,level+h-.092,p.y))
		b.tri(cap[0],cap[1],cap[2])
	if h<5.: return
	var mid=Vector2(-1983.6,1652.6) if h>10. else Vector2(-2017.,1654.)
	for z in [-17.,17.]:
		var p=Vector3(mid.x+.02*z,level+h,mid.y+z)
		b.box(p+UP*.31,Vector3(1.38,.8,2.45),METAL,.02)
		b.box(p+UP*.74,Vector3(1.64,.11,2.68),IRON,.02)

func entrance(entry,key,region):
	# The Yandex card locates the entrance mid-way along the eastern wing.
	# Four white doors with two sidelights under a ribbed metal canopy.
	box(0,1.99,.74,5.83,3.18,1.58,TAN)
	for s in [-1,1]:
		box(s*2.618,.74,.77,.596,.67,1.59,PLINTH)
		for j in 4: face(s*2.61,1.12+j*.56,1.538,.58,.019,PLINTH)
	box(0,2.00,1.55,4.68,3.16,.11,TRIM)
	for x in [-1.98,-1.2,-.4,.4,1.2,1.98]:
		var w=.528 if absf(x)>1.7 else .717
		face(x,1.92,1.615,w,1.27,Color("586775"),Vector2(16,5))
		face(x,3.085,1.615,w,.855,Color("475764"),Vector2(16,5))
		if absf(x)>1.7: continue
		if absf(x)>.93:
			var handle=x-signf(x)*.234
			box(handle,1.46,1.717,.045,.30,.043,TRIM)
			for y in [1.32,1.62]: box(handle,y,1.66,.046,.048,.155,TRIM)
			face(x,1.984,1.627,.131,.131,GOLD)
	for x in [-1.6,-.8,0.,.8,1.6]: box(x,.845,1.611,.016,.81,.024,METAL)
	box(0,3.78,1.94,8.31,.53,4.02,METAL)
	for i in 6: box(0,3.568+.084*i,3.97,8.35,.037,.057,IRON)
	for x in [-2.,0.,2.]: box(x,3.493,2.76,.69,.059,.19,TRIM,true)
	box(0,3.851,4.04,1.24,.879,.148,TRIM)
	box(0,3.851,4.125,1.16,.796,.045,BLUE)
	District.sign_text(entry.node,at(0,3.764,4.172),yaw,"ШКОЛА № 962",.112,TRIM,42)
	for s in [-1,1]:
		# Two short angled flagstaffs and folded cloth strips.
		var pole=at(s*.55,3.72,4.05)
		var tip=at(s*.94,5.04,4.42)
		Models.limb(b,pole,tip,.027,.02,METAL)
		for j in 3:
			b.kind=Vector2(4,0)
			b.tint=[TRIM,BLUE,Color("b23136")][j] if s<0 else Color("ad2c40")
			var a=tip.lerp(pole,.055+j*.18)
			var d=tip.lerp(pole,.235+j*.18)
			var trail=(side*s*.21-UP*.71+out*.086)
			b.quad(d,a,a+trail,d+trail,out)
	box(0,.084,2.04,6.76,.728,4.1,TAN)
	box(0,.467,2.43,3.51,.036,1.57,IRON)
	for i in 3:
		var z=4.022+.334*i
		var y=.452-.15*i
		box(0,y-.244,z,6.79,.477,.351,TAN)
		box(0,y,z+.124,6.82,.029,.085,GOLD)
	for s in [-1,1]:
		var x=s*3.033
		for k in 5: box(x,.921,1.57+k*.61,.048,.978,.05,IRON)
		box(x,1.406,2.79,.052,.054,2.48,IRON)
		box(x,.537,4.922,.054,1.094,.056,IRON)
		Models.limb(b,at(x,1.4,4.01),at(x,1.069,4.922),.036,.036,IRON)
		for k in 8:
			var z=1.57+k*.305
			var y=.49 if k%2 else 1.38
			Models.limb(b,at(x,y,z),at(x,1.87-y,z+.305),.018,.018,IRON)
	var landing=PackedVector2Array()
	for v in [at(-3.4,0.,0.),at(3.4,0.,0.),at(3.4,0.,4.91),at(-3.4,0.,4.91)]:
		landing.append(Vector2(v.x,v.z))
	entry.walls.append([[landing],key,tint,4.1])
	# Follow the DEM instead of projecting a level slab out over the slope.
	for j in 3:
		var corners=[]
		for p in [at(-4.3,0,4.7+2*j),at(4.3,0,4.7+2*j),at(4.3,0,6.7+2*j),at(-4.3,0,6.7+2*j)]:
			corners.append(region.point(Vector2(p.x,p.z),.036))
		b.kind=Vector2(10,0)
		b.tint=Color("baaa94")
		b.quad(corners[0],corners[1],corners[2],corners[3],UP)
