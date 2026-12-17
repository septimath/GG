extends RefCounted
## Address-specific street and courtyard model. Preserve the source outline.
const Frame=preload("res://world/street_frame.gd")
const CELL=Vector2i(-3,3)
const KEY="-528.1,944.3"
const RING=[-528.1,944.3,-532.8,953.4,-522.8,959.0,-517.4,949.7,-522.4,947.0,-518.4,939.9,-524.5,936.6,-522.1,932.6,-616.3,879.6,-622.6,891.4]
const H=63.
const WALL=61.64
const GROUND=4.22
const ROWS=16.
const LIGHT=Color("c0c3be")
const RED=Color("79524c")
const FOOT=Color("733e3a")
const ROOF=Color("636762")
const LOGGIA=Color("aaaca4")
const BELT=Color("d4d4c9")
const GLASS=Color("4b5858")

static func matches(p:Array)->bool:
	if p[0]!=H or p[1]!=0. or p[3].size()!=1 or p[3][0]!=10 or p[4].size()!=RING.size():return false
	for i in RING.size():
		if absf(float(p[4][i])-RING[i])>.045:return false
	return true

static func build(b,entry,ring:PackedVector2Array,p:Array,region,key:String,edits:Dictionary,far:bool)->bool:
	if key!=KEY or not matches(p):return false
	var datum:float=region.altitude((ring[8]+ring[9])*.5)
	var paint:=Color(edits.get(KEY,LIGHT.to_html(false)))
	for i in ring.size():
		var a:=ring[i]
		var c:=ring[(i+1)%ring.size()]
		var mid:=(a+c)*.5
		var n:=Vector2(a.y-c.y,c.x-a.x).normalized()
		if Geometry2D.is_point_in_polygon(mid+n*.11,ring):n=-n
		var f:=Frame.new(b,Vector3(mid.x,datum,mid.y),atan2(n.x,n.y))
		var lo:=minf(float(region.altitude(a)),float(region.altitude(c)))-datum-.45
		var w:=a.distance_to(c)
		if i==7:
			elevation(f,w,lo,paint,far,true)
		elif i==9:
			elevation(f,w,lo,paint,far,false)
		else:
			f.panel(0.,(WALL+lo)*.5,0.,w,WALL-lo,paint,28,21.,Vector2(w*.3,ROWS+1.))
			f.panel(0.,(.72+lo)*.5,.012,w,.72-lo,FOOT)
		f.box(0.,WALL-.11,.025,w+.08,.2,.13,paint.darkened(.17))
	b.kind=Vector2(4,0)
	b.tint=ROOF
	for j in range(0,p[5].size(),3):
		var a:=ring[int(p[5][j])]
		var c:=ring[int(p[5][j+1])]
		var q:=ring[int(p[5][j+2])]
		b.tri(Vector3(a.x,datum+WALL,a.y),Vector3(c.x,datum+WALL,c.y),Vector3(q.x,datum+WALL,q.y))
	entry.walls.append([[ring],KEY,paint,H])
	return true

static func elevation(f:Frame,w:float,lo:float,paint:Color,far:bool,street:bool):
	var rise:=WALL-GROUND
	f.panel(0.,(.82+lo)*.5,.008,w,.82-lo,FOOT)
	f.panel(0.,(GROUND+.82)*.5,0.,w,GROUND-.82,paint,28,20.,Vector2(roundf(w/2.62),1.))
	var section:=w/5.
	for i in 5:
		var x:float=(float(i)-2.)*section
		var body:=section*.681
		var strip:=section-body
		var center:=x-strip*.48
		var core:=x+body*.50
		f.panel(core,(GROUND+WALL)*.5,.02,strip,rise,paint.darkened(.055),28,18.,Vector2(2.,ROWS*.5))
		# Distinct pale ribs flank each red-brown window stack.
		for side in [-1.,1.]:
			f.box(core+strip*.45*side,(GROUND+WALL)*.5,.083,.16,rise,.164,paint)
		if street:
			f.box(center,(GROUND+WALL)*.5,.191,body,rise,.39,RED)
			f.panel(center,(GROUND+WALL)*.5,.396,body-.04,rise,paint,28,17.,Vector2(5.,ROWS))
			var mid:=f.at(center,WALL+(H-WALL)*.5,-.95)
			f.b.box(mid,Vector3(body*.48,H-WALL,1.84),paint.darkened(.045),f.yaw)
			if not far:
				for j in range(1,int(ROWS)):
					var y:=GROUND+float(j)*rise/ROWS
					f.box(center,y-.32,.433,body-.12,.16,.142,paint)
		else:
			f.panel(center,(GROUND+WALL)*.5,0.,body,rise,paint,28,16.,Vector2(5.,ROWS))
			var lx:=center+body*.18
			var lw:=body*.56
			f.box(lx,(GROUND+WALL)*.5,.294,lw,rise,.60,LOGGIA)
			f.panel(lx,(GROUND+WALL)*.5,.604,lw-.05,rise,LOGGIA,27,11.,Vector2(4.,ROWS))
			if not far:
				for j in int(ROWS):
					var y:=GROUND+float(j)*rise/ROWS
					f.box(lx,y+.135,.68,lw+.035,.22,.188,BELT if j%5!=2 else LOGGIA)
				f.box(lx,GROUND-.08,.59,lw,.31,1.21,BELT.darkened(.09))
				# Restrained canopy and door geometry, without speculative tenant signage.
				f.box(core,2.95,.48,2.47,.205,.96,paint.darkened(.15))
				f.panel(core,1.38,.033,1.58,2.62,GLASS,6.)
				f.panel(core,1.34,.046,.041,2.57,BELT)
