extends RefCounted
## School 1411, Severny Boulevard 1А and 11. Similar H plans but different
## depths, hues, glazing, stair and canopy. Coordinates are from the OSM pack.
const District=preload("res://world/district.gd")
const Models=preload("res://art/models.gd")
const STARTS=[Vector2(-1160.7,397.8),Vector2(-727.8,165.)]
const TIPS=[Vector2(-1128.2,338.2),Vector2(-663.8,140.2)]
const BACKS=[Vector2(-1199.2,369.4),Vector2(-737.2,118.7)]
const MID=[Vector2(-1163.1,363.3),Vector2(-704.4,140.2)]
const WALL=[Color("e1cea3"),Color("e5e3dc")]
const ACCENT=[Color("a34739"),Color("7a6561")]
const KERB=Color("716f6c")
const FRAME=Color("e3e5e4")
const SHADE=Color("343832")
const METAL=Color("949b9f")
const WATERPROOF=Color("646b71")
const HEIGHT=11.83
var s
var which:int
var span:float
var red:Color
var ring:PackedVector2Array

# A ring can be rotated or reversed in the vector source. Do not accept other
# school buildings just because they also have 12 corners and an inferred h=5.
static func identify(pts:PackedVector2Array,poly)->int:
	if pts.size()!=12 or poly[3].size()!=1 or poly[0]!=5. or poly[1]!=0.: return -1
	for j in 2:
		if pts[0].distance_squared_to(STARTS[j])>90.*90.: continue
		for i in 12:
			if pts[i].distance_squared_to(STARTS[j])>1.44: continue
			for sign_ in [-1,1]:
				if pts[posmod(i+sign_,12)].distance_squared_to(TIPS[j])>1.44: continue
				if pts[posmod(i+7*sign_,12)].distance_squared_to(BACKS[j])>1.44: continue
				if pts[posmod(i+10*sign_,12)].distance_squared_to(MID[j])<1.44: return j
	return -1

static func build(model,entry,pts,key,edits,j):
	var house=new()
	house.s=model
	house.which=j
	house.red=ACCENT[j]
	model.tint=Color(edits[key]) if edits.has(key) else WALL[j]
	house.volume(pts)
	house.front()
	house.entrance()
	entry.walls.append([[pts],key,model.tint,HEIGHT])

func volume(pts):
	for i in 12:
		if pts[i].distance_squared_to(STARTS[which])>1.44: continue
		var step=1 if pts[(i+1)%12].distance_squared_to(TIPS[which])<1.44 else -1
		for j in 12: ring.append(pts[posmod(i+j*step,12)])
		break
	var dir=ring[1]-ring[0]
	s.yaw=-dir.angle()
	s.origin=s.region.point(ring[0])
	s.side=Vector3.RIGHT.rotated(Vector3.UP,s.yaw)
	s.out=Vector3.BACK.rotated(Vector3.UP,s.yaw)
	span=dir.length()
	s.origin.y=s.ground(span*.5,5.)
	var front_height=HEIGHT
	var hall_height=8.85 if which==0 else 8.42
	var passage_height=7.75
	# Three separate roofs. No floor over either side of the open courtyard.
	for i in 12:
		var j=(i+1)%12
		if i in [3,9]: exterior(i,j,passage_height,1)
		elif i in [4,5,6,7,8]: exterior(i,j,hall_height,2)
		else: exterior(i,j,front_height,0)
	exterior(10,3,front_height,3,passage_height)
	exterior(4,9,hall_height,3,passage_height)
	roof([0,1,2,3,10,11],front_height)
	roof([3,4,9,10],passage_height)
	roof([4,5,6,7,8,9],hall_height)
	# Low plant-room crowns and roof vents sit well behind the street parapet.
	for x in [8.1,span-8.1]:
		s.box(x,HEIGHT+.52,-9.,4.4,1.54,3.55,s.tint.darkened(.18))
		s.box(x,HEIGHT+1.36,-9.,4.7,.18,3.86,WATERPROOF)
		for j in 4: s.box(x,HEIGHT+.35+j*.16,-7.18,3.3,.085,.09,SHADE)
	for x in [13.,29.,46.,56.]:
		s.box(x,hall_height+.22,-41.7,1.33,.81,1.1,METAL)
		s.box(x,hall_height+.66,-41.7,1.58,.18,1.36,WATERPROOF)

