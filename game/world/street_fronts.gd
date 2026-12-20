extends RefCounted
## Address-specific treatments are deliberately separate from the fallback
## apartment kit. All original collision polygons and paint keys survive.
const F = preload("res://world/street_frame.gd")
const SevernyTowers = preload("res://world/severny_towers.gd")
const Housing = preload("res://world/housing_detail.gd")
const Batch = preload("res://world/batch.gd")
const STEEL = Color("86959d")
const MILK = Color("e5e6e1")
const DARK = Color("273749")
const BLUE = Color("45769e")
const SEA = Color("4eada7")
const BRICK = Color("904139")
const WOOD = Color("d9974e")
const SANN = 27505455
const KH = 27861505
const SEV = 27505444
const OTR = 153269022
const DEK = 27503490
const RIBBONS = [SEV,OTR,1212393299]
var city
var on_housing:Callable # Optional census of built elevations for headless audits.

func _init(owner):
	city = owner

static func lookup(entry, key, xy):
	for m in entry.get("fronts",{}).get(key,[]):
		if m.next[0]==xy[2] and m.next[1]==xy[3]: return m
	return {}

static func shade(m,original):
	var colors={"white":"d4d4cd","lightgrey":"c7cbd1","grey":"a4a7a7","brown":"a97761","beige":"d6c7ae","yellow":"dbc485","red":"ad6654","green":"6b9374","blue":"6791af","orange":"ce8459"}
	var code:String=m.get("colour","").get_slice(";",0).to_lower()
	if m.kind=="apartments": original=[Color("c6c9c7"),Color("d6cfc2"),Color("c5c4bf"),Color("d5d7d4")][int(m.osm)%4]
	if m.get("material","")=="brick" or Housing.address(m) in [Housing.BRICK,Housing.BAY]: original=Color("bd9279")
	return Color.from_string(colors.get(code,code),original) if code!="" else original

func kit(entry,key,frame,x,y,z):
	var d=city.district
	if not d.props.has(key):
		var batch=Batch.new()
		var f=F.new(batch)
		if key=="compressor":
			f.box(0,0,.21,.85,.57,.42,MILK)
			f.disc(-.113,0,.434,.223,Color("405264"),12)
			for j in range(-3,4):
				f.panel(-.113,j*.055,.445,.39-abs(j)*.038,.018,STEEL)
			f.panel(.258,.122,.435,.142,.052,BLUE)
			for k in [-1,1]: f.box(k*.28,-.31,.211,.042,.061,.484,DARK)
		else:
			var paint:Color={"turquoise":SEA,"green":Color("3e6d5c"),"rust":BRICK,"slate":Color("516b84")}[key]
			f.box(0,1.31,.105,3.35,2.88,.23,paint)
			f.box(0,.084,.901,3.28,.24,1.804,Color("a7a7a1"))
			f.box(0,.036,1.969,3.35,.141,.396,STEEL)
			f.box(0,1.39,.314,2.24,2.478,.217,DARK)
			f.panel(-.333,1.356,.434,1.288,2.259,paint.darkened(.32))
			f.panel(.737,1.553,.435,.558,1.859,Color("638aa1"),6)
			f.panel(.736,1.825,.455,.586,.044,DARK)
			f.box(.18,1.28,.504,.052,.521,.083,MILK)
			f.box(1.258,1.374,.263,.194,.343,.093,DARK)
			f.panel(1.265,1.456,.32,.106,.044,Color("a0fbe8"),5)
			f.box(0,2.741,.879,3.618,.219,1.994,paint)
			f.box(0,2.893,.879,3.693,.101,2.038,STEEL)
			f.box(0,2.6,1.175,.86,.071,.192,MILK,true)
			for side in [-1.,1.]:
				for row in [.46,1.71]: f.box(side*1.46,.64,row,.057,.939,.057,STEEL)
				f.box(side*1.46,1.11,1.09,.071,.071,1.41,STEEL)
				f.box(side*1.46,.68,1.09,.047,.047,1.28,STEEL)
		d.props[key]=batch.mesh(city.mat)
	d.add(entry.kits,key,frame.at(x,y,z),frame.yaw)

