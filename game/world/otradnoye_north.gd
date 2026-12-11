extends RefCounted
# One cell batch; no separate render nodes per course, window or roof facet.
# See docs/small-north.md for dated observations and assumptions.
const Models=preload("res://art/models.gd")
const CHAPEL=Vector2(-930.2,799.45)
const WOOD=Color("824526")
const EAVES=Color("4f3028")
const ROOF=Color("573938")
const IRON=Color("303334")
const BRASS=Color("e1ae48")
const CREAM=Color("c9b693")
var b
var p
var yaw
var finish

# Preserve the original polygon, selection key and player finish. Only match
# compact, single-piece outlines containing one of the surveyed anchor points.
static func build(batch,cell,points,poly,region,key,edits):
	if poly[0]<=0 or poly[0]>6.5 or poly[3].size()!=1 or points.size()<4: return false
	if points[0].x< -980 or points[0].x> -910 or points[0].y<600 or points[0].y>815: return false
	var extent=Rect2(points[0],Vector2.ZERO)
	for point in points: extent=extent.expand(point)
	var span=extent.size
	var model
	if span.x>12 and span.x<16 and span.y>10 and span.y<14 and Geometry2D.is_point_in_polygon(CHAPEL,points):
		model=new()
		model.b=batch
		model.p=region.point(CHAPEL)
		model.yaw=-.49
		model.finish=Color(edits[key]) if edits.has(key) else WOOD
		model.chapel()
		model.apron(region)
	else: return false
	cell.walls.append([[points],key,model.finish,poly[0]])
	return true

func at(x,y,z):
	return p+Vector3(x,y,z).rotated(Vector3.UP,yaw)

func box(x,y,z,w,h,depth,color,lit=false):
	b.box(at(x,y,z),Vector3(w,h,depth),color,yaw,lit)

func rod(a,c,radius,color):
	Models.limb(b,a,c,radius,radius,color)

func face(a,c,d,e,col):
	b.kind=Vector2(4,0)
	b.tint=col
	b.quad(a,c,d,e,(e-a).cross(c-a).normalized())

func chapel():
	# One nave, a projecting narthex and the west bay under the tent roof.
	box(0,.02,0,12.32,.68,7.08,Color("794a40"))
	box(0,2.08,-.21,12.27,3.82,6.58,finish.darkened(.20))
	for i in 22:
		var y=.365+i*.169
		box(0,y,-.21,12.31,.155,6.64,finish.lightened((i*7%5)*.013))
	for side in [-1,1]:
		var x=6.17*side
		box(x,2.13,-.25,.09,2.05,1.08,EAVES)
		box(x+.047*side,2.13,-.25,.034,1.9,.92,Color("354551"))
		for j in 5:
			box(x+.077*side,2.13,-.25+(j-2)*.205,.043,1.96,.035,IRON)
		for j in [-1,1]:
			rod(at(x+.1*side,1.2,-.25-j*.43),at(x+.1*side,3.07,-.25+j*.43),.023,IRON)
			box(x*.993,2.06,-.21+j*3.29,.175,4.01,.17,EAVES)
		# Hipped roof over the main rectangular building, with deep gutters.
		var z=-.2+3.74*side
		face(at(-6.54,4.,z),at(6.54,4.,z),at(2.91,5.82,-.2),at(-2.91,5.82,-.2),ROOF)
		b.tri(at(side*6.54,4.,-3.94),at(side*6.54,4.,3.54),at(side*2.91,5.82,-.2))
		box(0,3.96,z,13.09,.17,.14,EAVES)
		box(side*6.52,3.96,-.2,.15,.17,7.6,EAVES)
		rod(at(x,.23,3.16),at(x,3.98,3.16),.064,EAVES)

	var cx=1.1
	# The wide broken-pitch front gables sit behind the three small canopies.
	gable(cx,3.57,0.,[[-3.98,4.04],[-1.18,5.46],[0.,6.93],[1.18,5.46],[3.98,4.04]],3.91)
	gable(cx,4.18,2.69,[[-3.18,3.01],[-.88,4.38],[0.,5.9],[.88,4.38],[3.18,3.01]],2.81)
	box(cx,1.49,3.37,5.87,3.03,1.15,finish)
	for i in 16:
		box(cx,.37+.17*i,3.952,5.86,.014,.014,EAVES)
	box(cx,1.34,3.99,1.27,2.48,.095,IRON)
	box(cx,1.34,4.05,1.07,2.34,.056,Color("3b2922"))
	box(cx+.39,1.22,4.115,.056,.27,.072,BRASS)
	box(cx,.117,4.19,1.62,.22,.46,Color("b7a08d"))
	gable(cx,4.65,3.86,[[-.94,2.62],[0.,4.31],[.94,2.62]],2.53)
	for s in [-1,1]:
		var x=cx+s*1.79
		gable(x,4.61,3.88,[[-.94,2.59],[0.,3.45],[.94,2.59]],2.54)
		box(x,1.69,4.0,1.55,1.49,.141,Color("784125"))
		box(x,1.69,4.08,1.43,1.29,.04,Color("d0a361"))
		for j in 2:
			for k in 2:
				var sheet=x+(k-.5)*.63
				var h=1.4+j*.56
				box(sheet,h,4.109,.53,.47,.016,CREAM)
				for n in 3: box(sheet,h+.12-n*.091,4.123,.37,.019,.012,Color("978776"))
		box(cx+.73*s,2.71,4.103,.16,.31,.19,IRON)
		box(cx+.73*s,2.73,4.21,.1,.19,.043,CREAM,true)
		rod(at(cx+s*2.88,.32,4.03),at(cx+s*2.88,3.1,4.03),.049,EAVES)
	tower()

