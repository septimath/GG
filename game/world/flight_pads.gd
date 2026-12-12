extends RefCounted
# Fictional arcade scenery, indexed in the same world units as the city batches.
const STRIP=0
const ROOF=1
const STRIP_RISE=.09
const ROOF_RISE=.235
const HALF_WIDTH=4.75
const ROOF_RADIUS=5.7
const VENT_CLEAR_SQ=(ROOF_RADIUS+2.1)*(ROOF_RADIUS+2.1)

# [label, center, heading° in the XZ plane, pavement length, Otradnoye, OSM source]
const STRIPS=[
	["Отрадное · север",Vector2(-1746.32,-174.24),60.,40.,true,28871035],
	["Отрадное · запад",Vector2(-2336.69,417.49),300.,56.,true,1036988527],
	["Отрадное · юго-запад",Vector2(-1844.13,1113.),80.,56.,true,374384943],
	["Отрадное · восток",Vector2(-317.92,894.98),30.,56.,true,927287622],
	["Отрадное · юг",Vector2(-428.4,1653.25),300.,56.,true,223036363],
	["СВАО · северо-запад",Vector2(-2773.5,-4166.43),270.,56.,false,339253837],
	["СВАО · северо-восток",Vector2(2595.54,-2461.49),90.,56.,false,43047763],
	["СВАО · восток",Vector2(1952.03,-667.77),210.,56.,false,339393397],
	["СВАО · юго-восток",Vector2(1071.61,3702.43),270.,56.,false,193281495],
	["СВАО · юг",Vector2(343.13,5313.07),0.,56.,false,349294537]
]
# [label, center, angle°, source roof first vertex, source height, Otradnoye]
const ROOFS=[
	["Отрадное · северная крыша",Vector2(-1869.49,-361.22),32.,Vector2(-1859.,-345.),66.,true],
	["Отрадное · западная крыша",Vector2(-2326.05,560.75),73.,Vector2(-2342.8,545.6),44.,true],
	["Отрадное · центральная крыша",Vector2(-1126.56,446.08),46.,Vector2(-1135.3,473.6),59.,true],
	["Отрадное · восточная крыша",Vector2(-390.02,674.81),28.,Vector2(-376.7,694.),52.,true],
	["Отрадное · южная крыша",Vector2(-1183.37,1368.66),112.,Vector2(-1181.2,1381.2),63.,true],
	["СВАО · северо-западная крыша",Vector2(-2659.25,-2662.2),55.,Vector2(-2676.8,-2651.5),63.,false],
	["СВАО · северо-восточная крыша",Vector2(2679.92,-2478.05),90.,Vector2(2684.3,-2410.2),66.,false],
	["СВАО · восточная крыша",Vector2(1885.5,-700.45),29.,Vector2(1884.2,-717.9),59.,false],
	["СВАО · юго-восточная крыша",Vector2(1734.11,3742.),70.,Vector2(1745.2,3746.3),26.,false],
	["СВАО · южная крыша",Vector2(712.24,5972.68),90.,Vector2(722.3,5974.4),30.,false]
]

static func cell(p: Vector2) -> Vector2i:
	return Vector2i((p/256.).floor())

static func strip_geometry(row: Array) -> Dictionary:
	var axis:=Vector2.RIGHT.rotated(deg_to_rad(row[2]))
	return {"center":row[1],"dir":axis,"length":row[3]}

static func strip(row: Array, region, id: int) -> Dictionary:
	var result:=strip_geometry(row)
	var p:Vector2=row[1]-result.dir*(row[3]*.5-2.8)
	result.merge({"p":p,"asl":region.altitude(p)+STRIP_RISE,"name":row[0],"kind":STRIP,
		"id":id,"local":row[4],"osm":row[5],"radius":HALF_WIDTH})
	return result

static func roof(row: Array, region, id: int) -> Dictionary:
	return {"p":row[1],"center":row[1],"dir":Vector2.RIGHT.rotated(deg_to_rad(row[2])),
		"asl":region.altitude(row[3])+row[4]+ROOF_RISE,"name":row[0],"kind":ROOF,
		"id":id,"local":row[5],"radius":ROOF_RADIUS}

static func get_pad(region, id: int) -> Dictionary:
	if id>=0 and id<STRIPS.size(): return strip(STRIPS[id],region,id)
	var index:=id-STRIPS.size()
	if index>=0 and index<ROOFS.size(): return roof(ROOFS[index],region,id)
	return {}

