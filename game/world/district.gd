extends RefCounted
const Otradnoye=preload("res://world/otradnoye.gd")
const StreetSolids=preload("res://world/street_solids.gd")
const FortDetail=preload("res://world/fort_detail.gd")
const GreenParkCourt=preload("res://world/greenpark_court.gd")
const GreenParkPlaza=preload("res://world/greenpark_plaza.gd")
const NorthTerrace=preload("res://world/north_terrace.gd")
const Otrada=preload("res://world/otrada.gd")
const SannikovaYard=preload("res://world/sannikova_yard.gd")
const SannikovaPlay=preload("res://world/sannikova_play.gd")
const DekSport=preload("res://world/dekabristov_court.gd")
const DekCourts=preload("res://world/dekabristov_court_paving.gd")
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
const Khach7=preload("res://world/khachaturyana_7.gd")
const STORE=Vector2(-1643.2,1319.75)
var region
var mat
var paved=[]
var props={}
var gp_jets=ShaderMaterial.new()
var cars=[]

func _init(source,material):
	region=source
	mat=material
	gp_jets.shader=preload("res://art/greenpark_jets.gdshader")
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

var spending=preload("res://world/build_slice.gd").new()

func populate(id,entry,data,layer:Dictionary={},streets=null):
	paved=entry.get_or_add("paving",[])
	var parent=entry.node
	var b=Batch.new()
	b.support=Batch.Support.new()
	var groups=entry.get("kits",{})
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
			if streets and key=="playground" and point.distance_to(Vector2(-562.3,833.7))<3.:
				streets.play(b,groups,entry,point)
				continue
			if Otradnoye.replaces_fixture(key,point) or SannikovaPlay.replaces_fixture(key,point): continue
			add(groups,key,p,yaw)
			if key=="subway_entrance":
				for side in [0.,PI]:
					sign_text(parent,at(p,yaw,0,4.51,1.6),yaw+side,"М",1.22,Color("f01936"),140)
				if point.distance_to(BAIK)<350:
					sign_text(parent,at(p,yaw,0,3.43,1.78),yaw,"ОТРАДНОЕ",.24,LIGHT,72)
			elif key=="bus_stop":
				if not props.has("shelter_glass"): props.shelter_glass=preload("res://art/shelter.gd").glazing()
				add(groups,"shelter_glass",p,yaw)
				if point.distance_to(Vector2(-1510.,1352.))<48.:
					for side in [-1.,1.]:
						add(groups,"bin",at(p,yaw,side*2.998,0.,.104),yaw)
						add(groups,"planter",at(p,yaw,side*5.425,0.,-.221),yaw)
				if streets and r[4]!="": streets.letters.line(at(p,yaw,0,2.743,.992),yaw,r[4],.135,4.21,LIGHT)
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
	if not await spending.checkpoint(): return
	Otrada.populate(self,id,b,groups)
	DekCourts.build(self,id,entry)
	if id.x>=-9 and id.x<=-6 and id.y>=3 and id.y<=5:
		if streets:SannikovaYard.build(self,id,b,groups,entry,streets)
		if not await spending.checkpoint(): return
		SannikovaPlay.build(self,id,b,groups,entry)
		if not await spending.checkpoint(): return
	if id==DekSport.CELL: DekSport.build(self,b,entry.solids)
	if owns(id,FORT): await fort(b,parent,groups,entry.solids)
	if not await spending.checkpoint(): return
	if owns(id,BAIK):
		baikonur(b,parent,groups)
		forecourt(b,groups)
	if id==GreenParkPlaza.OWNER: GreenParkPlaza.plaza(self,b,entry)
	if id==GreenParkCourt.OWNER:
		GreenParkCourt.build(self,b,entry.solids)
		GreenParkCourt.hedges(self,parent)
	if owns(id,NorthTerrace.CENTER): NorthTerrace.populate(self,b,entry.solids)
	if owns(id,STORE): Khach7.populate(self,b,parent)
	if id.x in [-6,-5] and id.y in [3,4]: await Otradnoye.new(self,b,groups,entry).populate(id)
	if owns(id,ROAD): crossing(b,parent,entry.solids)
	if not await spending.checkpoint(): return
	if streets: streets.build(id,b,groups,entry,layer)
	for key in groups:
		if not await spending.checkpoint(): return
		if key in ["light","bus_stop"]:
			for pose in groups[key]: StreetSolids.fixture(entry.solids,key,pose)
		if not props.has(key): props[key]=Street.prop(key,mat)
		if props[key].has_meta(&"cushions"):
			var row:PackedVector4Array=props[key].get_meta(&"cushions")
			for pose:Transform3D in groups[key]:
				var angle:=atan2(pose.basis.z.x,pose.basis.z.z)
				for seat in row:
					b.seat_line(pose*Vector3(seat.x,seat.y,seat.z),angle+seat.w)
		# Visibility is measured from the centre of the MultiMesh. Keep
		# long median strips in short sections so the near end never pops.
		if key in ["flower_detail","otradnoye_flowers"]:
			var poses:Array=groups[key]
			for start in range(0,poses.size(),14):
				var flowers=Models.instances(parent,props[key],poses.slice(start,start+14))
				flowers.visibility_range_end=(44. if key=="flower_detail" else 105.)+flowers.get_aabb().size.length()*.5
				flowers.visibility_range_end_margin=6.
				flowers.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			continue
		var node=Models.instances(parent,props[key],groups[key])
		if key=="shelter_glass": node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visibility_range_end=240
		node.visibility_range_end_margin=24
	entry.get_or_add("seats",PackedVector4Array())
	entry.seats.append_array(b.seats)
	b.support.finish(entry,b.attach(parent,mat))

