extends RefCounted
## A 2025 outdoor enclosure on the parcel marked вл18Б, not the nearby 18с1.
const F=preload("res://world/street_frame.gd")
const CELL:=Vector2i(-4,4)
const KEY="-821.6,1063.9"
const RING=[-821.6,1063.9,-839.7,1053.5,-844.4,1061.9,-826.3,1072.3]
const FENCE:=2.16
const HEIGHT:=2.78
const METAL=Color("82918d")
const FRAME=Color("596963")
const INK=Color("657970")
const SHED=Color("546c6d")
const ROOF=Color("414f4c")
const RED=Color("97615a")

static func matches(p:Array)->bool:
	if p[0]!=4. or p[1]!=0. or p[3].size()!=1 or p[3][0]!=4 or p[4].size()!=RING.size():return false
	for i in RING.size():
		if absf(float(p[4][i])-RING[i])>.046:return false
	return true

static func build(b,entry,ring:PackedVector2Array,p:Array,region,key:String,edits:Dictionary,far:bool)->bool:
	if key!=KEY or not matches(p):return false
	var paint:=Color(edits.get(KEY,METAL.to_html(false)))
	var center:=(ring[0]+ring[2])*.5
	var base:float=region.altitude(center)
	for i in 4:
		var a:=ring[i]
		var z:=ring[(i+1)%4]
		var n:=Vector2(a.y-z.y,z.x-a.x).normalized()
		var q:=(a+z)*.5
		var frame:=F.new(b,Vector3(q.x,base,q.y),atan2(n.x,n.y))
		barrier(frame,region,a.distance_to(z),paint,i==0 or i==3,i==0,far)
	# Low corrugated unit visible above the screen. Hidden plan and purpose
	# are not known; this is a simple interior mass, not a modeled facility.
	var axis:=(ring[0]-ring[1]).normalized()
	var front:=Vector2(-axis.y,axis.x)
	var angle:=atan2(front.x,front.y)
	var c:=center+axis*(-1.13)+front*(-.20)
	var shed:=F.new(b,Vector3(c.x,base,c.y),angle)
	shed.box(0.,1.29,0.,12.4,2.57,4.1,SHED)
	shed.box(0.,2.643,0.,12.59,.144,4.23,ROOF)
	shed.box(-4.14,2.694,1.59,2.86,.038,1.02,SHED.lightened(.17))
	if not far:
		for i in 34:
			var x:float=(float(i)-16.5)*.351
			shed.panel(x,1.96,2.059,.035,1.16,SHED.lightened(.09))
			shed.panel(x,1.96,-2.058,.035,1.16,SHED.darkened(.12))
		shed.box(4.9,2.08,2.062,1.46,.95,.057,SHED.darkened(.23))
	entry.walls.append([[ring],KEY,paint,FENCE])
	return true

static func barrier(f:F,region,w:float,paint:Color,photo_side:bool,long_side:bool,far:bool):
	var n:=roundi(w/2.18)
	var dw:=w/n
	for i in n:
		var x:float=(float(i)+.5)*dw-w*.5
		var v:=f.at(x,0.,0.)
		var ground:float=region.altitude(Vector2(v.x,v.z))-f.origin.y
		var h:=FENCE+ground
		var gate:=long_side and i in [4,5]
		var rim:=RED if gate else FRAME
		f.box(x,ground+.055,0.,dw+.019,.13,.22,FRAME.darkened(.16))
		f.box(x,ground+1.123,0.,dw-.048,2.02,.038,paint.darkened((i%4)*.015))
		f.box(x-dw*.5+.011,ground+1.16,.028,.052,2.24,.057,rim)
		f.box(x,h-.02,.028,dw-.048,.042,.066,rim)
		if photo_side and not far:
			f.box(x,ground+.123,.028,dw-.051,.043,.057,rim)
			botany(f,x,ground,dw)
			if i%3==1 or gate:f.box(x-dw*.222,h-.09,.056,.085,.068,.050,RED.lightened(.17))
	f.box(w*.5-.011,1.16,.029,.054,2.24,.057,FRAME)

static func botany(f:F,x:float,ground:float,w:float):
	var bot:=ground+.31
	# Sparse, low-contrast stippled foliage evokes the photographed
	# perforated leaf pattern without embedding the reference photograph.
	f.bar(x,bot,x+.04,bot+1.41,.022,.031,INK)
	for level in 4:
		var y:=bot+.23+float(level)*.251
		for side in [-1.,1.]:
			var dy:=.206+float(level%2)*.025
			var dx:float=side*w*(.295-float(level)*.033)
			f.bar(x,y,x+dx,y+dy,.022,.026,INK)
			for j in 4:
				var t:float=(float(j)+1.)/4.5
				var a:=x+dx*t
				var c:=y+dy*t
				f.bar(a,c,a+side*.125,c+.115,.023,.024,INK)
			f.panel(x+dx,y+dy,.025,.059,.047,INK)
