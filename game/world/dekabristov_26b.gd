extends RefCounted
## Flat-roofed courtyard outbuilding, with asymmetric faces observed in 2025.
const Frame=preload("res://world/street_frame.gd")
const CELL:=Vector2i(-4,4)
const KEY="-762.0,1052.9"
const RING=[-762.0,1052.9,-783.4,1039.1,-790.2,1049.8,-768.7,1063.2]
const TOP:=4.
const BAND=Color("b9ad90")
const END=Color("719ca8")
const LONG=Color("91a6aa")
const DOOR=Color("838b88")
const OUTLINE=Color("656c64")
const TRIM=Color("6c7977")

static func matches(p:Array)->bool:
	if p[0]!=TOP or p[1]!=0. or p[3].size()!=1 or p[3][0]!=4 or p[4].size()!=RING.size():return false
	for i in RING.size():
		if absf(float(p[4][i])-RING[i])>.047:return false
	return true

static func build(b,entry,ring:PackedVector2Array,p:Array,region,key:String,edits:Dictionary,letters,far:bool)->bool:
	if key!=KEY or not matches(p):return false
	var base:float=region.altitude((ring[1]+ring[2])*.5)
	for i in 4:
		var a:=ring[i]
		var q:=ring[(i+1)%4]
		var n:=Vector2(a.y-q.y,q.x-a.x).normalized()
		var c:=(a+q)*.5
		var f:=Frame.new(b,Vector3(c.x,base,c.y),atan2(n.x,n.y),letters)
		var wall:=Color(edits.get(KEY,(END if i==1 else LONG).to_html(false)))
		var low:float=minf(region.altitude(a),region.altitude(q))-base-.31
		var w:=a.distance_to(q)
		const BREAK:=2.84
		f.panel(0.,(BREAK+low)*.5,0.,w,BREAK-low,wall)
		f.panel(0.,(1.28+low)*.5,.019,w,1.28-low,wall.lightened(.16))
		f.panel(0.,(TOP+BREAK)*.5,0.,w,TOP-BREAK,BAND)
		f.box(0.,TOP-.048,.054,w+.09,.093,.174,TRIM)
		f.panel(0.,BREAK+.033,.022,w,.074,BAND.darkened(.39))
		f.panel(0.,BREAK+.62,.019,w,.027,BAND.darkened(.12))
		if (i==1 or i==2) and not far:
			var blocks:=ceili(w/1.65)
			for j in blocks:
				var xx:float=(float(j)+.5)*w/blocks-w*.5
				f.panel(xx,3.413,.024,w/blocks*.44,.079,BAND.darkened((j%3)*.028+.04))
				if j%3==1:f.panel(xx,.93,.024,.033,1.85,wall.darkened(.10))
		if i==2:
			door(f,-w*.241,2.36,2.52,far,true)
			f.plate(-w*.431,2.26,.050,"26Б","ДЕКАБРИСТОВ")
		elif i==1:
			door(f,-w*.065,.94,1.98,far,false)
	b.kind=Vector2(4,0)
	b.tint=Color("676c65")
	for j in range(0,p[5].size(),3):
		var a:=ring[int(p[5][j])]
		var q:=ring[int(p[5][j+1])]
		var e:=ring[int(p[5][j+2])]
		b.tri(Vector3(a.x,base+TOP,a.y),Vector3(q.x,base+TOP,q.y),Vector3(e.x,base+TOP,e.y))
	entry.walls.append([[ring],key,LONG,TOP])
	return true

static func door(f:Frame,x:float,w:float,h:float,far:bool,wide:bool):
	f.panel(x,h*.5+.055,.042,w+.096,h+.10,OUTLINE)
	f.panel(x,h*.5+.056,.067,w,h,DOOR.lightened(.11) if wide else DOOR)
	if wide:f.panel(x,h*.50+.056,.071,.034,h-.03,OUTLINE)
	f.box(x,h+.12,.209,w+.23,.053,.347,Color("746558"))
	if wide:
		f.panel(x,h+.337,.044,.45,.29,TRIM)
		if not far:
			for j in 5:f.panel(x,h+.215+float(j)*.055,.068,.34,.023,OUTLINE)
	if not far:
		f.box(x+w*.24,1.05,.085,.066,.129,.060,TRIM)
		for s in [-1.,1.]:f.box(x+s*w*.47,h+.065,.122,.028,.16,.198,OUTLINE)
