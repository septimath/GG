extends RefCounted
## Two address-bound low campuses. Photo coverage and unknown sides are noted.
const F=preload("res://world/street_frame.gd")
const BEST="school1554-bestuzhevyh10a"
const MUS="school1554-musorgskogo11a"
const P={
	BEST:{"cell":Vector2i(-4,0),"head":[-869.6,49.,-860.8,69.8],"points":24,"source_h":5.,"h":7.8,"base":Vector2(-852.5,59.8),"view":Vector2(-833.,52.6),"look":Vector2(-852.5,59.8),"door":15,"out":13,"wall":"abb07c","foot":"dfded1","dark":"303d3d"},
	MUS:{"cell":Vector2i(0,2),"head":[189.9,642.1,184.5,625.7],"points":16,"source_h":8.,"h":8.,"base":Vector2(216.96,614.9),"view":Vector2(225.1,638.7),"look":Vector2(216.96,614.9),"door":6,"out":-1,"wall":"d7ba9f","foot":"c9c4b0","dark":"414d4a"},
}
const CELLS={Vector2i(-4,0):BEST,Vector2i(0,2):MUS}
const IVORY=Color("e4e4d8")
const METAL=Color("5c6565")
const GLASS=Color("68838a")

static func matches(poly,ref:Dictionary)->bool:
	return poly[0]==ref.source_h and poly[1]==0. and poly[3].size()==1 and int(poly[3][0])==ref.points and poly[4].slice(0,4)==ref.head

static func apply(id:Vector2i,b,entry:Dictionary,polys:Array,region,edits:Dictionary,distant:bool,letters)->Array:
	if not CELLS.has(id): return polys
	var ref:Dictionary=P[CELLS[id]]
	for poly in polys:
		if not matches(poly,ref): continue
		var ring:=PackedVector2Array()
		for j in range(0,poly[4].size(),2): ring.append(Vector2(poly[4][j],poly[4][j+1]))
		var datum:float=region.altitude(ref.base)
		var key:="%.1f,%.1f"%[ring[0].x,ring[0].y]
		var wall:=Color(edits.get(key,ref.wall))
		for i in ring.size():
			face(b,region,ring,i,datum,wall,ref,distant,letters)
		b.kind=Vector2(4,0)
		b.tint=Color("696c64")
		for j in range(0,poly[5].size(),3):
			var a:=ring[int(poly[5][j])]
			var d:=ring[int(poly[5][j+1])]
			var c:=ring[int(poly[5][j+2])]
			b.tri(Vector3(a.x,datum+ref.h,a.y),Vector3(d.x,datum+ref.h,d.y),Vector3(c.x,datum+ref.h,c.y))
		entry.walls.append([[ring],key,wall,ref.h])
		return polys.filter(func(v):return v!=poly)
	return polys

static func face(b,region,ring:PackedVector2Array,edge:int,base:float,wall:Color,ref:Dictionary,distant:bool,letters):
	var a:=ring[edge-1]
	var d:=ring[edge]
	var delta:=d-a
	var w:=delta.length()
	if w<.06: return
	var n:=Vector2(delta.y,-delta.x)/w
	var mid:=(a+d)*.5
	if Geometry2D.is_point_in_polygon(mid+n*.14,ring): n=-n
	var f=F.new(b,Vector3(mid.x,base,mid.y),atan2(n.x,n.y),letters if not distant else null)
	var h:float=ref.h
	var lo:float=minf(region.altitude(a),region.altitude(d))-base-.25
	var best:bool=ref.source_h==5.
	var baseband:float=1.53 if best else 1.08
	var centerband:float=3.85 if best else 4.1
	var tile:=Color(ref.foot)
	var dark:=Color(ref.dark)
	f.panel(0.,(lo+h)*.5,0.,w,h-lo,wall,26,4.,Vector2(maxf(1.,w/2.6),2.))
	f.panel(0.,(lo+baseband)*.5,.031,w,baseband-lo,tile)
	f.panel(0.,(lo+.48)*.5,.046,w,.48-lo,dark)
	f.box(0.,h-.002,.045,w,.16,.23,IVORY.darkened(.19))
	f.box(0.,centerband,.035,w,.23,.15,IVORY if best else tile)
	var is_entry:bool=edge==ref.door
	var is_stair:bool=edge==ref.out
	# Photo 10A shows broad empty end walls, the classrooms are on the longer sides.
	var columns:=maxi(1,roundi(w/(4.65 if best else 3.70)))
	var span:=w/columns
	var entry_x:=clampf((ref.base-mid).dot(Vector2(f.right.x,f.right.z)),-maxf(0.,w*.5-1.25),maxf(0.,w*.5-1.25))
	if w>=7.:
		for j in columns:
			var x:=span*(j+.5-columns*.5)
			f.box(x-span*.5+.035,(h+lo)*.5,.027,.122,h-lo,.17,IVORY if best else tile)
			for row in 2:
				if row==0 and is_entry and absf(x-entry_x)<2.65: continue
				if is_stair and j==columns-1: continue
				var y:=2.46+row*3.07
				var ww:=span*(.84 if best else .74)
				window_piece(f,x,y,ww,1.45 if best else 1.54,best and row==0 and not distant)
	if is_entry:
		if best: vestibule(f,entry_x)
		else:
			f.panel(entry_x,1.37,.064,2.23,2.47,GLASS,6)
			f.box(entry_x,2.75,.38,2.70,.16,.88,tile)
		if not distant: apron(f,entry_x,region,4.6 if best else 3.12)
	if is_stair:
		steel_stair(f,w*.5-1.65,-1.,distant)