func gable(cx,z,back,profile,floor_y):
	for j in range(1,profile.size()):
		var l=profile[j-1]
		var r=profile[j]
		var a=at(cx+l[0],l[1],z)
		var c=at(cx+r[0],r[1],z)
		face(a,c,at(cx+r[0],r[1],back),at(cx+l[0],l[1],back),ROOF)
		face(at(cx+l[0],floor_y,z-.18),at(cx+r[0],floor_y,z-.18),at(cx+r[0],r[1],z-.18),at(cx+l[0],l[1],z-.18),finish)
		rod(a,c,.092,EAVES)
		rod(a-Vector3.UP*.13,c-Vector3.UP*.13,.039,ROOF)

func tower():
	var center=at(-2.41,0,-.26)
	var up=Vector3.UP
	var crown=Color("44413d")
	var courses=[[4.95,2.61,ROOF],[8.12,.67,EAVES],[8.19,.72,BRASS],[8.24,.664,EAVES],[8.84,.664,EAVES],[8.89,.72,BRASS],[8.98,.64,crown],[9.22,.79,crown],[9.55,.84,crown],[9.85,.77,crown],[10.09,.61,crown],[10.34,.32,crown],[10.62,.12,crown],[10.84,.06,crown]]
	for j in range(1,courses.size()):
		var l=courses[j-1]
		var r=courses[j]
		var sides=8 if j<=6 else 20
		for i in sides:
			var a=Vector3.RIGHT.rotated(up,TAU*i/sides+yaw)
			var c=Vector3.RIGHT.rotated(up,TAU*(i+1)/sides+yaw)
			var lo=center+up*l[0]
			var hi=center+up*r[0]
			var col=l[2]
			if j>6: col=col.lightened(.033*((i+j)%3))
			face(lo+a*l[1],lo+c*l[1],hi+c*r[1],hi+a*r[1],col)
			if j==1: rod(lo+a*l[1],hi+a*r[1],.031,BRASS)
			if j==4: rod(lo+a*l[1],hi+a*r[1],.026,ROOF)
			if j>6 and j<12:
				b.tint=col.lightened(.087)
				b.tri(lo+a*l[1],lo+c*l[1],lo+(a+c).normalized()*(l[1]+.043)-up*.088)
	var x=Vector3.RIGHT.rotated(up,yaw)
	Models.limb(b,center+up*10.78,center+up*10.98,.13,.095,BRASS)
	rod(center+up*10.91,center+up*12.42,.042,BRASS)
	for arm in [[12.28,.21,0.],[12.03,.45,0.],[11.35,.24,.105]]:
		var q=center+up*arm[0]
		var dir=x*arm[1]-up*arm[2]
		rod(q-dir,q+dir,.04,BRASS)

# The paved approach ends where the original footway begins. A pair of
# short, open-ended green railings leaves the front door and paths clear.
func apron(region):
	for ix in 7:
		for iz in 2:
			var corners=[]
			for corner in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
				var here=at(-7.+(ix+corner.x)*2.,0.,3.22+(iz+corner.y)*2.08)
				corners.append(region.point(Vector2(here.x,here.z),.064))
			b.tint=Color("ab9c8d")
			b.kind=Vector2(10,0)
			b.quad(corners[0],corners[1],corners[2],corners[3],Vector3.UP)
	var rail=Color("26523f")
	for side in [-1,1]:
		var start=1.1+side*3.09
		var width=6.7-side*start
		var count=ceili(width/.182)
		for i in range(count+1):
			var x=start+side*width*i/count
			var h=2.35 if i%8==0 or i==count else 2.17
			var r=.076 if h>2.2 else .033
			box(x,.89,3.82,r,h+.29,r,rail)
			b.tint=Color("b6b8aa")
			b.kind=Vector2(4,0)
			b.tri(at(x-.055,h-.15,3.82),at(x+.055,h-.15,3.82),at(x,h+.037,3.82))
		for h in [.28,1.91]:
			box(start+side*width*.5,h,3.82,width,.057,.052,rail)
