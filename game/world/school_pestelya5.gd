extends RefCounted
## Пестеля, 5. OSM way 26233784 (school) and 1525119804 (entrance).
## The portico is NOT an extra two-storey building. The two polygons share
## one cell, irrespective of which is decoded first. See docs/school-pestelya5.md.
const District=preload("res://world/district.gd")
const Models=preload("res://art/models.gd")
const Solids=preload("res://world/street_solids.gd")
const SW=Vector2(-436.7,632.4)
const SE=Vector2(-370.7,614.9)
const NE=Vector2(-390.1,569.7)
const NW=Vector2(-442.,583.5)
const CANOPY=[Vector2(-398.5,631.4),Vector2(-405.8,633.7),Vector2(-408.9,625.),Vector2(-401.2,622.7)]
const HEIGHT=12.08
const HALL=9.46
const LINK=8.56
const DOOR=33.18
const PAINT=Color("cbc7c0")
const SEA=Color("b88575")
const APRON=Color("9b796f")
const SOOT=Color("342e32")
const BRONZE=Color("593b37")
const STONE=Color("a69e93")
const FRAME=Color("f3f4ef")
const ALLOY=Color("b4bab7")
const IRON=Color("3b4441")
const ROOF=Color("737577")
const CAUTION=Color("f3c34a")
var s
var ring=PackedVector2Array()
var posts:Dictionary
var span:float

# Check translated, cyclically shifted and reversed rings by their actual
# corners. Do not swallow the neighbouring utility shed or another canopy.
static func start_index(pts:PackedVector2Array)->int:
	for k in pts.size():
		if pts[k].distance_squared_to(SW)>1.44: continue
		for step in [-1,1]:
			if pts[posmod(k+step,24)].distance_squared_to(SE)>1.44: continue
			if pts[posmod(k+12*step,24)].distance_squared_to(NE)>1.44: continue
			if pts[posmod(k+13*step,24)].distance_squared_to(NW)<1.44: return (k+1)*step
	return 0

static func identify(pts:PackedVector2Array,poly)->bool:
	if pts.size()!=4 and pts.size()!=24: return false
	if pts[0].distance_squared_to(SW)>90.*90. or poly[3].size()!=1 or poly[1]!=0.: return false
	if pts.size()==24: return poly[0]==11. and start_index(pts)!=0
	if poly[0]!=5.: return false
	for corner in CANOPY:
		var found=false
		for p in pts:
			if p.distance_squared_to(corner)<1.44: found=true
		if not found: return false
	return true

static func build(m,entry,pts,_poly,key,edits):
	if pts.size()==4: return # Replaced below, not a solid carport.
	var site=new()
	site.s=m
	site.posts=entry.solids
	var first=start_index(pts)
	for i in 24: site.ring.append(pts[posmod(absi(first)-1+(i-9)*signi(first),24)])
	var dir=site.ring[10]-site.ring[9]
	site.span=dir.length()
	m.tint=Color(edits[key]) if edits.has(key) else PAINT
	m.yaw=-dir.angle()
	m.origin=m.region.point(site.ring[9])
	m.side=Vector3.RIGHT.rotated(Vector3.UP,m.yaw)
	m.out=Vector3.BACK.rotated(Vector3.UP,m.yaw)
	m.origin.y=m.ground(DOOR,9.)
	entry.walls.append([[pts],key,m.tint,HEIGHT])
	site.volume()
	site.front()
	site.portico(entry,key)
	site.court()

