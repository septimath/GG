extends RefCounted
## School 950, Dekabristov 40. Two classroom masses and a low link.
## Sources, date limits and the diagram match: docs/school-950-dekabristov40.md.
const F=preload("res://world/street_frame.gd")
const CELL=Vector2i(-1,4)
const VIEW=Vector2(-64.,1213.)
const DOOR=Vector2(-41.14,1230.05)
const ENTRANCE_LENGTH=20.
const BONE=Color("e6e2d7")
const LIGHT_BONE=Color("eae7db")
const TEAL=Color("75bdbd")
const PLINTH=Color("323d41")
const FRAME=Color("273c42")
const GLASS=Color("527581")
const ROOF=Color("60686a")
const METAL=Color("a4b0ad")
const STONE=Color("aeaca3")
const PARTS=[
	[15.,12,[-29.2,1294.4,-22.2,1281.4]], # outer aggregate, also the four-storey west wing
	[11.,4,[-5.1,1231.1,-33.3,1215.7]], # north-east wing
	[4.,4,[-53.,1264.3,-47.3,1267.6]], # connector between the two wings
]
# The outer aggregate includes both wings and the link but has one height.
# Render its independently traced classroom strip at 15 m; preserve the union
# as collision ownership, never as an overlapping 15 m visual cube.
const WEST=[
	Vector2(-29.2,1294.4),Vector2(-22.2,1281.4),
	Vector2(-92.2,1242.8),Vector2(-99.6,1255.9)
]

static func part(poly)->int:
	if poly[1]!=0 or poly[3].size()!=1: return -1
	for i in PARTS.size():
		var signature:Array=PARTS[i]
		if poly[0]==signature[0] and poly[3][0]==signature[1] and poly[4].slice(0,4)==signature[2]: return i
	return -1

static func ring(poly:Array)->PackedVector2Array:
	var result:=PackedVector2Array()
	for i in range(0,poly[4].size(),2): result.append(Vector2(poly[4][i],poly[4][i+1]))
	return result

static func apply(b,entry:Dictionary,polys:Array,region,edits:Dictionary,distant:bool,letters)->Array:
	var matched:Dictionary={}
	for poly in polys:
		var i:=part(poly)
		if i>=0: matched[i]=poly
	if matched.size()!=PARTS.size(): return polys
	var base:float=region.altitude(DOOR)
	var outlines:Array[PackedVector2Array]=[]
	var paint=Color(edits.get("-29.2,1294.4",BONE))
	for i in PARTS.size():
		var outline:=ring(matched[i])
		outlines.append(outline)
		var p:Vector2=outline[0]
		entry.walls.append([[outline],"%.1f,%.1f"%[p.x,p.y],paint,PARTS[i][0]])
	var front:=PackedVector2Array(WEST)
	var link:PackedVector2Array=outlines[2]
	var visible_shapes:Array[PackedVector2Array]=[front,outlines[1],link]
	for i in visible_shapes.size():
		wing(b,region,visible_shapes[i],base,PARTS[i][0],[4,3,1][i],i,paint,distant)
	entrance(b,region,base,letters,distant)
	return polys.filter(func(p): return part(p)<0)

