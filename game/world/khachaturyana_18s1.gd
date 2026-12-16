extends RefCounted
## Small courtyard service structure, not the no.18 residential slab or 18A.
const Frame=preload("res://world/street_frame.gd")
const DEK_CELL:=Vector2i(-3,3)
const DEK_KEY="-747.3,988.5"
const DEK_RING=[-747.3,988.5,-755.6,984.5,-758.7,990.5,-750.3,994.6]
const DEK_TOP:=3.12
const DEK_WALL=Color("b3b9be")
const CELL:=Vector2i(-4,3)
const KEY="-966.1,944.0"
const OUTLINE=[-966.1,944.0,-969.7,950.0,-962.7,954.0,-959.4,948.0]
const TOP:=3.21
const WALL=Color("a1a8ad")
const BLUE=Color("255b87")
const TRIM=Color("4f5b62")
const STEEL=Color("89979c")
const VOID=Color("34454d")

static func matches(poly:Array,shape:Array=OUTLINE)->bool:
	if poly[0]!=4. or poly[1]!=0. or poly[3].size()!=1 or poly[3][0]!=4 or poly[4].size()!=shape.size():return false
	for i in shape.size():
		if absf(float(poly[4][i])-float(shape[i]))>.046:return false
	return true

static func build(b,entry,ring:PackedVector2Array,poly:Array,region,key:String,edits:Dictionary,distant:bool)->bool:
	if key!=KEY or not matches(poly):return false
	var datum:float=region.altitude(ring[0])
	var wall:=Color(edits.get(key,WALL.to_html(false)))
	for i in ring.size():
		var a:=ring[i]
		var d:=ring[(i+1)%ring.size()]
		var n:=Vector2(a.y-d.y,d.x-a.x).normalized()
		var c:=(a+d)*.5
		var f:=Frame.new(b,Vector3(c.x,datum,c.y),atan2(n.x,n.y))
		var low:float=minf(region.altitude(a),region.altitude(d))-datum-.3
		var w:=a.distance_to(d)
		f.panel(0.,(TOP+low)*.5,0.,w,TOP-low,wall,4 if distant else 8,1.,Vector2(w,TOP-low))
		f.panel(0.,(.29+low)*.5,.021,w,.29-low,TRIM)
		f.box(0.,TOP-.06,.075,w+.16,.12,.21,STEEL.darkened(.14))
		if i in [0,1]:
			# The prominent painted corner turns onto both facing sides.
			var x:float=(1. if i==0 else -1.)*(w*.5-.28)
			f.panel(x,1.59,.026,.56,3.18,BLUE.darkened(.065))
		if i==0:
			f.panel(.45,1.07,.038,.91,2.13,TRIM)
			f.panel(.45,1.05,.061,.82,2.04,BLUE)
			if not distant:f.box(.71,.99,.09,.044,.138,.045,STEEL)
			vent(f,-.25,2.565,.35,.55,distant)
			vent(f,.45,2.565,.78,.55,distant)
			vent(f,1.16,2.565,.35,.55,distant)
		elif i==1:
			gate(f,-1.58,2.05,distant)
			gate(f,1.68,1.91,distant)
	b.kind=Vector2(4,0)
	b.tint=Color("657078")
	for i in range(0,poly[5].size(),3):
		var a:=ring[int(poly[5][i])]
		var d:=ring[int(poly[5][i+1])]
		var e:=ring[int(poly[5][i+2])]
		b.tri(Vector3(a.x,datum+TOP,a.y),Vector3(d.x,datum+TOP,d.y),Vector3(e.x,datum+TOP,e.y))
	entry.walls.append([[ring],key,wall,TOP])
	return true

static func gate(f:Frame,x:float,w:float,distant:bool):
	f.box(x,1.294,.027,w+.12,2.556,.054,TRIM)
	f.panel(x,1.295,.062,w,2.414,BLUE)
	f.panel(x,1.305,.074,.047,2.398,BLUE.darkened(.31))
	for side in [-1,1]:
		var u:float=x+side*w*.25
		vent(f,u,2.16,w*.42,.41,distant,BLUE.darkened(.12))
		if not distant:
			f.box(u+side*w*.18,1.2,.084,.055,.161,.045,BLUE.lightened(.15))
			f.box(u-side*w*.16,1.06,.085,.059,.119,.043,TRIM)

