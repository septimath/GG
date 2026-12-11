extends RefCounted
const Otrada=preload("res://world/otrada.gd")
const Metro=preload("res://art/metro.gd")
const Batch=preload("res://world/batch.gd")
const Models=preload("res://art/models.gd")
const Street=preload("res://art/street.gd")
const MILK=Color("e8e6dd")
const METAL=Color("9aa5ae")
const DARK=Color("23313e")
const GLASS=Color("355565")
const YELLOW=Color("ffaf09")
const LIGHT=Color("fff6df")
const ROAD=Vector2(-1579.5,1345.2)
const FORT=Vector2(-1094.2,706.4)
const BAIK=Vector2(-950.95,592)
const STAGE=Vector2(-1176.65,988.05)
const STORE=Vector2(-1643.2,1319.75)
var region
var mat
var props={}
var cars=[]

func _init(source,material):
	region=source
	mat=material
	for c in ["dddcd8","475664","8b342e","353a42"]:
		cars.append(Models.car(mat,Color(c),cars.size()==1))

# IDs apply only to the feature that contains the anchor in the local OSM grid.
static func identity(pts,h):
	if h<=0 or pts[0].x < -1820 or pts[0].x > -850 or pts[0].y < 460 or pts[0].y > 1390: return ""
	for item in [[Vector2(-1117,755),"fort"],[Vector2(-1117,804),"fort"],[Vector2(-936,565),"baikonur"],[Vector2(-1174,983),"stage"],[Vector2(-1650,1313),"shops"],[Vector2(-1700,1310),"panel"],[Vector2(-1582,1249),"tower"],[Vector2(-971,511),"retail"]]:
		if Geometry2D.is_point_in_polygon(item[0],pts): return item[1]
	return ""

static func at(origin,yaw,x,y,z):
	return origin+Vector3(x,y,z).rotated(Vector3.UP,yaw)

static func sign_text(parent,p,angle,words,height,col,limit=175):
	var s=Label3D.new()
	s.text=words
	s.pixel_size=height/47.
	s.font_size=64
	s.outline_size=2
	s.modulate=col
	s.outline_modulate=col.darkened(.36)
	s.rotation.y=angle
	s.position=p
	s.double_sided=false
	s.visibility_range_end=limit
	parent.add_child(s)

static func add(groups,key,p,angle):
	if not groups.has(key): groups[key]=[]
	groups[key].append(Transform3D(Basis(Vector3.UP,angle),p))

func owns(id,p):
	return Vector2i((p/256).floor())==id

func populate(id,entry,data):
	var parent=entry.node
	var b=Batch.new()
	var groups={}
	if data.size()>4:
		for r in data[4]:
			var point=Vector2(r[0],r[1])
			var key=r[2]
			var yaw=r[3]
			var p=region.point(point,.12)
			if key=="subway_entrance":
				var portal=Metro.entrance(r)
				if portal>=0:
					Metro.place(self,b,groups,entry,portal)
					continue
			add(groups,key,p,yaw)
			if key=="subway_entrance":
				for side in [0.,PI]:
					sign_text(parent,at(p,yaw,0,4.51,1.6),yaw+side,"М",1.22,Color("f01936"),140)
				if point.distance_to(BAIK)<350:
					sign_text(parent,at(p,yaw,0,3.43,1.78),yaw,"ОТРАДНОЕ",.24,LIGHT,72)
			elif key=="bus_stop":
				if r[4]!="": sign_text(parent,at(p,yaw,0,2.86,.99),yaw,r[4],.123,LIGHT,42)
			else:
				var size=Vector2(10,9)
				var color=Color("b26d51")
				if key=="soccer" or key=="basketball":
					size=Vector2(9,14)
					color=Color("517e69") if key=="soccer" else Color("9c614d")
				elif key=="table_tennis": size=Vector2(5,4)
				elif key=="skateboard":
					size=Vector2(16,10)
					color=Color("929693")
				paving(b,point,0.,size,color,.043,4)
	Otrada.populate(self,id,b,groups)
	if owns(id,FORT): fort(b,parent,groups)
	if owns(id,BAIK):
		baikonur(b,parent,groups)
		forecourt(b,groups)
	if owns(id,STORE): shops(b,parent,groups)
	if owns(id,STAGE): theatre(b,parent,groups)
	if owns(id,ROAD): crossing(b,parent)
	if id.x>=-6 and id.x<=-5 and id.y>=3 and id.y<=5: boulevard(id,b,parent,groups)
	for key in groups:
		if not props.has(key): props[key]=Street.prop(key,mat)
		var node=Models.instances(parent,props[key],groups[key])
		node.visibility_range_end=240
		node.visibility_range_end_margin=24
	b.attach(parent,mat)

