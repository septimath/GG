extends "res://world/fort_front.gd"

# Facing the OSM frontage from Dekabristov: +x towards Sannikova, +z onto the car park.
# Keep the wall datum and the two 16 m clipped shells in city.gd, not a second building.
const YAW=PI-.5141
const FRAME=Color("cad0d0")
const REVEAL=Color("616d79")
const SHADOW=Color("242e3b")
const GOLD=Color("ffab0c")
const WARM=Color("ffdb96")
const PORTAL=49.
var district

func _init(district_,batch,node):
	super(batch,district_,node)
	district=district_
	face(district.region.point(district.FORT),YAW)

func ground(x,z):
	var p=at(x,0,z)
	return Vector2(p.x,p.z)

# Extrude just the visible faces. Different folds per storey, not a screen of
# independent box meshes. The backing plane also closes the shadow gaps.
func fins(x,y,z,w,h,count,depth,tint):
	var step=float(w)/count
	b.kind=Vector2(4,0)
	var up=Vector3.UP*h
	for i in count:
		var l=at(x-w*.5+step*(i+.5),y,z)
		var r=l+right*minf(step*.24,.14)
		var tip=l+front*depth+right*.04
		var edge=tip+r-l
		b.tint=tint.darkened(.22)
		b.quad(l,tip,tip+up,l+up,-right)
		b.quad(edge,r,r+up,edge+up,right)
		b.tint=tint
		b.quad(edge,tip,tip+up,edge+up,front)

func lattice(x,w,flip):
	var bands=[[4.6,2.2,12],[6.8,3.8,8],[10.6,5.6,24]]
	if flip: bands=[[4.6,5.5,24],[10.1,3.8,8],[13.9,2.3,12]]
	for row in bands:
		var y=row[0]
		var h=row[1]
		var n=roundi(row[2]*w/12.)
		flat(x,y,.23,w,h,Color("909aa2") if n>15 else Color("737f8a"))
		fins(x,y,.23,w,h,n,.63,FRAME)
		box(x,y,.61,w,.15,.95,FRAME)
		box(x,y+.13,.59,w,.08,.8,REVEAL)

func board(x,y,w,h):
	box(x,y+h*.5,1.06,w+.19,h+.18,.69,Color("955122"))
	box(x,y+h*.5,1.44,w,h,.12,Color("ececea"))
	metal(x,y,1.514,w,h,Color("f3f4f3"))

func screen():
	# Alternating tall banks and wide, recessed fields on the parking elevation.
	box(0,2.1,.10,170.3,5.,.18,Color("c5c6c4"))
	metal(0,-.24,.205,170.23,4.81,Color("cbcbc9"),19)
	for i in range(-84,85,2):
		box(i,2.22,.223,.03,4.7,.06,Color("959c9f"))
	for row in [[-79,12],[-67,12],[-55,12],[-43,12],[-31,12],[-19,12],[-7,12],[5,12],[17,12],[29,12],[38,6],[73,12],[82,6]]:
		lattice(row[0],row[1],int(row[0]+85)%24==6)
	box(0,16.18,.45,170.4,.22,1.14,FRAME)
	for p in [[-57,7,2.1],[2,13,3.1],[68,9,2.45]]:
		box(p[0],16+p[2]*.5,-9,p[1],p[2],13,Color("a4aaaf"))
		box(p[0],16+p[2],-9,p[1]+.28,.2,13.3,REVEAL)
	for i in range(-84,84,3):
		var y=district.region.altitude(ground(i,0))-origin.y
		box(i,y+.32,.24,3.01,.92,.19,REVEAL)
	# Tenant names transcribed as regular type; no external logos.
	board(-67,6.6,11.9,9.45)
	text(-67,12.4,1.57,"GJ",2.4,SHADOW)
	text(-67,9.1,1.57,"ЧИТАЙ ГОРОД",.99,SHADOW)
	board(-31,10.4,11.9,5.7)
	text(-31,13.25,1.57,"М.Видео",1.82,Color("df1832"))
	board(-7,4.62,11.9,9.51)
	text(-7,11.89,1.57,"Спортмастер",1.03,Color("124a8f"))
	flat(-11.89,5.32,1.56,1.33,1.61,Color("934a34"))
	board(17,9.92,11.9,4.4)
	text(17,12.2,1.57,"Перекрёсток",1.17,Color("008b58"))
	board(73,6.73,11.9,7.44)
	text(73,11.87,1.57,"Теремок",1.45,Color("c52718"))