static func all(region, kind: int) -> Array[Dictionary]:
	var out:Array[Dictionary]=[]
	if kind==STRIP:
		for i in STRIPS.size(): out.append(get_pad(region,i))
	elif kind==ROOF:
		for i in ROOFS.size(): out.append(get_pad(region,STRIPS.size()+i))
	return out

static func nearest(region, from: Vector2, kind: int) -> Dictionary:
	var best:Dictionary={}
	var dist:=INF
	for site in all(region,kind):
		var d:=from.distance_squared_to(site.p)
		if d<dist:
			dist=d
			best=site
	return best

static func landing_surface(region, p: Vector2) -> float:
	for row in ROOFS:
		if p.distance_squared_to(row[1])<=ROOF_RADIUS*ROOF_RADIUS:
			return region.altitude(row[3])+row[4]+ROOF_RISE
	return region.altitude(p)

static func within(row: Array, p: Vector2, margin: float=0.) -> bool:
	var q:Vector2=(p-row[1]).rotated(-deg_to_rad(row[2])).abs()
	return q.x<row[3]*.5+margin and q.y<HALF_WIDTH+margin

static func strips_in(id: Vector2i) -> Array:
	var out:=[]
	var mid:=Vector2(id)*256.+Vector2.ONE*128.
	for row in STRIPS:
		var delta:Vector2=(row[1]-mid).abs()
		if maxf(delta.x,delta.y)<=128.+row[3]*.5+HALF_WIDTH: out.append(row)
	return out

# Turf and synthetic (negative-height) trees must not poke through new pavement.
static func clear_trees(rows: Array, p: Vector2) -> bool:
	for row in rows:
		if within(row,p,1.2): return true
	return false

static func clip_grass(rows: Array, boxes: Array) -> void:
	for row in rows:
		boxes.append([row[1],Vector2(row[3]*.5,HALF_WIDTH),-deg_to_rad(row[2])])

static func local_point(c: Vector2, d: Vector2, x: float, z: float) -> Vector2:
	return c+d*x+Vector2(-d.y,d.x)*z

static func top_quad(b, a: Vector3, d: Vector3, e: Vector3, f: Vector3) -> void:
	b.quad(a,d,e,f,Vector3.UP)

static func strip_quad(b, region, c: Vector2, d: Vector2, x: float, z: float, xx: float, zz: float, dy: float) -> void:
	top_quad(b,region.point(local_point(c,d,x,z),dy),region.point(local_point(c,d,xx,z),dy),
		region.point(local_point(c,d,xx,zz),dy),region.point(local_point(c,d,x,zz),dy))

# Painted numbers are mesh stencils rather than billboard text or extra draws.
const DIGITS=[0x3f,0x06,0x5b,0x4f,0x66,0x6d,0x7d,0x07,0x7f,0x6f]
const SEGMENTS=[
	Vector4(.72,-.24,.85,.24),Vector4(.13,.25,.69,.37),
	Vector4(-.69,.25,-.13,.37),Vector4(-.85,-.24,-.72,.24),
	Vector4(-.69,-.37,-.13,-.25),Vector4(.13,-.37,.69,-.25),
	Vector4(-.065,-.24,.065,.24)]
const TRIM=["bd9456","78979c","aa8d70","879598","b3a070","a89066","8e9f9b","948998","9b8768","7e98a1"]
const TAR=["535a5f","485156","55575c","495356","4e5458","545458","465257","54515a","545658","4a5259"]

static func stencil(b,region,c:Vector2,d:Vector2,y:float,number:int,size:float,on_ground:bool) -> void:
	b.kind=Vector2(4,0)
	for i in 2:
		var digit:=floori(float(number)/10.) if i==0 else number%10
		var side:float=(-.48+i*.96)*size
		for j in SEGMENTS.size():
			if not (DIGITS[digit] & (1<<j)): continue
			var k:Vector4=SEGMENTS[j]*size
			if on_ground:
				strip_quad(b,region,c,d,k.x,side+k.y,k.z,side+k.w,y)
			else:
				paint_quad(b,c,d,y,k.x,side+k.y,k.z,side+k.w)

