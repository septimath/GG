extends RefCounted
## Хачатуряна, 12к1. Sections А, Б, В, Г from west to east. The OSM outline is
## the podium, NOT a 74 m extrusion. Four vertical cores and transverse galleries
## follow the upper building:part corners. Heights between datum and crown,
## recesses, shop fronts and individual infills are artistic estimates.
const Batch = preload("res://world/batch.gd")
const District = preload("res://world/district.gd")
const CORE = [Vector2(-1533.6,1391.3), Vector2(-1506.2,1385.9),
	Vector2(-1477.0,1379.2), Vector2(-1448.9,1373.2)]
# Looking from the street, east is on the left: Г is entrance 1, А is 4.
# The commercial plinth counts as one floor; lift overruns do not.
const FLOORS = [13, 16, 20, 18]
const PITCH = (74.0 - 5.58 - 5.85) / 19.0 # tallest section reaches the OSM crown
const KOPE_LEVELS = 22
const KOPE_PITCH = 2.8
const ALONG = Vector2(.9125, .4091)
const ACROSS = Vector2(-.4091, .9125)
const SKY = Color("a3b9c6")
const SEA = Color("6089a8")
const BRICK = Color("b56050")
const INK = Color("1b395f")
const FRAME = Color("3b393d")
const CAP = Color("727e84")
const STEP = Color("a2a4a2")
var b
var fine
var distant := false
var datum: float
var tint: Color
var region
var parent
var origin: Vector2

# Reject neighboring addresses, even 12к2, and keep the default renderer on
# unknown data. The tiny western slice lives across the vector tile seam.
static func part(ring: PackedVector2Array, height: float) -> int:
	if height != 74. and height != 66. and height != 4.: return 0
	if ring.size() < 4 or not Rect2(-1554,1367,129,60).has_point(ring[0]): return 0
	if Geometry2D.is_point_in_polygon(Vector2(-1550,1403),ring) and ring.size() < 12: return 1
	if ring.size() < 20: return 0
	for pin in CORE:
		if not Geometry2D.is_point_in_polygon(pin+Vector2(1.3,4.1),ring): return 0
	return 2 if height != 66. else 3

static func replace(batch, entry, polys, source, edits, material, far:=false) -> Array:
	var remaining := []
	var found := []
	for poly in polys:
		var xy=poly[4]
		var ring := PackedVector2Array()
		if poly[3].size() == 1 and poly[0] in [4., 66., 74.]:
			for i in range(0,xy.size(),2): ring.append(Vector2(xy[i],xy[i+1]))
		var role := part(ring, poly[0])
		if role == 0:
			remaining.append(poly)
		else:
			found.append([role,poly,ring,"%.1f,%.1f"%[xy[0],xy[1]]])
	if found.is_empty(): return polys
	var primary = null
	for info in found:
		if info[1][0] == 74.: primary=info
	if not primary: return polys
	var house=new()
	house.b=batch
	house.distant=far
	if not far: house.fine=Batch.new()
	house.region=source
	house.parent=entry.node
	house.datum=source.altitude(Vector2(-1486,1398))+5.58
	house.tint=SKY
	# Keep the same saved paint keys and collision records, including the low
	# outline. C picks the first ring at ground level as it did before.
	for info in found:
		if edits.has(info[3]):
			house.tint=Color(edits[info[3]])
			break
	for info in found:
		entry.walls.append([[info[2]],info[3],house.tint,info[1][0]])
	house.podium(primary[2],primary[1][5])
	if primary[0] == 2:
		for i in 4:
			house.origin=CORE[i]
			house.tower(i)
			if i<3: house.gallery(i)
		house.east_end()
		house.west_end()
		for j in range(remaining.size()-1,-1,-1):
			if house.kope(remaining[j],entry,edits): remaining.remove_at(j)
		if not far:
			var close=house.fine.attach(entry.node,material)
			close.visibility_range_end=200
			close.visibility_range_end_margin=22
	return remaining

func xy(u: float, v: float) -> Vector2:
	return origin + ALONG*u + ACROSS*v

func point(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, datum+y, p.y)