# Paving follows the DEM. Subdivision prevents the forecourts cutting through slopes.
func paving(b,center,angle,size,col,height=.04,kind=10):
	var nx=ceili(size.x/5.)
	var nz=ceili(size.y/5.)
	b.kind=Vector2(kind,0)
	b.tint=col
	for x in nx:
		for z in nz:
			var quad=[]
			for offset in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
				var local=((Vector2(x,z)+offset)/Vector2(nx,nz)-Vector2(.5,.5))*size
				quad.append(region.point(center+local.rotated(-angle),height))
			b.quad(quad[0],quad[1],quad[2],quad[3],Vector3.UP)

func curtain(b,p,yaw,width,height,segments,bulge):
	for i in segments:
		var a=float(i)/segments
		var d=float(i+1)/segments
		var l=at(p,yaw,(a-.5)*width,0,bulge*sin(PI*a))
		var r=at(p,yaw,(d-.5)*width,0,bulge*sin(PI*d))
		var up=Vector3.UP*height
		b.tint=GLASS
		b.kind=Vector2(9,0)
		b.quad(l,r,r+up,l+up,Vector3.BACK.rotated(Vector3.UP,yaw),Vector2(i,0),Vector2(i+1,height))
		b.box(l+up*.5,Vector3(.09,height,.23),DARK,yaw)

func doors(b,p,yaw):
	# Steel reveals, push bars, warm transom and paired accessible doors.
	b.box(at(p,yaw,0,1.37,0),Vector3(3.48,3.11,.17),DARK,yaw)
	for s in [-1,1]:
		var x=.8*s
		b.box(at(p,yaw,x,1.33,.11),Vector3(1.51,2.64,.07),Color("597888"),yaw)
		b.box(at(p,yaw,x,1.03,.19),Vector3(1.54,.066,.068),METAL,yaw)
		b.box(at(p,yaw,s*.22,1.21,.22),Vector3(.045,.77,.07),LIGHT,yaw)
		b.box(at(p,yaw,x,.19,.16),Vector3(1.54,.21,.04),METAL,yaw)
		b.box(at(p,yaw,x,1.55,.16),Vector3(.16,.16,.03),YELLOW,yaw)
	b.box(at(p,yaw,0,2.96,.25),Vector3(3.72,.099,.62),LIGHT,yaw,true)
	b.box(at(p,yaw,0,3.05,.22),Vector3(3.85,.135,.81),DARK,yaw)

