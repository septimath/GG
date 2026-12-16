extends RefCounted
## П-46 at one OSM address, two different elevations documented by FKR.
const F=preload("res://world/street_frame.gd")
const CELL=Vector2i(-8,6)
const HEAD=[-1945.1,1521.9,-1948.1,1511.2]
const CENTER=Vector2(-2034.10,1541.83)
const SOUTH_VIEW=Vector2(-2016.88,1600.71)
const NORTH_VIEW=Vector2(-2009.18,1473.12)
const SOUTH_LOOK=Vector2(-2033.44,1546.50)
const NORTH_LOOK=Vector2(-2035.2,1536.6)
const WHITE=Color("dfddd4")
const OCHRE=Color("d89e69")
const ORANGE=Color("d09a63")
const CROWN=Color("aeb1a9")
const GLASS=Color("65737c")
const BASE=Color("807673")
const DOOR=Color("424b4c")
const ENTRY_POINTS=[
	Vector2(-1957.72,1508.46),Vector2(-1977.36,1513.52),Vector2(-1996.99,1519.15),
	Vector2(-2016.63,1524.21),Vector2(-2036.27,1529.27),Vector2(-2055.91,1534.89),
	Vector2(-2074.98,1539.95),Vector2(-2094.62,1545.57),Vector2(-2114.82,1551.19)
]
const NEUTRAL=11. # Standard pane shader; never use the P-44 blue variant here.

static func matches(p)->bool:
	return p[0]==44. and p[1]==0. and p[3].size()==1 and int(p[3][0])==4 and p[4].slice(0,4)==HEAD

static func facade(b,a:Vector3,d:Vector3,n:Vector3,ring:PackedVector2Array,base:float,h:float,tint:Color,far:bool,region):
	var midpoint:=(a+d)*.5
	var span:=a.distance_to(d)
	if Geometry2D.is_point_in_polygon(Vector2(midpoint.x,midpoint.z)+Vector2(n.x,n.z)*.16,ring): n=-n
	var f=F.new(b,Vector3(midpoint.x,base,midpoint.z),atan2(n.x,n.z))
	var lo:=a.y-base
	var step:=h/12.
	var warm:=OCHRE if tint.is_equal_approx(WHITE) else tint.lerp(OCHRE,.46)
	f.panel(0.,(h+lo)*.5,0.,span,h-lo,tint,26,4.,Vector2(maxf(1.,span/3.2),12.))
	f.panel(0.,(.78+lo)*.5,.019,span,.78-lo,BASE)
	f.box(0.,h-.12,.036,span,.16,.27,CROWN)
	if span<30.: return
	if n.z>0.: south(f,span,h,step,tint,warm,far)
	else: north(f,span,h,step,tint,warm,far,region)

static func north(f:F,width:float,h:float,floor_h:float,pale:Color,warm:Color,far:bool,region):
	var cores:Array[float]=[]
	for p:Vector2 in ENTRY_POINTS:
		cores.append((Vector3(p.x,f.origin.y,p.y)-f.origin).dot(f.right))
	cores.sort()
	# Orange stair piers at the documented entrance sections. Between them,
	# double recessed balconies occupy two-storey openings, not a glass grid.
	var last:=-width*.5
	for x in cores:
		var l:=maxf(-width*.5,x-2.61)
		var r:=minf(width*.5,x+2.61)
		var w:=r-l
		if l-last>1.3: courtyard_bays(f,last,l,h,floor_h,pale,warm,far)
		f.box((l+r)*.5,h*.5,.083,w,h,.195,warm)
		f.panel((l+r)*.5,h*.5+.38,.198,w-.065,h-1.02,warm,26,5.,Vector2(1.,12.))
		f.box((l+r)*.5,h-.125,.096,w+.10,.195,.412,warm.lightened(.07))
		var q:=f.at(x,0.,.94)
		var datum:float=region.altitude(Vector2(q.x,q.z))-f.origin.y
		f.panel(x,datum+1.17,.193,1.60,2.24,DOOR)
		f.panel(x-.27,datum+1.69,.205,.405,.605,GLASS,6)
		f.box(x,datum+2.46,.415,2.27,.143,.862,CROWN)
		if not far: f.box(x+.52,datum+1.03,.215,.066,.272,.088,Color("818f8d"))
		last=r
	if width*.5-last>1.3: courtyard_bays(f,last,width*.5,h,floor_h,pale,warm,far)

