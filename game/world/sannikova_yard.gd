extends RefCounted
## All positions are in the projected city grid. The three openings in the
## imported perimeter follow the mapped gate nodes. Keep their leaves folded.
const F=preload("res://world/street_frame.gd")
const Solid=preload("res://world/street_solids.gd")
const FlightPads=preload("res://world/flight_pads.gd")
const Play=preload("res://world/sannikova_play.gd")
const METAL=Color("364a44")
const CONCRETE=Color("aaa99e")
const PADS=[
	[Vector2(-1633.7,1212.2),35.,13.6,-.515],
	[Vector2(-1648.7,1237.2),46.,11.8,-.516],
	[Vector2(-1676.3,1090.6),29.,11.,.018],
	[Vector2(-1808.6,1122.6),56.,20.,-1.513],
	[Vector2(-1837.,1118.),73.,29.,-1.51],
	[Vector2(-1539.2,1059.9),51.,37.,-.529],
	[Vector2(-1804.,1360.4),59.,14.,-1.577],
	[Vector2(-1728.1,1359.1),65.,12.5,.259],
	[Vector2(-1652.,1350.),49.,12.9,.259],
	[Vector2(-1552.,830.),41.,21.,-.525],
	[Vector2(-1684.,802.),44.,21.,-.514]
]
# Belts visible on both aerial views. Individual trunks are approximate.
const BELTS=[
	[-1737,1089,-1736,1153,9],[-1736,1167,-1735,1214,7],[-1722,1188,-1722,1215,4],
	[-1713,1189,-1697,1189,3],[-1683,1190,-1651,1189,5],[-1683,1210,-1668,1210,3],
	[-1698,1200,-1698,1214,3],[-1682,1200,-1680,1215,3],[-1658,1186,-1640,1162,4],
	[-1751,1090,-1751,1151,9],[-1751,1165,-1751,1277,15],[-1762,1168,-1760,1259,12],
	[-1734,1069,-1650,1067,11],[-1740,1080,-1650,1079,12],[-1643,1080,-1570,1123,11],
	[-1564,1137,-1604,1209,10],[-1780,1190,-1777,1307,14],[-1757,1289,-1653,1260,13],
	[-1785,932,-1782,1037,13],[-1755,940,-1755,1010,10],[-1716,986,-1701,1035,8],
	[-1626,1036,-1564,1071,10],[-1537,953,-1583,1034,13],[-1764,855,-1656,915,16],
	[-1644,884,-1541,940,14],[-1863,1072,-1858,1318,27],[-1882,1156,-1882,1331,20]
]

static func parking(q:Vector2)->bool:
	for row in PADS:
		if q.distance_squared_to(row[0])>1750.: continue
		var v:Vector2=(q-row[0]).rotated(row[3]).abs()
		if v.x<row[1]*.5+.45 and v.y<row[2]*.5+.45: return true
	return false

static func prepare(id:Vector2i,data,layer):
	if id.x< -8 or id.x> -6 or id.y<3 or id.y>5:return
	var trees:Array=data[2]
	for i in range(trees.size()-1,-1,-1):
		var q:=Vector2(trees[i][0],trees[i][1])
		if parking(q) or Play.clear(q) or (absf(q.x+1690.)<3.95 and q.y>1170. and q.y<1227.): trees.remove_at(i)
	var rng:=RandomNumberGenerator.new()
	rng.seed=96233
	for belt in BELTS:
		for j in belt[4]:
			var p:=Vector2(belt[0],belt[1]).lerp(Vector2(belt[2],belt[3]),float(j)/(belt[4]-1))
			p+=Vector2(rng.randf_range(-1.,1.),rng.randf_range(-1.,1.))
			var h:=rng.randf_range(8.,16.3)
			if Vector2i((p/256.).floor())!=id or Play.clear(p) or parking(p):continue
			var keep:=true
			for t in trees:
				if p.distance_squared_to(Vector2(t[0],t[1]))<14.:keep=false;break
			if keep:
				for line in data[1]:
					if Geometry2D.get_closest_point_to_segment(p,Vector2(line[0],line[1]),Vector2(line[2],line[3])).distance_to(p)<line[4]*.5+1.34:keep=false;break
			if keep:
				for poly in data[0]:
					var xy=poly[4]
					var rect:=Rect2(Vector2(xy[0],xy[1]),Vector2.ZERO)
					for k in range(2,xy.size(),2):rect=rect.expand(Vector2(xy[k],xy[k+1]))
					if rect.grow(1.4).has_point(p):keep=false;break
			if keep:trees.append([p.x,p.y,-h])
	if layer.has("plants"):
		layer.plants=layer.plants.filter(func(t):return not parking(Vector2(t[0],t[1])))

