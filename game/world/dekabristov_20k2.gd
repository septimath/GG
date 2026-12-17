extends RefCounted
## Two overlapping source rings share the exact photographed courtyard wall.
const Frame=preload("res://world/street_frame.gd")
const Shapes=preload("res://world/building_seams.gd")
const CELL:=Vector2i(-3,3)
const H:=52.
const LEVELS:=14
const BODY=Color("af8968")
const STAIR=Color("c4a681")
const BAND=Color("845b4e")
const BASE=Color("753c36")
const SILL=Color("c5bfaa")
const GLASS=Color("526269")
const INNER=Color("3c4b49")
const TOP=Color("666765")
const S=[-752.0,816.0,-756.0,823.0,-759.7,821.0,-763.0,827.0,-754.3,832.1,-750.3,825.0,-648.8,882.0,-653.1,889.4,-643.4,895.1,-640.0,889.0,-643.7,887.0,-639.7,880.0,-646.7,876.0,-644.1,871.3,-742.9,815.6,-745.6,820.0]
const L=[-752.0,816.0,-756.0,823.0,-759.7,821.0,-763.0,827.0,-754.3,832.1,-750.3,825.0,-648.8,882.0,-653.1,889.4,-643.4,895.1,-640.0,889.0,-643.7,887.0,-639.7,880.0,-646.7,876.0,-637.7,859.9,-736.5,804.3,-745.6,820.0]
const FRONT_A=Vector2(-750.3,825.0)
const FRONT_B=Vector2(-648.8,882.0)

static func apply(b,entry,polys:Array,region,edits:Dictionary,far:bool)->Array:
	var a:=Shapes.match_shape(polys,H,S)
	var z:=Shapes.match_shape(polys,H,L)
	if a.is_empty() or z.is_empty():return polys
	var pa:=Shapes.ring(a)
	var pz:=Shapes.ring(z)
	var union:=Geometry2D.merge_polygons(pa,pz)
	if union.size()!=1:return polys
	var ring:PackedVector2Array=union[0]
	if Geometry2D.is_polygon_clockwise(ring)!=Geometry2D.is_polygon_clockwise(pz): ring.reverse()
	var ids:=Geometry2D.triangulate_polygon(ring)
	if ids.is_empty():return polys
	var tint:=Color(edits.get(Shapes.key(z),BODY.to_html(false)))
	entry.walls.append([[pa],Shapes.key(a),tint,H])
	entry.walls.append([[pz],Shapes.key(z),tint,H])
	var datum:float=region.altitude(FRONT_A.lerp(FRONT_B,.5))
	for i in ring.size():
		var p:=ring[i]
		var q:=ring[(i+1)%ring.size()]
		var n:=Vector2(p.y-q.y,q.x-p.x).normalized()
		var mid:=(p+q)*.5
		if Geometry2D.is_point_in_polygon(mid+n*.09,ring):n=-n
		var f:=Frame.new(b,Vector3(mid.x,datum,mid.y),atan2(n.x,n.y))
		var bottom:float=minf(region.altitude(p),region.altitude(q))-datum-.42
		var span:=p.distance_to(q)
		if span>90. and mid.distance_to((FRONT_A+FRONT_B)*.5)<1.:
			court(f,span,bottom,tint,far)
		else:
			f.panel(0.,(H+bottom)*.5,0.,span,H-bottom,tint,26,3. if span>8. else 4.,
				Vector2(maxf(1.,roundf(span/2.86)),LEVELS))
			f.panel(0.,(.83+bottom)*.5,.019,span,.83-bottom,BASE)
		f.box(0.,H-.13,.047,span+.09,.23,.19,tint.darkened(.11))
	b.kind=Vector2(4,0)
	b.tint=TOP
	for i in range(0,ids.size(),3):
		var p:=ring[ids[i]]
		var q:=ring[ids[i+1]]
		var e:=ring[ids[i+2]]
		b.tri(Vector3(p.x,datum+H,p.y),Vector3(q.x,datum+H,q.y),Vector3(e.x,datum+H,e.y))
	var output:=polys.duplicate()
	output.erase(a)
	output.erase(z)
	return output

static func court(f:Frame,w:float,bottom:float,tint:Color,far:bool):
	const GROUND:=4.50
	var ba:=BAND.lerp(tint,.18)
	var pale:=STAIR.lerp(tint,.24)
	f.panel(0.,(H+bottom)*.5,0.,w,H-bottom,tint,26,4.,Vector2(w/3.,LEVELS))
	f.panel(0.,(.86+bottom)*.5,.021,w,.86-bottom,BASE)
	f.panel(0.,(GROUND+.86)*.5,.025,w,GROUND-.86,tint,26,3.,Vector2(roundf(w/3.1),1.))
	var widths:=[.091,.117,.177,.099,.166,.102,.161,.087]
	var offset:=-w*.5
	for i in widths.size():
		var sw:float=w*widths[i]
		var x:=offset+sw*.5
		var rows:=float(LEVELS-1)
		var tall:=H-GROUND
		if i in [0,2,4,6]:
			# Glazed white frames and wide warm-red tiles of the courtyard loggias.
			var bw:=sw-1.18
			f.box(x,H*.5+.55,.27,bw,H-1.29,.55,ba)
			f.panel(x,(H+GROUND)*.5,.552,bw-.08,tall,ba,27,11.,Vector2(roundf(bw/2.02),rows))
			if not far:
				for j in range(1,LEVELS-1):
					var y:float=GROUND+float(j)*tall/rows
					f.box(x,y,.583,bw-.13,.08,.145,SILL)
				f.box(x,GROUND-.03,.53,bw,.21,.76,ba.darkened(.10))
		else:
			var lighter:=pale if i in [1,5] else tint
			f.panel(x,(H+GROUND)*.5,.026,sw-.04,tall,lighter,26,3.,Vector2(roundf(sw/3.05),rows))
			if not far:
				f.panel(x-sw*.5+.084,(H+GROUND)*.5,.031,.055,tall,lighter.darkened(.12))
		offset+=sw
	# One restrained porch bay is visible in the closest photograph. Do
	# not repeat a shop or sign along the unseen ground-floor sections.
	if not far:
		var x:=-w*.275
		f.box(x,2.92,.65,4.22,.29,1.37,tint.darkened(.15))
		f.panel(x,1.52,.037,2.10,3.02,INNER)
		f.panel(x,1.565,.062,1.61,2.78,GLASS,6)
		f.box(x,2.177,.092,1.63,.056,.064,SILL)
		for s in [-1.,1.]:
			f.box(x+s*.831,1.60,.082,.054,2.82,.062,SILL)
