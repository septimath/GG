extends RefCounted
## One physical building: construction label Vysokovoltny, school address Rimskogo-Korsakova 11A.
const F=preload("res://world/street_frame.gd")
const CELL=Vector2i(-5,-3)
const ROUTE="school-wide"
const VIEW=Vector2(-1121.0,-519.)
const LOOK=Vector2(-1155.6,-552.0)
const MAIN=[-1180.5,-542.7,-1181.8,-546.]
const SEAMS=[[-1183.8,-599.6,-1205.6,-591.2],[-1139.9,-605.3,-1176.7,-591.2]]
const PAINT=Color("e4e5df")
const CHARCOAL=Color("303b3e")
const GLASS=Color("35484c")
const PAVERS=Color("868680")

static func belongs(poly)->bool:
	return poly[0]==11. and poly[1]==0. and poly[3].size()==1 and ((poly[3][0]==13 and poly[4].slice(0,4)==MAIN) or (poly[3][0]==3 and poly[4].slice(0,4) in SEAMS))

static func points(poly)->PackedVector2Array:
	var r:=PackedVector2Array()
	for i in range(0,poly[4].size(),2): r.append(Vector2(poly[4][i],poly[4][i+1]))
	return r

static func apply(b,entry:Dictionary,polys:Array,region,edits:Dictionary,distant:bool,letters)->Array:
	var matches:Array=polys.filter(belongs)
	if matches.size()!=3: return polys
	var r:=PackedVector2Array()
	for poly in matches:
		if poly[3][0]==13: r=points(poly)
	for poly in matches:
		if poly[3][0]!=3: continue
		var merged:=Geometry2D.merge_polygons(r,points(poly))
		if merged.size()!=1: return polys
		r=merged[0]
	var y:float=region.altitude(LOOK)
	var paint:=Color(edits.get("-1180.5,-542.7",PAINT))
	for i in r.size(): face(b,region,r,i,y,paint,distant,letters)
	var indices:=Geometry2D.triangulate_polygon(r)
	b.kind=Vector2(4,0)
	b.tint=Color("656f6e")
	for i in range(0,indices.size(),3):
		var a:=r[indices[i]]
		var d:=r[indices[i+1]]
		var c:=r[indices[i+2]]
		b.tri(Vector3(a.x,y+11.,a.y),Vector3(d.x,y+11.,d.y),Vector3(c.x,y+11.,c.y))
	roof_fixtures(b,r,y,distant)
	entry.walls.append([[r],"-1180.5,-542.7",paint,11.])
	return polys.filter(func(poly):return not belongs(poly))