static func build(d,id,b,groups,entry,streets):
	if id.x< -8 or id.x> -6 or id.y<3 or id.y>5:return
	for row in PADS:
		if d.owns(id,row[0]): lot(d,b,groups,entry,streets,row)
	for point in [Vector2(-1626.6,1257.9),Vector2(-1781.9,918.8)]:
		if not d.owns(id,point):continue
		var f=F.new(b,d.region.point(point,.08),-.52)
		f.box(0.,.04,0.,4.8,.12,2.3,CONCRETE)
		f.box(0.,1.,-.96,4.64,2.,.12,METAL)
		for side in [-1.,1.]: f.box(side*2.26,1.,0.,.106,2.,1.95,METAL)
		for j in [-1,0,1]:
			f.box(j*1.39,.66,0.,1.23,1.06,1.024,Color("3e5c73") if j==1 else Color("616967"))
			f.box(j*1.39,1.24,0.,1.27,.116,1.085,DARK)
			f.panel(j*1.39,.86,.519,.57,.245,Color("cecdbd"))
			for k in [-1.,1.]:Solid.put(entry.solids,point+Vector2(j*1.39+k*.32,0.).rotated(.52),.72)
	if id!=Vector2i(-7,4):return
	for gate in [[-1690.35,1218.55,0.],[-1741.62,1159.42,PI*.5],[-1727.91,1083.51,PI]]:
		var q:=Vector2(gate[0],gate[1])
		for side in [-1.,1.]:
			var p:=q+Vector2(side*1.85,0.).rotated(-gate[2])
			var f=F.new(b,d.region.point(p),gate[2])
			f.box(0.,1.015,0.,.145,2.11,.145,METAL)
			f.box(0.,2.09,0.,.178,.061,.178,DARK)
			Solid.put(entry.solids,p,.22)
			for y in [.24,1.72]:f.box(side*.053,y,-.85,.045,.062,1.7,METAL)
			for i in 13:f.box(side*.053,.989,-.14*i,.022,1.697,.023,METAL)
			for i in 5:Solid.put(entry.solids,p+Vector2(0.,-i*.38).rotated(-gate[2]),.215)
	# Outer circulation, service aprons and the broad approach seen from the hedge.
	for strip in [[-1730.3,1140.,5.8,83.,0.],[-1690.,1100.3,80.,5.37,.014],[-1649.2,1131.9,4.7,58.,.022],[-1697.,1182.,68.,4.54,.008],[-1656.6,1171.,4.22,26.,-.63],[-1690.,1208.1,4.18,22.,0.],[-1690.,1166.7,14.98,9.36,0.]]:
		d.paving(b,Vector2(strip[0],strip[1]),strip[4],Vector2(strip[2],strip[3]),Color("686b69"),.086,22)
	for x in [-1705.9,-1674.6]:
		for z in [1136.,1147.,1156.]:
			var p:=Vector2(x,z)
			var yaw:=PI*.5 if x< -1690. else -PI*.5
			d.add(groups,"bench",d.region.point(p,.103),yaw)
			d.add(groups,"bin",d.region.point(p+Vector2(0,1.52),.111),yaw)
	for pos in [Vector2(-1695,1204),Vector2(-1685,1184),Vector2(-1733.9,1136),Vector2(-1662,1097),Vector2(-1645,1163),Vector2(-1710,1179)]:
		d.add(groups,"light",d.region.point(pos),.15)
	for p in [Vector2(-1703.,1134.),Vector2(-1677.,1134.),Vector2(-1703.,1156.),Vector2(-1677.,1156.)]:
		streets.mark(b,p,Vector2(.54,0),Vector2(0,.43),.113,DARK)
		for j in range(-3,4): streets.mark(b,p+Vector2(.065*j,0.),Vector2(.025,0.),Vector2(0.,.415),.117,Color("7c817e"))

