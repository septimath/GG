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

static func draw_strips(b, region, id: Vector2i, rows: Array) -> void:
	for row in rows:
		var c:Vector2=row[1]
		if cell(c)!=id: continue
		var d:=Vector2.RIGHT.rotated(deg_to_rad(row[2]))
		var half:float=row[3]*.5
		b.kind=Vector2(22,0)
		b.tint=Color("535b60")
		var n:=ceili(row[3]/3.)
		for i in n:
			var x:=lerpf(-half,half,float(i)/n)
			var xx:=lerpf(-half,half,float(i+1)/n)
			# Discretization tracks the existing terrain grade across the pavement.
			for j in 4:
				strip_quad(b,region,c,d,x,lerpf(-HALF_WIDTH,HALF_WIDTH,j*.25),xx,
					lerpf(-HALF_WIDTH,HALF_WIDTH,(j+1)*.25),STRIP_RISE)
		b.kind=Vector2(4,0)
		b.tint=Color("d9dad1")
		for side in [-1,1]:
			var start:float=3.93*side-.085
			for i in n:
				strip_quad(b,region,c,d,lerpf(-half+.4,half-.4,float(i)/n),start,
					lerpf(-half+.4,half-.4,float(i+1)/n),start+.17,STRIP_RISE+.036)
		for j in range(-3,4):
			if j==0: continue
			for side in [-1,1]:
				var x:float=(half-1.65)*side-.44
				strip_quad(b,region,c,d,x,j*.59-.135,x+.88,j*.59+.135,STRIP_RISE+.036)
		for i in range(ceili((row[3]-4.8)/5.2)):
			var x:float=-half+3.4+i*5.2
			strip_quad(b,region,c,d,x,-.075,x+2.2,.075,STRIP_RISE+.039)
		for i in 7:
			var x:=lerpf(-half+.46,half-.46,float(i)/6.)
			for side in [-1,1]:
				var pos:Vector2=local_point(c,d,x,4.47*side)
				var rim:Vector3=region.point(pos,STRIP_RISE)
				b.box(rim+Vector3.UP*.043,Vector3(.27,.095,.27),Color("313c46"))
				var color:Color=Color("81edb0") if i==0 else (Color("ff8363") if i==6 else Color("e4f2fa"))
				b.box(rim+Vector3.UP*.104,Vector3(.15,.052,.15),color,0.,true)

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

static func draw_roofs(b, region, id: Vector2i) -> void:
	for row in ROOFS:
		var c:Vector2=row[1]
		if cell(c)!=id: continue
		var d:=Vector2.RIGHT.rotated(deg_to_rad(row[2]))
		var roof_y:float=region.altitude(row[3])+row[4]
		var y:float=roof_y+ROOF_RISE
		for i in 32:
			var n:=Vector2.RIGHT.rotated(TAU*i/32.)
			var m:=Vector2.RIGHT.rotated(TAU*(i+1)/32.)
			var p:=c+n*ROOF_RADIUS
			var q:=c+m*ROOF_RADIUS
			b.kind=Vector2(4,0)
			b.tint=Color("242c30")
			b.quad(flat(p,roof_y),flat(q,roof_y),flat(q,y),flat(p,y),Vector3(n.x+m.x,0,n.y+m.y).normalized())
			b.kind=Vector2(22,0)
			b.tint=Color("39444b")
			b.tri(flat(c,y),flat(p,y),flat(q,y))
			b.kind=Vector2(4,0)
			b.tint=Color("ce3e35")
			var a:=c+n*(ROOF_RADIUS-.72)
			var aa:=c+m*(ROOF_RADIUS-.72)
			top_quad(b,flat(a,y+.013),flat(p,y+.013),flat(q,y+.013),flat(aa,y+.013))
		b.kind=Vector2(4,0)
		b.tint=Color("f0eee0")
		paint_quad(b,c,d,y+.023,-1.72,-2.15,-1.15,2.15)
		paint_quad(b,c,d,y+.023,1.15,-2.15,1.72,2.15)
		paint_quad(b,c,d,y+.023,-1.15,-.30,1.15,.30)
		for i in 8:
			var k:=c+d.rotated(TAU*i/8.)*(ROOF_RADIUS-.32)
			b.box(flat(k,y+.037),Vector3(.23,.066,.23),Color("293034"))
			b.box(flat(k,y+.091),Vector3(.126,.047,.126),Color("ffc15f"),0.,true)
