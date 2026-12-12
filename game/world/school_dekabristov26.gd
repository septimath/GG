extends RefCounted
## Декабристов, 26А, дошкольное отделение № 950. Three two-storey wings
## joined by a *single*-storey hall. Sources: docs/school-dekabristov26.md.
const District=preload("res://world/district.gd")
const Models=preload("res://art/models.gd")
const Anchor=Vector2(-697.7,1036.3)
const HALL=4.16
const WING=7.56
const TILE=Color("e4cc88")
const JOINT=Color("e6dfc6")
const EDGE=Color("4d5054")
const PLINTH=Color("503e34")
const FRAME=Color("eeeee7")
const ALLOY=Color("98a6aa")
const REVEAL=Color("534b3f")
const BRICK=Color("d9a78a")
const GREEN=Color("1b6651")
const RED=Color("ad3f31")
const BLUE=Color("284473")
const UP=Vector3.UP
# Every footprint in this cell is a separate record. Detect by several
# distributed points, independent of ring rotation/winding and source order.
enum {OUTLINE, LINK, EAST, MIDDLE, WEST}
const SIGNATURES=[
	[20,8,Vector2(-726.5,1054.5),Vector2(-712.8,1016.),Vector2(-653.4,1049.5),Vector2(-700.,1066.9)],
	[8,4,Vector2(-670.9,1053.9),Vector2(-708.7,1030.7),Vector2(-716.1,1037.1),Vector2(-671.5,1064.6)],
	[4,8,Vector2(-680.9,1080.),Vector2(-673.9,1084.),Vector2(-653.4,1049.5),Vector2(-660.1,1045.5)],
	[4,8,Vector2(-700.,1047.2),Vector2(-708.7,1061.9),Vector2(-700.,1066.9),Vector2(-691.3,1052.5)],
	[4,8,Vector2(-733.5,1050.5),Vector2(-726.5,1054.5),Vector2(-706.1,1020.4),Vector2(-712.8,1016.)]]
var s
var level:float
var height:float
var kind:int

static func part(pts:PackedVector2Array,poly)->int:
	if pts.is_empty() or pts[0].distance_squared_to(Anchor)>57.*57.: return -1
	if poly[1]!=0. or poly[3].size()!=1: return -1
	for j in SIGNATURES.size():
		var check=SIGNATURES[j]
		if pts.size()!=check[0] or poly[0]!=check[1]: continue
		var matches=0
		for i in range(2,6):
			for p in pts:
				if check[i].distance_squared_to(p)<.81:
					matches+=1
					break
		if matches==4: return j
	return -1

static func identify(pts,poly)->bool:
	return part(pts,poly)>=0

static func build(m,entry,pts,poly,key,edits):
	var house=new()
	house.kind=part(pts,poly)
	# Do not build the umbrella outline or let its tall wall obscure the hall.
	if house.kind<=OUTLINE: return
	house.s=m
	house.level=m.region.altitude(Anchor)
	house.height=HALL if house.kind==LINK else WING
	m.tint=Color(edits.get(key,edits.get("-726.5,1054.5",TILE)))
	house.volume(pts,poly[5],key,entry)
	entry.walls.append([[pts],key,m.tint,house.height])

func frame(a:Vector2,d:Vector2,n:Vector2):
	s.origin=Vector3(a.x,level,a.y) if Vector2(n.y,-n.x).dot(d-a)>0 else Vector3(d.x,level,d.y)
	s.out=Vector3(n.x,0,n.y)
	s.side=Vector3(n.y,0,-n.x)
	s.yaw=atan2(n.x,n.y)

func volume(pts,indices,key,entry):
	for i in pts.size():
		var a:Vector2=pts[i-1]
		var d:Vector2=pts[i]
		var v=a.direction_to(d)
		var n=Vector2(-v.y,v.x)
		if Geometry2D.is_point_in_polygon((a+d)*.5+n*.2,pts): n=-n
		frame(a,d,n)
		var width=a.distance_to(d)
		var low=minf(-.35,minf(s.region.altitude(a),s.region.altitude(d))-level-.53)
		var front=kind==LINK and width>40. and n.y<-.7
		finish(width,low)
		if front:
			frontage(width)
			porch(entry,key)
			approach()
			rear_screen(entry)
		elif kind==LINK:
			if width>40.:
				for x in [2.6,6.25,10.,13.7,17.3,31.,34.8,38.5,42.2,46.,49.8]:
					window(x,2.18,2.58,3)
		elif width>15.:
			wing(width)
	# Use the source part triangles, not the concave overall roof.
	s.b.kind=Vector2(17,3)
	s.b.tint=Color("677077")
	for i in range(0,indices.size(),3):
		var vertices=[]
		for j in 3:
			var p=pts[int(indices[i+j])]
			vertices.append(Vector3(p.x,level+height-.082,p.y))
		s.b.tri(vertices[0],vertices[1],vertices[2])

