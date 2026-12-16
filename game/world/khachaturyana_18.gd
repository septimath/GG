extends RefCounted
## Адресный П30-3/12 после капремонта. Не распространять цвета на соседние дома.
const F=preload("res://world/street_frame.gd")
const HEAD=[-1007.9,965.4,-869.6,1043.1]
const CELL=Vector2i(-4,3)
const CENTER=Vector2(-935.2,999.2)
const VIEW=Vector2(-881.2,977.7)
const ENTRY_VIEW=Vector2(-986.55,952.4)
const WHITE=Color("dce0dc")
const BUFF=Color("d8ca9c")
const PLINTH=Color("333c3c")
const PORTAL=Color("b9ab88")
const STEEL=Color("b9bdba")
const DOOR=Color("343d3d")
const GLASS=Color("596969")
# Style 8 is intentionally reserved for P-44 blue infills in city.gdshader.
const NEUTRAL_WINDOW_STYLE:=11.
const ENTRIES=[
	Vector2(-880.08,1023.56),Vector2(-899.86,1012.44),Vector2(-922.07,999.93),
	Vector2(-945.89,986.55),Vector2(-967.79,974.23),Vector2(-991.06,961.14)
]

static func matches(p)->bool:
	return p[0]==44. and p[1]==0. and p[3].size()==1 and int(p[3][0])==4 and p[4].slice(0,4)==HEAD

static func facade(b,a:Vector3,d:Vector3,n:Vector3,ring:PackedVector2Array,base:float,h:float,tint:Color,far:bool,region,letters=null):
	var mid:=(a+d)*.5
	var w:=a.distance_to(d)
	if Geometry2D.is_point_in_polygon(Vector2(mid.x,mid.z)+Vector2(n.x,n.z)*.16,ring): n=-n
	var f=F.new(b,Vector3(mid.x,base,mid.z),atan2(n.x,n.z))
	var lo:=a.y-base
	var pitch:=h/12.
	var pale:=WHITE
	var buff:=BUFF
	# Preserve user façade overrides without bleaching the warm stair-core contrast.
	if not tint.is_equal_approx(WHITE):
		pale=tint
		buff=tint.lerp(BUFF,.43)
	f.panel(0.,(h+lo)*.5,0.,w,h-lo,pale,26,4.,Vector2(maxf(1,w/3.4),12.))
	f.panel(0.,(.67+lo)*.5,.025,w,.67-lo,PLINTH)
	f.box(0.,h-.14,.03,w,.18,.27,pale.lightened(.06))
	if w<20.: return
	var front:=n.z<-.68
	var centers:Array[float]=[]
	for p in ENTRIES:
		centers.append((Vector3(p.x,base,p.y)-f.origin).dot(f.right))
	centers.sort()
	var core_w:=7.24 if front else 5.95
	var rows_y:=(h+pitch)*.5-.25
	var rows_h:=h-pitch-.50
	var panel_left:=-w*.5
	for i in centers.size():
		var x:float=centers[i]
		if not front: x+=.86
		var s:=minf(core_w*.5,w*.5-absf(x)-.13)
		var r:=1.94
		var left:=x-s-r
		var right:=x+s+r
		if left>panel_left+.32:
			residential(f,panel_left,left,rows_y,rows_h,pitch,pale)
		# Broad yellow panel over the staircase and narrow glazed loggia
		# stacks set back into the two slots beside it. No mid/far color swap.
		f.box(x,h*.5,.183,s*2.,h,.48,buff)
		f.panel(x,rows_y,.446,s*2.-.10,rows_h,buff,26,5.,Vector2(1.,11.))
		f.panel(x,.5,.445,s*2.,.98,PLINTH)
		f.box(x,h-.10,.18,s*2.+.14,.23,.68,buff.lightened(.06))
		for side in [-1.,1.]:
			var bay:float=x+side*(s+r*.5)
			f.panel(bay,rows_y,.045,r,rows_h,buff,27,10.,Vector2(1.,11.))
			f.box(bay-side*r*.5,rows_y,.189,.115,rows_h,.316,buff)
			if not far:
				for j in 11:
					f.box(bay,pitch*(j+1.68),.082,r-.11,.084,.117,pale)
		panel_left=right
	if panel_left<w*.5-.32: residential(f,panel_left,w*.5,rows_y,rows_h,pitch,pale)
	if not front: return
	for j in ENTRIES.size():
		var point:Vector2=ENTRIES[j]
		var x:float=(Vector3(point.x,base,point.y)-f.origin).dot(f.right)
		var v:Vector3=f.at(x,0.,2.1)
		var floor:float=region.altitude(Vector2(v.x,v.z))
		var door_frame=F.new(b,f.at(x,floor-base,0.),f.yaw,letters if j==5 and not far else null)
		porch(door_frame,far,j==5)
		landing(door_frame,region)

