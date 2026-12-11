extends RefCounted
const Batch=preload("res://world/batch.gd")
const Models=preload("res://art/models.gd")
const INOX=Color("a8adb2")
const CERAMIC=Color("dad9d4")
const FRAME=Color("222c33")
const LIGHT=Color("fff6df")
const RED=Color("ee1c33")
# Entrance threshold, outward yaw, tunnel length and clear exterior width.
# The coordinates of six existing OSM pavilions also identify their old shells.
const PORTALS=[
	[-913.4,625.7,2.615,12.,4.7],[-870.6,643.4,2.605,12.,4.5],
	[-1039.1,838.8,-.49,17.,6.9],[-1015.,796.2,2.63,15.,6.5],
	[-991.9,864.6,-.49,13.5,4.6],[-972.1,829.,2.62,12.,4.6],
	[-964.,625.,1.045,9.,4.5],[-872.6,671.9,-2.07,9.,4.5]
]

static func shell(pts,h):
	if h<3 or h>6 or pts[0].x < -1060 or pts[0].x > -850 or pts[0].y<600 or pts[0].y>885: return false
	for i in 6:
		var r=PORTALS[i]
		if Geometry2D.is_point_in_polygon(Vector2(r[0],r[1])-Vector2(sin(r[2]),cos(r[2]))*4.,pts): return true
	return false

static func entrance(row):
	for i in PORTALS.size():
		var r=PORTALS[i]
		if absf(row[0]-r[0])<1. and absf(row[1]-r[1])<1.: return i
	return -1

static func place(d,b,groups,entry,index):
	var r=PORTALS[index]
	var yaw=r[2]
	var q=Vector2(r[0],r[1])
	var p=d.region.point(q,.11)
	var front=Vector2(sin(yaw),cos(yaw))
	var right=Vector2(front.y,-front.x)
	var w=r[4]*.5
	var ring=PackedVector2Array([q-right*w,q+right*w,q+right*w-front*r[3],q-right*w-front*r[3]])
	entry.walls.append([[ring],"metro-"+str(index),CERAMIC,4.])
	var key="metro_"+str(index)
	if not d.props.has(key): d.props[key]=model(d.mat,w,r[3])
	d.add(groups,key,p,yaw)
	d.sign_text(entry.node,d.at(p,yaw,0,3.14,.17),yaw,"МОСКОВСКИЙ МЕТРОПОЛИТЕН",.112,FRAME,50)
	d.sign_text(entry.node,d.at(p,yaw,0,2.86,.17),yaw,"ОТРАДНОЕ",.265,FRAME,95)
	d.paving(b,q+front*1.5,yaw,Vector2(r[4]+2.,4.),Color("ada9a2"),.113)
	d.paving(b,q+front*.85,yaw,Vector2(r[4]-.76,.54),Color("e4b33c"),.128,4)
	for s in [-1,1]:
		var side=q+right*s*(w+.53)
		d.add(groups,"bin",d.region.point(side,.12),yaw)

static func model(mat,w,depth):
	var b=Batch.new()
	var mid=-depth*.5
	var dark=Color("10161e")
	# Recessed entrance. The back wall hides the above-ground DEM behind the doors.
	b.box(Vector3(0,1.52,-2.9),Vector3(2*w,3.8,.18),dark)
	b.box(Vector3(0,.04,-1.25),Vector3(2*w,.12,3.1),FRAME)
	b.box(Vector3(0,1.55,-depth+.1),Vector3(w*2,4.,.22),FRAME)
	b.box(Vector3(0,3.68,mid+.6),Vector3(2*w+1.1,.42,depth+1.65),CERAMIC)
	b.box(Vector3(0,3.91,mid+.6),Vector3(2*w+1.16,.07,depth+1.72),INOX)
	b.box(Vector3(0,3.01,0),Vector3(w*2-.54,.69,.22),CERAMIC)
	b.box(Vector3(0,2.6,.06),Vector3(w*2-.48,.11,.22),FRAME)
	for s in [-1,1]:
		var x=s*(w-.14)
		b.box(Vector3(x,.18,mid),Vector3(.39,1.21,depth+.14),Color("77797a"))
		b.box(Vector3(x,2.07,mid),Vector3(.16,2.8,depth),FRAME)
		b.box(Vector3(x,2.1,0),Vector3(.34,2.75,.28),INOX)
		b.box(Vector3(x,2.1,.15),Vector3(.22,2.6,.03),CERAMIC)
		var n=ceili(depth/1.45)
		for j in n:
			var z=-depth*(j+.5)/n
			b.tint=Color("557185")
			b.kind=Vector2(9,0)
			var a=Vector3(s*(w-.03),.82,z-depth*.47/n)
			var v=Vector3.BACK*depth*.94/n
			var u=Vector3.UP*2.52
			b.quad(a,a+v,a+u+v,a+u,Vector3.RIGHT*s,Vector2(j,0),Vector2(j+1,1.78))
		b.box(Vector3(s*.98,3.45,-.66),Vector3(.09,.05,3.64),LIGHT,0,true)
		b.box(Vector3(s*(w-.55),1.04,-1.36),Vector3(.064,.055,2.8),INOX)
		b.box(Vector3(s*(w-.55),.56,-.12),Vector3(.06,.96,.06),INOX)
	var count=roundi((w*2-.7)/1.05)
	var span=(2*w-.64)/count
	for i in count:
		var x=-w+.32+(i+.5)*span
		b.box(Vector3(x,1.34,-.22),Vector3(span-.028,2.49,.05),Color("19232a"))
		b.box(Vector3(x-span*.5,1.33,-.16),Vector3(.044,2.54,.14),INOX)
		b.box(Vector3(x,.19,-.15),Vector3(span,.13,.065),INOX)
		b.box(Vector3(x,1.08,-.11),Vector3(span,.046,.08),INOX)
		b.box(Vector3(x+.32,1.12,-.06),Vector3(.04,.43,.06),CERAMIC)
		b.box(Vector3(x,1.56,-.175),Vector3(.105,.105,.04),Color("ecb929"))
	# Raised, double-faced red enamel M, with its own support and metal edge.
	b.box(Vector3(0,4.25,.74),Vector3(.068,.74,.068),INOX)
	for side in [-1,1]:
		var knee=Vector3(.33*side,5.22,.74)
		for pair in [[Vector3(0,4.68,.74),knee],[knee,Vector3(.65*side,4.5,.74)],[Vector3(.46*side,4.5,.74),Vector3(.84*side,4.5,.74)]]:
			Models.limb(b,pair[0],pair[1],.114,.114,INOX)
			for face in [-1,1]:
				var offset=Vector3.BACK*face*.072
				Models.limb(b,pair[0]+offset,pair[1]+offset,.087,.087,RED)
	return b.mesh(mat)