# Flat glazing and panel joints share the city material. Only rims, sills
# and other projecting parts need extra solid geometry.
func face(x,y,z,w,h,c,mat=Vector2(4,0),tiles=Vector2.ONE):
	s.b.kind=mat
	s.b.tint=c
	var a=s.at(x+w*.5,y-h*.5,z)
	var d=a-s.side*w
	s.b.quad(a,d,d+UP*h,a+UP*h,s.out,Vector2.ZERO,tiles)

func finish(w,lo):
	# Small ochre tiles are divided into larger grouted precast panels.
	face(w*.5,(height+lo)*.5,0.,w,height-lo,s.tint,Vector2(8,0),
		Vector2(round(w/.145)*3.25,round((height-lo)/.15)*3.05))
	face(w*.5,(lo+.29)*.5,.014,w,.29-lo,PLINTH)
	var seams=maxi(1,roundi(w/5.85))
	for j in range(1,seams): face(w*j/seams,(height+.29)*.5,.013,.075,height-.29,JOINT)
	for y in [1.13,3.22,4.46,6.55]:
		if y<height: face(w*.5,y,.018,w,.051,JOINT)
	s.box(w*.5,height,.003,w+.12,.094,.24,EDGE)
	if w>14.:
		for x in [w*.18,w*.78]:
			s.box(x,height+.08,-2.18,.51,.36,.52,EDGE)
			s.box(x,height+.27,-2.18,.72,.112,.74,REVEAL)

func window(x,y,w,panes,blind=0):
	# Keep bright white backing rectangles out from behind the glass: at
	# courtyard distance a small z separation is lost on some WebGL clients.
	var sill=y-.975
	var bottom=y-.035 if blind else sill
	var top=y+.975
	face(x,(top+bottom)*.5,.142,w,top-bottom,EDGE,Vector2(16,5),Vector2(panes,1))
	if blind:
		# Frosted lower lights in the old vestibule.
		face(x,(sill+bottom)*.5,.142,w,bottom-sill,Color("8badab") if blind==1 else Color("a2b4b8"))
		for i in panes*3:
			face(x+w*((i+.5)/(panes*3.)-.5),y-.505,.197,.03,.94,Color("839b9d"))
	for j in [-1,1]:
		face(x+j*(w*.5+.044),y,.22,.09,2.12,FRAME)
		face(x+j*(w*.5+.109),y,.146,.041,2.12,REVEAL)
	face(x,y+1.019,.22,w+.13,.092,FRAME)
	face(x,y+1.096,.144,w+.25,.062,REVEAL)
	for i in range(1,panes):
		face(x+w*(i/float(panes)-.5),y,.231,.071,2.,FRAME)
	face(x,y+.515,.233,w+.05,.073,FRAME)
	s.box(x,y-1.006,.18,w+.26,.102,.399,ALLOY)

func frontage(w):
	for j in 8:
		window(1.92+j*3.05,2.18,2.36,3)
	for j in 4:
		window(w-1.46-j*2.48,2.18,1.85,2,1 if j%2 else 2)
	# Enamel house-number plate, above the transoms on the right.
	s.box(39.3,3.53,.068,.95,.44,.12,BLUE)
	District.sign_text(s.parent,s.at(39.3,3.53,.145),s.yaw,"26А",.267,FRAME,49)

func wing(w):
	if kind==MIDDLE:
		for x in [1.87,5.05,8.41,11.78,15.03]:
			window(x,2.18,2.32,3)
			window(x,5.51,2.32,3)
		return
	var inner=(kind==EAST and s.out.x<0.) or (kind==WEST and s.out.x>0.)
	# Each half of a return features a broad four-light opening flanked
	# by narrow pairs. The hall hides the low windows at the intersection.
	for side in [-1,1]:
		for bay in [[1.29,1.31,2],[3.99,1.68,2],[8.99,5.41,4],[13.89,1.65,2],[16.55,1.25,2]]:
			var x=bay[0] if side<0 else w-bay[0]
			var exit_side=inner and ((kind==EAST and side>0) or (kind==WEST and side<0))
			if exit_side and bay[0]==16.55:
				s.box(x,1.735,.065,1.28,3.,.17,REVEAL)
				face(x,1.57,.165,1.16,2.68,ALLOY)
				face(x,2.99,.178,1.14,.37,EDGE)
				s.box(x+.425,1.48,.214,.061,.283,.091,FRAME)
			else:
				window(x,2.18,bay[1],bay[2])
			if exit_side and bay[0]==1.29:
				escape_stair(x,-side)
			else:
				window(x,5.51,bay[1],bay[2])
		if inner and side>0:
			s.box(w-12.44,4.86,.24,.91,.62,.49,FRAME)
			for j in 6: face(w-12.44,4.66+j*.076,.495,.76,.04,EDGE)
	for x in [19.35,21.87]:
		if not inner: window(x,2.18,1.51,2)
		window(x,5.51,1.51,2)