static func courtyard_bays(f:F,l:float,r:float,h:float,floor_h:float,pale:Color,warm:Color,far:bool):
	var width:=r-l
	var center:=(l+r)*.5
	var pocket:=minf(6.36,width*.463)
	var flank:=(width-pocket)*.5
	var y:=(h+floor_h)*.5
	var hh:=h-floor_h-.16
	for sign_ in [-1.,1.]:
		var side:float=sign_
		var q:=center+side*(pocket+flank)*.5
		f.box(q,h*.5,.345,flank,h,.71,pale)
		f.panel(q,y+.04,.708,flank-.09,hh,pale,26,NEUTRAL,Vector2(1.,11.))
		f.panel(q,1.88,.712,flank-.09,2.57,pale,26,NEUTRAL,Vector2(1.,1.))
	f.panel(center,y,.035,pocket,hh,warm,26,NEUTRAL,Vector2(2.,11.))
	for floor_id in range(1,12):
		if floor_id%3!=1 and floor_id!=11: continue
		var level:=floor_h*float(floor_id)
		f.box(center,level+.25,.463,pocket+.085,.54,.94,pale)
		for sign_ in [-1.,1.]:
			var side:float=sign_
			var q:=center+side*pocket*.25
			f.panel(q,level+1.038,.946,pocket*.495,.85,GLASS if floor_id%2==0 else warm,27,10.,Vector2(1.,1.))
			if not far:
				f.box(q,level+1.48,.933,pocket*.493,.065,.12,pale)
				f.box(q,level+1.06,.967,.055,.80,.15,pale)
		f.box(center,level+1.11,.51,.117,1.29,.835,pale)
	f.box(center,h-.16,.369,pocket+.13,.20,.758,CROWN)

static func south(f:F,width:float,h:float,floor_h:float,pale:Color,warm:Color,far:bool):
	# White full-width ledges run along the street face, with individual
	# glazed groups and two-tier open recesses. Retain their silhouette at LOD.
	f.panel(0.,floor_h*.59,.028,width,floor_h*.74,warm,26,NEUTRAL,Vector2(58.,1.))
	var sections:=36
	var segment:=width/sections
	for j in range(1,12):
		var base:=j*floor_h
		f.panel(0.,base+floor_h*.53,.026,width,floor_h*.905,ORANGE.lerp(warm,.62),26,NEUTRAL,Vector2(57.,1.))
		f.box(0.,base+.24,.455,width,.455,.932,pale)
		for i in sections:
			var x:=(i+.5-sections*.5)*segment
			# Only approximate the distribution of personal balcony glazing.
			# Groups stay stable across both near and far representations.
			var closed:=(i*7+floori(j/2.)*3)%10>2
			if closed:
				var color:=pale if (i*3+j*5)%11!=6 else pale.darkened(.31)
				f.panel(x,base+floor_h*.49,.924,segment-.10,floor_h*.68,color,27,NEUTRAL,Vector2(2.,1.))
			else:
				var barrier:=pale.lightened(.035)
				f.panel(x,base+.865,.926,segment-.11,.76,barrier,27,NEUTRAL,Vector2(2.,1.))
				if not far: f.box(x,base+1.21,.91,segment-.085,.069,.114,CROWN)
			if not far and i%2==0:
				f.box(x-segment*.5,base+floor_h*.54,.48,.095,floor_h*.85,.90,pale)
		if not far:
			for i in range(1,18):
				if (i*5+j*3)%9==2:
					f.box((i-9.)*width/18.,base+.66,.945,.59,.37,.254,Color("b4b5ad"))
	f.box(0.,h-.217,.467,width,.315,.957,CROWN)
