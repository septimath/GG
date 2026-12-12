extends RefCounted
# South-west entrance of Otradnoye, from the Sannikova/Khachaturyana junction.
const Models=preload("res://art/models.gd")
const CELL=Vector2i(-6,4)
const CAMERA=Vector2(-1510,1219)
const ENTRY=Vector2(-1510,1218)
const DIR=Vector2(.936,-.352)
const CURB=Color("b7aca0")
const PINK=Color("bba69e")
const EARTH=Color("594d3d")
const METAL=Color("596266")
const ARMS=[
	[Vector2(-1512,1210),Vector2(-1496.1,1203.6),Vector2(-1461,1190.5)],
	[Vector2(-1514,1216),Vector2(-1494.1,1211),Vector2(-1462,1199.3)],
	[Vector2(-1515,1223),Vector2(-1491.1,1218.7),Vector2(-1460,1207)],
]
const BEDS=[Vector2(-1496,1208),Vector2(-1495,1216.7),Vector2(-1478,1201.3),Vector2(-1476,1208.4)]
# Hand-selected canopy pockets; positive heights use the normal tree LOD.
const GROVE=[
	Vector3(-1492,15,1192),Vector3(-1478,13,1190),Vector3(-1471,17,1180),
	Vector3(-1460,14,1178),Vector3(-1447,18,1171),Vector3(-1433,13,1174),
	Vector3(-1447,15,1221),Vector3(-1475,16,1232),Vector3(-1486,13,1234),
	Vector3(-1497,12,1231),Vector3(-1456,17,1236),Vector3(-1436,16,1233),
	Vector3(-1421,12,1253),Vector3(-1400,17,1261),Vector3(-1383,16,1247),
	Vector3(-1370,15,1235),Vector3(-1361,14,1257),Vector3(-1357,18,1247),
	Vector3(-1340,16,1222),Vector3(-1328,15,1212),Vector3(-1313,13,1194),
	Vector3(-1436,13,1151),Vector3(-1424,16,1157),Vector3(-1410,14,1146),
]
var p

func _init(park):
	p=park

static func clear(q:Vector2)->bool:
	if q.distance_squared_to(ENTRY)<95.: return true
	for bed in BEDS:
		var t=(q-bed).rotated(.36)
		if t.length_squared()<13.: return true
	for arm in ARMS:
		for i in range(1,arm.size()):
			if Geometry2D.get_closest_point_to_segment(q,arm[i-1],arm[i]).distance_squared_to(q)<6.: return true
	return false

static func grove(rows):
	for item in GROVE:
		var q=Vector2(item.x,item.z)
		if clear(q): continue
		var free=true
		for row in rows:
			if q.distance_squared_to(Vector2(row[0],row[1]))<27.:
				free=false
				break
		if free: rows.append([q.x,q.y,item.y])

func path(a:Vector2,c:Vector2,width:float):
	var line=c-a
	var side=line.normalized().orthogonal()
	var angle=atan2(line.x,line.y)
	var center=a.lerp(c,.5)
	p.strip(center,angle,width,line.length()+.025,PINK,.103)
	for edge in [-1.,1.]:
		p.strip(center+side*(width*.5+.07)*edge,angle,.16,line.length()+.035,CURB,.117)

func bed(q:Vector2,i:int):
	# Long low islands between the three mapped walks. Keep the visible flowers
	# inside the rim and below knee height.
	var local=Vector2(3.65,1.36)
	var angle=-.36
	p.d.paved.append([q,local,-angle])
	for j in 20:
		var a=Vector2.RIGHT.rotated(j*TAU/20.)*local
		var c=Vector2.RIGHT.rotated((j+1)*TAU/20.)*local
		a=a.rotated(angle)
		c=c.rotated(angle)
		p.b.kind=Vector2(4,0)
		p.b.tint=EARTH
		p.b.tri(p.pt(q,.119),p.pt(q+a*.92,.117),p.pt(q+c*.92,.117))
		p.b.tint=CURB
		p.b.quad(p.pt(q+a*.92,.129),p.pt(q+a,.13),p.pt(q+c,.13),p.pt(q+c*.92,.129),Vector3.UP)
	for j in [-1,1]:
		p.instance("otradnoye_flowers",q+DIR*j*1.54,.36+PI*int(i%2),.12)
	# Small gold flowers among the lower varied ground cover in the panorama.
	for j in 9:
		var offset=Vector2((j-4)*.61,sin(i*1.9+j*2.071)*.57).rotated(angle)
		var base=p.pt(q+offset,.12)
		var top=base+Vector3.UP*(.21+.038*(j%3))
		Models.limb(p.b,base,top,.012,.008,Color("587448"))
		p.b.box(top,Vector3(.094,.064,.094),Color("dfa638") if j%3 else Color("e8c966"),j*.36)

func populate():
	# Flared paved approach and neutral expansion joints; no fictitious gate.
	p.strip(ENTRY,.36,13.2,10.8,Color("b5a098"),.102)
	for i in [-2,-1,2]:
		p.strip(ENTRY+DIR*i*1.36,.36,.035,10.64,Color("a59288"),.105)
	for arm in ARMS:
		for i in range(1,arm.size()): path(arm[i-1],arm[i],2.7 if arm==ARMS[1] else 2.38)
	for i in BEDS.size(): bed(BEDS[i],i)
	for q in [Vector2(-1507,1211.5),Vector2(-1484,1203),Vector2(-1465,1204)]:
		var foot=p.pt(q)
		Models.limb(p.b,foot,foot+Vector3.UP*4.98,.055,.035,METAL)
		p.b.box(foot+Vector3(.16,4.98,0),Vector3(.37,.074,.142),METAL)
		p.b.box(foot+Vector3(.16,4.94,0),Vector3(.28,.02,.105),Color("dddbc8"),0.,true)
		p.d.StreetSolids.put(p.entry.solids,q,.16)
	for row in [[Vector2(-1498,1224.5),-.35],[Vector2(-1470.5,1214.5),-.35],[Vector2(-1476,1190),PI-.35]]:
		p.instance("bench",row[0],row[1])
		p.instance("bin",row[0]+DIR*1.52,row[1])
