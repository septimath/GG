extends RefCounted
## ГБОУ школа № 1554, Пестеля 9А. The east wing, gate and entrance
## are separate from the single-storey gallery. See docs/school-pestelya9.md.
const District=preload("res://world/district.gd")
const Models=preload("res://art/models.gd")
const Solids=preload("res://world/street_solids.gd")
const LEFT=Vector2(-483.2,519.5)
const RIGHT=Vector2(-465.5,487.6)
const WING=7.86
const LINK=4.28
const YELLOW=Color("f4c45c")
const END=Color("edeae1")
const FRAME=Color("f1efe9")
const METAL=Color("a2a9ac")
const PLINTH=Color("323035")
const SHADOW=Color("5c4832")
const CAP=Color("626970")
const DARK=Color("2d3742")
const NAVY=Color("1e3869")
const ROOF=Color("72757a")
const GREEN=Color("295947")
const UP=Vector3.UP
var s
var ring:PackedVector2Array
var east_level:float
var link_level:float
var west_level:float

# The vector tiler may change the start vertex or reverse the winding.
# Match the actual turns at opposite ends, not the shared school name.
static func start(pts:PackedVector2Array)->int:
	for i in pts.size():
		if pts[i].distance_squared_to(LEFT)<1.44: return i
	return -1

static func order(pts:PackedVector2Array,i:int)->int:
	return 1 if pts[(i+1)%20].distance_squared_to(RIGHT)<1.44 else -1

static func identify(pts:PackedVector2Array,poly)->bool:
	if pts.size()!=20 or poly[3].size()!=1 or poly[1]!=0. or poly[0]!=8.: return false
	if pts[0].distance_squared_to(LEFT)>85.*85.: return false
	var i=start(pts)
	if i<0: return false
	var step=order(pts,i)
	return pts[posmod(i+step,20)].distance_squared_to(RIGHT)<1.44 \
		and pts[posmod(i+10*step,20)].distance_squared_to(Vector2(-529.1,452.1))<1.44 \
		and pts[posmod(i-5*step,20)].distance_squared_to(Vector2(-519.1,499.7))<1.44 \
		and pts[posmod(i+5*step,20)].distance_squared_to(Vector2(-482.9,488.))<1.44

static func build(m,entry,pts,_poly,key,edits):
	var h=new()
	h.s=m
	m.tint=Color(edits.get(key,YELLOW))
	var i=start(pts)
	var step=order(pts,i)
	for k in 20: h.ring.append(pts[posmod(i+(k-8)*step,20)])
	h.east_level=m.region.altitude((h.ring[8]+h.ring[9])*.5)
	h.west_level=m.region.altitude((h.ring[18]+h.ring[19])*.5)
	h.link_level=m.region.altitude((h.ring[13]+h.ring[14])*.5)
	# Partition at the four internal corners; never fill in the courtyards.
	h.block(entry,key,[6,7,8,9,10,11],h.east_level,WING)
	h.block(entry,key,[16,17,18,19,0,1],h.west_level,WING)
	h.block(entry,key,[1,2,3,4,5,6,11,12,13,14,15,16],h.link_level,LINK)
	h.axes(8,9,h.east_level)
	h.entrance(entry,key)
	h.frontage(entry.solids)

# Additional foreground and gallery birches use the existing foliage groups.
static func greens(poses,region,solids):
	var u=LEFT.direction_to(RIGHT)
	var n=Vector2(-u.y,u.x)
	for row in [[-14.5,3.8,10.8,1],[13.7,2.3,10.,0],[17.55,1.91,11.6,1],
				[15.1,-18.6,11.2,1],[16.4,-23.7,12.6,1],[16.6,-27.2,11.8,1],
				[18.7,-46.9,10.2,0],[-11.4,-27.7,10.8,0],[-11.,-46.2,10.2,1]]:
		var p=(LEFT+RIGHT)*.5+u*row[0]+n*row[1]
		var xf=Transform3D(Basis(Vector3.UP,row[0]).scaled(Vector3.ONE*row[2]),region.point(p))
		poses[row[3]][0].append(xf)
		Solids.put(solids,p,.34)

