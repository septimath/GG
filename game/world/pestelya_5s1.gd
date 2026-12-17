extends RefCounted
## Low white utility shell with blue door leaves from the photographed NW corner.
const Frame=preload("res://world/street_frame.gd")
const CELL=Vector2i(-3,4)
const KEY="-605.5,1055.9"
const RING=[-605.5,1055.9,-600.8,1047.5,-606.2,1044.8,-610.6,1053.2]
const H=2.92
const WHITE=Color("d1d1c6")
const BLUE=Color("215e97")
const BASE=Color("32393d")
const EDGE=Color("53585a")

static func matches(p:Array)->bool:
	if p[0]!=5. or p[1]!=0. or p[3].size()!=1 or p[3][0]!=4 or p[4].size()!=RING.size():return false
	for i in RING.size():
		if absf(float(p[4][i])-RING[i])>.045:return false
	return true

static func build(b,entry,ring:PackedVector2Array,p:Array,region,key:String,edits:Dictionary,far:bool)->bool:
	if key!=KEY or not matches(p):return false
	var g:float=region.altitude((ring[1]+ring[3])*.5)
	var paint:=Color(edits.get(KEY,WHITE.to_html(false)))
	for i in 4:
		var a:=ring[i]
		var e:=ring[(i+1)%4]
		var n:=Vector2(a.y-e.y,e.x-a.x).normalized()
		var c:=(a+e)*.5
		var w:=a.distance_to(e)
		var f:=Frame.new(b,Vector3(c.x,g,c.y),atan2(n.x,n.y))
		var bottom:=minf(float(region.altitude(a)),float(region.altitude(e)))-g-.24
		f.panel(0.,(bottom+H)*.5,0.,w,H-bottom,paint)
		f.panel(0.,(bottom+.29)*.5,.012,w,.29-bottom,BASE)
		f.box(0.,H,.018,w+.055,.061,.127,EDGE)
		if i in [1,2]:
			for side in [-1.,1.]:
				f.panel((w*.5-.239)*side,(H+.29)*.5,.015,.478,H-.29,BLUE.lightened(.07))
			if i==2:
				door(f,.07*w,.87,false,far)
				door(f,.357*w,1.36,true,far)
			else:
				door(f,-.20*w,1.36,true,far)
	b.kind=Vector2(4,0)
	b.tint=EDGE
	for j in range(0,p[5].size(),3):
		var a:=ring[int(p[5][j])]
		var c:=ring[int(p[5][j+1])]
		var q:=ring[int(p[5][j+2])]
		b.tri(Vector3(a.x,g+H,a.y),Vector3(c.x,g+H,c.y),Vector3(q.x,g+H,q.y))
	entry.walls.append([[ring],KEY,paint,H+.03])
	return true

static func door(f:Frame,x:float,w:float,wide:bool,far:bool):
	var y:=1.12
	f.panel(x,y,.022,w+.06,1.89,BASE)
	f.panel(x,y,.029,w,1.83,BLUE)
	if wide:f.panel(x,y,.036,.024,1.83,BLUE.darkened(.31))
	if far:return
	for j in 2:
		f.box(x-w*.32,.71+float(j)*.93,.048,.054,.101,.031,BASE)
	f.box(x+w*.26,1.04,.054,.056,.096,.035,EDGE)