func fort(b,parent,groups):
	var yaw=PI-.5141
	var p=region.point(FORT)
	# Main plane, a folded metal screen, two horizontal window ribbons and an entry drum.
	paving(b,FORT+Vector2(21,-37),yaw,Vector2(167,86),Color("77797e"))
	for x in range(-84,85):
		var fin=Color("d0d2ce") if x%3 else METAL
		b.box(at(p,yaw,x,9,.48),Vector3(.21,14,.99),fin,yaw+sin(x*.1)*.62)
	for h in [5.2,10.5,15.75]:
		b.box(at(p,yaw,0,h,.6),Vector3(170,.25,1.04),MILK,yaw)
	var entrance=at(p,yaw,-48,0,1.1)
	curtain(b,entrance-Vector3.UP*1.2,yaw,35,7,22,2.5)
	for i in [-1,0,1]:
		doors(b,at(entrance,yaw,i*5.6,-.15,2.77),yaw)
	for i in 52:
		var x=(i-25.5)*.68
		var z=3.1*cos(x*.085)
		b.box(at(entrance,yaw,x,11.18,z),Vector3(.73,12.68,.89),YELLOW if i%4 else Color("f6a505"),yaw+.26*sin(x*.085))
		b.box(at(entrance,yaw,x+.29,11.18,z+.48),Vector3(.069,12.68,.16),Color("e48e04"),yaw)
	for x in [-15,-10,10,15]:
		Models.limb(b,at(entrance,yaw,x,-1,3.1),at(entrance,yaw,x,5,3.1),.23,.23,METAL)
	for i in 4:
		var x=(i-1.5)*5.55
		var c=at(entrance,yaw,x,11.65,3.1*cos(x*.085)+.94)
		var angle=yaw+.23*sin(x*.085)
		for j in 28:
			var u=TAU*j/28
			var v=TAU*(j+1)/28
			b.kind=Vector2(5,0)
			b.tint=LIGHT
			b.quad(at(c,angle,sin(u)*2.68,cos(u)*2.68,0),at(c,angle,sin(v)*2.68,cos(v)*2.68,0),at(c,angle,sin(v)*2.47,cos(v)*2.47,0),at(c,angle,sin(u)*2.47,cos(u)*2.47,0),Vector3.BACK.rotated(Vector3.UP,angle))
		sign_text(parent,c,angle,"FORT"[i],3.07,LIGHT,300)
	b.box(at(entrance,yaw,0,4.86,3.8),Vector3(23,.42,4),DARK,yaw)
	sign_text(parent,at(entrance,yaw,0,4.84,5.87),yaw,"О Т Р А Д Н О Е",.31,LIGHT)
	for row in [[-15,"М.ВИДЕО"],[12,"СПОРТ"],[41,"КИНО"],[69,"МАРКЕТ"]]:
		b.box(at(p,yaw,row[0],11.3,1.2),Vector3(19,4.9,.25),MILK,yaw)
		sign_text(parent,at(p,yaw,row[0],11.3,1.39),yaw,row[1],1.59,Color("c02f31"))
	for h in [1.38,2.92]:
		for x in [-9.3,9.3]:
			b.box(at(entrance,yaw,x,h,3.13),Vector3(3.32,.061,.086),METAL,yaw)
	for x in [-15,-10,10,15]:
		var q=at(entrance,yaw,x,0,7.5)
		add(groups,"planter",region.point(Vector2(q.x,q.z),.06),yaw)
	for x in range(-80,81,5):
		var q=at(p,yaw,x,0,9)
		q=region.point(Vector2(q.x,q.z))
		b.box(q+Vector3.UP*.49,Vector3(.18,.98,.18),METAL,yaw)
		if x%20==0: add(groups,"light",q,yaw)
	# OSM service aisles fan out across the car park. Park in rows between them.
	var rows=[[],[],[],[]]
	var aisles=[Vector2(-1161,639),Vector2(-1146,647),Vector2(-1132,655),Vector2(-1119,662),Vector2(-1104,670),Vector2(-1090,678),Vector2(-1076,686),Vector2(-1064,696),Vector2(-1048,704)]
	for n in 8:
		for j in 12:
			var q=aisles[n].lerp(aisles[n+1],.5)+Vector2(.483,-.876)*(j*3.2+7.)
			if q.distance_to(Vector2(-1044,694))<12: continue
			if (j+3*n)%5<2: continue
			var origin=region.point(q,.073)
			rows[(n+j)%4].append(Transform3D(Basis(Vector3.UP,1.057+PI*(j%2)),origin))
	for i in 4: Models.instances(parent,cars[i],rows[i])

