extends RefCounted
## Profile of the small technical building at the east courtyard turnaround.
const Frame=preload("res://world/street_frame.gd")
const CELL=Vector2i(-3,3)
const KEY="-635.4,926.9"
const RING=[-635.4,926.9,-633.3,928.2,-631.7,925.2,-639.0,920.9,-642.4,926.5,-637.4,929.9]
const TOP=3.14
const BLUE=Color("2874a2")
const CREAM=Color("d3d4cf")
const BASE=Color("292d30")
const CAP=Color("393637")
const GRILLE=Color("878c89")

static func matches(p:Array)->bool:
	if p[0]!=4. or p[1]!=0. or p[3].size()!=1 or p[3][0]!=6 or p[4].size()!=RING.size():return false
	for i in RING.size():
		if absf(float(p[4][i])-RING[i])>.045:return false
	return true

static func build(b,entry,ring:PackedVector2Array,p:Array,region,key:String,edits:Dictionary,far:bool)->bool:
	if key!=KEY or not matches(p):return false
	var floor:float=region.altitude(ring[4])
	var paint:=Color(edits.get(KEY,CREAM.to_html(false)))
	for i in ring.size():
		var a:=ring[i]
		var c:=ring[(i+1)%ring.size()]
		var out:=Vector2(a.y-c.y,c.x-a.x).normalized()
		var mid:=(a+c)*.5
		var f:=Frame.new(b,Vector3(mid.x,floor,mid.y),atan2(out.x,out.y))
		var lo:=minf(float(region.altitude(a)),float(region.altitude(c)))-floor-.21
		var w:=a.distance_to(c)
		f.panel(0.,(lo+TOP)*.5,0.,w,TOP-lo,paint,4 if far else 8,1.,Vector2(w,TOP-lo))
		f.panel(0.,(.48+lo)*.5,.012,w,.48-lo,BASE)
		f.box(0.,TOP-.025,.034,w+.052,.078,.123,CAP)
		if i in [3,4]:
			var side:=.89 if i==3 else -.72
			f.panel(signf(side)*(w*.5-absf(side)*.5),1.78,.018,absf(side),2.6,BLUE)
		if i==3:
			for rec in [Vector2(-.30,.24),Vector2(.17,.31)]:
				door(f,w*rec.x,w*rec.y,.51,2.23)
		elif i==4:
			var x:=w*.215
			door(f,x,.69,.46,1.82)
			for j in range(-1,2):
				var gw:=.59 if j==0 else .29
				grille(f,x+j*.58,2.64,gw,.46,far)
			for j in [0,1,2]:
				grille(f,-w*.385+j*.51,.29,.36,.185,far)
			if not far:
				f.box(x,.418,.42,.94,.079,.69,BASE)
				for j in [0,1]:
					f.box(x,.14+j*.133,.91-j*.18,.83,.068,.21,BASE)
				for side in [-1.,1.]:
					f.box(x+side*.43,.151,.62,.053,.30,.064,BASE)
		elif not far:
			for j in [0,1]:
				grille(f,-w*.21+j*.48,.30,.34,.17,false)
	b.kind=Vector2(4,0)
	b.tint=CAP
	for j in range(0,p[5].size(),3):
		var a:=ring[int(p[5][j])]
		var c:=ring[int(p[5][j+1])]
		var q:=ring[int(p[5][j+2])]
		b.tri(Vector3(a.x,floor+TOP,a.y),Vector3(c.x,floor+TOP,c.y),Vector3(q.x,floor+TOP,q.y))
	entry.walls.append([[ring],key,paint,TOP+.015])
	return true

static func door(f:Frame,x:float,w:float,y:float,h:float):
	f.panel(x,y+h*.5,.027,w+.05,h+.034,BASE)
	f.panel(x,y+h*.5,.035,w,h,BLUE.darkened(.09))
	f.panel(x,y+h*.5,.041,.013,h,BLUE.darkened(.22))
	f.box(x+w*.315,y+h*.42,.065,.035,.09,.047,GRILLE)

static func grille(f:Frame,x:float,y:float,w:float,h:float,far:bool):
	f.panel(x,y,.033,w+.033,h+.031,CREAM.darkened(.23) if y>1. else BASE.lightened(.13))
	f.panel(x,y,.040,w,h,GRILLE.darkened(.21))
	if far:return
	for i in ceili(h/.028):
		f.panel(x,y+h*.5-(float(i)+.5)*.028,.043,w,.012,CREAM if y>1. else BASE.lightened(.22))