static func landing(f:F,region):
	var edges:=[f.at(-3.09,0.,1.42),f.at(3.09,0.,1.42),f.at(3.09,0.,5.05),f.at(-3.09,0.,5.05)]
	var points:=PackedVector3Array()
	for v:Vector3 in edges: points.append(region.point(Vector2(v.x,v.z),.095))
	f.b.kind=Vector2(22,0)
	f.b.tint=Color("7e7a6d")
	f.b.quad(points[0],points[1],points[2],points[3],Vector3.UP)
	if f.b.paving!=null:
		var mid:Vector3=(points[0]+points[2])*.5
		f.b.paving.append([Vector2(mid.x,mid.z),Vector2(3.09,1.815),f.yaw])

static func residential(f:F,left:float,right:float,rows_y:float,rows_h:float,pitch:float,c:Color):
	var width:=right-left
	var x:=(left+right)*.5
	var cols:=maxi(1,roundi(width/2.85))
	f.panel(x,rows_y,.018,width,rows_h,c,26,NEUTRAL_WINDOW_STYLE,Vector2(cols,11.))
	f.panel(x,pitch*.56,.019,width,pitch*.68,c,26,NEUTRAL_WINDOW_STYLE,Vector2(cols,1.))

static func porch(f:F,far:bool,detailed:bool):
	const W:=5.65
	const D:=1.87
	f.box(0.,1.41,D*.47,W,2.82,D,PORTAL)
	f.panel(.02,1.18,D+.019,W-.46,1.67,PORTAL,26,4.,Vector2(12.,4.))
	f.panel(.02,2.17,D+.024,W-.50,.69,STEEL)
	f.panel(.02,2.17,D+.036,W-.64,.58,GLASS,6)
	f.box(-1.76,1.03,D+.057,1.17,2.09,.11,DOOR)
	f.box(0.,2.94,D*.53,W+.32,.37,D+.40,STEEL)
	f.panel(0.,2.94,D+.322,W+.32,.30,STEEL,26,4.,Vector2(52.,1.))
	f.box(0.,.041,D+.07,W,.082,.30,Color("868986"))
	var count:=5 if detailed else 3
	for j in count-1:
		f.panel((float(j+1)/count-.5)*(W-.48),2.17,D+.052,.057,.67,STEEL)
	if far: return
	if detailed:
		f.panel(-1.89,1.05,D+.116,.244,1.48,STEEL)
		f.panel(-1.89,1.05,D+.121,.131,1.29,GLASS,6)
		f.panel(-1.76,.12,D+.116,1.09,.195,STEEL)
		f.panel(-1.29,1.44,D+.119,.106,.232,Color("695b4c"))
		f.panel(-2.10,2.48,D+.11,.343,.149,Color("38617a"))
		f.word(-2.10,2.48,D+.123,"6",.109,.205,Color("dfe8e6"))
		for x in [-1.9,.12,1.92]:
			f.box(x,2.72,D-.11,.157,.092,.131,Color("c3b8a0"))
		for x in [-2.27,2.27]:
			f.box(x,1.42,D,.292,2.81,.205,PORTAL.lightened(.045))
	else:
		f.panel(-1.80,1.58,D+.119,.38,.57,GLASS,6)
