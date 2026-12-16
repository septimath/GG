extends RefCounted
## Декабристов, 15А. Contour of OSM 27505449, not the adjacent Baykonur or MAL.
## Two documented panorama sides; dimensions of apertures are visual estimates.
const Solids=preload("res://world/street_solids.gd")
const FOOTPRINT=[-942.6,499.7,-974.8,480.9,-998.9,523.1,-966.7,541.6]
const ANCHOR:=Vector2(-971.,511.)
const ENTRY:=Vector2(-948.17,509.38)
const BLUE:=Color("315b88")
const PLINTH:=Color("303b43")
const BAR:=Color("8d9797")
const ROOF:=Color("59636a")
const SIGN:=Color("202830")
const HEIGHT:=7.35
const CROWN:=9.75
var batch
var center:Vector2
var origin:Vector3
var yaw:float
var outward:Vector3
var across:Vector3
var width:float
var cladding:Color
var base_y:float

static func matches(poly:Array)->bool:
	if poly[0]!=8. or poly[1]!=0. or poly[3].size()!=1 or int(poly[3][0])!=4 or poly[4].size()!=FOOTPRINT.size(): return false
	for i in FOOTPRINT.size():
		if absf(float(poly[4][i])-FOOTPRINT[i])>.045: return false
	return true

static func build(b,cell,points:PackedVector2Array,poly:Array,region,key:String,edits:Dictionary,letters,distant:bool)->bool:
	if not matches(poly): return false
	var m=new()
	m.batch=b
	m.base_y=region.altitude(ANCHOR)
	m.cladding=Color(edits.get(key,BLUE.to_html(false)))
	for edge in points.size():
		m.frame(points[edge],points[(edge+1)%4])
		m.skin(edge,distant,region)
		if edge==3: m.front(cell,region,letters,distant)
		elif edge==0 and not distant: m.north_details()
	b.kind=Vector2(4,0)
	b.tint=ROOF
	for i in range(0,poly[5].size(),3):
		var tri:=[]
		for j in 3:
			var p:=points[int(poly[5][i+j])]
			tri.append(Vector3(p.x,m.base_y+HEIGHT,p.y))
		b.tri(tri[0],tri[1],tri[2])
	m.tower(points[0].lerp(ANCHOR,.072),distant)
	m.roof_monitor(distant)
	# Reuse the world footprint and paint key. Roof support is actual geometry.
	cell.walls.append([[points],key,m.cladding,HEIGHT])
	return true

func frame(a:Vector2,d:Vector2):
	center=(a+d)*.5
	var normal:=(d-a).normalized().orthogonal()
	if normal.dot(center-ANCHOR)<0.: normal=-normal
	outward=Vector3(normal.x,0.,normal.y)
	across=Vector3(normal.y,0.,-normal.x)
	yaw=atan2(normal.x,normal.y)
	origin=Vector3(center.x,base_y,center.y)
	width=a.distance_to(d)

func at(x:float,y:float,z:float)->Vector3:
	return origin+across*x+Vector3.UP*y+outward*z

func box(x:float,y:float,z:float,w:float,h:float,d:float,col:Color,lit:=false):
	batch.box(at(x,y,z),Vector3(w,h,d),col,yaw,lit)

func flat(x:float,y:float,z:float,w:float,h:float,col:Color,kind:=4):
	batch.kind=Vector2(kind,0.)
	batch.tint=col
	var p=at(x+w*.5,y,z)
	var q=p-across*w
	var up=Vector3.UP*h
	batch.quad(p,q,q+up,p+up,outward,Vector2.ZERO,Vector2(w,h))

func skin(edge:int,distant:bool,region):
	var p:=at(-width*.5,0.,0.)
	var q:=at(width*.5,0.,0.)
	var footing:=minf(base_y,minf(region.altitude(Vector2(p.x,p.z)),region.altitude(Vector2(q.x,q.z))))-base_y-.40
	if edge==3:
		flat(0.,footing,0.,width,.58-footing,PLINTH)
		if distant:
			flat(0.,.58,0.,width,3.04,Color("3e4849"))
			flat(0.,3.62,0.,width,3.55,Color("859596"),6)
	else:
		flat(0.,footing,0.,width,.38-footing,PLINTH)
		var side:=cladding if distant else cladding.darkened(.04)
		if edge==0 and not distant:
			flat(0.,.38,0.,width,3.83,side)
			flat(0.,5.761,0.,width,1.409,side)
		else:
			flat(0.,.38,0.,width,6.79,side)
	flat(0.,7.17,.02,width,.18,ROOF)
	if not distant:
		box(0.,7.29,.025,width+.055,.14,.115,ROOF)
		if edge in [1,2]:
			# Unphotographed west/south returns: only restrained metal joints.
			# Do not extrapolate the entrance or signage around the building.
			for i in range(1,roundi(width/2.45)):
				var x=-width*.5+float(i)*2.45
				flat(x,.52,.013,.024,6.62,cladding.darkened(.18))