func escape_stair(x,direction):
	s.box(x,5.06,.046,1.06,2.65,.143,REVEAL)
	face(x,5.06,.135,.96,2.54,ALLOY)
	face(x,5.59,.15,.79,1.25,EDGE,Vector2(16,5))
	s.box(x,3.765,.70,1.68,.122,1.47,RED)
	for i in 18:
		var f=i/18.
		s.box(x+direction*(.88+f*4.15),3.72-f*4.29,.78,.243,.06,1.07,EDGE)
	for z in [.24,1.34]:
		var a=s.at(x+direction*.77,3.7,z)
		var d=s.at(x+direction*4.92,-.59,z)
		Models.limb(s.b,a,d,.092,.092,RED)
		Models.limb(s.b,a+UP*.91,d+UP*.91,.028,.028,RED)
		for j in 6:
			var p=a.lerp(d,j/5.)
			s.b.box(p+UP*.454,Vector3(.045,.91,.045),RED,s.yaw)
	s.box(x,4.72,1.35,1.7,.052,.061,RED)
	for j in 6: s.box(x-.8+.26*j,4.26,1.35,.04,.94,.045,RED)

func porch(entry,key):
	# Recessed door at the right of a peach-coloured vestibule, under the
	# projecting dark folded canopy. The steps go down to the *side*.
	s.box(29.37,1.94,1.21,6.47,3.06,2.48,BRICK)
	s.box(32.47,1.95,.5,2.64,3.02,1.07,BRICK)
	s.box(33.05,1.79,1.06,1.04,2.35,.11,FRAME)
	face(33.05,1.78,1.136,.94,2.27,Color("382a27"))
	s.box(33.41,1.68,1.192,.05,.258,.078,ALLOY)
	s.box(31.99,2.71,2.479,.58,.57,.059,EDGE)
	s.box(32.64,2.71,1.91,.058,.57,.58,EDGE)
	s.box(29.86,.135,1.615,8.89,.96,3.32,Color("8b847a"))
	s.box(29.86,.62,1.615,9.03,.096,3.4,Color("b1aca0"))
	for j in 4:
		var h=.652-.149*j
		s.box(34.49+j*.311,(h-.31)*.5,1.95,.33,h+.31,2.69,Color("a39987"))
		s.box(34.61+j*.311,h,1.95,.109,.045,2.72,ALLOY)
	for x in [25.91,33.92]:
		Models.limb(s.b,s.at(x,.64,2.97),s.at(x,3.35,2.97),.103,.103,FRAME)
	s.box(29.9,3.398,1.787,9.55,.22,3.68,EDGE)
	s.box(29.9,3.558,1.80,9.8,.112,3.85,REVEAL)
	s.box(29.9,3.635,1.80,9.93,.046,3.94,ALLOY)
	for k in range(1,10): s.box(25.12+k*.951,3.25,1.83,.05,.08,3.55,EDGE)
	s.box(33.04,3.264,1.67,.90,.057,.23,FRAME,true)
	# An original schematic, not a copy of the notice board's artwork.
	s.box(28.835,1.957,2.527,5.41,2.39,.12,GREEN)
	face(28.835,1.957,2.61,5.30,2.25,Color("dce1ca"))
	District.sign_text(s.parent,s.at(28.835,2.789,2.635),s.yaw,"ШКОЛА № 950",.22,BLUE,32)
	for row in 2:
		var y=1.39+.67*row
		face(28.835,y,2.638,4.78,.58,Color("afb775"))
		face(28.835,y,2.652,4.69,.48,FRAME)
		for col in 6:
			var x=26.92+col*.766
			face(x,y+.048,2.663,.213,.213,[RED,GREEN,BLUE][(row+col)%3])
			face(x,y-.141,2.666,.463,.05,EDGE)
	var ring=PackedVector2Array()
	for pt in [s.at(25.4,0,0),s.at(35.6,0,0),s.at(35.6,0,3.37),s.at(25.4,0,3.37)]:
		ring.append(Vector2(pt.x,pt.z))
	entry.walls.append([[ring],key,s.tint,3.63])