func v(index:int,y:float)->Vector3:
	return Vector3(ring[index].x,s.origin.y+y,ring[index].y)

func roof(indices,h):
	var points=PackedVector2Array()
	for k in indices: points.append(ring[k])
	var tris=Geometry2D.triangulate_polygon(points)
	s.b.tint=WATERPROOF
	s.b.kind=Vector2(17,3)
	for j in range(0,tris.size(),3):
		s.b.tri(v(indices[tris[j]],h-.16),v(indices[tris[j+1]],h-.16),v(indices[tris[j+2]],h-.16))

func exterior(i,j,h,part,cutoff=0.):
	var dir=ring[i].direction_to(ring[j])
	var n2=Vector2(-dir.y,dir.x)
	if Geometry2D.is_point_in_polygon((ring[i]+ring[j])*.5+n2*.12,ring): n2=-n2
	var n=Vector3(n2.x,0,n2.y)
	var low=minf(-.78,minf(s.region.altitude(ring[i]),s.region.altitude(ring[j]))-s.origin.y-.5)
	if part==3: low=cutoff
	s.b.kind=Vector2(16,4)
	s.b.tint=s.tint if part!=1 else s.tint.darkened(.08)
	s.b.quad(v(i,low),v(j,low),v(j,h),v(i,h),n)
	s.strip(v(i,h),v(j,h),.135,.36,WATERPROOF)
	s.strip(v(i,h-.25),v(j,h-.25),.31,.205,FRAME)
	if part==3: return
	s.strip(v(i,(low+.50)*.5),v(j,(low+.50)*.5),.50-low,.24,SHADE)
	if i==0: return
	var length=ring[i].distance_to(ring[j])
	if part==0:
		# Classroom returns and blank end walls with a single stair strip.
		var end=i in [1,11]
		var bays=1 if end else maxi(2,roundi(length/3.25))
		for k in 3:
			if k==0 and which==0: s.strip(v(i,2.08),v(j,2.08),3.16,.075,red)
			for m in bays:
				var c=v(i,2.42+3.64*k).lerp(v(j,2.42+3.64*k),.28 if end else (m+.5)/bays)
				s.glass(c,n,1.27 if end else 2.12,2.19,2,false)
	else:
		# Hall and connecting gallery are lower than the main classroom bar.
		var link=part==1
		var bays=maxi(2,roundi(length/(2.34 if link else 3.96)))
		if part==2 and i in [5,7]: return
		for m in bays:
			var c=v(i,0).lerp(v(j,0),(m+.5)/bays)
			if link:
				for k in 2: s.glass(c+Vector3.UP*(2.3+3.35*k),n,1.95,1.64,2,false)
			else:
				s.glass(c+Vector3.UP*5.06,n,2.42,4.,3,false)
				s.strip(c-dir3(dir)*1.21+Vector3.UP*5.2+n*.16,c+dir3(dir)*1.21+Vector3.UP*5.2+n*.16,.092,.08,FRAME)

static func dir3(d:Vector2)->Vector3:
	return Vector3(d.x,0,d.y)

