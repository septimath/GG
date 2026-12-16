extends RefCounted
const Batch=preload("res://world/batch.gd")
const Models=preload("res://art/models.gd")
const INOX=Color("a8adb2")
const CERAMIC=Color("dad9d4")
const FRAME=Color("222c33")
const LIGHT=Color("fff6df")
const RED=Color("ee1c33")
const FORT_EXIT:=2 # Otradnoye exit 7, on the FORT side of Khachaturyana.
const MAP_GLASS:=Color("66878d")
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
	if not d.props.has(key):
		d.props[key]=fort_model(d.mat,w,r[3]) if index==FORT_EXIT else model(d.mat,w,r[3])
	d.add(groups,key,p,yaw)
	if index==FORT_EXIT:
		fort_apron(d,entry.node,q,yaw,right,front)
		d.sign_text(entry.node,d.at(p,yaw,w+.29,3.1,-2.15),yaw+PI*.5,"7",.32,Color("f8d74a"),85)
	else:
		d.sign_text(entry.node,d.at(p,yaw,0,3.14,.17),yaw,"МОСКОВСКИЙ МЕТРОПОЛИТЕН",.112,FRAME,50)
		d.sign_text(entry.node,d.at(p,yaw,0,2.86,.17),yaw,"ОТРАДНОЕ",.265,FRAME,95)
	d.paving(b,q+front*1.5,yaw,Vector2(r[4]+2.,4.),Color("ada9a2"),.113)
	d.paving(b,q+front*.85,yaw,Vector2(r[4]-.76,.54),Color("e4b33c"),.128,4)
	for s in [-1,1]:
		var side=q+right*s*(w+.53)
		d.add(groups,"bin",d.region.point(side,.12),yaw)

# The near side of the road is approximately local x=27m here. Keep this
# tessellated apron clear of the traffic surface and the south lawn.
static func fort_apron(d,parent:Node3D,q:Vector2,yaw:float,side:Vector2,along:Vector2):
	# Let trees/pavilion shade the nearly coplanar plaza, without making
	# the overlay cast a second shadow onto itself or the original terrain.
	var b:=Batch.new()
	var bands:=[[2.8,26.7,-20.4,-16.],[2.8,26.7,-16.,.0],[2.2,26.7,0.,3.4],[8.6,26.45,3.4,6.3]]
	for band in bands:
		var x0:float=band[0]
		var x1:float=band[1]
		var z0:float=band[2]
		var z1:float=band[3]
		var size:=Vector2(x1-x0,z1-z0)
		d.paved.append([q+side*(x0+x1)*.5+along*(z0+z1)*.5,size*.5,yaw])
		var nx:=ceili(size.x/3.7)
		var nz:=ceili(size.y/3.7)
		for j in nz:
			for i in nx:
				var a:=Vector2(x0+float(i)/nx*size.x,z0+float(j)/nz*size.y)
				var t:=a+Vector2(size.x/nx,size.y/nz)
				b.kind=Vector2(1,4)
				b.tint=Color("777b79")
				b.quad(d.region.point(q+side*a.x+along*a.y,.079),
					d.region.point(q+side*t.x+along*a.y,.079),
					d.region.point(q+side*t.x+along*t.y,.079),
					d.region.point(q+side*a.x+along*t.y,.079),Vector3.UP,Vector2(.46,a.y),Vector2(.46,t.y))

	var apron:MeshInstance3D=b.attach(parent,d.mat)
	if apron: apron.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# In the 2025 street image, the road-facing long wall is not a generic
# run of identical shop windows. The entrance end is clear glass, the
# middle is printed blue-green glass, and a pale blind pier closes the far end.
static func fort_model(mat,w:float,depth:float):
	var b:=Batch.new()
	var shell_color:=Color("bcc5c7")
	var curb:=Color("525e60")
	var mullion:=Color("334549")
	var z_mid:=-depth*.5
	b.box(Vector3(0,3.76,z_mid+.14),Vector3(2*w+.72,.39,depth+.72),shell_color)
	b.box(Vector3(0,3.55,z_mid+.14),Vector3(2*w+.58,.058,depth+.60),Color("818e91"))
	b.box(Vector3(0,1.76,-depth+.15),Vector3(2*w,3.54,.30),shell_color)
	b.box(Vector3(0,.05,-1.33),Vector3(2*w,.10,2.78),curb)
	b.box(Vector3(0,1.74,-2.76),Vector3(2*w,3.46,.14),Color("1d282d"))
	b.box(Vector3(0,3.18,.03),Vector3(2*w,.65,.19),shell_color)
	for i in 5:
		var x:float=(2.*w-.32)/5.*(i-2)
		b.box(Vector3(x,1.37,-.14),Vector3((2.*w-.54)/5.,2.64,.04),Color("26383e"))
		b.box(Vector3(x-(2.*w-.32)/10.,1.44,-.10),Vector3(.071,2.76,.12),mullion)
		b.box(Vector3(x+.29,1.04,-.06),Vector3(.035,.35,.087),Color("a1aeae"))
	for side in [-1,1]:
		var x:float=side*w
		b.box(Vector3(x,.18,z_mid),Vector3(.21,.36,depth),curb)
		b.box(Vector3(x,2.0,-depth+1.06),Vector3(.25,3.12,2.10),shell_color)
		for j in 4:
			b.box(Vector3(x+side*.134,.70+j*.67,-depth+1.06),Vector3(.013,.018,2.06),Color("8b999c"))
		var du:float=(depth-2.13)/10.
		for i in 10:
			var z:float=-(i+.5)*du
			if i>=3:
				b.box(Vector3(x,1.93,z),Vector3(.13,3.17,du-.016),MAP_GLASS)
			else:
				b.tint=Color("5a7479")
				b.kind=Vector2(9,0)
				var a:=Vector3(x+side*.058,.36,z-du*.49)
				var v:=Vector3.BACK*du*.98
				var u:=Vector3.UP*3.15
				b.quad(a,a+v,a+u+v,a+u,Vector3.RIGHT*side,Vector2(i,0),Vector2(i+1,1.78))
				b.box(Vector3(x+side*.070,.72,z),Vector3(.048,.042,du-.034),mullion)
			b.box(Vector3(x+side*.073,1.93,z+du*.498),Vector3(.065,3.19,.049),mullion)
			# Quiet screen-print on the opaque road side only. No made-up lettering.
			if side==1 and i>=3:
				for j in 5:
					var dy:=.78+j*.49
					var dz:=.13+float((i*7+j*3)%5)*.085
					b.box(Vector3(x+.073,dy,z+dz),Vector3(.013,.036,.41),Color("345661"))
					b.box(Vector3(x+.073,dy-.084,z+dz-.28),Vector3(.013,.022,.63),Color("41636a"))
		b.box(Vector3(x,3.48,z_mid),Vector3(.12,.09,depth),mullion)
	b.box(Vector3(w+.10,3.1,-1.66),Vector3(.30,.72,1.89),Color("e9eeec"))
	b.box(Vector3(w+.261,3.1,-2.15),Vector3(.035,.44,.43),Color("252a2a"))
	for pair in [[Vector2(-2.27,2.94),Vector2(-2.10,3.27)],[Vector2(-2.10,3.27),Vector2(-1.94,3.00)],[Vector2(-1.94,3.00),Vector2(-1.79,3.27)],[Vector2(-1.79,3.27),Vector2(-1.62,2.94)]]:
		Models.limb(b,Vector3(w+.28,pair[0].y,pair[0].x+.72),Vector3(w+.28,pair[1].y,pair[1].x+.72),.049,.049,RED)
	return b.mesh(mat)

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