static func face(b,region,r:PackedVector2Array,edge:int,base:float,paint:Color,distant:bool,letters):
	var a:=r[edge-1]
	var d:=r[edge]
	var mid:=(a+d)*.5
	var axis:=d-a
	var width:=axis.length()
	if width<.15: return
	var n:=Vector2(axis.y,-axis.x)/width
	if Geometry2D.is_point_in_polygon(mid+n*.18,r): n=-n
	var f=F.new(b,Vector3(mid.x,base,mid.y),atan2(n.x,n.y),letters if not distant else null)
	var bottom:float=minf(region.altitude(a),region.altitude(d))-base-.35
	var gray_wing:=mid.x<-1180. and n.y>.25
	var material:=Color("b4b3a9").lerp(paint,.26) if gray_wing else paint
	var main:=width>42. and mid.distance_to(Vector2(-1149.6,-554.2))<5.
	var x0:=clampf((LOOK-mid).dot(Vector2(f.right.x,f.right.z)),-width*.36,width*.36)
	f.panel(0.,(11.+bottom)*.5,0.,width,11.-bottom,material,26,4.,Vector2(width*.28,3.))
	f.panel(0.,(.52+bottom)*.5,.045,width,.52-bottom,CHARCOAL)
	f.box(0.,10.96,.022,width,.15,.24,paint.darkened(.05))
	if width>6.:
		var sequence:=[3.52,1.30,1.29,3.55,1.27,1.32,3.22,1.38,3.59,1.32,3.40,1.23]
		var count:=maxi(1,roundi(width/4.38))
		if width<12.: count=2
		var bank:=width/count
		for i in count:
			var x:=bank*(i+.5-count*.5)
			var ww:float=minf(bank*.85,sequence[i%sequence.size()])
			if gray_wing: ww=minf(bank*.85,3.03 if i%2==1 else 1.59)
			for row in 3:
				if row==0 and main and absf(x-x0)<5.25: continue
				var y:=1.78+row*3.54
				var glass:=GLASS.lightened(.10 if (i+row*3)%5==2 else float((i+row)%3)*.03)
				frame(f,x,y,ww,2.23,glass,distant)
	if not main: return
	# Level entrance with recessed charcoal glazing, narrow muted red reveals.
	f.panel(x0,1.39,.022,9.66,2.75,CHARCOAL)
	for side in [-1.,1.]:
		f.box(x0+side*4.81,1.43,.13,.235,2.88,.28,Color("89544a"))
	f.panel(x0,1.42,.091,9.34,2.55,GLASS,6)
	for i in range(1,8): f.box(x0+9.32*(i/8.-.5),1.44,.133,.087,2.57,.094,CHARCOAL)
	f.box(x0,2.01,.15,9.34,.095,.115,CHARCOAL)
	f.box(x0,2.755,.145,9.49,.143,.13,CHARCOAL)
	if distant: return
	f.word(x0,2.56,.197,"W.I.D.E. SCHOOL",.37,3.90,paint)
	for i in 5:
		var z:=.25+i*1.76
		var p:Vector3=f.at(x0-4.85,0.,z)
		var q:Vector3=f.at(x0+4.85,0.,z)
		var s:Vector3=f.at(x0+4.85,0.,z+1.78)
		var t:Vector3=f.at(x0-4.85,0.,z+1.78)
		f.b.kind=Vector2(22,0)
		f.b.tint=PAVERS
		f.b.quad(region.point(Vector2(p.x,p.z),.11),region.point(Vector2(q.x,q.z),.11),region.point(Vector2(s.x,s.z),.11),region.point(Vector2(t.x,t.z),.11),Vector3.UP)

static func frame(f,x:float,y:float,w:float,h:float,glass:Color,distant:bool):
	f.panel(x,y,.045,w+.14,h+.11,CHARCOAL)
	f.panel(x,y,.061,w-.13,h-.17,glass,6)
	if distant: return
	f.box(x,y-h*.5,.078,w+.13,.083,.144,CHARCOAL)
	if w>2.6:
		f.box(x-w*.17,y,.084,.086,h,.084,CHARCOAL)
		f.box(x+w*.19,y,.087,.077,h,.084,CHARCOAL)
	else: f.box(x,y-.49,.08,w,.061,.081,CHARCOAL)

static func roof_fixtures(b,r:PackedVector2Array,y:float,distant:bool):
	var hvac:=Color("758080")
	var trim:=Color("a6abaa")
	var center:=Vector2(-1161.,-571.)
	if Geometry2D.is_point_in_polygon(center,r):
		b.box(Vector3(center.x,y+1.07,center.y),Vector3(15.,2.14,7.1),PAINT,-.35)
		b.box(Vector3(center.x,y+2.16,center.y),Vector3(15.25,.17,7.33),CHARCOAL,-.35)
	for j in 7:
		var p:=Vector2(-1192.,-579.)+Vector2(9.35,-2.0)*j
		if not Geometry2D.is_point_in_polygon(p,r): continue
		b.box(Vector3(p.x,y+.25,p.y),Vector3(2.80,.50,1.70),trim,-.35)
		b.box(Vector3(p.x,y+.70,p.y),Vector3(2.20,.43,1.42),hvac,-.35)
		if not distant:
			for i in [-1.,1.]:
				b.box(Vector3(p.x+i*.61,y+.95,p.y),Vector3(.77,.18,.87),CHARCOAL,-.35)