static func wing(b,region,shape:PackedVector2Array,base:float,height:float,floors:int,n:int,paint:Color,distant:bool):
	for i in shape.size():
		var a:=shape[i-1]
		var c:=shape[i]
		var length:=a.distance_to(c)
		var center:=(a+c)*.5
		var normal:=Vector2(c.y-a.y,a.x-c.x)/length
		if Geometry2D.is_point_in_polygon(center+normal*.1,shape): normal=-normal
		var f=F.new(b,Vector3(center.x,base,center.y),atan2(normal.x,normal.y))
		var bottom:float=minf(region.altitude(a),region.altitude(c))-base-.2
		var court:bool=n==0 and normal.y<-.6 and length>55.
		var door_side:bool=n==1 and absf((Vector3(DOOR.x,base,DOOR.y)-f.origin).dot(f.normal))<.10
		f.panel(0.,(height+bottom)*.5,0.,length,height-bottom,paint)
		f.panel(0.,(.68+bottom)*.5,.022,length,.68-bottom,PLINTH)
		f.box(0.,height-.075,.039,length,.15,.17,ROOF)
		if length<6.: continue
		var bays:=maxi(2,roundi(length/(4.1 if floors==4 else 3.7)))
		var w:=length/bays
		var door_x:float=(Vector3(DOOR.x,base,DOOR.y)-f.origin).dot(f.right) if door_side else 0.
		for bay in bays:
			var x:float=(bay+.5-bays*.5)*w
			var stair:bool=(court and (bay==4 or bay==11 or bay==14)) or (door_side and (bay==1 or bay==7))
			var joint:bool=n==0 and court and absf(x)<4.6
			for row in floors:
				var y:=1.96+float(row)*(height-2.15)/floors
				if door_side and row<2 and absf(x-door_x)<ENTRANCE_LENGTH*.5+w*.51: continue
				if joint and row==0: continue
				var teal:bool=not stair and ((bay+row*2)%7 in [0,1,5] or (court and (bay+row)%4==0))
				if teal:
					var span:=2 if bay+1<bays and (bay+row*2)%7==0 else 1
					f.panel(x+(span-1)*w*.5,y,.039,span*w-.19,2.04,TEAL)
				if stair:
					window(f,x,y-.38,minf(w*.78,3.08),.64,distant,true)
					if not distant: window(f,x,y+.71,minf(w*.74,2.92),.60,true,true)
				elif n==1 and not door_side and length<33.:
					# Street-side trim is visibly interrupted by quiet wall panels.
					if (bay+row)%7!=0: window(f,x,y,minf(w*.73,2.69),1.61,distant,false)
				else:
					window(f,x,y,minf(w*.76,2.98),1.72,distant,false)
		if not distant:
			for seam in range(1,bays):
				f.panel((seam-bays*.5)*w,(height+.75)*.5,.013,.014,height-.75,paint.darkened(.15))
	b.kind=Vector2(4,0)
	b.tint=ROOF
	var faces=Geometry2D.triangulate_polygon(shape)
	for i in range(0,faces.size(),3):
		var a:=shape[faces[i]]
		var c:=shape[faces[i+1]]
		var d:=shape[faces[i+2]]
		b.tri(Vector3(a.x,base+height,a.y),Vector3(c.x,base+height,c.y),Vector3(d.x,base+height,d.y))

static func window(f,x:float,y:float,w:float,h:float,distant:bool,stair:bool):
	f.panel(x,y,.058,w+.15,h+.14,FRAME)
	f.panel(x,y,.072,w,h,GLASS,6,0.,Vector2(2.,1.))
	if stair:
		f.panel(x,y,.084,.071,h,FRAME)
		return
	f.panel(x-w*.17,y,.084,.071,h,FRAME)
	f.panel(x+w*.18,y,.084,.071,h,FRAME)
	f.panel(x,y-h*.30,.085,w,.064,FRAME)
	if not distant: f.panel(x,y-h*.5-.069,.14,w+.25,.062,STONE)

static func elevation_shift(f,region,x:float,z:float)->float:
	var p:Vector3=f.at(x,0.,z)
	return region.altitude(Vector2(p.x,p.z))-f.origin.y

static func entrance(b,region,base:float,letters,distant:bool):
	# OSM entrance node sits on the NW-facing long edge of the 11m block.
	var delta:=Vector2(-52.4,1250.9)-Vector2(-33.3,1215.7)
	var normal:=Vector2(-delta.y,delta.x).normalized()
	var center:=DOOR+Vector2(-.02,-.01)
	var f=F.new(b,Vector3(center.x,base,center.y),atan2(normal.x,normal.y),letters)
	f.box(0.,3.92,1.71,ENTRANCE_LENGTH,1.63,3.55,LIGHT_BONE)
	f.box(0.,3.09,1.71,ENTRANCE_LENGTH,.09,3.55,FRAME.darkened(.14))
	f.box(0.,4.75,1.71,ENTRANCE_LENGTH+.06,.08,3.67,STONE)
	f.panel(0.,1.82,.12,ENTRANCE_LENGTH-.22,2.80,FRAME)
	for i in 14:
		var x:=1.38*(i-6.5)
		f.panel(x,1.77,.14,1.29,2.49,GLASS.darkened(.22),6,0.)
		f.panel(x,.98,.155,1.29,.078,FRAME)
	for x in [-9.52,-5.65,-1.9,1.9,5.65,9.52]:
		f.box(x,1.74,2.97,.16,2.8,.15,FRAME)
	for shift in [-2.10,0.,2.10]:
		f.panel(shift,1.46,.166,1.78,1.99,GLASS,6,0.)
		f.panel(shift,1.46,.180,.105,2.04,FRAME)
		if not distant: f.box(shift-.17,1.40,.22,.033,.37,.064,METAL)
	var edge:=elevation_shift(f,region,0.,5.95)
	f.box(0.,.04,1.84,ENTRANCE_LENGTH-.05,1.17,3.72,STONE)
	for i in 7:
		var z:=3.61+float(i)*.375
		var top:=lerpf(.622,edge+.14,float(i)/7.)
		# Model a solid tread with the front at the correct height and one seam.
		f.box(0.,top-.19,z,ENTRANCE_LENGTH-.04,.38,.393,STONE.darkened(.025*float(i%3)))
		if not distant: f.box(0.,top-.035,z+.201,ENTRANCE_LENGTH-.03,.032,.032,STONE.darkened(.20))
	court(f,region,distant)
	if distant: return
	for panel in range(-9,10):
		f.panel(panel*1.02,3.94,3.491,.016,1.48,STONE.lightened(.14))
	f.word(.9,4.00,3.511,"Школа № 950",.65,6.2,PLINTH)
	# Three strokes per page of the geometric open-book sign.
	for side in [-1.,1.]:
		f.bar(-3.53+side*.025,4.22,-3.53+side*.32,4.30,3.51,.06,PLINTH)
		f.bar(-3.53+side*.32,4.30,-3.53+side*.32,3.69,3.51,.06,PLINTH)
		f.bar(-3.53+side*.32,3.69,-3.53+side*.025,3.62,3.51,.06,PLINTH)
	for i in [-1,0,1]:
		for j in [-1.,1.]:
			rail(f,float(i)*6.8+j*.75,2.90,5.96,.64,edge+.12)
	ramp(f,region)

