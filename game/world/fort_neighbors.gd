extends "res://world/fort_front.gd"

const FRAME=Color("dfded5")
const RED=Color("df3b19")
const GRAPHITE=Color("333c43")
const MIRROR=Color("d9edf9")
const PLINTH=Color("796461")
const VVS=Vector2(-989.,766.)
const S17=Vector2(-1279.,711.8)

# Preserve each source collision, but only draw one VVS façade and roof.
# At z=781.1 the tiny third corner of the rectangular building was a separate
# triangle with a full-width generated row of residential windows.
static func build(batch,entry,pts,poly,key,region,edits,district):
	if poly[1]>0 or poly[3].size()!=1 or pts[0].x < -1325 or pts[0].x > -966 or pts[0].y<640 or pts[0].y>800:return false
	if poly[0]>=9 and poly[0]<14 and pts.size()<=6:
		var main=Geometry2D.is_point_in_polygon(VVS,pts)
		if not main and not (pts.size()==3 and Geometry2D.is_point_in_polygon(Vector2(-990.,782.),pts)):return false
		var shared="vvs-15b"
		var wall=Color(edits[shared]) if edits.has(shared) else Color("e1d3b9")
		entry.walls.append([[pts],shared,wall,13.2])
		if main:new(batch,district,entry.node).vvs(region,wall)
		return true
	if poly[0]>34 and poly[0]<49 and pts.size()==4 and Geometry2D.is_point_in_polygon(S17,pts):
		var wall=Color(edits[key]) if edits.has(key) else Color("dedfda")
		entry.walls.append([[pts],key,wall,36.8])
		new(batch,district,entry.node).residence(region,wall)
		return true
	return false

func window(x,y,w,h,n,upper):
	if upper:box(x,y+h*.5,.087,w+.24,h+.24,.12,RED)
	glass(x,y,.173,w,h,n,1,MIRROR if upper else Color("97adb8"))
	for j in n+1:
		box(x-w*.5+w*j/n,y+h*.5,.199,.055,h,.052,FRAME)
	for v in ([0.,.39,.49,.59,1.] if upper else [0.,.73,1.]):
		box(x,y+v*h,.196,w,.056,.055,FRAME)

func vvs(region,col):
	# The two outer corners of the uninterrupted Khachaturyana elevation.
	var axis=Vector2(15.1,-27.5).normalized()
	var angle=atan2(-axis.y,axis.x)
	var base=region.altitude(VVS)
	var c=Vector3(-989.25,base,766.54)
	face(c,angle)
	box(0,6.41,0,31.42,13.22,18.65,col)
	box(0,-.17,0,31.48,1.73,18.71,PLINTH)
	box(0,13.22,0,31.7,.54,18.91,RED)
	box(0,13.51,0,31.26,.056,18.56,GRAPHITE)
	face(c+front*9.34,angle)
	metal(0,.64,.04,31.44,3.54,RED,19)
	box(0,4.27,.086,31.51,.18,.27,col)
	for pair in [[-13.07,5.,3],[0.,9.67,6],[13.07,5.,3]]:
		window(pair[0],5.62,pair[1],6.18,pair[2],true)
	window(0,.72,9.71,3.46,6,false)
	for x in [-8.05,8.05]:
		window(x,.72,4.88,3.46,4,false)
		box(x,1.98,.24,1.94,2.77,.16,FRAME)
		glass(x,.73,.339,1.78,2.55,2,1,Color("798e9a"))
		for j in [-1,1]:
			box(x+j*.065,1.86,.41,.054,.64,.055,FRAME)
		box(x,1.99,.38,.07,2.65,.079,FRAME)
		for j in 3:
			box(x,.53-j*.184,.62+j*.33,2.28+j*.36,.21,1.04,PLINTH)
	for x in [-10.,-7.9,7.9,10.]:
		box(x,12.92,.52,.048,.048,.92,GRAPHITE)
		box(x,12.96,1.01,.36,.19,.16,GRAPHITE)
	text(-.98,12.39,.31,"ТОРГОВЫЙ ЦЕНТР",.625,RED)
	text(3.83,12.39,.31,"ВВС",.79,Color.WHITE)
	text(-13.1,4.94,.26,"Цветочный\nБазар",.38,Color.WHITE,80)
	text(-5.96,4.94,.26,"БАГЕТ",.54,RED,80)
	text(4.81,4.94,.26,"КОПИРКА",.39,RED,80)
	text(8.35,4.94,.26,"WILDBERRIES",.33,Color("7c3554"),80)
	text(13.13,4.94,.26,"КАЛЬЯНЫ",.42,RED,80)
	# Opposite long elevation: small punched openings instead of a glass mirror.
	face(c-front*9.34,angle+PI)
	metal(0,.6,.04,31.39,3.62,RED,19)
	window(-14.65,5.63,1.68,6.17,1,true)
	window(-10.4,5.63,2.85,6.17,2,true)
	for j in 8:
		for y in [5.59,9.39]:
			window(-6.25+j*2.83,y,1.16,1.32,1,false)
	text(-6.,4.89,.28,"КУХНИ    СТЕНКИ    КРЕСЛА",.57,RED)
	# North end: inset entrance, vertical central portal, and a raised landing.
	face(c+Vector3(15.1,0,-27.5).normalized()*15.71,angle+PI*.5)
	metal(0,.32,.034,18.61,3.88,RED,19)
	for x in [-8.32,8.32]:
		window(x,5.6,1.82,6.19,1,true)
	box(-.84,8.67,.24,5.05,9.27,.47,RED)
	glass(-.84,5.47,.5,2.22,6.11,1,5,MIRROR)
	text(-.84,12.26,.56,"ТОРГОВЫЙ ЦЕНТР",.325,Color.WHITE)
	for row in [[11.54,"МЕБЕЛЬ",.82],[10.27,"ЦВЕТЫ",.77],[8.95,"КОПИРКА",.49],[7.38,"СМЕШНЫЕ ЦЕНЫ",.41],[6.02,"КАЛЬЯНЫ",.47]]:
		text(4.51,row[0],.22,row[1],row[2],RED if row[0]!=7.38 else Color("f5b716"),95)
	window(.65,.66,3.04,2.71,2,false)
	box(.65,1.94,.25,.07,2.6,.08,FRAME)
	box(0,.12,1.74,18.74,1.12,3.49,PLINTH)
	box(0,.69,1.74,18.84,.06,3.56,FRAME)
	for x in [-4.02,8.15]:
		var w=10.4 if x<0 else 2.15
		for i in ceili(w/.49)+1:
			box(x-w*.5+i*w/ceili(w/.49),1.18,3.45,.039,.97,.039,GRAPHITE)
		for y in [.85,1.63]:box(x,y,3.45,w,.062,.062,FRAME)
	for i in 5:box(4.12,.53-.184*i,3.62+.31*i,5.88,.21,.48,PLINTH)
	face(c-Vector3(15.1,0,-27.5).normalized()*15.71,angle-PI*.5)
	metal(0,.29,.03,18.59,3.88,RED,19)
	for x in [-7.8,0.,7.8]:window(x,5.6,2.75,6.18,2,true)
	finish()