func axes(i:int,j:int,level:float):
	var mid=(ring[i]+ring[j])*.5
	var u=ring[i].direction_to(ring[j])
	s.origin=Vector3(mid.x,level,mid.y)
	s.yaw=-u.angle()
	s.side=Vector3(u.x,0,u.y)
	s.out=Vector3(-u.y,0,u.x)

func block(entry,key,indices,level,h):
	var footprint=PackedVector2Array()
	for i in indices: footprint.append(ring[i])
	entry.walls.append([[footprint],key,s.tint,h])
	var tris=Geometry2D.triangulate_polygon(footprint)
	s.b.kind=Vector2(17,3)
	s.b.tint=ROOF
	for k in range(0,tris.size(),3):
		var cap=[]
		for j in 3:
			var p=footprint[tris[k+j]]
			cap.append(Vector3(p.x,level+h-.12,p.y))
		s.b.tri(cap[0],cap[1],cap[2])
	for k in indices.size():
		var i=indices[k]
		var j=indices[(k+1)%indices.size()]
		var joint=j!=(i+1)%20
		if joint and h==LINK: continue
		axes(i,j,level)
		var span=ring[i].distance_to(ring[j])
		var low=minf(-.38,minf(s.region.altitude(ring[i]),s.region.altitude(ring[j]))-level-.54)
		if joint: low=link_level+LINK-level-.18
		var end=i in [7,9,17,19]
		var top=h+.29 if end else h
		var color=END if end else s.tint
		# Raised blind end walls have no generic residential window texture.
		if end:
			s.box(0,h+.075,0,span,.44,.20,END)
			for dh in [.42,1.05]: face(0,h-dh,.022,span,.025,Color("c8c6c0"))
		face(0,(top+low)*.5,0,span,top-low,color,Vector2(16,4))
		if i==8:
			# At street scale the tiny joints merge into the wall. Restrict the
			# fine ceramic grid to the close-up area below the entrance canopy.
			face(-.3,1.91,.009,4.72,3.00,color,Vector2(8,0),Vector2(153.,91.5))
		s.box(0,top,.01,span+.08,.098,.255,CAP)
		if joint: continue
		s.box(0,(low+.42)*.5,.022,span+.04,.42-low,.122,PLINTH)
		if i==9:
			s.box(span*.5-.82,3.91,.055,1.2,.295,.09,FRAME)
			s.box(span*.5-.82,3.91,.109,1.16,.264,.034,NAVY)
			District.sign_text(s.parent,s.at(span*.5-.82,3.91,.144),s.yaw,"ПЕСТЕЛЯ  9А",.106,FRAME,33)
		if end: continue
		if i==8: entrance_wall(span)
		elif h==LINK: link_windows(span,i)
		else: wing_windows(span,i)

# Emit simple, correctly wound faces on the less conspicuous flat profiles.
func face(x,y,z,w,h,c,kind=Vector2(4,0),tiles=Vector2.ONE):
	var a=s.at(x+w*.5,y-h*.5,z)
	var d=a-s.side*w
	s.b.tint=c
	s.b.kind=kind
	s.b.quad(a,d,d+UP*h,a+UP*h,s.out,Vector2.ZERO,tiles)

func window(x,y,width,panes,deep=false):
	var h=1.83
	var w=width-.12
	# A hollow frame, not two full overlapping planes behind each pane.
	# The uncluttered depth buffer matters for oblique views of long ribbons.
	face(x,y,.083,w+.012,h-.098,DARK,Vector2(16,5),Vector2(panes,1.))
	for edge in [-1,1]:
		face(x+edge*(width*.5-.030),y,.116,.068,h,FRAME)
		face(x,y+edge*(h*.5-.028),.116,w,.065,FRAME)
	for j in range(1,panes):
		face(x+w*(j/float(panes)-.5),y,.116,.065,h,FRAME)
	face(x,y+.44,.126,width,.067,FRAME)
	# Model the head, sill and jambs in relief on the entrance and gallery.
	if deep:
		for side in [-1,1]: s.box(x+side*(width*.5+.047),y,.075,.102,h+.14,.17,s.tint)
		s.box(x,y+h*.5+.059,.075,width+.19,.115,.17,s.tint)
		s.box(x,y-h*.5-.056,.129,width+.21,.077,.315,METAL)
	else: face(x,y-h*.5-.039,.11,width+.19,.076,METAL)