# Use the normal seasonal MultiMesh groups. Low shrubs keep the approach clear.
static func greens(poses,source,solids):
	var axis=SW.direction_to(SE)
	var out=Vector2(-axis.y,axis.x)
	for v in [[1.,16.3,10.7,0],[8.,20.1,12.3,1],[12.1,17.3,8.9,0],[19.,19.3,4.4,1],
			[23.4,16.1,3.6,2],[25.1,15.7,3.4,2],[48.7,15.6,9.6,0],[56.1,20.9,13.,1],
			[60.,17.,8.6,0],[67.5,14.1,11.7,0],[71.,2.,11.,1],[74.,-13.,12.8,0],
			[72.2,-22.,9.8,0],[71.8,-37.,13.5,1],[66.,-42.,10.2,0]]:
		var p=SW+axis*v[0]+out*v[1]
		var basis=Basis(Vector3.UP,v[0]).scaled(Vector3(v[2],v[2],v[2]))
		poses[v[3]][0].append(Transform3D(basis,source.point(p)))
		Solids.put(solids,p,.34)
	for edge in [-1,1]:
		for i in 9:
			var p=SW+axis*(34.1+edge*3.82)+out*(16.3+i*.92)
			var basis=Basis(Vector3.UP,i*.8).scaled(Vector3(1.98,1.06,1.98))
			poses[2][0].append(Transform3D(basis,source.point(p,-.12)))

func at(i:int,h:float)->Vector3:
	return Vector3(ring[i].x,s.origin.y+h,ring[i].y)

func floor_y(x:float,z:float)->float:
	return s.ground(x,z)-s.origin.y

func solid(x,z,r):
	var p=s.at(x,0.,z)
	Solids.put(posts,Vector2(p.x,p.z),r)

func roof(ids:Array,h:float):
	var outline=PackedVector2Array()
	for k in ids: outline.append(ring[k])
	var triangles=Geometry2D.triangulate_polygon(outline)
	s.b.kind=Vector2(17,3)
	s.b.tint=ROOF
	for k in range(0,triangles.size(),3):
		s.b.tri(at(ids[triangles[k]],h-.13),at(ids[triangles[k+1]],h-.13),at(ids[triangles[k+2]],h-.13))

func volume():
	# Independent datum for the three roofs and precise openings on each side
	# of the narrow link; avoid an overhanging slab spanning the courtyards.
	roof([3,4,5,6,7,8,9,10,11,12,13,14,15,16],HEIGHT)
	roof([0,1,2,3,16,17,18,19],LINK)
	roof([19,20,21,22,23,0],HALL)
	for i in 24:
		var h=HEIGHT if i>=3 and i<=15 else (HALL if i>=19 else LINK)
		exterior(i,(i+1)%24,h)
	exterior(16,3,HEIGHT,LINK)
	exterior(0,19,HALL,LINK)
	s.box(33.62,HEIGHT+.58,-8.8,6.12,1.5,4.35,Color("beb19b"))
	s.box(33.62,HEIGHT+1.35,-8.8,6.39,.10,4.56,ROOF)
	for x in [19.8,46.1]:
		Models.limb(s.b,s.at(x,HEIGHT,-.14),s.at(x,HEIGHT+.46,.67),.035,.035,IRON)
		s.box(x,HEIGHT+.48,.67,.29,.105,.17,IRON)
		s.box(x,HEIGHT+.44,.73,.24,.069,.09,FRAME,true)

