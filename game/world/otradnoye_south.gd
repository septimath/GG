extends RefCounted
## СК «Отрадное», Хачатуряна 10с1. In the published OSM tile the two-storey
## foyer and the tall clear-span sports hall share one low rectangular shell.
const District=preload("res://world/district.gd")
const CENTER=Vector2(-1607.85,1451.43)
const ENTRY=Vector2(-1615.9,1423.1)
const PANEL=Color("c2c9ca")
const SLATE=Color("48535e")
const FRAME=Color("dae0df")
const STEEL=Color("83919d")
const DARK=Color("263445")
const LIGHT=Color("fff5d9")
var b
var o:Vector3
var yaw:float
var w:float
var depth:float
var body:Color

static func clearance(p:Vector2)->bool:
	# The scatter generator planted one tree across the entrance walk.
	if p.distance_squared_to(ENTRY)>35.*35.: return false
	var local=(p-ENTRY).rotated(.275)
	return absf(local.x)<5. and local.y> -33. and local.y<1.

static func matches(pts:PackedVector2Array, h:float)->bool:
	if h<5. or h>17. or pts.size()!=4 or pts[0].distance_squared_to(CENTER)>41.*41.: return false
	for corner in [Vector2(-1578.5,1473.7), Vector2(-1594.6,1417.1), Vector2(-1637.2,1429.1), Vector2(-1621.1,1485.8)]:
		var near=false
		for p in pts:
			if p.distance_squared_to(corner)<2.25: near=true
		if not near: return false
	return true

static func build(batch,entry,pts,poly,key,region,edits)->bool:
	if not matches(pts,poly[0]) or poly[3].size()!=1 or poly[1]!=0: return false
	var model=new()
	model.b=batch
	model.body=Color(edits[key]) if edits.has(key) else PANEL
	var front=[]
	for p in pts:
		if p.y<1433.: front.append(p)
	if front.size()!=2: return false
	if front[0].x>front[1].x: front.reverse()
	var dir:Vector2=front[1]-front[0]
	var mid:Vector2=(front[0]+front[1])*.5
	model.w=dir.length()*.5
	model.depth=mid.distance_to(CENTER)*2.
	model.o=region.point(mid,.21)
	model.yaw=-dir.angle()
	model.hall()
	model.lobby(entry.node)
	model.approach(region)
	# Keep the sole original obstacle and paint key, not separate obstacles for
	# the roof lanterns, canopy fins, steps and signage.
	entry.walls.append([[pts],key,model.body,poly[0]])
	return true

func at(x:float,y:float,z:float)->Vector3:
	return o+Vector3(x,y,z).rotated(Vector3.UP,yaw)

func block(x,y,z,sx,sy,sz,col,lit=false):
	b.box(at(x,y,z),Vector3(sx,sy,sz),col,yaw,lit)

# Glazing sits behind its projecting metal surround. Window grids share the
# city's existing glass shader; the ground floor is not a generic apartment.
func window(x,y,z,width,height,panes,side=0):
	var center=at(x,y,z)
	var turn=yaw+(PI if side==0 else side*PI*.5)
	var dx=Vector3.RIGHT.rotated(Vector3.UP,turn)
	var out=Vector3.BACK.rotated(Vector3.UP,turn)
	var up=Vector3.UP*height*.5
	b.box(center+out*.047,Vector3(width+.25,height+.25,.135),SLATE,turn)
	var a=center-dx*width*.5+out*.15
	var d=center+dx*width*.5+out*.15
	b.tint=Color("587a8e")
	b.kind=Vector2(9,0)
	b.quad(a-up,d-up,d+up,a+up,out,Vector2.ZERO,Vector2(panes,1))
	for sign_ in [-1,1]:
		b.box(center+sign_*up+out*.20,Vector3(width+.24,.11,.24),FRAME,turn)
	for n in panes+1:
		b.box(a.lerp(d,n/float(panes))+out*.035,Vector3(.083,height+.06,.12),FRAME,turn)