func front():
	var main=which==0
	var bays=12 if main else 14
	var step=(span-2.4)/bays
	# At 1А the entire lower storey is red and the upper bays are paired;
	# at 11 the light wall continues to the ground and the aprons are dark.
	if main:
		s.box(span*.5,2.11,.025,span,3.54,.085,red)
		for y in [3.88,7.57,11.10]:
			s.box(span*.5,y,.087,span+.12,.29,.29,FRAME)
		for sign_ in [-1,1]:
			s.box(span*.5+sign_*(span*.5-.79),7.62,.027,1.46,7.29,.10,red)
	else:
		s.box(span*.5,.48,.02,span,.42,.19,Color("43454a"))
		s.box(span*.5,11.21,.03,span,.19,.34,FRAME)
	for j in bays:
		var x=1.2+(j+.5)*step
		var central=absf(x-span*.5)<step*.8
		var spread=step*.204 if main else step*.237
		if main:
			s.box(x,7.55,.022,step*.935,6.88,.087,red.lightened(.04))
			s.box(x,7.60,.157,.27,7.14,.21,s.tint)
		for dx in [-spread,spread]:
			var center=x+dx
			var width=1.78 if main else 1.47
			for k in 3:
				if k==0 and central: continue
				var y=2.29+3.64*k
				if not main: s.box(center,y-1.38,.058,width+.24,.74,.14,red)
				s.glass(s.at(center,y,.018),s.out,width,2.31 if main else 2.22,2,true)
		if j<bays-1:
			var pier=x+step*.5
			s.box(pier,7.59 if main else 5.94,.121,.39 if main else .22,7.33 if main else 10.65,.25,s.tint)
	for x in [1.03,span-1.03]:
		s.box(x,5.76,.20,.137,11.26,.155,METAL)

func entrance():
	var x=span*.5
	var main=which==0
	var width=9.74 if main else 8.31
	var depth=3.88 if main else 3.29
	var soffit=3.60
	var trim=Color("883832") if main else Color("583d3c")
	var base=.83 if main else 1.02
	s.box(x,base*.5-.29,1.26,width-.34,base+.58,2.49,KERB)
	for j in 6:
		var y=base*(1.-j/6.)
		s.box(x,y*.5-.18,2.65+j*.33,width-.48,y+.36,.355,KERB)
		s.box(x,y,2.78+j*.33,width-.40,.038,.095,METAL)
	s.box(x,base+1.42,.23,width-.31,2.91,.49,SHADE)
	for k in 6:
		var pos=x+(k-2.5)*(width-.87)/6.
		s.glass(s.at(pos,base+1.22,.44),s.out,(width-.94)/6.-.16,2.28,1,false)
		s.box(pos,base+1.16,.627,.056,.64,.049,FRAME)
	for sign_ in [-1,1]:
		var post=x+sign_*(width*.5-.62)
		s.box(post,soffit*.5,depth-.46,.32,soffit,.32,trim)
		s.box(post,soffit*.5,1.78,.33,soffit,.33,trim)
		var rail=x+sign_*(width*.5-.98)
		for j in [0,5]: s.box(rail,base*(1.-j/6.)+.42,2.65+j*.33,.065,.89,.065,METAL)
		Models.limb(s.b,s.at(rail,base+.86,2.65),s.at(rail,base/6.+.86,4.3),.041,.041,METAL)
	s.box(x,soffit+.12,depth*.5,width,.36,depth,trim)
	s.box(x,soffit+.36,depth*.5,width+.25,.13,depth+.24,METAL)
	for j in [-3,-1,1,3]:
		s.box(x+j,soffit-.076,depth*.48,.5,.055,1.3,Color("f5efd0"),true)
	s.box(x,soffit+.105,depth+.032,width-.22,.39,.08,trim)
	District.sign_text(s.parent,s.at(x,soffit+.11,depth+.096),s.yaw,"ШКОЛА № 1411",.27,FRAME,76)
	# Follow the pavement slope between the entrance and the existing path.
	for j in range(4,37,2):
		var path=[]
		for corner in [Vector2(-1,0),Vector2(1,0),Vector2(1,2),Vector2(-1,2)]:
			var p=s.at(x+corner.x*2.92,0,j+corner.y)
			# Stay above the map path where both surfaces use the same terrain.
			path.append(s.region.point(Vector2(p.x,p.z),.108))
		s.b.kind=Vector2(10,0)
		s.b.tint=Color("a7a39c")
		s.b.quad(path[0],path[1],path[2],path[3],Vector3.UP)