func exterior(i:int,j:int,h:float,cutoff:float=0.):
	var w=ring[i].distance_to(ring[j])
	var a=at(i,0.)
	var d=at(j,0.)
	var t=a.direction_to(d)
	var n=t.cross(Vector3.UP)
	var lower=minf(-.8,minf(s.region.altitude(ring[i]),s.region.altitude(ring[j]))-s.origin.y-.6)
	if cutoff>0.: lower=cutoff
	s.b.kind=Vector2(16,4)
	s.b.tint=s.tint if h==HEIGHT else s.tint.darkened(.06)
	if i!=9: s.b.quad(at(i,h),at(j,h),at(j,lower),at(i,lower),n)
	s.strip(at(i,h),at(j,h),.117,.31,ROOF)
	if cutoff>0.: return
	var plinth=.79 if h==HEIGHT else 1.91
	s.strip(at(i,(lower+plinth)*.5),at(j,(lower+plinth)*.5),plinth-lower,.24,SOOT)
	if i==9 or w<2.6: return
	if i==10 or i==8:
		# East elevation: unfenestrated first half, three columns towards the link.
		s.strip(at(i,2.68),at(j,2.68),3.76,.11,SEA)
		var end_a=at(i,8.24)
		var end_b=at(j,8.24)
		if i==10: end_a=end_a.lerp(end_b,.48)
		else: end_b=end_b.lerp(end_a,.48)
		s.strip(end_a,end_b,7.5,.11,SEA)
		for k in 3:
			for row in 3:
				var u=.579+.16*k
				var p=a.lerp(d,u if i==10 else 1.-u)+Vector3.UP*(2.8+row*3.6)
				s.glass(p+n*.058,n,1.54,2.16,1,false)
		return
	if i==20 or i==22:
		s.strip(at(i,3.26),at(j,3.26),2.7,.11,SEA)
		s.strip(at(i,8.38),at(j,8.38),.53,.11,APRON)
		return
	if w<4. or i in [5,13]: return
	var count=maxi(1,roundi(w/3.01))
	for k in count:
		var p=a.lerp(d,(k+.5)/count)
		if h==HEIGHT:
			for row in 3: s.glass(p+Vector3.UP*(2.8+row*3.6),n,1.58,2.19,1,false)
		elif h==LINK:
			for row in 2: s.glass(p+Vector3.UP*(3.03+row*3.54),n,2.21,1.98,2,false)
		else:
			s.glass(p+Vector3.UP*5.84,n,1.82,4.38,2,false)
			s.strip(p-t*.92+n*.15+Vector3.UP*5.39,p+t*.92+n*.15+Vector3.UP*5.39,.10,.072,FRAME)

# Front is a run of deep flush panels. The repeated unequal T-sashes on
# either side of each mullion are actual geometry, not housing shader bays.
func rect(x,y,z,w,h,col,kind=4.):
	s.b.tint=col
	s.b.kind=Vector2(kind,4.)
	s.b.quad(s.at(x-w*.5,y+h*.5,z),s.at(x+w*.5,y+h*.5,z),
		s.at(x+w*.5,y-h*.5,z),s.at(x-w*.5,y-h*.5,z),s.out)

# No pane, trim or wall spans a neighbour's projected opening. WebGL can
# resolve less depth than the reveal thickness when seen from the road.
func pane(x,y,x0,y0,x1,y1,i,row):
	s.b.kind=Vector2(16,5)
	s.b.tint=SOOT
	s.b.quad(s.at(x+x0,y+y1,.052),s.at(x+x1,y+y1,.052),
		s.at(x+x1,y+y0,.052),s.at(x+x0,y+y0,.052),s.out,
		Vector2(i+.074,row+.56),Vector2(i+.926,row+.086))

func sash(x,y,i,row):
	# The narrow left vent and the large casement have staggered transoms.
	for e in [-1.,1.]:
		rect(x+.785*e,y,.052,.09,2.26,FRAME)
		rect(x,y+1.085*e,.052,1.48,.09,FRAME)
	rect(x-.225,y,.052,.09,2.08,FRAME)
	rect(x-.505,y-.08,.052,.47,.086,FRAME)
	rect(x+.28,y+.53,.052,.92,.086,FRAME)
	pane(x,y,-.74,-1.04,-.27,-.123,i,row)
	pane(x,y,-.74,-.037,-.27,1.04,i,row)
	pane(x,y,-.18,-1.04,.74,.487,i,row)
	pane(x,y,-.18,.573,.74,1.04,i,row)