static func vent(f:Frame,x:float,y:float,w:float,h:float,distant:bool,frame_color:Color=STEEL):
	f.panel(x,y,.077,w,h,frame_color)
	f.panel(x,y,.084,w-.08,h-.066,VOID)
	if distant:return
	for i in 6:
		var z:float=y+h*(float(i+1)/7.-.5)
		f.box(x,z,.092,w-.087,.025,.024,frame_color.lightened(.095))

# Same low service-building vocabulary, but independently verified trim
# and different openings at Dekabristov 24A s1. Never colorize all small blocks.
static func build_dek(b,entry,ring:PackedVector2Array,poly:Array,region,key:String,edits:Dictionary,letters,far:bool)->bool:
	if key!=DEK_KEY or not matches(poly,DEK_RING):return false
	var base:float=region.altitude(ring[2])
	var wall:=Color(edits.get(DEK_KEY,DEK_WALL.to_html(false)))
	for i in 4:
		var a:=ring[i]
		var z:=ring[(i+1)%4]
		var n:=Vector2(a.y-z.y,z.x-a.x).normalized()
		var c:=(a+z)*.5
		var f:=Frame.new(b,Vector3(c.x,base,c.y),atan2(n.x,n.y),letters)
		var lo:float=minf(region.altitude(a),region.altitude(z))-base-.29
		var w:=a.distance_to(z)
		var col:=wall.darkened(.12) if i==1 else wall
		f.panel(0.,(DEK_TOP+lo)*.5,0.,w,DEK_TOP-lo,col)
		f.panel(0.,(.35+lo)*.5,.017,w,.35-lo,TRIM)
		f.box(0.,DEK_TOP-.045,.071,w+.14,.09,.18,Color("536064"))
		if i==1 or i==2:
			var corner:float=(1. if i==1 else -1.)*(w*.5-.29)
			f.panel(corner,1.61,.024,.58,2.98,BLUE.darkened(.04))
		if i==1:
			dek_louvre(f,w*.226,w*.36,far)
			dek_louvre(f,-w*.248,w*.29,far)
		elif i==2:
			f.panel(w*.5-.184,1.61,.022,.30,2.98,BLUE.darkened(.06))
			dek_door(f,w*.037,.82,far,false)
			dek_door(f,w*.299,1.16,far,true)
			f.plate(-w*.345,2.56,.040,"24А с1")
	b.kind=Vector2(4,0)
	b.tint=Color("596363")
	for i in range(0,poly[5].size(),3):
		var a:=ring[int(poly[5][i])]
		var z:=ring[int(poly[5][i+1])]
		var e:=ring[int(poly[5][i+2])]
		b.tri(Vector3(a.x,base+DEK_TOP,a.y),Vector3(z.x,base+DEK_TOP,z.y),Vector3(e.x,base+DEK_TOP,e.y))
	entry.walls.append([[ring],DEK_KEY,wall,DEK_TOP])
	return true

static func dek_louvre(f:Frame,x:float,w:float,far:bool):
	f.panel(x,2.073,.036,w+.055,.59,TRIM.darkened(.23))
	f.panel(x,2.073,.051,w,.53,BLUE.darkened(.28))
	if not far:
		for i in 6:f.box(x,1.84+float(i)*.07,.061,w-.03,.025,.026,BLUE.darkened(.14))

static func dek_door(f:Frame,x:float,w:float,far:bool,double:bool):
	f.panel(x,1.067,.035,w+.054,2.16,TRIM)
	f.panel(x,1.067,.058,w,2.08,BLUE)
	if double:f.panel(x,1.067,.073,.036,2.073,TRIM.darkened(.27))
	if not far:f.box(x+w*.27,1.01,.076,.035,.127,.037,STEEL)