func strip(mesh, p: Vector2, q: Vector2, y: float, height: float, width: float, color: Color):
	# A strip thinner than a pixel at 540 m need not be extruded at
	# distance. Keep the deeper loggia slabs and large blue crown caps.
	if mesh==null or (distant and height<.32 and width<=.65): return
	mesh.box(point((p+q)*.5,y),Vector3(p.distance_to(q),height,width),color,atan2(p.y-q.y,q.x-p.x))

# style 0 = apartment, 1 = slit, 2 = broad, 3 = blue ribbon, 4 = wall,
# 5 = door/shop glass. Units are complete bays and storeys, not metres.
func wall(p: Vector2, q: Vector2, lo: float, hi: float, col: Color, bays:=1, style:=4):
	if hi<=lo: return
	var a=point(p,lo)
	var d=point(q,lo)
	var up=Vector3.UP*(hi-lo)
	b.tint=col
	b.kind=Vector2(16,style)
	b.quad(a,d,d+up,a+up,up.cross(d-a).normalized(),Vector2(0,lo/PITCH),Vector2(bays,hi/PITCH))

func deck(vertices: Array, y: float, col: Color):
	var ids:=Geometry2D.triangulate_polygon(PackedVector2Array(vertices))
	b.kind=Vector2(4,0)
	b.tint=col
	for i in range(0,ids.size(),3):
		b.tri(point(vertices[ids[i]],y),point(vertices[ids[i+2]],y),point(vertices[ids[i+1]],y))

func podium(ring, ids):
	for i in ring.size():
		var p=ring[i-1]
		var q=ring[i]
		if absf(p.x+1548.)<.05 and absf(q.x+1548.)<.05: continue
		var lo=minf(region.altitude(p),region.altitude(q))-datum-.5
		var front=q.x<p.x and q.y>p.y
		wall(p,q,lo,0.,BRICK if front else tint)
		strip(b,p,q,-.14,.3,.25,SEA)
		var length=p.distance_to(q)
		if not distant and ((p+q)*.5).distance_squared_to(Vector2(-1440.65,1374.35))<1.:
			entrance(p,q)
		elif not distant and front and length>19:
			var section=0 if p.x< -1505. else (1 if p.x< -1479. else 2)
			shop(q,p,section)
		elif length>10.:
			var out:=Vector2(q.y-p.y,p.x-q.x).normalized()
			if Geometry2D.is_point_in_polygon((p+q)*.5+out*.22,ring): out=-out
			var g=region.altitude((p+q)*.5)-datum
			wall(p.lerp(q,.15)+out*.06,p.lerp(q,.85)+out*.06,g+.72,minf(-.53,g+2.53),SEA,maxi(2,int(length/3)),2)
	b.kind=Vector2(4,0)
	b.tint=CAP
	for i in range(0,ids.size(),3):
		b.tri(point(ring[int(ids[i])],0.),point(ring[int(ids[i+1])],0.),point(ring[int(ids[i+2])],0.))