func hall():
	var z0=17.
	var span=depth-z0
	# The rear hall is nearly twice the foyer height. The parapet overhang
	# casts a shadow above the recessed vertical bays, unlike the old flat cube.
	block(0,5.58,z0+span*.5,2*w-.8,13.34,span,body)
	block(0,.24,depth*.5,2*w+.05,1.48,depth+.06,SLATE)
	block(0,11.38,z0+span*.5,2*w+.26,1.83,span+.36,body.darkened(.065))
	block(0,12.32,z0+span*.5,2*w+.48,.10,span+.56,SLATE)
	block(0,12.40,z0+span*.5,2*w-.19,.095,span-.11,STEEL)
	for side in [-1,1]:
		var x=side*(w-.40)
		for n in 14:
			var z=z0+span*(n+.5)/14.
			window(x,6.32,z,1.28,7.22,1,side)
			block(x+side*.18,5.45,z,.085,.12,1.3,FRAME)
			block(x+side*.18,3.77,z,.085,.11,1.3,FRAME)
			block(x+side*.07,5.71,z+1.39,.18,9.55,.11,STEEL)
		var dz=depth-10.2
		block(x+side*.08,1.15,dz,.17,2.3,1.70,DARK)
		block(x+side*.18,1.1,dz,.08,2.11,1.5,STEEL)
		block(x+side*.38,2.39,dz,1.05,.11,2.15,SLATE)
	for i in range(-7,8):
		block(i*2.78,5.91,depth+.037,.095,9.8,.115,STEEL)
		block(i*2.78,12.48,z0+span*.5,.076,.071,span-.4,FRAME)
	for j in [3.23,6.5,9.8]:
		block(0,j,depth+.015,2*w-.86,.045,.049,SLATE)

func lobby(parent):
	block(0,3.0,8.53,w*2,8.52,17.06,body.lightened(.05))
	block(0,7.29,8.5,w*2+.18,.11,17.3,SLATE)
	window(0,5.13,0,26.1,1.42,17)
	for side in [-1,1]:
		window(side*16.1,5.13,0,1.,1.41,1)
		window(side*17.35,2.15,0,4.1,.72,3)
		window(side*8.65,1.92,0,9.,1.38,6)
		window(side*w,2.15,7.5,4.2,.73,3,side)
		window(side*w,5.13,7.,6.65,1.44,4,side)
		window(side*w,5.13,14.6,1.26,1.44,1,side)
		var x=side*8.87
		block(x,8.49,10.45,12.1,2.66,10.85,body)
		window(x,7.94,5.025,9.55,1.14,7)
		window(x+side*6.05,7.94,10.25,7.6,1.14,5,side)
		block(x,9.84,10.45,12.32,.13,11.06,SLATE)
		block(x,9.93,10.45,11.87,.05,10.7,STEEL)
		for j in [3.7,10.8,14.4,20.7]:
			block(side*j,3.61,-.035,.067,7.18,.08,STEEL)
	# White-framed vestibule, deep canopy with spaced outer blades and
	# recessed light bars; the low doors are modelled independently of glass UVs.
	block(0,1.33,-.2,4.61,2.76,.48,DARK)
	window(0,1.39,-.47,4.25,2.51,4)
	for side in [-1,1]:
		block(side*.18,1.15,-.775,.06,.61,.085,FRAME)
		block(side*.54,1.35,-.687,.23,.21,.034,Color("f3be28"))
		block(side*4.67,1.52,-2.88,.25,3.06,.26,SLATE)
		for j in 5:
			block(side*(3.43+j*.48),1.49,-3.,.12,3.01,.48,STEEL)
		block(side*2.4,2.96,-2,2.,.08,.22,LIGHT,true)
	block(0,3.44,-1.86,11.4,1.,3.9,SLATE)
	for n in range(-17,18):
		block(n*.325,3.47,-3.88,.093,1.09,.20,STEEL)
	block(0,4.03,-1.87,11.56,.12,4.21,FRAME)
	block(0,3.49,-4.01,6.95,.91,.14,DARK)
	District.sign_text(parent,at(0,3.5,-4.105),yaw+PI,"ОТРАДНОЕ",.55,LIGHT,112)
	for i in 3:
		block(0,-.065-i*.105,-2.12-i*.46,6.2,.19,4.22+i*.4,STEEL)
		block(0,.034-i*.105,-4.18-i*.66,6.15,.026,.12,Color("e6bb46"))

func approach(region):
	# Let the pavement follow DEM instead of embedding a long flat slab in it.
	b.kind=Vector2(10,0)
	b.tint=Color("aaa8a1")
	for i in 10:
		var points=[]
		for c in [Vector2(-1,0),Vector2(1,0),Vector2(1,1),Vector2(-1,1)]:
			var p=at(c.x*1.88,0,-4.4-(i+c.y)*2.9)
			points.append(region.point(Vector2(p.x,p.z),.045))
		b.quad(points[0],points[1],points[2],points[3],Vector3.UP)
