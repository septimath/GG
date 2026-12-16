extends RefCounted
## Сигнальный проезд 5: uniquely replace the mapped main shell, never adjacent blocks.
const F=preload("res://world/street_frame.gd")
const CELL=Vector2i(-11,9)
const HEAD=[-2666.1,2347.2,-2669.8,2364.9]
const NORTH_EDGE=9
const PORTAL_EDGE=7
const SIDE_BAYS=[8,10]
const VIEW=Vector2(-2641.24,2268.54)
const LOOK=Vector2(-2642.8,2284.)
const SIDE_VIEW=Vector2(-2608.8,2312.3)
const SIDE_LOOK=Vector2(-2634.6,2324.0)
const CREAM=Color("c9bcaa")
const WOOD=Color("645246")
const DARK=Color("45423f")
const GRAPHITE=Color("293335")
const GLASS=Color("506367")
const RED=Color("9d4c4a")
const YELLOW=Color("c9a349")
const BLUE=Color("2e6e9d")

static func matches(p)->bool:
	return p[0]==15. and p[1]==0. and p[3].size()==1 and int(p[3][0])==12 and p[4].slice(0,4)==HEAD

static func apply(b,entry:Dictionary,polys:Array,region,edits:Dictionary,distant:bool)->Array:
	var matches_here:=polys.filter(matches)
	if matches_here.size()!=1: return polys
	var body=matches_here[0]
	var ring:=PackedVector2Array()
	for i in range(0,body[4].size(),2):
		ring.append(Vector2(body[4][i],body[4][i+1]))
	var y:float=region.altitude(Vector2(-2646.73,2322.61))
	var key:="-2666.1,2347.2"
	var paint:=Color(edits.get(key,CREAM))
	for i in ring.size():
		var a:=ring[i]
		var d:=ring[(i+1)%ring.size()]
		var m:=(a+d)*.5
		var axis:=a.direction_to(d)
		var out:=Vector2(axis.y,-axis.x)
		if Geometry2D.is_point_in_polygon(m+out*.18,ring): out=-out
		var f=F.new(b,Vector3(m.x,y,m.y),atan2(out.x,out.y))
		var bottom:float=minf(region.altitude(a),region.altitude(d))-y-.4
		var w:=a.distance_to(d)
		if i==NORTH_EDGE:
			north(f,w,bottom,distant)
		else:
			facade(f,w,bottom,paint,i,distant)
		if i==PORTAL_EDGE: glazed_portal(f,w,region,distant)
	b.kind=Vector2(4,0)
	b.tint=Color("57595a")
	for j in range(0,body[5].size(),3):
		var a:=ring[int(body[5][j])]
		var d:=ring[int(body[5][j+1])]
		var c:=ring[int(body[5][j+2])]
		b.tri(Vector3(a.x,y+15.,a.y),Vector3(c.x,y+15.,c.y),Vector3(d.x,y+15.,d.y))
	entry.walls.append([[ring],key,paint,15.])
	if not distant: fence(entry.get("detail",b),region)
	return polys.filter(func(p):return p!=body)

static func cladding(f,x:float,y:float,z:float,w:float,h:float,color:Color,distant:bool):
	f.panel(x,y,z,w,h,color)
	if distant: return
	# Shallow horizontal joints with staggered lengths; material color stays the same in both LODs.
	var rows:=maxi(1,roundi(h/.34))
	for j in range(1,rows):
		var row_y:=y+h*(float(j)/rows-.5)
		f.panel(x,row_y,z+.009,w,.018,color.darkened(.135 if j%3==1 else .105))

static func window(f,x:float,y:float,z:float,w:float,h:float,i:int,distant:bool):
	f.panel(x,y,z,w+.12,h+.14,GRAPHITE)
	f.panel(x,y,z+.013,w-.07,h-.12,GLASS.lightened(float(i%4)*.036),6)
	if distant: return
	f.box(x,y+h*.21,z+.023,w-.03,.071,.055,GRAPHITE)
	f.box(x,y-h*.51,z+.037,w+.11,.065,.11,GRAPHITE)

static func facade(f,w:float,bottom:float,paint:Color,edge:int,distant:bool):
	var documented_wing:=edge in [3,5,6,8,10]
	var base_color:=paint if documented_wing else paint.lerp(WOOD,.20)
	var wainscot:=WOOD if documented_wing else DARK
	cladding(f,0,(15.+bottom)*.5,0,w,15.-bottom,base_color,distant)
	f.panel(0,(.42+bottom)*.5,.007,w,.42-bottom,DARK)
	f.box(0,14.96,.02,w,.10,.115,GRAPHITE)
	if w<7.: return
	var groups:=maxi(1,roundi(w/6.6))
	var core:=-w*.23
	for k in groups:
		var step:=w/groups
		var x:=step*(k+.5-groups*.5)
		if edge in SIDE_BAYS and absf(x-core)<2.75: continue
		var count:=3 if (k%3==0 and step>5.6) else 2
		var pair:=minf(step*.90,4.55 if count==3 else 3.37)
		for row in 4:
			var y:=1.72+row*3.68
			cladding(f,x,y,.018,pair,2.47,wainscot,distant)
			for j in count:
				var t:=float(j+1)/(count+1)-.5
				window(f,x+t*pair*1.16,y,.041,1.01,1.99,k+row+j,distant)
	if edge in SIDE_BAYS:
		f.box(core,14.96,.06,3.63,1.20,.18,DARK)
		cladding(f,core,7.86,.13,3.63,15.20,DARK,distant)
		for j in 3:
			var yy:=5.26+j*3.61
			for side in [-1.,1.]:
				f.panel(core+side*.80,yy-.58,.146,.43,2.76,RED)
				window(f,core+side*.80,yy+.18,.162,.51,1.40,j,distant)