func tower(i: int):
	var rows:int=FLOORS[i]-1
	var roof:float=rows*PITCH
	var shoulder:float=(rows-[2,3,4,3][i])*PITCH
	var deep:float=[17.55,17.5,17.35,16.95][i]
	# A vertical corner loggia behind a sloping reveal, with different residents'
	# glazing. Board thickness, an open railing and the recessed door cast real shadows.
	var edge=xy(0,0)
	wall(edge,xy(.45,0),0,roof,tint)
	wall(xy(.45,0),xy(.45,2.32),0,roof,tint.darkened(.22))
	wall(xy(.45,2.32),xy(4.95,2.32),0,roof,tint.darkened(.54),2,1)
	wall(xy(4.95,2.32),xy(4.95,0),0,roof,tint.darkened(.23))
	for k in rows:
		var y=k*PITCH
		var l=xy(.38,-.015)
		var r=xy(4.98,-.015)
		strip(b,l+ACROSS*1.15,r+ACROSS*1.15,y+.05,.21,2.47,tint)
		if (k*11+i*5)%17 in [0,1,4,7,11,13,14]:
			wall(l,r,y+.1,y+PITCH-.05,FRAME,4,5)
			strip(b,l,r,y+.91,.08,.12,FRAME)
		else:
			strip(b,l,r,y+1.05,.085,.08,FRAME)
			if not distant:
				for n in 4:
					strip(fine,l.lerp(r,n/4.),l.lerp(r,n/4.)+ALONG*.05,y+.55,1.,.05,FRAME)
				for t in [.43,.71]: strip(fine,l,r,y+t,.037,.04,CAP)
	# Slanted cheek narrows the solid pier up the building.
	var p0=point(xy(3.35,-.08),0.)
	var p1=point(xy(5.2,-.08),0.)
	var p2=point(xy(5.2,-.08),roof)
	var p3=point(xy(4.86,-.08),roof)
	b.tint=tint
	b.kind=Vector2(4,0)
	b.quad(p0,p1,p2,p3,Vector3(ACROSS.x,0,ACROSS.y)*-1)
	wall(xy(4.95,0),xy(7,0),0,shoulder,tint,1,1)
	wall(xy(4.95,0),xy(7,0),shoulder,roof,tint)
	wall(xy(7,0),xy(10.1,0),0,roof,tint,1,0)
	wall(xy(10.1,0),xy(14.3,0),0,roof,tint,1,2)
	wall(xy(14.3,0),xy(17.25,5.2),0,roof,tint,1,0)
	wall(xy(17.25,5.2),xy(17.25,deep),0,roof,tint,4,0)
	wall(xy(17.25,deep),xy(0,deep),0,roof,tint,5,0)
	wall(xy(0,deep),xy(0,11.),0,roof,tint,2,0)
	wall(xy(0,11.),xy(0,4.15),0,roof,tint)
	wall(xy(0,4.15),edge,0,roof,tint,1,1)
	var top=[edge,xy(14.3,0),xy(17.25,5.2),xy(17.25,deep),xy(0,deep)]
	deck(top,roof,CAP)
	for j in top.size(): strip(b,top[j-1],top[j],roof,.23,.26,tint.lightened(.1))
	# Stepped headhouses above the main parapets, no invented residential rows.
	var head=[xy(.25,.21),xy(7.35,.21),xy(10.1,2.8),xy(10.1,10.8),xy(.25,10.8)]
	for j in head.size():
		wall(head[j-1],head[j],roof,roof+5.85,tint.darkened(.08))
		strip(b,head[j-1],head[j],roof+5.88,.17,.19,CAP)
	deck(head,roof+5.85,CAP)
	wall(xy(.9,.17),xy(2.35,.17),roof,roof+2.28,INK,1,5)
	for level in [.42,.72,1.03]:
		strip(fine,xy(.24,-.08),xy(4.93,-.08),roof+level,.05,.06,FRAME)
	for post in 5:
		strip(fine,xy(.27+post*1.15,-.08),xy(.33+post*1.15,-.08),roof+.51,1.09,.065,FRAME)
	strip(fine,xy(.58,.74),xy(.65,.74),roof+6.75,2.35,.075,FRAME)
	strip(b,xy(10,7),xy(14,7),roof+.71,1.4,3.1,STEP)
	strip(b,xy(10,7),xy(14,7),roof+1.47,.12,3.25,CAP)
	# Rear stepped wing and rust-coloured projecting bays. Short balconies
	# extend sideways rather than applying the same façade as the street.
	var rear=deep+4.45
	wall(xy(7.9,deep),xy(7.9,rear),0,shoulder,tint,1,1)
	wall(xy(7.9,rear),xy(17.25,rear),0,shoulder,tint,3,0)
	wall(xy(17.25,rear),xy(17.25,deep),0,shoulder,tint,1,1)
	deck([xy(7.9,deep),xy(7.9,rear),xy(17.25,rear),xy(17.25,deep)],shoulder,CAP)
	var bay=[xy(10.3,rear-.04),xy(10.3,rear+3.6),xy(13.7,rear+5.0),xy(17.38,rear+5.0),xy(17.38,deep)]
	for j in range(1,bay.size()):
		wall(bay[j-1],bay[j],0,10*PITCH,BRICK,2 if j==4 else 1,2)
	deck(bay,10*PITCH,CAP)
	for k in 10:
		var p=xy(10.3,rear+3.6)
		var q=xy(6.25,rear+1.15)
		deck([p,q,xy(6.25,rear),xy(10.3,rear)],k*PITCH+.06,STEP)
		strip(b,p,q,k*PITCH+.46,.94,.2,BRICK)
		strip(fine,p,q,k*PITCH+1.04,.07,.08,FRAME)