const DARK=Color("343b3c")
# These are shared parking lots, not empty space reserved outside the strip.
# A 1.5 m shoulder beyond the painted edge covers the widest playable wings.
const STRIP_SHOULDER:=1.5
const CAR_HALF_LENGTH:=2.6
const CAR_HALF_WIDTH:=1.15

static func intersects_strip(rows:Array,p:Vector2,along:Vector2,half_length:float,half_width:float,shoulder:float)->bool:
	# Project the whole object onto both runway axes; a centre-only check can
	# still leave the end of a car or its collider across the edge.
	for strip in rows:
		var axis:=Vector2.RIGHT.rotated(deg_to_rad(strip[2]))
		var side:=axis.orthogonal()
		var cross_axis:=along.orthogonal()
		var delta:Vector2=p-strip[1]
		var dx:=absf(axis.dot(along))*half_length+absf(axis.dot(cross_axis))*half_width
		var dz:=absf(side.dot(along))*half_length+absf(side.dot(cross_axis))*half_width
		if absf(delta.dot(axis))<=strip[3]*.5+dx+shoulder and absf(delta.dot(side))<=FlightPads.HALF_WIDTH+dz+shoulder:
			return true
	return false

static func lot(d,b,groups,entry,streets,row:Array):
	var center:Vector2=row[0]
	var along:=Vector2.RIGHT.rotated(-row[3])
	var across:=Vector2.DOWN.rotated(-row[3])
	var n:=floori(row[1]/2.75)
	var step:float=row[1]/n
	d.paving(b,center,row[3],Vector2(row[1],row[2]),Color("626467"),.064,22)
	var sign_:float=1. if center.y>1280. or center.x< -1800. else -1.
	if center.y>1200. and center.y<1245.:sign_=1. if center.y>1220. else -1.
	var side:=across*sign_
	var origin:Vector2=center+side*(row[2]*.5-.19)-along*row[1]*.5
	# Lots are owned by their centre; their far end can enter another cell.
	var strips:Array=[]
	for strip in FlightPads.STRIPS:
		if center.distance_to(strip[1])<=Vector2(row[1],row[2]).length()*.5+strip[3]*.5+FlightPads.HALF_WIDTH+5.:
			strips.append(strip)
	for i in n+1:
		var p:=origin+along*step*i
		if not intersects_strip(strips,p-side*2.46,side,2.46,.04,0.):
			streets.line(b,p,p-side*4.92,.077,.085,Color("c2c1b6"))
		if i==0 or i>=n-1 or (i*7+n)%5<2:continue
		var q:=p+along*step*.5-side*2.57
		if Play.clear(q) or intersects_strip(strips,q,across,CAR_HALF_LENGTH,CAR_HALF_WIDTH,STRIP_SHOULDER):continue
		var blocked:=false
		for line in entry.roads:
			if q.distance_to(Geometry2D.get_closest_point_to_segment(q,Vector2(line[0],line[1]),Vector2(line[2],line[3])))<line[4]*.5+2.6:blocked=true;break
		if blocked:continue
		var kind:=posmod(i*3+n,4)
		var key:="sannikova-car-"+str(kind)
		d.props[key]=d.cars[kind]
		var forward:=across*(1. if i%3 else -1.)
		var z:Vector3=d.region.point(q+forward)-d.region.point(q)
		var x:=Vector3.UP.cross(z).normalized()
		var pose:=Transform3D(Basis(x,z.normalized().cross(x),z.normalized()),d.region.point(q,.076))
		if not groups.has(key):groups[key]=[]
		groups[key].append(pose)
		for k in range(-2,3):Solid.put(entry.solids,q+across*k*.744,.99)