static func strip_edges(b,region,c:Vector2,d:Vector2,half:float,n:int,distant:bool,trim:Color) -> void:
	# Light shoulders read as rolled aggregate with a scored line and flush edge.
	for side in [-1,1]:
		var inner:float=4.19 if side>0 else -HALF_WIDTH
		var outer:float=HALF_WIDTH if side>0 else -4.19
		for i in n:
			var a:=lerpf(-half,half,float(i)/n)
			var z:=lerpf(-half,half,float(i+1)/n)
			b.kind=Vector2(22,0)
			b.tint=Color("7e827e").lerp(trim,.17).darkened(.035*(i%3))
			strip_quad(b,region,c,d,a,inner,z,outer,STRIP_RISE+.018)
			if not distant:
				b.kind=Vector2(4,0)
				b.tint=Color("354043")
				if i>0:
					strip_quad(b,region,c,d,a-.021,inner,a+.019,outer,STRIP_RISE+.04)
				var lip:float=side*(HALF_WIDTH-.025)
				var bottom_a:Vector3=region.point(local_point(c,d,a,lip),.012)
				var bottom_z:Vector3=region.point(local_point(c,d,z,lip),.012)
				var outward:Vector3=Vector3(-d.y,0,d.x)*side
				var rise:=Vector3.UP*(STRIP_RISE+.005)
				if side>0: b.quad(bottom_z,bottom_a,bottom_a+rise,bottom_z+rise,outward)
				else: b.quad(bottom_a,bottom_z,bottom_z+rise,bottom_a+rise,outward)

static func strip_paint(b,region,c:Vector2,d:Vector2,half:float,n:int,distant:bool,number:int,trim:Color) -> void:
	var y:=STRIP_RISE+.036
	b.kind=Vector2(4,0)
	b.tint=Color("efefe3")
	for side in [-1,1]:
		var z:float=3.92*side
		for i in n:
			strip_quad(b,region,c,d,lerpf(-half+.36,half-.36,float(i)/n),z-.13,
				lerpf(-half+.36,half-.36,float(i+1)/n),z+.13,y)
	for end in [-1,1]:
		for j in range(-4,5):
			if j==0: continue
			var x:float=(half-1.75)*end-.60
			strip_quad(b,region,c,d,x,j*.64-.17,x+1.20,j*.64+.17,y)
		# Across the ends: a thin ochre inset beyond the white stencils.
		b.tint=trim.lightened(.30)
		var x:float=(half-.49)*end
		for j in 4:
			strip_quad(b,region,c,d,x-.075,lerpf(-3.8,3.8,j*.25),x+.075,lerpf(-3.8,3.8,(j+1)*.25),y)
		b.tint=Color("efefe3")
	for i in ceili((half*2.-15.)/5.2):
		var x:float=-half+8.2+i*5.2
		strip_quad(b,region,c,d,x,-.115,x+2.6,.115,y+.004)
	for end in [-1,1]:
		var origin:=local_point(c,d,(half-4.9)*end,0.)
		b.tint=Color("eff2dd")
		stencil(b,region,origin,-d*end,y+.005,number,1.02,true)
		if distant: continue
		b.tint=trim
		for side in [-1,1]:
			var z:float=3.28*side
			var x:float=(half-2.83)*end
			strip_quad(b,region,c,d,x-.24,z-.08,x+.24,z+.08,y+.005)

static func strip_surface(b,region,c:Vector2,d:Vector2,half:float,n:int,distant:bool,asphalt:Color,seed_:int) -> void:
	var lanes:=PackedFloat32Array([-HALF_WIDTH,-2.5,-1.28,0.,1.28,2.5,HALF_WIDTH])
	if distant: lanes=PackedFloat32Array([-HALF_WIDTH,0.,HALF_WIDTH])
	for i in n:
		var a:=lerpf(-half,half,float(i)/n)
		var z:=lerpf(-half,half,float(i+1)/n)
		b.kind=Vector2(22,0)
		for j in lanes.size()-1:
			var tint:=asphalt.lightened(.006*((i+3*j+seed_)%5))
			if not distant and (j==2 or j==3):
				tint=tint.darkened(.095*(.70+.30*sin(float(i)*.48)))
			b.tint=tint
			strip_quad(b,region,c,d,a,lanes[j],z,lanes[j+1],STRIP_RISE)
		if distant: continue
		# Randomized maintenance joints and dark resurfacing patches; all flush.
		var offset:=STRIP_RISE+.021
		if i%3==seed_%3:
			b.kind=Vector2(22,0)
			var lateral:float=2.32 if (i+seed_)%2==0 else -3.11
			b.tint=asphalt.darkened(.14)
			strip_quad(b,region,c,d,a+.10,lateral,z-.25,lateral+.70,offset)
			b.tint=asphalt.darkened(.48)
			strip_quad(b,region,c,d,a+.10,lateral,a+.138,lateral+.70,offset+.007)
		if i%6==seed_%6 and i>0:
			b.kind=Vector2(4,0)
			b.tint=asphalt.darkened(.38)
			for j in range(1,lanes.size()-2):
				strip_quad(b,region,c,d,a-.022,lanes[j],a+.022,lanes[j+1],offset+.006)