func residence(region,col):
	# Five pale window fields alternating with four stacks of loggias.
	var angle=atan2(116.6,65.3)
	var c=region.point(S17)
	face(c,angle)
	box(0,17.4,0,133.65,38.2,12.54,col)
	box(0,-.9,0,133.73,4.1,12.65,GRAPHITE)
	box(0,36.61,0,133.94,.37,12.83,FRAME)
	for side in [0.,PI]:
		face(c,angle+side)
		metal(0,1.15,6.295,133.61,35.28,col,20)
		for j in 12:
			var y=1.16+j*2.9
			flat(0,y-.32,6.32,133.64,.045,Color("aeaeaa"))
			for k in 5:
				for i in 4:
					var x=(k-2)*26.68+(i-1.5)*3.29
					var w=1.83 if i%2==0 else 1.24
					flat(x,y+.46,6.35,w+.24,1.66,Color("a7a69f"))
					flat(x,y+.49,6.37,w+.12,1.55,FRAME)
					glass(x,y+.56,6.39,w,1.42,2 if i%2 else 3,1,Color("94a7b3"))
					if i%2==0 and (j*7+k*5+i)%5==2:box(x-.96,y+.24,6.61,.64,.49,.48,FRAME)
			for k in 4:
				var x=(k-1.5)*26.68
				box(x,y+.41,6.72,12.19,.96,.94,Color("a4a8a6"))
				flat(x,y+.88,6.43,12.18,1.97,GRAPHITE)
				for m in 3:
					if (m+j*4+k*3)%8==0:continue
					glass(x+(m-1)*4.05,y+.96,7.09,3.98,1.82,4,1,Color("94a7b6").lightened(.1*((m+k+j)%4)))
		for k in 4:
			var x=(k-1.5)*26.68
			for i in range(-1,3):box(x+i*4.06-2.03,18.71,6.74,.11,34.92,1.07,FRAME)
			box(x,36.16,6.74,12.31,.33,1.17,FRAME)
		for k in 5:
			var x=(k-2)*26.68
			box(x,36.74,6.29,14.48,.5,.21,col)
			if side==PI:
				var p=at(x,0.,6.95)
				var terrain=region.altitude(Vector2(p.x,p.z))-c.y
				box(x,terrain+1.55,6.61,3.59,3.31,.69,GRAPHITE)
				owner.doors(b,at(x,terrain+.06,6.95),yaw)
	face(c,angle)
	for s in [-1,1]:
		for j in 12:box(s*66.91,.91+j*2.9,0,.09,.05,12.58,Color("929590"))
	for i in range(-4,5):
		box(i*14.,37.19,-1.,2.44,1.06,2.5,Color("a1a4a6"))
		box(i*14.,37.76,-1.,2.65,.12,2.75,GRAPHITE)
	text(-8.,3.31,7.34,"ФАРМЛЕНД",.55,Color("148553"),96)
	finish()