# Paving follows the DEM. Subdivision prevents the forecourts cutting through slopes.
func paving(b,center,angle,size,col,height=.04,kind=10):
	paved.append([center,size*.5,angle])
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

func fort(b,parent,groups,solids):
	var facade=FortDetail.new(self,b,parent)
	# A marked row between the curb and the first cross-aisle. Leave room
	# for the centre walk, the crossing, and a clear view of the doors.
	const VehiclePack=preload("res://art/vehicle_pack.gd")
	var parked=[[],[],[],[]]
	var paints=["536775","aba7a2","8d4138","dfded7"]
	for i in range(-26,27):
		var x=i*3.06
		if absf(x+1.)<4.8 or absf(x-48.)<6.2: continue
		var q=facade.ground(x,18.72)
		for sign_ in [-1.,1.]:
			paving(b,facade.ground(x+sign_*1.495,18.72),FortDetail.YAW,Vector2(.066,5.44),Color("dfded3"),.084,4)
		paving(b,facade.ground(x,16.),FortDetail.YAW,Vector2(2.99,.104),Color("dfded3"),.084,4)
		if absi(i*13+4)%9<3: continue
		var kind=absi(i*5+1)%4
		var angle=FortDetail.YAW+(PI if i%3==0 else 0.)+.026*sin(i*3.5)
		parked[kind].append(Transform3D(Basis(Vector3.UP,angle),region.point(q,.086)))
		for j in range(-2,3): StreetSolids.put(solids,q+Vector2.DOWN.rotated(-angle)*(.83*j),1.07)
	for k in 4:
		if not await spending.checkpoint(): return
		if parked[k].is_empty(): continue
		var id="parked-fort-"+str(k)
		if not props.has(id): props[id]=VehiclePack.traffic(Color(paints[k]),k if k<2 else 0)
		var row=Models.instances(parent,props[id],parked[k])
		row.visibility_range_end=257.
	await facade.build(groups)
	if not await spending.checkpoint(): return
	# OSM service aisles fan out across the car park. Park in rows between them.
	var rows=[[],[],[],[]]
	var aisles=[Vector2(-1161,639),Vector2(-1146,647),Vector2(-1132,655),Vector2(-1119,662),Vector2(-1104,670),Vector2(-1090,678),Vector2(-1076,686),Vector2(-1064,696),Vector2(-1048,704)]
	for n in 8:
		for j in 12:
			var q=aisles[n].lerp(aisles[n+1],.5)+Vector2(.483,-.876)*(j*3.2+7.)
			paving(b,q+Vector2(.483,-.876)*1.6,FortDetail.YAW,Vector2(5.46,.11),Color("e2e0d2"),.084,4)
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