static func draw_strips(b, region, id: Vector2i, rows: Array, distant:=false) -> void:
	for row in rows:
		var c:Vector2=row[1]
		if cell(c)!=id: continue
		var site_number:=STRIPS.find(row)+1
		var d:=Vector2.RIGHT.rotated(deg_to_rad(row[2]))
		var half:float=row[3]*.5
		var n:=ceili(row[3]/2.75)
		var trim:=Color(TRIM[site_number-1])
		strip_surface(b,region,c,d,half,n,distant,Color(TAR[site_number-1]),site_number)
		strip_edges(b,region,c,d,half,n,distant,trim)
		strip_paint(b,region,c,d,half,n,distant,site_number,trim)
		var lights:=5 if distant else (7 if half<23. else 9)
		for i in lights:
			var x:=lerpf(-half+.56,half-.56,float(i)/(lights-1))
			for side in [-1,1]:
				var pos:Vector2=local_point(c,d,x,4.45*side)
				var rim:Vector3=region.point(pos,STRIP_RISE+.017)
				var color:Color=Color("67ffd0") if i==0 else (Color("ff7158") if i==lights-1 else Color("d6edff"))
				lamp(b,rim,color,1.22,distant)

static func flat(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x,y,p.y)

static func paint_quad(b,c: Vector2,d: Vector2,y: float,x: float,z: float,xx: float,zz: float) -> void:
	top_quad(b,flat(local_point(c,d,x,z),y),flat(local_point(c,d,xx,z),y),
		flat(local_point(c,d,xx,zz),y),flat(local_point(c,d,x,zz),y))

# Generic roofs get a small decorative vent. Do not put that prop on a
# playable deck; mapped buildings and the rest of the roof are untouched.
static func blocks_vent(p: Vector2) -> bool:
	for row in ROOFS:
		if p.distance_squared_to(row[1])<VENT_CLEAR_SQ: return true
	return false

static func band(b,c:Vector2,d1:Vector2,d2:Vector2,y:float,r1:float,r2:float) -> void:
	top_quad(b,flat(c+d1*r1,y),flat(c+d1*r2,y),flat(c+d2*r2,y),flat(c+d2*r1,y))

static func lamp(b,p:Vector3,color:Color,scale_:float,distant:bool) -> void:
	if distant:
		b.box(p+Vector3.UP*.096*scale_,Vector3(.20,.062,.20)*scale_,color,0.,true)
		return
	var ctr:=Vector2(p.x,p.z)
	var base_y:=p.y
	b.box(p+Vector3.UP*.025*scale_,Vector3(.32,.045,.32)*scale_,Color("363c3d"),PI*.25)
	for j in 8:
		var d1:=Vector2.RIGHT.rotated(j*TAU/8.)
		var d2:=Vector2.RIGHT.rotated((j+1)*TAU/8.)
		var r1:=.144*scale_
		var r2:=.104*scale_
		var low:=base_y+.036*scale_
		var bevel:=base_y+.073*scale_
		var lens:=base_y+.119*scale_
		b.kind=Vector2(4,0)
		b.tint=Color("626b69")
		b.quad(flat(ctr+d1*r1,low),flat(ctr+d2*r1,low),flat(ctr+d2*r2,bevel),flat(ctr+d1*r2,bevel),
			Vector3(d1.x+d2.x,.8,d1.y+d2.y).normalized())
		b.kind=Vector2(5,0)
		b.tint=color
		b.quad(flat(ctr+d1*r2,bevel),flat(ctr+d2*r2,bevel),flat(ctr+d2*r2*.77,lens),flat(ctr+d1*r2*.77,lens),
			Vector3(d1.x+d2.x,.35,d1.y+d2.y).normalized())
		b.tint=color.lightened(.18)
		b.tri(flat(ctr,lens),flat(ctr+d1*r2*.77,lens),flat(ctr+d2*r2*.77,lens))