func frontage(entry,b,m,i,a,d,normal,ring,base,h,tint,refined,distant:=false):
	var w:float=a.distance_to(d)
	if w<1.4: return false
	var p:=Vector2(a.x,a.z)
	var q:=Vector2(d.x,d.z)
	var mid:Vector2=(p+q)*.5
	var n:Vector3=normal
	if Geometry2D.is_point_in_polygon(mid+Vector2(n.x,n.z)*.15,ring): n=-n
	var face=F.new(b,Vector3(mid.x,base,mid.y),atan2(n.x,n.z),city.letters)
	var fine=null if distant else F.new(entry.detail,face.origin,face.yaw,city.letters)
	var id=m
	for other in m.get("others",[]):
		if i in other.edges: id=other
	var osm:=int(id.osm)
	var residential:bool=m.kind in ["apartments","residential","dormitory"] and h>=9.
	var main_wall:bool=residential and w>14.
	var street:bool=osm==KH and w>100. and n.x<-.69
	var levels:int=clampi(int(m.get("floors",roundi(h/3.34))),1,54)
	var pitch:float=h/levels
	var bays:int=maxi(1,roundi(w/(3.14 if levels>12 else 3.28)))
	var full:bool=osm in RIBBONS and w>23. and (osm!=OTR or n.z>.3) and (osm!=1212393299 or n.x>.3)
	var plinth:Color=BRICK if osm==OTR or osm==DEK else tint.darkened(.39)
	var family:int=Housing.NONE
	if residential and osm in SevernyTowers.OSM:
		var tower:int=SevernyTowers.street_face(osm,n,w)
		if tower!=0:
			var grade:float=city.region.altitude(mid)-base
			var door_x:=0.
			if tower==7:
				for door in m.get("doors",[]):
					if int(door[0])==i:
						door_x=(float(door[1])-w*.5)*signf(face.right.dot(d-a))
						break
			SevernyTowers.draw(face,fine,tower,w,h,a.y-base,grade,levels,tint,tint!=shade(m,Color.WHITE),distant,city.region,door_x)
			if on_housing.is_valid(): on_housing.call(osm,Housing.TOWER,true)
			return true
	if residential:
		var bottom:float=a.y-base
		var style:=3 if m.get("material")=="brick" else int(osm%3)
		if main_wall and osm not in RIBBONS and osm!=KH and city.lowrise.limits.has_point(mid) and Geometry2D.is_point_in_polygon(mid,city.lowrise.outline):
			family=Housing.choose(id,m.get("material",""),levels,pitch)
			if family!=Housing.NONE: style=Housing.STYLE[family]
		var finish=Color("d7d8d6") if street else tint
		b.kind=Vector2(26,4 if w<13. else style)
		b.tint=finish
		var up:Vector3=Vector3.UP*(h-bottom)
		b.quad(a,d,d+up,a+up,normal,Vector2(0,bottom/pitch),Vector2(bays,levels))
		face.panel(0,bottom*.5+.354,.047,w,.708-bottom,plinth)
		var ac_depth:=1.112 if full else .095
		if family!=Housing.NONE:
			ac_depth=Housing.draw(face,fine,family,w,bays,pitch,levels,tint,
					m.get("doors",[]),i,signf(face.right.dot(d-a)),distant)
			if on_housing.is_valid(): on_housing.call(osm,family,Housing.address(id)!=Housing.NONE)
		if distant: return true
		face.box(0,h-.044,0,w,.247,.325,tint.lightened(.124))
		if family!=Housing.NONE: Housing.cornice(face,fine,family,w,bays,h,tint)
		if main_wall:
			var step:float=w/bays
			if street:
				khachaturyana(face,w,h,pitch,levels)
			elif full:
				var sections:=maxi(2,roundi(w/8.5))
				for j in sections:
					loggia(face,w*((j+.5)/sections-.5),w/sections-.094,h,pitch,levels,MILK)
			elif family==Housing.NONE:
				var rhythm:=5 if levels<=12 else 4
				for j in range(1+osm%2,bays-1,rhythm):
					loggia(face,-w*.5+(j+.5)*step,step*.975,h,pitch,levels,tint.lightened(.065))
			if w>17.:
				fine.box(-w*.5+.296,h*.5,.157,.13,h,.134,STEEL)
				for level in range(1,levels,5):
					fine.box(-w*.5+.296,level*pitch,.151,.182,.078,.182,DARK)
				for j in range(2,levels,4):
					kit(entry,"compressor",fine,step*(.946-bays*.5),j*pitch+.695,ac_depth)
	if distant: return false
	var has_door:=false
	for door in m.get("doors",[]):
		if osm in [27861397,28086241,28086183,239129146,1514832171,28086246,27861505]: continue
		if int(door[0])!=i or w<2.5 or h<3.1: continue
		var x:float=(door[1]-w*.5)*signf(face.right.dot(d-a))
		var y:float=city.region.altitude(p.lerp(q,door[1]/w))-base+.061
		var key:String="turquoise" if osm in [DEK,SEV] else ["rust","green","slate"][osm%3]
		kit(entry,key,fine,x,y,.044)
		if family!=Housing.NONE: Housing.doorway(fine,family,x,y,tint)
		if str(door[2])!="":
			fine.panel(x-.319,y+2.01,.514,.454,.333,DARK)
			fine.word(x-.319,y+2.01,.538,str(door[2]),.224,.37)
		if not has_door and id.has("number"):
			fine.plate(x-.084,y+2.734,1.946,str(id.number).replace(" ",""),id.get("street",""))
		has_door=true
		var pt:Vector3=fine.at(x,y,1.795)
		entry.paving.append([Vector2(pt.x,pt.z),Vector2(1.92,1.91),fine.yaw])
		if osm==DEK and str(door[2])=="5": bench(fine,x+3.54,y)
	if not has_door and id.has("number") and w>=9. and h>=3. and (residential or refined) and not street:
		fine.plate(w*.5-.81,minf(2.636,h-.426),.112,str(id.number).replace(" ",""),id.get("street",""))
	return residential