func gallery(i: int):
	var next:Vector2=CORE[i+1]
	var dx=(next-origin).dot(ALONG)
	var dz=(next-origin).dot(ACROSS)
	# The upper links are set well back from the street, so sky is visible
	# above each one at a different height. Never cap the entire podium ring.
	var back=dz+17.1
	var bridge:float=[11.,13.,15.][i]*PITCH
	var a=xy(14.2,back)
	var d=xy(dx+.03,back)
	wall(a,d,0,bridge,SEA,3,2)
	wall(a+ACROSS*5.75,d+ACROSS*5.75,0,bridge,BRICK,3,2)
	wall(a+ACROSS*5.75,a,0,bridge,tint)
	wall(d,d+ACROSS*5.75,0,bridge,tint)
	deck([a,d,d+ACROSS*5.75,a+ACROSS*5.75],bridge,CAP)
	var left=xy(11.45 if i==2 else 10.3,-.065)
	var right=xy(dx+.01,dz+4.35)
	var cut=left.lerp(right,.625 if i<2 else 0.)
	var rear=right+ACROSS*4.1
	var inside=cut+ACROSS*4.1
	wall(inside,rear,0,PITCH*10,BRICK,2,0)
	wall(cut,inside,0,PITCH*10,BRICK,1,0)
	# Ten rows of ribbon glazing; every third row on the end is recessed.
	for k in 10:
		var y=k*PITCH
		var gap=k in [0,1,4,7]
		if i<2: wall(left,cut,y,y+PITCH,SEA,9,3)
		if not gap:
			wall(cut,right,y,y+PITCH,SEA,7 if i==2 else 5,3)
			if k in [2,5,8]:
				deck([cut,right,rear,inside],y,STEP)
		else:
			deck([cut,right,rear,inside],y,CAP)
		strip(b,left if i<2 else cut,cut if i<2 else right,y+.09,.16,.19,SEA)
		if not gap and i<2: strip(b,cut,right,y+.09,.16,.19,SEA)
		if not gap and k%2==0:
			var mid=cut.lerp(right,.69)-ACROSS*.27
			strip(fine,mid-ALONG*.4,mid+ALONG*.4,y+.45,.54,.4,STEP)
			strip(fine,mid-ALONG*.32-ACROSS*.21,mid+ALONG*.13-ACROSS*.21,y+.45,.38,.03,CAP)
	var start=left if i<2 else cut
	deck([start,right,xy(dx,back+.5),xy(14.8,back+.5)],PITCH*10,CAP)
	strip(b,start,right,PITCH*10+.19,.38,1.7,INK)
	strip(b,start,right,PITCH*10+.47,.15,2.18,INK.lightened(.12))

func west_end():
	origin=CORE[0]
	var hull=[xy(0,4.),xy(-6.5,8.7),xy(-12.55,15.1),xy(-9.,21.7),xy(7.9,21.7),xy(7.9,17.),xy(0,17.)]
	for j in range(1,hull.size()-1):
		wall(hull[j-1],hull[j],0,PITCH*10,SEA if j<=2 else BRICK,2 if j!=4 else 5,2)
	deck(hull,PITCH*10,CAP)
	for j in range(1,5): strip(b,hull[j-1],hull[j],PITCH*10+.18,.36,1.66,INK)