static func roof_deck(b,c:Vector2,y:float,roof_y:float,number:int,distant:bool) -> void:
	var sectors:=24 if distant else 48
	var body:=Color("404d53").lerp(Color(TAR[number-1]),.32)
	for i in sectors:
		var n:=Vector2.RIGHT.rotated(TAU*i/sectors)
		var m:=Vector2.RIGHT.rotated(TAU*(i+1)/sectors)
		var p:=c+n*ROOF_RADIUS
		var q:=c+m*ROOF_RADIUS
		b.kind=Vector2(4,0)
		b.tint=Color("272f31")
		b.quad(flat(p,roof_y),flat(q,roof_y),flat(q,y-.064),flat(p,y-.064),Vector3(n.x+m.x,0,n.y+m.y).normalized())
		b.tint=Color("7c8789")
		b.quad(flat(p,y-.064),flat(q,y-.064),flat(c+m*(ROOF_RADIUS-.061),y),
			flat(c+n*(ROOF_RADIUS-.061),y),Vector3(n.x+m.x,.8,n.y+m.y).normalized())
		b.kind=Vector2(22,0)
		b.tint=body.lightened(.025*(floori(i/float(sectors)*8.)%4))
		b.tri(flat(c,y),flat(p,y),flat(q,y))
		b.kind=Vector2(4,0)
		b.tint=Color("aa2924").lerp(Color("dd5048"),float(floori(i/float(sectors)*8.)%3)*.33)
		band(b,c,n,m,y+.011,ROOF_RADIUS-.79,ROOF_RADIUS-.17)
		b.tint=Color("e4ccb4")
		band(b,c,n,m,y+.014,ROOF_RADIUS-.85,ROOF_RADIUS-.795)
		if distant: continue
		b.tint=Color("adabab")
		band(b,c,n,m,y+.012,ROOF_RADIUS-.14,ROOF_RADIUS-.095)
		if i%6==0:
			# Flush sealed break between deck sections; no raised rails or obstacles.
			b.tint=Color("212a31")
			band(b,c,n,n.rotated(.010),y+.014,2.58,ROOF_RADIUS-.87)

static func draw_roofs(b, region, id: Vector2i, distant:=false) -> void:
	for row in ROOFS:
		var c:Vector2=row[1]
		if cell(c)!=id: continue
		var number:=ROOFS.find(row)+1
		var d:=Vector2.RIGHT.rotated(deg_to_rad(row[2]))
		var roof_y:float=region.altitude(row[3])+row[4]
		var y:float=roof_y+ROOF_RISE
		roof_deck(b,c,y,roof_y,number,distant)
		b.kind=Vector2(4,0)
		b.tint=Color("f9eed4")
		paint_quad(b,c,d,y+.028,-1.83,-2.23,-1.16,2.23)
		paint_quad(b,c,d,y+.028,1.16,-2.23,1.83,2.23)
		paint_quad(b,c,d,y+.028,-1.16,-.34,1.16,.34)
		for side in [-1,1]:
			var label:=local_point(c,d,3.58*side,0.)
			b.tint=Color("e7d9bc")
			stencil(b,region,label,-d*side,y+.028,number,.61,false)
			if not distant:
				b.tint=Color(TRIM[number-1]).lightened(.25)
				for lateral in [-1,1]:
					var a:float=side*3.12
					var z:float=lateral*2.63
					paint_quad(b,c,d,y+.023,a-.39,z-.057,a+.39,z+.057)
		var fixtures:=8 if distant else 12
		for i in fixtures:
			var k:=c+d.rotated(TAU*i/fixtures)*(ROOF_RADIUS-.39)
			lamp(b,flat(k,y+.008),Color("ffba6a"),.99,distant)
		if not distant:
			# Recessed attachment-plate faces between the flush perimeter lanterns.
			for i in 12:
				var v:=d.rotated(TAU*(i+.5)/12.)
				var k:=c+v*(ROOF_RADIUS-1.04)
				b.tint=Color("778185")
				paint_quad(b,k,v,y+.016,-.075,-.15,.075,.15)