func crossing(b,_parent,solids):
	var yaw=PI/2+.275
	var across=Vector2(.271,.963)
	for road_id in 2:
		var center=ROAD+across*road_id*14.6
		for j in range(-4,5):
			paving(b,center+across*j,yaw,Vector2(.49,4.6),MILK,.155,4)
		var view=yaw+PI*road_id
		var pole=center+across*(-5.45 if road_id==0 else 5.45)
		var p=region.point(pole)
		StreetSolids.put(solids,pole,.34)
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
	# Procedural trunk on the paved west approach of Yakushkina 10 lies in the adjacent tile.
	if q==Vector2(-477.,1019.): return true
	if DekSport.clear(q) or SannikovaPlay.clear(q): return true
	if q.distance_squared_to(DekCourts.ISLAND)<13.: return true
	# The synthetic tree at this single point hides the photographed gate.
	# Leave the surrounding crowns and the mapped tree south of the shed.
	if q.distance_squared_to(Vector2(-807.,839.))<3.24: return true
	if q.x>135. and q.x<182. and q.y>1819.6 and q.y<1835.6: return true
	if NorthTerrace.clears(q): return true
	if Otrada.nearby(q) and (Otrada.in_water(q,1.6) or Otrada.on_bridge(q,1.)): return true
	if q.x> -1800 and q.x< -870 and q.y>520 and q.y<1450:
		if (q-BAIK).rotated(.521).abs().x<25 and absf((q-BAIK).rotated(.521).y-14)<16: return true
		if Otradnoye.clear(q,STAGE): return true
		if (q-FORT).rotated(.514).abs().x<83 and absf((q-FORT).rotated(.514).y+41)<43: return true
	return false

# These are illustrative plantings. Positive height keeps them visible on low.
func greens(id,rows):
	if id==DekCourts.C20:
		for i in range(rows.size()-1,-1,-1):
			if Vector2(rows[i][0],rows[i][1]).distance_squared_to(DekCourts.ISLAND)<13.:
				rows.remove_at(i)
		rows.append([DekCourts.ISLAND.x,DekCourts.ISLAND.y,10.4])
	if id==GreenParkCourt.OWNER:
		for i in range(rows.size()-1,-1,-1):
			if GreenParkCourt.replaces_tree(Vector2(rows[i][0],rows[i][1])): rows.remove_at(i)
		GreenParkCourt.greens(rows)
	if id.x==-4 and id.y in [1,2]: NorthTerrace.greens(id,rows)
	Otrada.grove(self,id,rows)
	if id.x in [-6,-5] and id.y in [3,4]: Otradnoye.grove(self,id,rows)
	if id.x< -8 or id.x> -4 or id.y<2 or id.y>5: return
	var rng=RandomNumberGenerator.new()
	rng.seed=4623
	for span in [[Vector2(-1630,1387),Vector2(-1825,1438),19],[Vector2(-1584,1374),Vector2(-1515,1355),7],[Vector2(-1640,1330),Vector2(-1817,1378),16],[Vector2(-1546,1322),Vector2(-1493,1310),5],[Vector2(-1581,1305),Vector2(-1555,1259),6],[Vector2(-1350,1144),Vector2(-1190,868),29],[Vector2(-1330,1157),Vector2(-1172,878),29],[Vector2(-1214,1020),Vector2(-1189,975),7],[Vector2(-1175,1029),Vector2(-1153,996),6]]:
		for i in span[2]:
			var p=span[0].lerp(span[1],float(i)/span[2])+Vector2(rng.randf(),rng.randf())
			var h=rng.randf_range(8.5,16)
			if owns(id,p) and not Otradnoye.clear(p,STAGE):
				rows.append([p.x,p.y,h])
				if i%3: rows.append([p.x+1.75,p.y+1.1,2.65])