func shop(p: Vector2, q: Vector2, idx: int):
	var along=p.direction_to(q)
	var normal=Vector2(along.y,-along.x)
	var angle=atan2(normal.x,normal.y)
	var center=p.lerp(q,.515)
	var g=region.altitude(center+normal*1.25)-datum
	var tall=minf(3.12,-g-.58)
	var sill=g+.36
	var a=center-along*1.25+normal*.12
	var d=center+along*1.25+normal*.12
	wall(a,d,sill,sill+tall,INK,2,5)
	for j in [-1,0,1]:
		var pos=center+along*(j*1.25)+normal*.14
		b.box(point(pos,sill+tall*.5),Vector3(.105,tall,.14),FRAME,angle)
	for side in [-1,1]:
		var mid=center+along*side*4.3+normal*.055
		wall(mid-along*1.92,mid+along*1.92,sill+.6,sill+tall,SEA,4,5)
		b.box(point(mid,sill+.57),Vector3(3.92,.14,.28),STEP,angle)
	for j in 3:
		b.box(point(center+normal*(.5+j*.46),g+.22-j*.137),Vector3(3.42,.24,.95),STEP,angle)
	for side in [-1,1]:
		for j in [0,1]:
			var pos=center+normal*(.49+j*.93)+along*side*1.6
			b.box(point(pos,g+.59),Vector3(.06,.99,.06),FRAME,angle)
		b.box(point(center+normal*.98+along*side*1.6,g+1.07),Vector3(.07,.07,1.32),FRAME,angle)
	if idx==1:
		var f=preload("res://world/street_frame.gd").new(fine,point(center,g),angle)
		for section in 9:
			f.box(-1.993-section*.63,.301-section*.036,2.524,.678,.135,1.362,STEP)
		for outer in [1.93,3.131]:
			for j in 5: f.box(-1.99-j*1.26,.846-j*.072,outer,.047,.95,.047,FRAME)
			for level in [.952,1.313]:
				f.tube(Vector3(-1.99,level,outer),Vector3(-7.046,level-.288,outer),.029,FRAME)
		f.box(-1.95,2.441,.099,.619,.538,.07,INK)
		District.sign_text(parent,f.at(-1.95,2.441,.151),angle,"12",.303,Color.WHITE,56)
	var canopy=minf(-.26,sill+tall+.66)
	b.box(point(center+normal*1.05,canopy),Vector3(14.8,.48,2.23),SEA,angle)
	b.box(point(center+normal*2.17,canopy),Vector3(14.93,.62,.15),INK,angle)
	var sign=center+normal*2.32+along*3.65
	b.box(point(sign,canopy+.1),Vector3(6.86,1.02,.16),Color("f2f0e7") if idx>0 else Color("79322d"),angle)
	District.sign_text(parent,point(sign+normal*.12,canopy+.1),angle,["ШТОРЫ","ИНГОССТРАХ","ДЕНТА-ЭЛЬ"][idx],.55,Color("18437d") if idx>0 else Color.WHITE,95)

func east_end():
	# The staggered shoulder of the first section reaches the outer mapped
	# perimeter, unlike the narrower upper tower. Leave the podium door clear.
	origin=CORE[3]
	var hi=13.*PITCH
	var fin=[xy(13.1,0),xy(16.8,-2.32),xy(23.02,-2.32),xy(23.02,21.4),
		xy(17.25,21.4),xy(17.25,5.2),xy(14.3,0)]
	for j in range(1,5):
		wall(fin[j-1],fin[j],0,hi,tint,[0,1,2,6,2][j],0)
		strip(b,fin[j-1],fin[j],hi,.28,.31,tint.lightened(.13))
	deck(fin,hi,CAP)
	var cheek=[xy(17.25,5.2),xy(21.15,5.2),xy(21.15,16.75),xy(17.25,16.75)]
	for j in range(1,4):
		wall(cheek[j-1],cheek[j],hi,hi+PITCH*2.,tint,3 if j==2 else 1,0)
	deck(cheek,hi+PITCH*2.,CAP)
	for j in [1,3,5,8,9,11]:
		var mid=xy(19.86,-2.57)
		strip(fine,mid-ALONG*.42,mid+ALONG*.42,j*PITCH+.28,.58,.43,STEP)
		strip(fine,mid-ALONG*.31-ACROSS*.23,mid+ALONG*.18-ACROSS*.23,j*PITCH+.28,.39,.025,CAP)

func entrance(p:Vector2,q:Vector2):
	var dir=p.direction_to(q)
	if dir.x<0.: dir=-dir
	var out=Vector2(dir.y,-dir.x)
	var mid=(p+q)*.5
	var g=region.altitude(mid+out*.64)-datum
	var height=minf(2.68,-g-.43)
	var yaw=atan2(out.x,out.y)
	b.box(point(mid+out*.07,g+height*.5),Vector3(3.28,height+.36,.21),FRAME,yaw)
	wall(mid-dir*1.39+out*.21,mid+dir*1.39+out*.21,g+.12,g+height,INK,3,5)
	for side in [-1,1]:
		b.box(point(mid+dir*side*.48+out*.235,g+height*.5),Vector3(.08,height,.08),CAP,yaw)
		b.box(point(mid+dir*side*.34+out*.30,g+1.08),Vector3(.037,.49,.073),STEP,yaw)
	b.box(point(mid+out*.86,g+height+.21),Vector3(5.7,.34,1.89),INK,yaw)
	b.box(point(mid+out*1.84,g+height+.22),Vector3(3.1,.56,.09),Color("195295"),yaw)
	District.sign_text(parent,point(mid+out*1.92,g+height+.22),yaw,"ПОДЪЕЗД  1",.28,Color.WHITE,52)
	b.box(point(mid+out*.65,g+.055),Vector3(3.4,.17,1.32),STEP,yaw)