static func court(f,region,distant:bool):
	# Two adjoining paved sections keep the visible forecourt clear of
	# procedural grass. Several terrain samples follow the existing grade.
	var b=f.b
	var masks=b.paving
	b.paving=null
	for patch in [Vector4(-10.15,10.1,5.96,33.),Vector4(10.1,24.4,3.35,33.)]:
		var step:=9. if distant else 4.5
		var nx:=ceili((patch.y-patch.x)/step)
		var nz:=ceili((patch.w-patch.z)/step)
		var slope_x:float=(patch.y-patch.x)/nx
		var slope_z:float=(patch.w-patch.z)/nz
		for i in nx:
			for j in nz:
				var x:float=patch.x+i*slope_x
				var z:float=patch.z+j*slope_z
				var pts:Array[Vector3]=[f.at(x,0.,z),f.at(x+slope_x,0.,z),
					f.at(x+slope_x,0.,z+slope_z),f.at(x,0.,z+slope_z)]
				b.kind=Vector2(4 if distant else 22,0) # existing wet asphalt shader, no tile joints
				b.tint=Color("626866")
				b.quad(region.point(Vector2(pts[0].x,pts[0].z),.09),region.point(Vector2(pts[1].x,pts[1].z),.09),
					region.point(Vector2(pts[2].x,pts[2].z),.09),region.point(Vector2(pts[3].x,pts[3].z),.09),
					Vector3.UP,Vector2(x,z),Vector2(x+slope_x,z+slope_z))
		if masks!=null:
			var center:Vector3=f.at((patch.x+patch.y)*.5,0.,(patch.z+patch.w)*.5)
			masks.append([Vector2(center.x,center.z),Vector2(patch.y-patch.x,patch.w-patch.z)*.5,f.yaw])
	b.paving=masks

static func rail(f,x:float,start:float,stop:float,upper:float,lower:float):
	for j in 5:
		var t:=float(j)*.25
		f.box(x,lerpf(upper,lower,t)+.47,lerpf(start,stop,t),.038,.94,.038,METAL)
	for offset in [.41,.94]: f.tube(Vector3(x,upper+offset,start),Vector3(x,lower+offset,stop),.022,METAL)

static func ramp(f,region):
	var end:=elevation_shift(f,region,14.78,2.45)+.12
	var a:Vector3=f.at(9.45,.64,1.65)
	var c:Vector3=f.at(14.78,end,1.65)
	var width:Vector3=f.normal*1.57
	f.b.kind=Vector2(4,0)
	f.b.tint=STONE.darkened(.12)
	f.b.quad(a,a+width,c+width,c,Vector3.UP)
	for z in [1.65,3.22]:
		for i in 6:
			var t:=float(i)*.20
			f.box(lerpf(9.45,14.78,t),lerpf(.64,end,t)+.45,z,.04,.90,.04,METAL)
		f.tube(Vector3(9.45,1.57,z),Vector3(14.78,end+.93,z),.023,METAL)
