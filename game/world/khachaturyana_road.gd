extends RefCounted
# Two directed OSM carriageways around the 12к1 street view. Point order here,
# unlike vector-tile line order, is explicitly the right-hand travel direction.
const NORTH=[Vector2(-1293.7,1253.6),Vector2(-1330.3,1272.),Vector2(-1373.5,1287.4),
	Vector2(-1424.1,1302.8),Vector2(-1474.2,1316.4),Vector2(-1524.3,1330.),
	Vector2(-1548.,1336.3),Vector2(-1553.1,1337.7),Vector2(-1599.,1350.7),
	Vector2(-1647.1,1363.5),Vector2(-1695.3,1376.4),Vector2(-1743.5,1389.2),
	Vector2(-1791.6,1402.),Vector2(-1828.6,1412.),Vector2(-1865.7,1422.1),
	Vector2(-1885.4,1425.8),Vector2(-1933.,1431.5),Vector2(-1943.1,1433.5),
	Vector2(-1985.3,1445.1),Vector2(-2027.5,1456.7)]
const SOUTH=[Vector2(-2040.1,1494.3),Vector2(-1989.4,1479.6),Vector2(-1938.7,1465.),
	Vector2(-1921.6,1458.9),Vector2(-1882.4,1440.2),Vector2(-1864.3,1433.5),
	Vector2(-1801.6,1417.4),Vector2(-1738.8,1401.3),Vector2(-1676.,1385.2),
	Vector2(-1636.,1375.2),Vector2(-1596.,1365.1),Vector2(-1548.,1351.75),
	Vector2(-1493.9,1336.9),Vector2(-1439.8,1321.9),Vector2(-1405.,1311.5),
	Vector2(-1369.5,1300.1),Vector2(-1322.5,1282.7)]
const LANE=3.08
const WIDTH=LANE*3.+.24

static func direction_for(a:Vector2,b:Vector2,w:float)->int:
	if w!=9. or a.x< -2043. or a.x> -1290. or a.y<1250. or a.y>1497.: return 0
	for chain in [NORTH,SOUTH]:
		for i in range(1,chain.size()):
			var c:Vector2=chain[i-1]
			var d:Vector2=chain[i]
			if a.distance_squared_to(c)<.49 and b.distance_squared_to(d)<.49: return 1
			if a.distance_squared_to(d)<.49 and b.distance_squared_to(c)<.49: return -1
	return 0

static func get_z(chain:Array,x:float)->float:
	for i in range(1,chain.size()):
		var a:Vector2=chain[i-1]
		var b:Vector2=chain[i]
		if x>=minf(a.x,b.x) and x<=maxf(a.x,b.x):
			return lerpf(a.y,b.y,(x-a.x)/(b.x-a.x))
	return INF

static func median(b,region,id:Vector2i):
	if id.x< -7 or id.x> -6 or id.y!=5: return
	# Solid curb and raised paved top stop at pedestrian and junction openings.
	for v in [[-1803.,-1591.],[-1567.,-1363.]]:
		var x:float=v[0]
		while x<v[1]:
			var n=minf(x+4.,v[1])
			var a=Vector2(x,get_z(NORTH,x)+5.0)
			var c=Vector2(n,get_z(NORTH,n)+5.0)
			var d=Vector2(n,get_z(SOUTH,n)-5.0)
			var e=Vector2(x,get_z(SOUTH,x)-5.0)
			var mid=(a+c+d+e)*.25
			if Vector2i((mid/256.).floor())==id and d.y>c.y+.25 and e.y>a.y+.25:
				var top=[region.point(a,.285),region.point(c,.285),region.point(d,.285),region.point(e,.285)]
				b.kind=Vector2(10,0)
				b.tint=Color("92908a")
				b.quad(top[0],top[1],top[2],top[3],Vector3.UP)
				b.tint=Color("a7a5a0")
				for k in [0,2]:
					var l=k+1
					var p:Vector3=top[k]
					var q:Vector3=top[l]
					b.quad(p,q,q-Vector3.UP*.18,p-Vector3.UP*.18,Vector3(0,0,-1 if k==0 else 1))
			x=n