func front(cell,region,letters,distant:bool):
	var door_x:=across.dot(Vector3(ENTRY.x-center.x,0.,ENTRY.y-center.y))
	var n:=roundi(width/1.4)
	var pitch:=width/n
	if distant:
		flat(door_x,0.,.039,6.8,4.55,SIGN)
		flat(0.,.64,.028,width,2.75,Color("435355"))
		return
	# Each pane and mullion fills a disjoint rectangle. Thin lines laid over
	# the old face flickered under narrow depth buffers on some WebGL devices.
	const STRIP=.105
	for i in n:
		var x=-width*.5+i*pitch
		var mid=x+pitch*.5
		var wall:=SIGN if absf(mid-door_x)<3.2 else (Color("677270") if i%5 in [1,3] else Color("48575b"))
		flat(x+STRIP*.5,.58,0.,STRIP,2.93,PLINTH)
		flat(mid+STRIP*.5,.58,0.,pitch-STRIP,2.93,wall,4 if absf(mid-door_x)<3.2 else 6)
		flat(x+STRIP*.5,3.62,0.,STRIP,3.55,BAR)
		var pane:=Color("99a5a5").darkened(float(i%5)*.03)
		flat(mid+STRIP*.5,3.62,0.,pitch-STRIP,1.81,pane,6)
		flat(mid+STRIP*.5,5.43,0.,pitch-STRIP,.088,BAR)
		flat(mid+STRIP*.5,5.518,0.,pitch-STRIP,1.652,pane.darkened(.10 if i%11 in [4,8] else .005),6)
	flat(0.,3.51,0.,width,.11,BAR)
	for segment in [[-width*.5,door_x-3.74],[door_x+3.74,width*.5]]:
		awning(segment[0],segment[1])
	portal(door_x,cell,region,letters)
	apron(region)

func apron(region):
	# Public passage directly in front of the glass. Follow existing ground,
	# excluding the neighbouring frontages and the public road.
	var masks=batch.paving
	batch.paving=null
	for row in [[.025,1.10,Color("858580")],[1.10,14.7,Color("62676a")]]:
		var z0:float=row[0]
		var z1:float=row[1]
		var span:=width*.495
		var a:=at(span,0.,z0)
		var b:=at(-span,0.,z0)
		var c:=at(-span,0.,z1)
		var d:=at(span,0.,z1)
		for j in 8:
			var a0=a.lerp(b,float(j)/8.)
			var a1=a.lerp(b,float(j+1)/8.)
			var b1=d.lerp(c,float(j+1)/8.)
			var b0=d.lerp(c,float(j)/8.)
			var small:=z0<.1
			batch.kind=Vector2(8 if small else 4,0)
			batch.tint=Color(row[2]).lightened(0.003*float((j*3)%5))
			batch.quad(region.point(Vector2(a0.x,a0.z),.053),region.point(Vector2(a1.x,a1.z),.053),
				region.point(Vector2(b1.x,b1.z),.053),region.point(Vector2(b0.x,b0.z),.053),Vector3.UP,
				Vector2(float(j)*span*.25,z0),Vector2(float(j+1)*span*.25,z1))
		if masks!=null:
			var middle:=at(0.,0.,(z0+z1)*.5)
			masks.append([Vector2(middle.x,middle.z),Vector2(span,(z1-z0)*.5),yaw])
	batch.paving=masks

func awning(left:float,right:float):
	var a:=at(right,3.28,1.20)
	var b:=at(left,3.28,1.20)
	var c:=at(left,3.88,.04)
	var d:=at(right,3.88,.04)
	batch.kind=Vector2(4,0)
	batch.tint=Color("858e93")
	batch.quad(a,b,c,d,((d-a).cross(b-a)).normalized())
	box((left+right)*.5,3.266,1.19,right-left,.088,.09,PLINTH)
	# Fold lines on the daylight-facing roof, not extra glass or decals.
	for i in floori((right-left)/.62):
		var x=left+(i+.5)*.62
		var ridge:=at(x,3.31,1.18)
		var back:=at(x,3.88,.07)
		var delta:=across*.021
		batch.kind=Vector2(4,0)
		batch.tint=Color("a0a6a9")
		batch.quad(ridge+delta,ridge-delta,back-delta,back+delta,Vector3.UP)