func approach():
	# Follow the sloped DEM; split the apron into short spans to avoid
	# floating above the terrain and preserve the planted patch to its right.
	for j in range(0,21,2):
		var left=15. if j<10 else 26.
		var right=37. if j<8 else 34.
		var steps=ceili((right-left)*.5)
		for k in steps:
			var x0=lerpf(left,right,k/float(steps))
			var x1=lerpf(left,right,(k+1.)/steps)
			var p=[]
			for v in [s.at(x0,0,j),s.at(x1,0,j),s.at(x1,0,j+2),s.at(x0,0,j+2)]:
				p.append(s.region.point(Vector2(v.x,v.z),.046))
			s.b.kind=Vector2(1,4.)
			s.b.tint=EDGE
			s.b.quad(p[0],p[1],p[2],p[3],UP)
			if k==0 or k==steps-1:
				var a=p[0] if k==0 else p[1]
				var d=p[3] if k==0 else p[2]
				s.strip(a,d,.149,.166,ALLOY)

	# Return the two kerbs across the change of width at the apron.
	for segment in [[15.,26.,10.],[34.,37.,8.]]:
		var a=s.at(segment[0],0,segment[2])
		var d=s.at(segment[1],0,segment[2])
		var steps=ceili(a.distance_to(d)*.5)
		for i in steps:
			var p=a.lerp(d,i/float(steps))
			var q=a.lerp(d,(i+1.)/steps)
			s.strip(s.region.point(Vector2(p.x,p.z),.046),s.region.point(Vector2(q.x,q.z),.046),.149,.166,ALLOY)

func rear_screen(entry):
	# This segment of OSM 709227304 faces the 2025 panorama. There is no
	# speculative continuous fence across the entrance path on the north.
	var a=Vector2(-673.4,1107.2)
	var d=Vector2(-749.3,1066.1)
	var n=(d-a).normalized()
	var normal=Vector3(n.y,0,-n.x)
	var divisions=35
	for j in divisions:
		var p=a.lerp(d,j/float(divisions))
		var q=a.lerp(d,(j+1.)/divisions)
		var l=s.region.point(p,-.093)
		var r=s.region.point(q,-.093)
		s.b.kind=Vector2(4,0)
		s.b.tint=Color("389863") if j%3 else Color("318b5c")
		s.b.quad(l,r,r+UP*2.31,l+UP*2.31,normal)
		s.strip(l+UP*1.93+normal*.034,r+UP*1.93+normal*.034,.069,.087,GREEN)
		s.b.box(l+UP*1.04,Vector3(.09,2.13,.09),GREEN)
		for k in 10:
			var b=l.lerp(r,(k+.5)/10.)+normal*.044
			var t=Vector3(n.x,0,n.y)*.017
			s.b.kind=Vector2(4,0)
			s.b.tint=Color("164430")
			s.b.quad(b-t,b+t,b+t+UP*1.93,b-t+UP*1.93,normal)
		for k in 4:
			preload("res://world/street_solids.gd").put(entry.solids,p.lerp(q,(k+.5)*.25),.36)

# Courtyard planting is in the existing seasonal/LOD batches. Locations
# are estimated from the photos, not individual surveyed tree positions.
static func greens(poses,source,solids):
	for row in [[-674.4,1042.4,10.8,2],[-668.9,1041.,8.4,1],[-674.3,1036.5,6.8,0],
			[-704.,1027.7,10.7,2],[-701.,1028.4,2.1,0],[-700.,1026.7,1.8,0],
			[-709.4,1047.9,10.9,2],[-679.9,1064.8,9.4,2],[-692.8,1078.,9.3,0],
			[-724.5,1060.9,7.9,1],[-736.9,1054.4,10.3,0],[-715.7,1073.3,11.8,0],
			[-707.2,1078.6,8.6,1]]:
		var p=Vector2(row[0],row[1])
		var scaling=Vector3.ONE*row[2]
		if row[2]<3.: scaling*=Vector3(1.52,.85,1.52)
		poses[row[3]][0].append(Transform3D(Basis(Vector3.UP,row[0]).scaled(scaling),source.point(p)))
		if row[2]>=3.: preload("res://world/street_solids.gd").put(solids,p,.34)