static func north(f,w:float,bottom:float,distant:bool):
	cladding(f,0,(15.+bottom)*.5,0,w,15.-bottom,WOOD,distant)
	cladding(f,-w*.405,7.55,.012,w*.19,14.88,CREAM,distant)
	f.box(0,14.97,.028,w,.11,.12,GRAPHITE)
	for row in 4:
		var y:=1.82+row*3.66
		for i in 2:
			var x:float=[-6.6,1.65][i]
			f.panel(x,y+(1.58 if i==0 else -1.60),.023,1.32,1.25,RED)
			window(f,x,y,.039,1.08,2.12,row+i,distant)
	visor(f,-6.52,3.26,3.32,distant)
	# The lower north-west return is visible from the street but not independently
	# mapped in the base polygon. Keep its shallow three-dimensional return;
	# no extra collision footprint inferred behind the camera-facing elevation.
	var x:=8.1
	f.box(x,2.63,.30,6.35,5.27,.73,WOOD)
	f.box(x+3.76,2.31,.30,2.52,4.62,.72,WOOD)
	cladding(f,x,2.63,.679,6.28,5.18,WOOD,distant)
	cladding(f,x+3.76,2.31,.674,2.44,4.52,WOOD,distant)
	for j in 2:
		var y:=2.49+j*1.37
		f.panel(x-.88,y,.70,1.51,1.21,WOOD.darkened(.22))
		f.panel(x-.88,y,.716,1.37,1.08,DARK)
		if not distant:
			for k in 11: f.panel(x-.88+(k-5)*.108,y,.727,.028,1.00,WOOD.lightened(.08))
	f.panel(x+2.12,1.75,.709,1.29,2.35,YELLOW)
	window(f,x+2.12,1.78,.725,.96,1.98,1,distant)
	if not distant:
		for j in 3: f.box(x+2.12,.054*(j+1),.95-j*.10,1.42,.108*(j+1),.25,DARK)
		f.bar(x+2.83,.86,x+2.83,1.04,.91,.044,Color("a7aba5"))

static func glazed_portal(f,w:float,region,distant:bool):
	var width:=minf(7.82,w-.3)
	if width<3.: return
	f.box(0,1.90,.33,width,3.80,.66,WOOD)
	f.box(0,3.39,.80,width+.53,.85,1.60,WOOD)
	cladding(f,0,3.39,1.611,width+.52,.82,WOOD,distant)
	f.box(0,3.82,.82,width+.57,.093,1.66,GRAPHITE)
	f.panel(0,1.58,.684,width-.32,2.72,GRAPHITE)
	for j in 5:
		window(f,(j-2)*width/5.,1.58,.701,width/5.-.06,2.54,j,distant)
	f.box(0,.14,.90,width,.27,.65,DARK)
	if distant: return
	var metal:=Color("aeb4b3")
	for side in [-1.,1.]:
		for z in [.99,1.39,1.77]:
			f.box(side*(width*.48),.63,z,.042,.91,.043,metal)
		f.tube(Vector3(side*(width*.48),1.09,.97),Vector3(side*(width*.48),.91,1.85),.020,metal)
	for j in 3:
		f.box(0,.047*(j+1),1.64-.21*j,width-.16,.094*(j+1),.24,DARK)
	var paved:=[]
	for pt in [Vector2(-width*.54,.28),Vector2(width*.54,.28),Vector2(width*.54,4.20),Vector2(-width*.54,4.20)]:
		var q:Vector3=f.at(pt.x,0.,pt.y)
		paved.append(region.point(Vector2(q.x,q.z),.06))
	f.b.kind=Vector2(10,0)
	f.b.tint=Color("a39e91")
	f.b.quad(paved[0],paved[1],paved[2],paved[3],Vector3.UP,Vector2.ZERO,Vector2(width,4.20))

static func visor(f,x:float,y:float,w:float,distant:bool):
	f.box(x,y,1.00,w,.091,1.99,Color("677d79"))
	if distant: return
	for j in 4:
		var q:=x+w*(j/3.-.5)
		f.box(q,y-.048,1.02,.067,.131,2.06,DARK)
		f.tube(Vector3(q,y+.48,.035),Vector3(q,y+.028,1.73),.018,DARK)

static func fence(b,region):
	# North-facing stretch only, ending before the adjacent access gap.
	var a:=Vector2(-2649.35,2272.85)
	var d:=Vector2(-2622.60,2278.64)
	var distance:=a.distance_to(d)
	var parts:=roundi(distance/2.65)
	var axis:=(d-a).normalized()
	var yaw:=atan2(-axis.y,axis.x)
	for j in parts+1:
		var p:=a.lerp(d,float(j)/parts)
		b.box(region.point(p,.94),Vector3(.072,1.88,.075),BLUE,yaw)
		if j==parts: break
		for row in [.20,1.62]:
			b.box(region.point(p+axis*distance*.5/parts,row),Vector3(distance/parts,.035,.045),BLUE,yaw)
		for k in range(1,13):
			var q:=p+axis*(float(k)/13.)*distance/parts
			b.box(region.point(q,.94),Vector3(.022,1.58,.032),BLUE,yaw)