func front():
	var step=span/24.
	for i in 24:
		var x=(i+.5)*step
		var tone=SEA if i in [10,11,12,13] else s.tint
		rect(x,11.831,.18,step,.498,tone,16.)
		for row in 3:
			var y=2.782+row*3.6
			var face=s.tint if not row else tone
			if row==0 and i in [11,12]:
				rect(x,y-.2,.18,step,3.6,face,16.)
				continue
			for e in [-1.,1.]:
				var half=(step-1.66)*.5
				rect(x+e*(.83+half*.5),y-.2,.18,half,3.6,face,16.)
				# Returned jambs run all the way down past the sill to the apron.
				var edge=x+e*.83
				s.b.tint=face.darkened(.23)
				s.b.quad(s.at(edge,y+1.13,.18),s.at(edge,y+1.13,.052),
					s.at(edge,y-2.,.052),s.at(edge,y-2.,.18),s.side)
			rect(x,y+1.365,.18,1.66,.47,face,16.)
			rect(x,y-1.565,.052,1.66,.87,APRON,16.)
			for dy in [-2.,1.13]:
				s.b.tint=face.darkened(.18)
				s.b.quad(s.at(x-.83,y+dy,.052),s.at(x+.83,y+dy,.052),
					s.at(x+.83,y+dy,.18),s.at(x-.83,y+dy,.18),Vector3.UP)
			sash(x,y,i,row)
			s.box(x,y-1.124,.21,1.69,.067,.32,ALLOY)
			s.box(x,y-1.165,.291,1.69,.031,.15,SOOT)
	s.box(span*.5,HEIGHT,.061,span+.15,.122,.37,ROOF)

func portico(entry,key):
	var x=DOOR
	var level=1.225
	# Small solid vestibule only: preserve the mapped approach underneath
	# the cantilever, including the stair run, as open space.
	var outline=PackedVector2Array()
	for delta in [Vector2(-2.96,0),Vector2(2.96,0),Vector2(2.96,4.22),Vector2(-2.96,4.22)]:
		var v=s.at(x+delta.x,0.,delta.y)
		outline.append(Vector2(v.x,v.z))
	entry.walls.append([[outline],key,s.tint,4.46])
	s.box(x,2.1,2.11,5.89,4.82,4.22,s.tint)
	s.box(x,3.905,4.227,5.92,1.18,.10,SOOT)
	rect(x,3.876,4.29,5.44,.612,Color("293441"))
	for i in range(-3,4): rect(x+i*.756,3.88,4.304,.056,.69,BRONZE)
	for e in [-1.,1.]:
		var door=x+e*1.234
		s.box(x+e*2.83,2.77,4.34,.442,3.43,.51,BRONZE)
		s.box(door,2.236,4.254,1.68,2.243,.107,Color("241f20"))
		s.box(door,2.19,4.32,1.53,2.097,.045,Color("372b2b"))
		s.box(door-.09,2.25,4.379,.032,.553,.065,ALLOY)
		rect(door+e*.578,2.85,4.348,.241,.193,FRAME)
	rect(x+.15,2.78,4.253,.17,.196,CAUTION)
	# Granite landing and seven contrast-painted nosings.
	s.box(x,level*.5-.15,3.22,7.77,level+.3,6.45,STONE)
	for k in 7:
		var top=level-k*.157
		var z=6.61+.353*k
		s.box(x,top*.5-.14,z,7.76,top+.28,.355,STONE)
		s.box(x,top-.064,z+.175,7.81,.132,.04,CAUTION)
		for end in [-3.,-1.,1.,3.]:
			s.box(x+end,top-.012,z,.014,.031,.34,ROOF)
	# The ramp to the left doubles back parallel to the main wall.
	for k in 2:
		var a=x-3.91
		var b=a-8.9
		var z=5.47+k*1.51
		var hi=level-.545*k
		var lo=hi-.545
		if k==1:
			var tmp=a
			a=b
			b=tmp
		s.b.kind=Vector2(4,0)
		s.b.tint=STONE
		s.b.quad(s.at(a,hi,z-.75),s.at(b,lo,z-.75),s.at(b,lo,z+.75),s.at(a,hi,z+.75),Vector3.UP if not k else Vector3.DOWN)
		for edge in [-.735,.735]:
			var zz=z+edge
			s.b.tint=ROOF
			s.b.kind=Vector2(4,0)
			s.b.quad(s.at(a,hi,zz),s.at(b,lo,zz),s.at(b,-.34,zz),s.at(a,-.34,zz),-s.out if k else s.out)
			for j in 6:
				var dx=lerpf(a,b,j*.2)
				s.box(dx,lerpf(hi,lo,j*.2)+.45,zz,.055,.95,.055,ALLOY)
			for rise in [.61,.93]:
				Models.limb(s.b,s.at(a,hi+rise,zz),s.at(b,lo+rise,zz),.034,.034,ALLOY)
	s.box(x-13.58,.224,6.21,1.57,.92,3.02,STONE)
	for z in [4.73,7.72]:
		s.box(x-13.59,1.61,z,1.6,.06,.06,ALLOY)
		s.box(x-14.34,1.16,z,.057,.93,.057,ALLOY)
	s.box(x-14.34,1.61,6.23,.071,.074,3.02,ALLOY)
	Models.limb(s.b,s.at(x+3.7,2.13,6.54),s.at(x+3.7,1.16,8.88),.035,.035,ALLOY)
	for k in 3: s.box(x+3.7,1.672-k*.491,6.54+k*1.17,.059,.96,.059,ALLOY)
	# Corrugated wine-coloured trim, light underside and stepped sign surround.
	s.box(x,4.72,4.47,7.91,.56,8.99,BRONZE)
	s.box(x,4.43,4.51,7.88,.08,8.92,Color("e5e0cf"))
	for k in 4:
		var y=4.47+k*.147
		s.box(x,y,8.99,7.99,.057,.115,SOOT)
		for e in [-1.,1.]: s.box(x+e*3.961,y,4.51,.098,.055,9.,SOOT)
	for i in range(-2,3):
		s.box(x+i*1.34,4.389,6.72,.034,.023,4.37,ALLOY)
		if i%2==0:
			for z in [5.27,6.85,8.33]: s.box(x+i*1.34,4.359,z,.118,.047,.118,FRAME,true)
	for k in 3:
		s.box(x,5.01,9.054+k*.057,1.55-k*.142,1.214-k*.135,.084,ALLOY if k!=1 else ROOF)
	s.box(x,5.01,9.224,1.073,.795,.056,Color("203776"))
	District.sign_text(s.parent,s.at(x,4.988,9.267),s.yaw,"ГБОУ\nШКОЛА № 1554",.081,FRAME,38)
	Models.limb(s.b,s.at(x-1.03,4.96,5.44),s.at(x-1.03,6.75,6.4),.034,.022,IRON)
	flag(x-1.04,6.7,6.38,.85)

