extends RefCounted
## The observed south wall only, not the retail row at Khachaturyana 20A.
const Frame=preload("res://world/street_frame.gd")
const CELL:=Vector2i(-4,3)
const KEY="-784.1,840.8"
const RING=[-784.1,840.8,-791.2,853.8,-770.4,864.9,-763.3,851.8]
const TOP:=4.
const TILE=Color("b0b2a8")
const EDGE=Color("777d75")
const GATE=Color("969c98")
const FOOT=Color("8b9084")

static func matches(p:Array)->bool:
	if p[0]!=TOP or p[1]!=0. or p[3].size()!=1 or p[3][0]!=4 or p[4].size()!=RING.size():return false
	for i in RING.size():
		if absf(float(p[4][i])-RING[i])>.045:return false
	return true

static func build(b,entry,ring:PackedVector2Array,p:Array,region,key:String,edits:Dictionary,far:bool)->bool:
	if key!=KEY or not matches(p):return false
	var base:float=region.altitude((ring[1]+ring[2])*.5)
	var paint:=Color(edits.get(KEY,TILE.to_html(false)))
	for i in 4:
		var m:=ring[i]
		var n:=ring[(i+1)%4]
		var dir:=Vector2(m.y-n.y,n.x-m.x).normalized()
		var mid:=(m+n)*.5
		var f:=Frame.new(b,Vector3(mid.x,base,mid.y),atan2(dir.x,dir.y))
		var lo:float=minf(region.altitude(m),region.altitude(n))-base-.36
		var w:=m.distance_to(n)
		if i==1:
			wall(f,w,lo,paint,far)
		else:
			f.panel(0.,(TOP+lo)*.5,0.,w,TOP-lo,paint.darkened(.075))
			f.panel(0.,(.66+lo)*.5,.017,w,.66-lo,FOOT)
		f.box(0.,TOP-.049,.059,w+.09,.093,.174,EDGE)
	b.kind=Vector2(4,0)
	b.tint=Color("616761")
	for j in range(0,p[5].size(),3):
		var m:=ring[int(p[5][j])]
		var n:=ring[int(p[5][j+1])]
		var o:=ring[int(p[5][j+2])]
		b.tri(Vector3(m.x,base+TOP,m.y),Vector3(n.x,base+TOP,n.y),Vector3(o.x,base+TOP,o.y))
	entry.walls.append([[ring],key,paint,TOP])
	return true

static func wall(f:Frame,w:float,lo:float,paint:Color,far:bool):
	f.panel(0.,(TOP+lo)*.5,0.,w,TOP-lo,paint,4 if far else 8,1.,Vector2(w,TOP-lo))
	f.panel(0.,(.63+lo)*.5,.014,w,.63-lo,FOOT)
	f.panel(0.,.643,.017,w,.024,EDGE)
	f.box(0.,2.998,.059,w+.035,.093,.146,EDGE)
	f.panel(0.,3.015,.136,w,.022,FOOT)
	for j in range(1,7):
		var x:float=(float(j)/7.-.5)*w
		f.panel(x,2.039,.021,.026,3.79,EDGE.lightened(.26))
	var x:float=-w*.331
	f.panel(x,1.451,.047,2.86,2.89,EDGE.darkened(.07))
	f.panel(x,1.452,.062,2.73,2.76,GATE)
	f.panel(x,1.452,.072,.033,2.76,EDGE)
	if not far:
		for s in [-1.,1.]:
			for y in [.55,2.35]:f.box(x+s*1.288,y,.092,.081,.132,.049,EDGE)
		f.box(x+.179,1.12,.097,.063,.189,.052,EDGE)
		f.panel(w*.442,.872,.027,.394,.232,paint.lightened(.10))