static func loggia(f,x,w,h,pitch,levels,tint):
	var height=h-pitch-.119
	var y=pitch+height*.5
	f.panel(x,y,1.113,w,height,tint,27,0.,Vector2(maxi(2,roundi(w/1.19)),levels-1))
	for s in [-1.,1.]: f.box(x+s*(w*.5-.069),y,.544,.139,height,1.124,tint.darkened(.169))
	for v in [pitch,h-.131]: f.box(x,v,.54,w,.143,1.251,tint)

static func bench(f,x,y):
	f.b.seat_line(f.at(x,y+.59,.923),f.yaw+PI,3)
	f.box(x,y+1.63,.122,1.765,1.086,.135,DARK)
	f.panel(x,y+1.614,.205,1.648,.923,MILK)
	for j in 4:
		f.panel(x-.595+j*.393,y+1.617,.217,.333,.727,Color("ccd8dc"))
		f.panel(x-.595+j*.393,y+1.872,.226,.292,.095,BLUE)
	for s in [-.897,.897]: f.box(x+s,y+.261,.86,.136,.51,.516,DARK)
	for j in 4: f.box(x,y+.552,.66+.13*j,2.215,.075,.118,WOOD)
	for j in 3: f.box(x,y+.645+j*.166,.6,2.215,.129,.09,WOOD)

static func khachaturyana(f,w,h,pitch,levels):
	for k in 5:
		var x:float=w*((k+.514)/5.-.5)
		var tall=h-pitch
		f.panel(x,pitch+tall*.5,.089,5.83,tall,BLUE,26,5.,Vector2(1,levels-1))
		for s in [-1,1]:
			f.box(x+s*2.932,pitch+tall*.5,.183,.182,tall,.422,MILK)
			f.panel(x+s*3.84,pitch+tall*.5,.148,1.608,tall,MILK,27,0.,Vector2(2,levels-1))
	f.box(0,1.684,1.131,w,3.697,2.387,Color("aaa9a2"))
	f.panel(0,1.699,2.354,w-.356,3.247,Color("577688"),9,0.,Vector2(roundi(w/1.46),1.))
	f.box(0,3.686,1.55,w,1.163,3.232,Color("a2a8ac"))
	f.box(0,4.304,1.541,w+.102,.163,3.384,MILK)
	for i in 12:
		var x:float=w*((i+.5)/12.-.5)
		f.box(x,1.441,2.438,2.567,2.873,.173,STEEL)
		f.panel(x,1.439,2.541,2.263,2.649,Color("456372"),6)
		f.box(x,1.439,2.578,.099,2.731,.079,MILK)
		f.box(x,.167,2.935,3.336,.268,1.34,STEEL)
	for r in [[.516,"ГАЗПРОМБАНК",MILK,13.],[.619,"АПТЕКА",Color("378342"),7.5],[.692,"ОБУВЬ",Color("1553a2"),5.8],[.752,"WB",Color("a33783"),2.8]]:
		f.word(w*(r[0]-.5),3.637,3.239,r[1],.694,r[3],r[2])
	f.plate(w*.5-2.3,3.71,3.218,"20","улица Хачатуряна")