func flag(x,y,z,w):
	s.b.kind=Vector2(4,0)
	for j in 3:
		s.b.tint=[FRAME,Color("244d95"),Color("b93435")][j]
		for i in 7:
			var a=i/7.
			var b=(i+1)/7.
			var p=s.at(x+w*a,y-.2*w*(j+a),z+.097*w*sin(a*7.))
			var q=s.at(x+w*b,y-.2*w*(j+b),z+.097*w*sin(b*7.))
			s.b.quad(p,q,q-Vector3.UP*w*.20,p-Vector3.UP*w*.20,s.out)

func paving(x0:float,z0:float,x1:float,z1:float):
	var nx=ceili((x1-x0)/2.5)
	var nz=ceili((z1-z0)/2.5)
	s.b.tint=Color("b3a59a")
	s.b.kind=Vector2(10,0)
	for i in nx:
		for j in nz:
			var tile=[]
			for uv in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
				var point=s.at(lerpf(x0,x1,(i+uv.x)/nx),0.,lerpf(z0,z1,(j+uv.y)/nz))
				tile.append(s.region.point(Vector2(point.x,point.z),.112))
			s.b.quad(tile[0],tile[1],tile[2],tile[3],Vector3.UP)

func lantern(x:float,z:float):
	var y=floor_y(x,z)
	solid(x,z,.355)
	Models.limb(s.b,s.at(x,y,z),s.at(x,y+.47,z),.151,.116,IRON)
	Models.limb(s.b,s.at(x,y+.45,z),s.at(x,y+3.51,z),.067,.043,SOOT)
	for j in [.55,2.68,3.29]:
		s.box(x,y+j,z,.172,.085,.172,IRON)
	for e in [-1.,1.]:
		s.box(x+e*.53,y+2.78,z,1.08,.056,.057,IRON)
		Models.limb(s.b,s.at(x,y+2.42,z),s.at(x+e*.35,y+2.79,z),.022,.022,IRON)
	s.box(x,y+3.82,z,.346,.65,.346,Color("ffebc4"),true)
	for dx in [-.18,.18]:
		for dz in [-.18,.18]: s.box(x+dx,y+3.82,z+dz,.04,.69,.04,IRON)
	s.box(x,y+3.48,z,.45,.087,.45,IRON)
	s.box(x,y+4.16,z,.575,.074,.575,IRON)
	s.b.kind=Vector2(4,0)
	s.b.tint=IRON
	var peak=s.at(x,y+4.42,z)
	for i in 4:
		var base=s.at(x,y+4.18,z)
		var v=Vector3(.29,0,.29).rotated(Vector3.UP,s.yaw+i*PI*.5)
		s.b.tri(base+v,peak,base+v.rotated(Vector3.UP,PI*.5))