func entrance_wall(span):
	# Wide, six-light classrooms give way to single openings around the door.
	for y in [2.34,5.61]:
		for side in [-1,1]:
			for k in 2:
				window(side*(span*.5-2.91-5.85*k),y,5.16,6,true)
			for j in 3:
				if y<3. and side==1 and j==0: continue
				window(side*(1.035+2.07*j),y,1.02,1,true)
	for x in [-6.19,6.19]:
		face(x,4.1,.016,.022,7.3,Color("c09140"))

func wing_windows(span,i):
	for y in [2.34,5.61]:
		if i==10:
			# June 2025: a wide bank between the outer window and two
			# narrower window bays adjoining the single-storey link.
			window(-span*.5+1.37,y,1.11,1)
			window(-.97,y,5.31,6)
			for x in [span*.5-3.46,span*.5-1.27]: window(x,y,1.12,1)
		elif i==18:
			for j in 6: window((j-2.5)*span/6.,y,4.92,6)
		else:
			# Classroom banks alternate with small stair windows on returns.
			var shift=1. if i in [0,10] else -1.
			window(-shift*(span*.5-2.),y,1.05,1)
			window(-shift*(span*.5-4.12),y,1.05,1)
			window(shift*(span*.5-3.96),y,5.78,6)
			if span>16.: window(.32*shift,y,2.22,2)

func link_windows(span,i):
	if i in [3,12,14]: return
	if i in [11,15]:
		window(0,2.34,2.42,3)
		return
	var count=maxi(1,roundi(span/6.1))
	var spacing=span/count
	for j in count:
		window((j+.5-count*.5)*spacing,2.34,spacing-.88,6,i==13)

func entrance(entry,key):
	# 2018 and 2019 close-ups both show an asymmetric support and stairs
	# parallel to (not facing out from) the wall. Aim the player at the door.
	var brick=Color("dc9f36")
	var dark=Color("442b25")
	var silver=Color("b3bcc4")
	s.box(1.055,1.97,.047,1.11,2.37,.094,SHADOW)
	s.box(1.055,1.97,.116,.989,2.33,.081,dark)
	s.box(.74,1.77,.19,.036,.205,.061,silver)
	face(1.055,2.23,.163,.32,.146,FRAME)
	s.box(-.03,2.84,.073,.734,.54,.10,NAVY)
	District.sign_text(s.parent,s.at(-.03,2.823,.142),s.yaw,"ШКОЛА № 1554",.072,FRAME,22)
	s.box(.44,3.040,.139,.174,.174,.117,FRAME,true)
	s.box(-.245,3.61,1.37,5.7,.102,2.78,FRAME)
	s.box(-.245,3.682,1.37,5.79,.066,2.86,CAP)
	for z in [.22,2.33]: s.box(-.245,3.466,z,5.55,.19,.093,METAL)
	for x in range(8): s.box(-2.96+.78*x,3.525,1.43,.074,.107,2.56,FRAME)
	s.box(-2.637,.017,1.261,.38,.73,2.514,PLINTH)
	for z in [.37,2.30]:
		Models.limb(s.b,s.at(-2.64,.291,z),s.at(-2.64,3.45,z),.118,.118,brick)
	s.box(2.14,1.62,1.249,.56,3.74,2.50,brick)
	s.box(2.14,.03,1.249,.58,.70,2.53,PLINTH)
	var mortar=Color("ca8a2f")
	for i in range(28):
		var y=.42+i*.111
		face(2.14,y,2.509,.557,.009,mortar)
		for x in 2: face(1.92+.28*x+.14*(i%2),y+.051,2.511,.008,.105,mortar)
	s.box(.735,.22,1.062,2.24,1.24,2.12,brick)
	s.box(.735,.858,1.062,2.255,.05,2.131,METAL)
	for j in 5:
		var y=.884-.148*(j+1)
		var x=-.54-.316*j
		s.box(x,y*.5-.188,1.056,.322,y+.376,2.108,brick)
		s.box(x,y,1.056,.33,.035,2.118,Color("edbd70"))
	s.box(.141,.031,2.123,3.41,.38,.057,PLINTH)
	for x in [-.37,.72,1.807]: s.box(x,1.28,2.049,.041,.83,.041,METAL)
	for y in [1.30,1.693]:
		s.box(.714,y,2.049,2.20,.041,.041,METAL)
		Models.limb(s.b,s.at(-.388,y,2.049),s.at(-1.999,y-.767,2.049),.022,.022,METAL)
	s.box(-1.997,.571,2.049,.045,.782,.045,METAL)
	flags()
	bike_rack()
	var porch=PackedVector2Array()
	for p in [s.at(-2.824,0,0),s.at(2.42,0,0),s.at(2.42,0,3.07),s.at(-2.824,0,3.07)]:
		porch.append(Vector2(p.x,p.z))
	entry.walls.append([[porch],key,s.tint,3.65])