func forecourt(b,groups):
	# Paved pedestrian link from the cinema to the northern entrances.
	var yaw=-.521
	paving(b,Vector2(-916,620),yaw,Vector2(41,42),Color("b9b1a6"),.086)
	paving(b,Vector2(-886,629),yaw,Vector2(17,33),Color("aaa398"),.085)
	for side in [-1,1]:
		for i in 3:
			var q=Vector2(-913.4,625.7)+Vector2(.867,.498)*side*5.3+Vector2(.5,-.866)*(3.8+6*i)
			if side<0 and i==0: continue
			var face=yaw+side*PI*.5
			add(groups,"planter",region.point(q,.095),face)
			if i==1: add(groups,"light",region.point(q+Vector2(1.26,-2.2),.09),face)
	for i in 4:
		var q=Vector2(-891,615)+Vector2(-5.22,9.1)*i
		add(groups,"bench",region.point(q,.093),yaw-PI*.5)
		add(groups,"bin",region.point(q+Vector2(.8,-1.4),.093),yaw)
	for i in range(-3,4):
		var q=Vector2(-913.4,625.7)+Vector2(.867,.498)*i*2.6+Vector2(8.4,-14.55)
		paving(b,q,yaw,Vector2(.15,19),Color("766f65"),.094,4)

func baikonur(b,parent,groups):
	var yaw=-.521
	var p=region.point(BAIK)
	paving(b,BAIK+Vector2(-9,15),yaw,Vector2(67,34),Color("b8b0a3"))
	# Smooth diagonal ceramic skin around a continuous curved blue curtain wall.
	var last=[]
	for i in 57:
		var x=43.3*(i/56.-.5)
		var u=clampf((x+21.)/25.,0.,1.)
		var h=4.85+10.07*(1.-u*u*(3.-2.*u))
		var z=.49+2.45*cos(x*.070)
		var row=[at(p,yaw,x,-.91,z),at(p,yaw,x,h,z),at(p,yaw,x,h,z+.24),at(p,yaw,x,16.88,z+.24)]
		if i>0:
			var normal=Vector3.BACK.rotated(Vector3.UP,yaw+.17*sin(x*.07))
			b.kind=Vector2(9,0)
			b.tint=GLASS
			b.quad(last[0],row[0],row[1],last[1],normal,Vector2((i-1)*.5,0),Vector2(i*.5,h+.91))
			b.kind=Vector2(14,0)
			b.tint=Color("d6dadd")
			b.quad(last[2],row[2],row[3],last[3],normal)
			b.tint=METAL
			b.kind=Vector2(4,0)
			b.quad(last[1],row[1],row[2],last[2],Vector3.DOWN)
		if i%2==0: b.box(at(p,yaw,x,(h-.9)/2,z+.02),Vector3(.069,h+.92,.105),DARK,yaw)
		b.box(at(p,yaw,x,16.84,z+.18),Vector3(.79,.14,.54),METAL,yaw+.17*sin(x*.07))
		last=row
	for x in [-19,-14,-9,-4,1,6,11,16,21]:
		b.box(at(p,yaw,x,1.94,1.95),Vector3(.16,5,.27),DARK,yaw)
	b.box(at(p,yaw,0,12.2,-26),Vector3(36,15,38),Color("b6b7b7"),yaw)
	b.box(at(p,yaw,-13,4.04,3.),Vector3(14,.22,4.23),DARK,yaw)
	for x in [-16.,-11.]:
		doors(b,at(p,yaw,x,.02,2.94),yaw)
	b.box(at(p,yaw,12,9,2.61),Vector3(15.8,1.86,.5),DARK,yaw+.123)
	sign_text(parent,at(p,yaw,12,9,2.92),yaw+.123,"КИНО     •     КАФЕ     •     МАГАЗИНЫ",.57,LIGHT,140)
	sign_text(parent,at(p,yaw,1.2,13.44,3.49),yaw,"Байконур",2.34,DARK,250)
	sign_text(parent,at(p,yaw,1.2,11.61,3.46),yaw,"место встречи",.84,DARK,180)
	for j in 4:
		var q=at(p,yaw,1.5+j*4.85,0,6.7)
		add(groups,"terrace",region.point(Vector2(q.x,q.z),.05),yaw)
	for i in [-1,1]:
		for j in 3:
			var q=at(p,yaw,(j*5+8)*i,0,10.8)
			q=region.point(Vector2(q.x,q.z),.06)
			add(groups,"bench",q,yaw)
			add(groups,"planter",at(q,yaw,0,0,-1),yaw)
			add(groups,"light",at(q,yaw,2,0,0),yaw)