# Flat openwork inside the three-dimensional posts. Using one quad per iron
# strip instead of full cylinders keeps the whole school in the cell surface.
func wire(a:Vector2,d:Vector2,z:float,width:float):
	var offset=(a-d).normalized().orthogonal()*width*.5
	s.b.tint=IRON
	s.b.kind=Vector2(4,0)
	s.b.quad(s.at(a.x+offset.x,a.y+offset.y,z),s.at(d.x+offset.x,d.y+offset.y,z),
		s.at(d.x-offset.x,d.y-offset.y,z),s.at(a.x-offset.x,a.y-offset.y,z),s.out)

func medallion(x,y,z):
	s.b.kind=Vector2(4,0)
	for side in 2:
		s.b.tint=Color("857562") if side==0 else IRON
		var center=s.at(x,y,z+side*.008)
		for j in 8:
			var a=Vector2.from_angle(j*PI*.25)*(.115-.044*side)
			var d=a.rotated(PI*.25)
			s.b.tri(center,center+s.side*d.x+Vector3.UP*d.y,center+s.side*a.x+Vector3.UP*a.y)

func railing(x,z):
	var y=floor_y(x,z)
	var width=3.
	s.box(x,y+.922,z,.09,2.,.096,IRON)
	for up in [.09,.5,.882,1.53,1.88]:
		s.box(x+width*.5,y+up,z,width,.045,.055,IRON)
	for k in range(1,15):
		var u=x+width*k/15.
		wire(Vector2(u,y+.09),Vector2(u,y+.88),z,.037)
		wire(Vector2(u,y+1.53),Vector2(u,y+1.88),z,.037)
	for k in 3:
		var u=x+.5+k
		for e in [-1.,1.]:
			wire(Vector2(u,y+.88),Vector2(u+e*.36,y+1.212),z,.021)
			wire(Vector2(u,y+1.53),Vector2(u+e*.36,y+1.212),z,.021)
		medallion(u,y+1.203,z+.032)
	for j in 5: solid(x+j*.6,z,.35)

func court():
	paving(.18,.24,67.9,12.14)
	paving(28.23,12.14,39.94,15.48)
	paving(31.12,15.48,36.94,25.14)
	s.box(DOOR,floor_y(DOOR,9.74)+.127,9.74,8.32,.031,.52,CAUTION)
	for x in [27.6,40.65]: lantern(x,14.11)
	var fx=28.84
	var base=floor_y(fx,16.5)
	solid(fx,16.5,.34)
	Models.limb(s.b,s.at(fx,base,16.5),s.at(fx,base+10.34,16.5),.076,.041,ALLOY)
	s.box(fx,base+10.36,16.5,.144,.14,.14,ROOF)
	flag(fx,base+10.13,16.5,1.95)
	# Leave a walkable gate at OSM node 13901095616; no collision across the path.
	for j in 11:
		railing(33.06-3.*(j+1),24.96)
		railing(35.38+3.*j,24.96)
	for x in [33.06,35.38,68.38]:
		s.box(x,floor_y(x,24.96)+.964,24.96,.128,2.13,.128,IRON)
		solid(x,24.96,.35)