func portal(x:float,cell,region,letters):
	var before:=at(x,0.,0.)
	var grade:float=region.altitude(Vector2(before.x,before.z))-base_y
	flat(x,grade+2.84,.14,5.86,.45,SIGN)
	flat(x,grade+.11,.14,5.86,.08,SIGN)
	flat(x,grade+.19,.14,.20,2.65,SIGN)
	for edge in [-1.,1.]:
		flat(x+edge*2.465,grade+.19,.14,.93,2.65,SIGN)
	for side in [-1.,1.]:
		flat(x+side*1.05,grade+.19,.14,1.90,2.63,Color("273438"),6)
		flat(x+side*1.05,grade+2.82,.14,1.9,.02,BAR)
		flat(x+side*.17,grade+1.31,.218,.058,.31,Color("c2c4bd"))
		flat(x+side*2.13,grade+.20,.213,.075,2.66,BAR)
		var pin:=at(x+side*2.84,0.,2.05)
		var local_ground:float=region.altitude(Vector2(pin.x,pin.z))-base_y-.035
		box(x+side*2.84,(local_ground+3.57)*.5,2.05,.46,3.57-local_ground,.49,SIGN)
		Solids.put(cell.solids,Vector2(pin.x,pin.z),.32)
	box(x,3.91,1.28,7.30,.53,2.75,SIGN)
	box(x,4.23,1.29,7.40,.105,2.82,PLINTH)
	# Thin carrier frame visible in the 2026 photo. No frozen thermometer reading.
	box(x,5.35,.255,6.0,.077,.07,PLINTH)
	for side in [-1.,1.]:
		box(x+side*2.73,4.78,.255,.075,1.13,.075,PLINTH)
	box(x,5.48,.249,1.31,.42,.082,SIGN)
	for side in [-1.,1.]:
		box(x+side*1.55,3.63,1.16,.38,.052,.17,Color("bfb8a1"),true)
	if letters:
		letters.line(at(x,4.095,2.742),yaw,"ФЕРМЕРСКИЙ РЫНОК",.342,6.8,Color("eceeed"))
		letters.line(at(x,3.799,2.742),yaw,"ОТРАДНОЕ",.228,4.6,Color("eceeed"))

func north_details():
	for i in 10:
		var x=(i-4.5)*width/10.
		var milk:=Color("c8ceca")
		var glass:=Color("748588")
		const Z=0.
		var width_gap:float=(width/10.-1.79)*.5
		for side in [-1.,1.]:
			flat(x+side*(.895+width_gap*.5),4.21,0.,width_gap,1.551,cladding.darkened(.04))
		flat(x,4.21,Z,1.79,.105,milk)
		flat(x,5.66,Z,1.79,.101,milk)
		for j in [x-.842,x+.842]:
			flat(j,4.315,Z,.106,1.345,milk)
		for j in 3:
			var x0=x-.789+j*.526
			flat(x0+.243,4.315,Z,.486,1.345,glass,6)
			flat(x0+.506,4.315,Z,.040,1.345,milk)
	var brief:=Color("aaaeb0")
	box(0.,7.18,.126,width,.18,.30,brief)
	box(-width*.225,7.88,-.55,6.6,.35,.57,brief)
	box(width*.09,7.70,-.7,4.3,.44,.75,ROOF)

func roof_monitor(distant:bool):
	var x:=1.6
	var z:=-4.1
	box(x,HEIGHT+.77,z,4.6,1.55,3.1,Color("59696f"))
	if distant: return
	flat(x,HEIGHT+.13,z+1.57,3.86,1.23,Color("797e63"),6)
	for j in [-1,0,1]:
		flat(x+j*1.28,HEIGHT+.13,z+1.605,.055,1.23,PLINTH)
	box(x,HEIGHT+1.57,z,4.71,.14,3.20,ROOF)

func tower(p:Vector2,distant:bool):
	var hub:=Vector3(p.x,base_y,p.y)
	var parts:=10 if distant else 18
	var radius:=1.89
	for i in parts:
		var a:Vector3=Vector3(cos(TAU*i/parts),0.,sin(TAU*i/parts))
		var d:=Vector3(cos(TAU*(i+1)/parts),0.,sin(TAU*(i+1)/parts))
		var h0:=hub+Vector3.UP*(HEIGHT-.26)
		var h1:=hub+Vector3.UP*CROWN
		batch.kind=Vector2(4,0)
		batch.tint=cladding.lightened(.025*(i%3))
		batch.quad(h0+d*radius,h0+a*radius,h1+a*radius,h1+d*radius,(a+d).normalized())
		batch.tint=ROOF
		batch.tri(h1,h1+a*radius,h1+d*radius)