func entrance(x=PORTAL,metro=false):
	# Flat, projecting amber veil. The four rings sit in its lower third.
	box(x,10.42,1.43,15.2,11.87,2.56,GOLD)
	box(x,16.36,1.47,15.34,.16,2.75,FRAME)
	for i in 12:
		var u=x+(i-5.5)*1.25
		metal(u,4.56,2.74,1.19,11.69,Color("ffa10b") if i%2 else GOLD,19)
		box(u-.61,10.39,2.92,.109,11.8,.48,FRAME)
		box(u-.54,10.39,2.91,.039,11.72,.24,WARM,true)
	for i in 4:
		var u=x+(i-1.5)*2.85
		var c=at(u,7.69,3.36)
		for j in 32:
			var a=TAU*j/32.
			var d=TAU*(j+1)/32.
			var v=right*sin(a)+Vector3.UP*cos(a)
			var w=right*sin(d)+Vector3.UP*cos(d)
			b.kind=Vector2(4,0)
			b.tint=Color("c78424")
			b.quad(c+v*1.37,c+w*1.37,c+w*1.37-front*.18,c+v*1.37-front*.18,(v+w).normalized())
			b.tint=Color("fba120")
			b.tri(c,c+v*1.251,c+w*1.251)
			b.kind=Vector2(5,0)
			b.tint=Color("fff9e8")
			b.quad(c+v*1.37,c+w*1.37,c+w*1.251,c+v*1.251,front)
		text(u,7.69,3.43,"FORT"[i],1.59,Color.WHITE,275)
	box(x,4.45,1.81,15.29,.21,3.28,FRAME)
	box(x,4.33,3.14,14.95,.046,.16,WARM,true)
	glass(x,-.1,.57,15.22,4.45,13,2,Color("a9c1d9"))
	for i in range(-6,7):
		box(x+i*1.17,2.22,.68,.076,4.37,.11,SHADOW)
	for y in [.31,3.18,4.06]:
		box(x,y,.75,14.03,.095,.09,REVEAL)
	for side in [-1,1]:
		var u=x+side*7.26
		box(u,2.13,1.24,.66,4.48,2.56,REVEAL)
		for j in 3:
			box(u+(j-1)*.208,2.16,2.56,.058,4.13,.09,WARM,true)
		var door=x+side*2.35
		box(door,1.72,.82,4.7,2.99,.1,SHADOW)
		flat(door,.21,.9,4.56,2.88,SHADOW,9,2.)
		for side_panel in [-1,1]:
			var leaf=door+side_panel*1.14
			glass(leaf,.31,.93,2.17,2.64,1,1,Color("b1cada"))
			box(leaf,.31,.96,2.23,.14,.08,REVEAL)
			box(door+side_panel*.18,1.25,1.04,.053,.69,.07,FRAME)
		box(door,1.66,.94,.07,2.92,.07,REVEAL)
		box(door,1.36,.965,4.6,.18,.04,FRAME)
		text(door,1.36,1.01,"ДОБРО ПОЖАЛОВАТЬ",.115,SHADOW,26)
		box(door,3.04,.99,4.55,.055,.17,WARM,true)
	if metro:return
	# Framed poster row and shared slatted seat on the side of the lobby.
	board(35.42,4.58,11.63,7.94)
	text(34.75,6.27,1.57,"мои документы",.78,Color("6d3b31"))
	box(40.44,6.88,1.65,1.05,2.13,.23,Color("ba5032"))
	box(39.94,6.17,1.66,1.54,.71,.24,Color("d17644"))
	posters(30.25,7)

func posters(start,count):
	for i in count:
		var u=start+i*1.57
		var col=[Color("794240"),Color("354661"),Color("b45a30")][i%3]
		box(u,2.48,.37,1.28,1.98,.17,FRAME)
		flat(u,1.57,.48,1.14,1.82,col)
		for j in 3:
			flat(u,2.93+j*.105,.51,.76-j*.1,.046,Color("ffe5b4"))
		for j in 3:
			flat(u-.25+j*.25,1.88+j*.1,.5,.21,.53-j*.08,col.lightened(.5))
	var center=start+(count-1)*.785
	var w=count*1.57
	for j in 4:
		if j==0: b.seat_line(at(center,.651,.64),yaw+PI,maxi(1,int(w/.71)),.71)
		box(center,.61,.41+j*.13,w,.081,.099,FRAME)
	for u in [center-w*.46,center,center+w*.46]:
		box(u,.31,.61,.11,.61,.43,REVEAL)

func lantern():
	# Full-height glazed return with horizontal bands and coloured infill.
	glass(61.82,.05,.38,10.84,16.08,8,6,Color("dee7ee"))
	for i in 9:
		box(56.48+i*1.34,8.13,.57,.091,16.23,.38,FRAME)
	for j in 6:
		box(61.83,1.1+j*2.7,.64,10.7,.16,.29,FRAME)
	for piece in [[0,0,GOLD],[1,0,GOLD],[2,0,GOLD],[4,2,Color("5492ac")],[6,1,Color("387db0")],[5,3,Color("d06c4e")],[2,4,Color("e99142")],[7,4,Color("9fb9bb")]]:
		box(57.16+piece[0]*1.34,2.45+piece[1]*2.7,.77,1.29,2.62,.16,piece[2])