func shops(b,parent,shop_groups):
	var yaw=.2685
	var p=region.point(STORE)
	paving(b,STORE+Vector2(1.3,4.7),yaw,Vector2(86,9.8),Color("aea69c"),.044)
	curtain(b,at(p,yaw,0,-1,.28),yaw,84.7,4.6,56,0.)
	for i in range(-42,43,4):
		b.box(at(p,yaw,i,1.51,.68),Vector3(.43,4.4,.86),MILK,yaw)
	b.box(at(p,yaw,0,3.81,.66),Vector3(85,1.35,1.51),Color("147d56"),yaw)
	b.box(at(p,yaw,0,4.61,.61),Vector3(85,.25,1.74),MILK,yaw)
	for x in [-32,-16,-4,12,28]:
		doors(b,at(p,yaw,x,-.11,.5),yaw)
	for x in [-38,-22,3,20,37]:
		var q=at(p,yaw,x,0,2.4)
		add(shop_groups,"planter",region.point(Vector2(q.x,q.z),.05),yaw)
	for row in [[-29,"АПТЕКА"],[-5,"АТЕЛЬЕ"],[24,"ЧАЙХАНА"]]:
		sign_text(parent,at(p,yaw,row[0],3.79,1.47),yaw,row[1],.82,LIGHT)
	var side=region.point(Vector2(-1604.5,1300.65))
	curtain(b,at(side,yaw+PI/2,0,-1,.16),yaw+PI/2,16,4.62,10,0.)
	b.box(at(side,yaw+PI/2,0,3.83,.6),Vector3(16.4,1.3,1.5),Color("147d56"),yaw+PI/2)
	sign_text(parent,at(side,yaw+PI/2,0,3.82,1.42),yaw+PI/2,"ОТРАДНОЕ",.83,LIGHT)

func theatre(b,parent,groups):
	var yaw=-.515
	var p=region.point(STAGE)
	paving(b,STAGE+Vector2(-7.3,13),yaw,Vector2(38,32),Color("beae95"))
	# Timber fins, a dark proscenium and stepped apron.
	b.box(at(p,yaw,0,3,.41),Vector3(18,6.4,.93),Color("252b35"),yaw)
	for i in 5:
		b.box(at(p,yaw,0,.09+i*.16,5-i*.35),Vector3(15,.24+i*.32,2),Color("ad734e"),yaw)
	b.box(at(p,yaw,0,.42,1.9),Vector3(21,.89,4.2),Street.WOOD,yaw)
	b.box(at(p,yaw,0,6.45,-.65),Vector3(22,.56,13),Color("716253"),yaw)
	b.box(at(p,yaw,0,6.48,5.9),Vector3(22,1.12,.34),Street.WOOD,yaw)
	for side in [-1,1]:
		for j in 10:
			b.box(at(p,yaw,side*(7+j*.35),3.4,3.9-j*.24),Vector3(.23,5.86,1.76),Street.WOOD,yaw)
		b.box(at(p,yaw,side*6.1,2.4,1.6),Vector3(1,3,1.04),DARK,yaw)
		for i in 6:
			var pt=at(p,yaw,side*12,0,i*3+7)
			add(groups,"bench",region.point(Vector2(pt.x,pt.z),.06),yaw-PI*.5*side)
			if i%2==0: add(groups,"light",region.point(Vector2(pt.x,pt.z)+Vector2(0,1.48)),yaw)
	for x in range(-6,7,2):
		b.box(at(p,yaw,x,5.86,3.4),Vector3(.46,.44,.53),DARK,yaw)
		b.box(at(p,yaw,x,5.81,3.68),Vector3(.31,.28,.06),LIGHT,yaw,true)
	sign_text(parent,at(p,yaw,0,3.59,1),yaw,"П А Р К\nОТРАДНОЕ",1.17,LIGHT)