func sannikova(b,entry,pts,key,h,edits):
	var tint=Color(edits.get(key,"509055"))
	entry.walls.append([[pts],key,tint,h])
	if entry.has("sann_shop"): return
	entry.sann_shop=true
	var center:=Vector2(-1311.,793.85)
	var f=F.new(b,city.region.point(center),atan2(35.5,19.8),city.letters)
	f.box(0,3.57,-14.54,40.656,8.722,29.08,tint)
	f.box(0,8.,-14.526,40.95,.235,29.324,STEEL)
	f.box(0,.137,.077,40.69,1.144,.2,MILK)
	for y in [1.93,5.814]:
		f.panel(0,y,.174,40.329,2.288,Color("486d7e"),9,0.,Vector2(35,1))
		for j in 18: f.box(-19.95+j*2.344,y,.236,.096,2.405,.138,MILK)
		f.box(0,y-1.184,.237,40.562,.138,.323,MILK)
	f.box(0,3.855,.225,40.79,1.525,.498,tint)
	for s in [-5.2,12.6]:
		f.box(s,1.955,.296,3.531,2.701,.34,MILK)
		f.panel(s,1.942,.491,3.275,2.534,Color("233e45"),6)
		f.box(s,1.942,.545,.081,2.534,.083,MILK)
		f.box(s,3.293,1.063,5.28,.192,2.526,Color("2f734d"))
		for k in 5: f.box(s,.349-.099*k,1.024+k*.422,4.47,.31,1.511,Color("999c9c"))
		for j in [-2.,2.]:
			for k in range(0,5,2): f.box(s+j,.956-.121*k,1.+k*.52,.06,1.09,.061,STEEL)
			f.tube(Vector3(s+j,1.487,1.),Vector3(s+j,1.003,3.14),.046,STEEL)
	for j in [[-5.072,"Fix Price",7.716,Color("17569b")],[3.434,"+ АПТЕКИ ГОРЗДРАВ",8.597,Color("188849")],[13.979,"УНИВЕРСАМ АВОСЬКА",11.732,Color("be4337")]]:
		f.box(j[0],3.961,.512,j[2],1.175,.139,j[3])
		f.word(j[0],3.957,.617,j[1],.765,j[2]-.35)
	f.word(-.23,7.449,.101,"ПАРИКМАХЕРСКАЯ №3",.698,12.7)
	f.word(11.909,7.445,.101,"КИБЕРPRIDE",.702,9.43)
	f.box(-14.513,2.426,.479,11.456,4.913,.688,Color("af825c"))
	f.word(-14.522,4.131,.845,"ЗЕМЛЯ и НЕБО",.763,9.798)
	for x in [-17.8,-11.2]:
		f.panel(x,1.77,.841,3.391,2.455,Color("3b5154"),6)
		f.box(x,.407,1.687,1.129,.795,1.069,WOOD)
		f.tube(Vector3(x,.793,1.681),Vector3(x,2.61,1.681),.115,Color("345347"))
		for k in 4:
			var u:=Vector3(x,.775+k*.327,1.681)
			F.Models.limb(b,f.at(u.x,u.y,u.z),f.at(u.x,u.y+.736,u.z),.548-k*.093,.018,Color("325d3e"))
	f.plate(19.361,2.95,.415,"17с2","улица Санникова")
	for x in [1.,3.,17.]: kit(entry,"compressor",f,x,.559,.178)