# Exact adjacent 12к2 KOPE ring, east of the Titanic. Restrict the correction to
# this source shell; do not lower arbitrary apartment buildings in the district.
static func is_kope(poly)->bool:
	if poly[0]!=81. or poly[1]!=0. or poly[3].size()!=1 or poly[4].size()!=16: return false
	var corners=[Vector2(-1352.7,1375.2),Vector2(-1400.6,1388.9),Vector2(-1380.2,1402.3),Vector2(-1377.5,1386.2)]
	for anchor in corners:
		var matched=false
		for j in range(0,16,2):
			if Vector2(poly[4][j],poly[4][j+1]).distance_squared_to(anchor)<.64:
				matched=true
				break
		if not matched: return false
	return true

func kope(poly,entry,edits)->bool:
	if not is_kope(poly): return false
	var ring=PackedVector2Array()
	for i in range(0,16,2): ring.append(Vector2(poly[4][i],poly[4][i+1]))
	var key="%.1f,%.1f"%[ring[0].x,ring[0].y]
	var facade=Color(edits[key]) if edits.has(key) else Color("d7ceb5")
	var base:float=region.altitude(Vector2(-1376,1389))
	var top=base+KOPE_LEVELS*KOPE_PITCH
	for i in ring.size():
		var p=ring[i-1]
		var q=ring[i]
		var dir=p.direction_to(q)
		var out=Vector2(dir.y,-dir.x)
		if Geometry2D.is_point_in_polygon((p+q)*.5+out*.1,ring): out=-out
		var n=Vector3(dir.y,0,-dir.x)
		var width=p.distance_to(q)
		var lo=minf(base,minf(region.altitude(p),region.altitude(q)))-.51
		var a=Vector3(p.x,lo,p.y)
		var d=Vector3(q.x,lo,q.y)
		var full=Vector3.UP*(top-lo)
		# Yandex 2022, from the drive between the two buildings: a ribbed,
		# windowless west end in four fields, not a grid of apartments.
		var blind=(p+q).x< -2790.
		b.tint=facade.lightened(.37) if blind else facade
		b.kind=Vector2(4 if blind else 2,0)
		var bays=maxi(2,roundi(width/3.6))
		b.quad(a,d,d+full,a+full,n,Vector2(0,(lo-base)*3.05/KOPE_PITCH),Vector2(bays*3.25,KOPE_LEVELS*3.05))
		strip(b,p,q,(lo+base)*.5-datum+.52,base-lo+1.04,.12,Color("914738"))
		if blind and not distant:
			var yaw=atan2(out.x,out.y)
			for field in 4:
				for rib in 11:
					var v=p.lerp(q,(field+.12+rib*.076)*.25)+out*.04
					fine.box(Vector3(v.x,(base+top)*.5+.50,v.y),Vector3(.105,top-base-1.,.1),facade.lightened(.55),yaw)
			for k in range(1,KOPE_LEVELS+1):
				strip(fine,p+out*.085,q+out*.085,base-datum+k*KOPE_PITCH,.063,.065,facade.darkened(.3))
		strip(b,p,q,top-datum+.84,1.68,.25,facade.darkened(.11))
		strip(b,p,q,top-datum+1.75,.16,.43,CAP)
		if width>18. and not distant:
			# Align repeated balcony instances to the series' pitch, not 3.05 m.
			var basis=Basis(Vector3.UP,atan2(out.x,out.y))
			for bay in range(0,bays,5):
				var mid=p.lerp(q,(bay+.5)/bays)+out*.035
				for k in range(1,KOPE_LEVELS):
					if entry.balconies.size()>=240: break
					entry.balconies.append(Transform3D(basis,Vector3(mid.x,base+k*KOPE_PITCH+.14,mid.y)))
	deck(Array(ring),top-datum+1.69,CAP)
	entry.walls.append([[ring],key,facade,top-base+1.83])
	return true