static func window_piece(f,x:float,y:float,w:float,h:float,guard:bool):
	f.box(x,y,.043,w+.12,h+.13,.11,IVORY)
	f.panel(x,y+.015,.111,w,h-.09,GLASS,6)
	f.box(x,y+.441,.131,w,.062,.066,IVORY)
	for i in [-.25,0.,.25]: f.box(x+w*i,y,.133,.058,h,.068,IVORY)
	if guard:
		f.box(x,y-.47,.169,w,.052,.047,IVORY.darkened(.15))
		f.box(x,y+.50,.169,w,.052,.047,IVORY.darkened(.15))
		for i in range(1,15): f.box(x+w*(i/15.-.5),y,.172,.022,h-.14,.035,IVORY.darkened(.26))

static func vestibule(f,x:float):
	var wall:=Color("d6d3c4")
	f.box(x,1.43,.82,4.24,2.94,1.56,wall)
	f.box(x,2.98,1.05,4.56,.18,2.09,Color("62665c"))
	f.panel(x,1.49,1.612,3.03,2.37,IVORY)
	for s in [-1.,1.]:
		f.panel(x+s*.71,1.60,1.639,1.08,1.90,GLASS,6)
		f.box(x+s*.71,1.58,1.651,.053,1.94,.058,IVORY)
	f.box(x,2.77,1.649,1.77,.327,.075,Color("325579"))
	f.word(x,2.77,1.695,"ШКОЛА № 1554",.220,1.63,IVORY)
	f.plate(x-2.42,2.28,.18,"10А","Бестужевых")

static func steel_stair(f,x:float,dir:float,distant:bool):
	var y:=4.07
	f.panel(x,5.12,.072,1.18,2.1,IVORY)
	f.panel(x,5.31,.110,.91,1.47,GLASS,6)
	f.box(x,y,.59,1.35,.115,1.13,METAL)
	var a:=Vector3(x+dir*.58,y,.57)
	var z:=Vector3(x+dir*5.04,.28,.57)
	for side in [-.48,.48]:
		var offset:=Vector3(0.,0.,side)
		f.tube(a+offset,z+offset,.06,METAL)
		if not distant:
			f.tube(a+offset+Vector3.UP*.92,z+offset+Vector3.UP*.92,.023,METAL)
			for i in 5:
				var p:=a.lerp(z,i/4.)+offset
				f.tube(p,p+Vector3.UP*.92,.023,METAL)
	if distant:
		f.tube(a,z,.092,METAL)
	else:
		for j in range(1,18):
			var p:=a.lerp(z,j/18.)
			f.box(p.x,p.y,p.z,.275,.062,1.05,METAL)

static func apron(f,x:float,region,width:float):
	f.b.kind=Vector2(22,0)
	f.b.tint=Color("857e71")
	for i in 6:
		var z:=1.5+i*1.45
		var a:Vector3=f.at(x-width*.5,0.,z)
		var d:Vector3=f.at(x+width*.5,0.,z)
		var c:Vector3=f.at(x+width*.5,0.,z+1.465)
		var e:Vector3=f.at(x-width*.5,0.,z+1.465)
		f.b.quad(region.point(Vector2(a.x,a.z),.074),region.point(Vector2(d.x,d.z),.074),region.point(Vector2(c.x,c.z),.074),region.point(Vector2(e.x,e.z),.074),Vector3.UP)
		if f.b.paving!=null: f.b.paving.append([Vector2((a.x+c.x)*.5,(a.z+c.z)*.5),Vector2(width*.5,.74),f.yaw])