func boulevard(id,b,parent,groups):
	# The central avenue follows the parallel paths north-east of the round plaza.
	var start=Vector2(-1342.5,1152)
	var dir=Vector2(.49,-.872).normalized()
	var normal=Vector2(-dir.y,dir.x)
	var yaw=atan2(normal.x,normal.y)
	for i in 19:
		var center=start+dir*(21+i*17)
		if not owns(id,center): continue
		paving(b,center,yaw+PI/2,Vector2(9.5,17.1),Color("c7b9a5"),.08)
		if i==7: continue
		for s in [-1,1]:
			var face=yaw if s<0 else yaw+PI
			var point=center+normal*s*5.65
			add(groups,"light",region.point(point),face)
			add(groups,"bench",region.point(point+dir*2.3),face)
			if i%3==0:
				var p=region.point(point+dir*6.3)
				b.box(at(p,face,0,1,0),Vector3(1.53,2.28,.23),Street.WOOD,face)
				b.box(at(p,face,0,1.25,.14),Vector3(1.35,1.55,.04),MILK,face)
				b.box(at(p,face,0,1.84,.18),Vector3(1.38,.32,.05),Color("176255"),face)
				sign_text(parent,at(p,face,0,1.84,.22),face,"ОТРАДНОЕ",.134,LIGHT,38)
				for j in 6: b.box(at(p,face,0,1.41-j*.12,.17),Vector3(1,.021,.045),DARK,face)
	if owns(id,start):
		for i in 32:
			var angle=TAU*i/32
			var q=start+Vector2.RIGHT.rotated(angle)*14
			paving(b,q,-angle,Vector2(6,3.45),Color("c3ab90"),.076)
			if i%4==0: add(groups,"light",region.point(start+Vector2.RIGHT.rotated(angle)*18),angle)

