extends RefCounted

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
var b
var parent
var origin: Vector3
var right=Vector3.RIGHT.rotated(Vector3.UP,YAW)
var front=Vector3.BACK.rotated(Vector3.UP,YAW)

func _init(district_,batch,node):
	district=district_
	b=batch
	parent=node
	origin=district.region.point(district.FORT)

func at(x,y,z):
	return origin+right*x+Vector3.UP*y+front*z

func ground(x,z):
	var p=at(x,0,z)
	return Vector2(p.x,p.z)

func box(x,y,z,w,h,d,color,lit=false):
	b.box(at(x,y,z),Vector3(w,h,d),color,YAW,lit)

func panel(x,y,z,w,h,color,kind=4,bays=1.):
	b.kind=Vector2(kind,0)
	b.tint=color
	var r=at(x+w*.5,y,z)
	var l=r-right*w
	b.quad(r,l,l+Vector3.UP*h,r+Vector3.UP*h,front,Vector2.ZERO,Vector2(bays,h))

func words(x,y,z,label,h,color,limit=175):
	district.sign_text(parent,at(x,y,z),YAW,label,h,color,limit)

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
		panel(x,y,.23,w,h,Color("909aa2") if n>15 else Color("737f8a"))
		fins(x,y,.23,w,h,n,.63,FRAME)
		box(x,y,.61,w,.15,.95,FRAME)
		box(x,y+.13,.59,w,.08,.8,REVEAL)

func board(x,y,w,h):
	box(x,y+h*.5,1.06,w+.19,h+.18,.69,Color("955122"))
	box(x,y+h*.5,1.44,w,h,.12,Color("ececea"))
	for i in range(1,ceili(h/1.26)):
		panel(x,y+i*1.26,1.51,w,.027,FRAME)

func screen():
	# Alternating tall banks and wide, recessed fields on the parking elevation.
	box(0,2.1,.10,170.3,5.,.18,Color("c5c6c4"))
	for i in range(-84,85,2):
		box(i,2.22,.21,.03,4.7,.06,Color("959c9f"))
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
	words(-67,12.4,1.57,"GJ",2.4,SHADOW)
	words(-67,9.1,1.57,"ЧИТАЙ ГОРОД",.99,SHADOW)
	board(-31,10.4,11.9,5.7)
	words(-31,13.25,1.57,"М.Видео",1.82,Color("df1832"))
	board(-7,4.62,11.9,9.51)
	words(-7,11.89,1.57,"Спортмастер",1.03,Color("124a8f"))
	panel(-11.89,5.32,1.56,1.33,1.61,Color("934a34"))
	board(17,9.92,11.9,4.4)
	words(17,12.2,1.57,"Перекрёсток",1.17,Color("008b58"))
	board(73,6.73,11.9,7.44)
	words(73,11.87,1.57,"Теремок",1.45,Color("c52718"))

func entrance():
	# Flat, projecting amber veil. The four rings sit in its lower third.
	var x=PORTAL
	box(x,10.42,1.43,15.2,11.87,2.56,GOLD)
	box(x,16.36,1.47,15.34,.16,2.75,FRAME)
	for i in 12:
		var u=x+(i-5.5)*1.25
		panel(u,4.56,2.74,1.19,11.69,Color("ff9a06") if i%2 else GOLD)
		box(u-.61,10.39,2.92,.109,11.8,.48,FRAME)
		box(u-.54,10.39,2.91,.039,11.72,.24,WARM,true)
	for i in 4:
		var u=x+(i-1.5)*2.85
		var c=at(u,7.69,3.36)
		b.kind=Vector2(5,0)
		b.tint=Color("fff9e8")
		for j in 28:
			var a=TAU*j/28.
			var d=TAU*(j+1)/28.
			var v=right*sin(a)+Vector3.UP*cos(a)
			var w=right*sin(d)+Vector3.UP*cos(d)
			b.quad(c+v*1.37,c+w*1.37,c+w*1.251,c+v*1.251,front)
		words(u,7.69,3.39,"FORT"[i],1.51,Color.WHITE,275)
	box(x,4.45,1.81,15.29,.21,3.28,FRAME)
	box(x,4.33,3.14,14.95,.046,.16,WARM,true)
	panel(x,-.1,.57,15.22,4.45,SHADOW,9,12.)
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
		panel(door,.21,.9,4.56,2.88,SHADOW,9,2.)
		for side_panel in [-1,1]:
			var leaf=door+side_panel*1.14
			panel(leaf,.31,.93,2.17,2.64,Color("61778a"),6)
			box(leaf,.31,.96,2.23,.14,.08,REVEAL)
			box(door+side_panel*.18,1.25,1.04,.053,.69,.07,FRAME)
		box(door,1.66,.94,.07,2.92,.07,REVEAL)
		box(door,1.36,.965,4.6,.18,.04,FRAME)
		words(door,1.36,1.01,"ДОБРО ПОЖАЛОВАТЬ",.115,SHADOW,26)
		box(door,3.04,.99,4.55,.055,.17,WARM,true)
	# Framed poster row and shared slatted seat on the side of the lobby.
	board(35.42,4.58,11.63,7.94)
	words(34.75,6.27,1.57,"мои документы",.78,Color("6d3b31"))
	box(40.44,6.88,1.65,1.05,2.13,.23,Color("ba5032"))
	box(39.94,6.17,1.66,1.54,.71,.24,Color("d17644"))
	for i in 7:
		var u=30.25+i*1.57
		var col=[Color("794240"),Color("354661"),Color("b45a30")][i%3]
		box(u,2.48,.37,1.28,1.98,.17,FRAME)
		panel(u,1.57,.48,1.14,1.82,col)
		for j in 3:
			panel(u,2.93+j*.105,.51,.76-j*.1,.046,Color("ffe5b4"))
		for j in 3:
			panel(u-.25+j*.25,1.88+j*.1,.5,.21,.53-j*.08,col.lightened(.5))
	for j in 4:
		box(35,.61,.41+j*.13,11.8,.081,.099,FRAME)
	for u in [29.5,35,40.5]:
		box(u,.31,.61,.11,.61,.43,REVEAL)

func lantern():
	# Full-height glazed return with horizontal bands and coloured infill.
	panel(61.82,.05,.38,10.84,16.08,SHADOW,9,8.)
	for i in 9:
		box(56.48+i*1.34,8.13,.57,.091,16.23,.38,FRAME)
	for j in 6:
		box(61.83,1.1+j*2.7,.64,10.7,.16,.29,FRAME)
	for piece in [[0,0,GOLD],[1,0,GOLD],[2,0,GOLD],[4,2,Color("5492ac")],[6,1,Color("387db0")],[5,3,Color("d06c4e")],[2,4,Color("e99142")],[7,4,Color("9fb9bb")]]:
		box(57.16+piece[0]*1.34,2.45+piece[1]*2.7,.77,1.29,2.62,.16,piece[2])

func approach(groups):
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

func build(groups):
	approach(groups)
	screen()
	entrance()
	lantern()