func parking_edge():
	# Short scalloped metal screens between the pedestrian and vehicle gaps.
	for j in range(5,80,3):
		if j in [8,11,26,29,47,50,68,71]: continue
		var p=district.region.point(ground(84.6,j),.05)
		b.box(p+Vector3.UP*.97,Vector3(.095,1.95,.095),REVEAL,YAW)
		b.box(p+front*3.+Vector3.UP*.97,Vector3(.095,1.95,.095),REVEAL,YAW)
		for y in [.15,1.45]:
			b.box(p+front*1.5+Vector3.UP*y,Vector3(.052,.064,3.),REVEAL,YAW)
		for i in range(1,19):
			var t=i/19.
			var h=1.8+.18*cos(TAU*t)
			b.box(p+front*t*3.+Vector3.UP*(h*.5+.08),Vector3(.028,h,.029),Color("858f95"),YAW)

func approach(groups):
	parking_edge()
	# The surface below is one asphalt plot. Register its precise outline
	# before the narrow parking markings, so grass never leaks between bays.
	district.paved.append([ground(0.,42.5),Vector2(85.,42.5),YAW])
	# A neutral asphalt field sits BELOW existing OSM drive aisles. Paving
	# and paint use the game's DEM subdivision, not a single floating plane.
	b.kind=Vector2(1,4)
	b.tint=Color.WHITE
	for x in range(-85,85,5):
		for z in range(0,85,5):
			var a=district.region.point(ground(x,z),.039)
			var r=district.region.point(ground(x+5,z),.039)
			var d=district.region.point(ground(x+5,z+5),.039)
			var l=district.region.point(ground(x,z+5),.039)
			b.quad(a,r,d,l,Vector3.UP,Vector2.ZERO,Vector2.ZERO)
	district.paving(b,ground(0,5),YAW,Vector2(170,10),Color("bcbbb6"),.098)
	for z in [3.4,8.16,9.9]:
		district.paving(b,ground(0,z),YAW,Vector2(170,.18),REVEAL,.111,4)
	for j in range(-4,5):
		district.paving(b,ground(PORTAL+j*.86,13.1),YAW,Vector2(.44,5.7),Color("e5e3d6"),.118,4)
	for i in range(-83,85,4):
		if absf(i-PORTAL)<6: continue
		var p=district.region.point(ground(i,9.67),.108)
		b.box(p+Vector3.UP*.43,Vector3(.14,.86,.14),SHADOW,YAW)
		b.box(p+Vector3.UP*.73,Vector3(.16,.104,.16),WARM,YAW)
	for x in [39.7,58.4]:
		district.add(groups,"bin",district.region.point(ground(x,4.7),.106),YAW)
	for i in range(-72,82,32):
		district.add(groups,"light",district.region.point(ground(i,9.68),.105),YAW)

func skirt(x,w):
	box(x,1.62,.12,w,5.95,.26,REVEAL)
	metal(x,-1.34,.27,w,5.92,Color("c0c3c4"),19)
	for i in ceili(w/3.):
		var u=x-w*.5+1.5+i*3.
		var p=at(u,0,0)
		var dy=district.region.altitude(Vector2(p.x,p.z))-origin.y
		box(u,dy+.31,.34,3.02,.84,.18,REVEAL)

func metro_front(o,r,f):
	# A second FORT portal faces the metro, not another sign on the car park.
	# Its left shoulder wraps the 9 m setback in the footprint.
	face(o-r*85.32-f*37.42+Vector3.UP*.94,YAW-PI*.5)
	entrance(0.,true)
	skirt(22.5,29.9)
	lattice(13.,10.8,false)
	lattice(24.45,12.,true)
	lattice(33.9,6.9,false)
	box(22.5,16.19,.47,29.94,.18,1.13,FRAME)
	glass(14.53,-.12,.46,13.61,4.54,10,3,Color("aec3cd"))
	for i in 11:box(7.78+i*1.36,2.18,.52,.082,4.48,.21,FRAME)
	board(13.13,6.71,10.93,9.48)
	text(13.13,13.45,1.59,"Z A R I N A",1.24,SHADOW)
	text(13.13,10.21,1.59,"befree",1.82,SHADOW)
	posters(23.4,6)
	# Return at the notch; cover the OSM window strip with perforated metal.
	face(o-r*80.79-f*45.4+Vector3.UP*.94,YAW+PI)
	skirt(0.,9.1)
	lattice(0.,9.1,true)
	box(0.,16.12,.51,9.13,.22,1.07,FRAME)
	face(o-r*76.2-f*45.41+Vector3.UP*.96,YAW-PI*.5)
	skirt(-39.25,78.5)
	for i in 6:lattice(-6.54-i*13.08,13.08,i%2==0)
	box(-39.25,16.17,.52,78.54,.21,1.17,FRAME)
	board(-12.82,6.71,12.85,9.46)
	text(-12.83,13.41,1.59,"GERRY WEBER",1.16,SHADOW)
	text(-12.83,10.53,1.59,"INCANTO",1.1,SHADOW)
	text(-12.83,7.98,1.59,"Перекрёсток",1.19,Color("008b58"))
	posters(-6.4,4)
	district.doors(b,at(-10.2,.12,.43),yaw)
	for i in 3:
		var x=-23.-i*21.
		box(x,2.1,.33,5.2,2.03,.22,SHADOW)
		for j in 12:box(x,1.22+j*.16,.49,5.1,.065,.17,REVEAL)