func crossing(b,_parent):
	var yaw=PI/2+.275
	var across=Vector2(.271,.963)
	for road_id in 2:
		var center=ROAD+across*road_id*14.6
		for j in range(-4,5):
			paving(b,center+across*j,yaw,Vector2(.49,4.6),MILK,.155,4)
		var view=yaw+PI*road_id
		var pole=center+across*(-5.45 if road_id==0 else 5.45)
		var p=region.point(pole)
		b.box(p+Vector3.UP*3.14,Vector3(.14,6.28,.14),METAL,view)
		b.box(at(p,view,-2.76,6.22,0),Vector3(5.7,.15,.14),METAL,view)
		for x in [0,-5.5]:
			var y=3.99 if x==0 else 5.49
			b.box(at(p,view,x,y,0),Vector3(.52,1.41,.28),Color("161d25"),view)
			for j in 3:
				var h=y+.435-j*.435
				b.box(at(p,view,x,h+.194,.251),Vector3(.4,.04,.32),DARK,view)
				b.kind=Vector2(11,j)
				b.tint=[Color("fa2424"),Color("ffc12c"),Color("11f588")][j]
				b.quad(at(p,view,x-.17,h-.17,.154),at(p,view,x+.17,h-.17,.154),at(p,view,x+.17,h+.17,.154),at(p,view,x-.17,h+.17,.154),Vector3.BACK.rotated(Vector3.UP,view))
		for x in [0,-3.5]:
			var h=2.66 if x==0 else 5.62
			b.box(at(p,view,x,h,.04),Vector3(1.06,1.06,.1),Color("def43b"),view)
			b.box(at(p,view,x,h,.1),Vector3(.85,.85,.045),Color("1257b8"),view)
			b.tint=Color.WHITE
			b.tri(at(p,view,x-.37,h-.31,.14),at(p,view,x,h+.35,.14),at(p,view,x+.37,h-.31,.14))
			b.box(at(p,view,x,h+.097,.16),Vector3(.074,.077,.02),DARK,view)
			b.box(at(p,view,x,h-.027,.16),Vector3(.076,.171,.02),DARK,view)
			for s in [-1,1]:
				b.box(at(p,view,x+s*.068,h-.16,.16),Vector3(.054,.147,.02),DARK,view)
				b.box(at(p,view,x+s*.064,h-.077,.16),Vector3(.124,.047,.02),DARK,view)
				b.box(at(p,view,x+s*.16,h-.237,.16),Vector3(.143,.031,.02),DARK,view)
		for side in [-1,1]:
			var pos=center+across*(side*2.19)
			var along=Vector2(sin(view),cos(view))
			paving(b,pos+along*10,view,Vector2(.17,3.35),MILK,.158,4)
			for i in range(-1,2):
				paving(b,pos+along*(8.4+abs(i)*.32)+across*i*.26,view,Vector2(.185,.86),MILK,.159,4)
		paving(b,center+Vector2(sin(view),cos(view))*5,view,Vector2(8.82,.38),MILK,.16,4)
	for s in [-1,1]:
		var start=Vector2(-1614,1380)+across*s*1.3
		for i in 14:
			var p=region.point(start+Vector2(-1.93,.49)*i)
			b.box(p+Vector3.UP*.5,Vector3(.065,1.05,.065),METAL)
			for h in [.32,.94]: b.box(p+Vector3.UP*h,Vector3(2,.06,.06),METAL,.249)

func clearance(q):
	if Otrada.nearby(q) and (Otrada.in_water(q,1.6) or Otrada.on_bridge(q,1.)): return true
	if q.x> -1800 and q.x< -870 and q.y>520 and q.y<1450:
		if (q-BAIK).rotated(.521).abs().x<25 and absf((q-BAIK).rotated(.521).y-14)<16: return true
		var plaza=(q-STAGE).rotated(.515)
		if absf(plaza.x)<18 and absf(plaza.y-14)<17: return true
		var avenue=(q-Vector2(-1342.5,1152)).rotated(-.512)
		if absf(avenue.x)<6 and avenue.y<0 and avenue.y> -341: return true
		if (q-FORT).rotated(.514).abs().x<83 and absf((q-FORT).rotated(.514).y+41)<43: return true
	return false

# These are illustrative plantings. Positive height keeps them visible on low.
func greens(id,rows):
	Otrada.grove(self,id,rows)
	if id.x< -8 or id.x> -4 or id.y<2 or id.y>5: return
	var rng=RandomNumberGenerator.new()
	rng.seed=4623
	for span in [[Vector2(-1630,1387),Vector2(-1825,1438),19],[Vector2(-1584,1374),Vector2(-1515,1355),7],[Vector2(-1640,1330),Vector2(-1817,1378),16],[Vector2(-1546,1322),Vector2(-1493,1310),5],[Vector2(-1581,1305),Vector2(-1555,1259),6],[Vector2(-1350,1144),Vector2(-1190,868),29],[Vector2(-1330,1157),Vector2(-1172,878),29],[Vector2(-1214,1020),Vector2(-1189,975),7],[Vector2(-1175,1029),Vector2(-1153,996),6]]:
		for i in span[2]:
			var p=span[0].lerp(span[1],float(i)/span[2])+Vector2(rng.randf(),rng.randf())
			var h=rng.randf_range(8.5,16)
			if owns(id,p):
				rows.append([p.x,p.y,h])
				if i%3: rows.append([p.x+1.75,p.y+1.1,2.65])