func flags():
	for i in 2:
		var bracket=s.at(2.09,5.24,.15)
		var top=s.at(1.85+.46*i,6.37,.85-.41*i)
		Models.limb(s.b,bracket,top,.021,.017,METAL)
		var fold=[Vector3.ZERO,s.side*.47-.06*UP+s.out*.14,s.side*.89-.135*UP-s.out*.071,s.side*1.18-.205*UP+s.out*.02]
		for j in 3:
			s.b.kind=Vector2(4,0)
			s.b.tint=[FRAME,Color("354e94"),Color("c63642")][j] if i==0 else Color("ab2a3b")
			var a=top.lerp(bracket,.046+.192*j)
			var d=top.lerp(bracket,.238+.192*j)
			for k in 3:
				s.b.quad(a+fold[k],a+fold[k+1],d+fold[k+1],d+fold[k],s.out)

func bike_rack():
	# Five curved, galvanized hoops; no individual nodes or per-frame updates.
	for i in 5:
		var x=-1.98+i*.849
		var h=s.ground(x,2.74)-s.origin.y+.09
		var path=[[2.49,h],[2.49,h+.584],[2.54,h+.687],[2.67,h+.731],
			[2.835,h+.731],[2.957,h+.687],[3.01,h+.584],[3.01,h]]
		for k in range(1,path.size()):
			var a=path[k-1]
			var d=path[k]
			Models.limb(s.b,s.at(x,a[1],a[0]),s.at(x,d[1],d[0]),.025,.025,METAL)

func point(x,z,raised=.0)->Vector3:
	var p=s.at(x,0,z)
	return s.region.point(Vector2(p.x,p.z),raised)

func frontage(solids):
	# Follow the local ground rise. Connect the porch to the east gate,
	# leaving open space around both ends and a clear path past the rack.
	for i in range(-10,22,2):
		var inner=.018 if i>=-4 and i<4 else 2.84
		s.b.tint=Color("a3958c")
		s.b.kind=Vector2(1,4)
		s.b.quad(point(i,inner,.086),point(i+2,inner,.086),point(i+2,5.06,.086),point(i,5.06,.086),UP)
	for i in range(-25,20,3):
		var a=point(i,5.78)
		var d=point(i+3,5.78)
		# Affix upright pickets to a continuous inclined top and bottom rail.
		for y in [.108,1.722]:
			Models.limb(s.b,a+UP*y,d+UP*y,.026,.026,GREEN)
		for j in 12:
			var p=a.lerp(d,j/12.)
			var w=.086 if j==0 else .036
			s.b.box(p+UP*.85,Vector3(w,1.80,w),GREEN,s.yaw)
			if j%2==0: Solids.put(solids,Vector2(p.x,p.z),.265)
	var post=point(20.,5.78)
	s.b.box(post+UP*.85,Vector3(.111,1.82,.111),GREEN,s.yaw)