func west_front(o,r,f):
	# The side toward Sannikova is not another row of shop windows.
	face(o+r*85.46+Vector3.UP*1.17,YAW+PI*.5)
	skirt(22.64,45.28)
	for i in 4:lattice(5.66+i*11.32,11.32,i%2==1)
	box(22.64,16.16,.52,45.28,.21,1.17,FRAME)
	for x in [9.,26.,41.]:
		box(x,2.14,.36,4.8,2.1,.19,SHADOW)
		for i in 10:box(x,1.28+i*.19,.52,4.72,.071,.15,REVEAL)
	face(o+r*76.72-f*45.4+Vector3.UP*1.1,YAW+PI*.5)
	skirt(39.2,78.4)
	metal(39.2,4.53,.39,78.4,10.44,Color("bec3c5"),19)
	for i in 17:box(i*4.9,9.78,.53,.18,10.53,.42,FRAME)
	box(39.2,15.12,.36,78.4,.33,.79,FRAME)

func sidewalks(groups):
	# Break the railing in front of the portal and ramp. Terrain-fitted paving
	# joins the metro, mall and VVS; never make a solid fence across the route.
	for row in [[-96.,-22.61,21.5,45.2],[-91.6,-71.,30.4,51.58],[89.45,-22.6,8.35,45.2]]:
		district.paving(b,ground(row[0],row[1]),YAW,Vector2(row[2],row[3]),Color("bdbab1"),.052)
	# Extend the pedestrian apron up to the shopfronts at Khachaturyana.
	for row in [[-122.77,-28.06,31.9,22.64],[-108.96,-1.13,4.52,31.6],[-134.4,-1.08,9.11,31.59],[-122.71,17.92,31.92,6.59]]:
		district.paving(b,ground(row[0],row[1]),YAW,Vector2(row[2],row[3]),Color("bfb8aa"),.051)
	for x in [-135.9,-133.9]:
		district.paving(b,ground(x,-7.2),YAW,Vector2(.14,50.6),Color("8b847b"),.068,4)
	for limits in [[-26.,0.],[-74.,-49.]]:
		var span=limits[1]-limits[0]
		var z=limits[0]+span*.5
		district.paving(b,ground(-104.74,z),YAW,Vector2(.16,span),GOLD,.112,4)
		for i in ceili(span/2.5):
			var q=limits[0]+i*2.5
			var p=district.region.point(ground(-105.37,q),.054)
			b.box(p+Vector3.UP*.52,Vector3(.09,1.04,.09),REVEAL,YAW)
			for height in [.22,.99]:
				b.box(p+Vector3.UP*height+front*1.25,Vector3(.064,.061,2.53),FRAME,YAW)
			for j in range(1,6):
				b.box(p+Vector3.UP*.59+front*(j*.416),Vector3(.034,.78,.034),REVEAL,YAW)
	for z in [-47.,-27.]:
		district.add(groups,"bin",district.region.point(ground(-91.,z),.07),YAW)
		district.add(groups,"light",district.region.point(ground(-103.,z),.07),YAW)

func build(groups):
	if not await district.spending.checkpoint(): return
	approach(groups)
	if not await district.spending.checkpoint(): return
	screen()
	if not await district.spending.checkpoint(): return
	entrance()
	if not await district.spending.checkpoint(): return
	lantern()
	if not await district.spending.checkpoint(): return
	sidewalks(groups)
	var o=origin
	var r=right
	var f=front
	if not await district.spending.checkpoint(): return
	metro_front(o,r,f)
	if not await district.spending.checkpoint(): return
	west_front(o,r,f)
	if not await district.spending.checkpoint(): return
	finish()
