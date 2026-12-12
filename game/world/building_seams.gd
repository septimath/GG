extends RefCounted
## Source z14 vector tiles can split a physically continuous footprint. Only
## join the shape pairs reviewed in docs/building-seams.md. An updated map that
## no longer matches both signatures falls back to the untouched source.
const CUT_Z=781.1
# Each pair: owner cell, other cell, height, original ring signature, seam
# endpoints (x in metres), then the same data for the other fragment.
const PAIRS=[
	[Vector2i(-8,3),Vector2i(-8,2),44.,
		[-1938.0,860.2,-1935.0,1038.1,-1922.0,1038.1,-1925.9,781.1,-1938.6,781.1],
		[-1926.3,751.0,-1938.7,751.0,-1938.5,781.1,-1925.7,781.1],
		Vector2(-1938.6,-1925.9)],
	[Vector2i(-9,3),Vector2i(-9,3),44.,
		[-2113.3,1043.8,-2099.9,1043.5,-2104.2,781.1,-2117.6,781.1],
		[-2104.6,757.0,-2118.0,757.3,-2117.6,781.1,-2104.2,781.1],
		Vector2(-2117.6,-2104.2)],
	[Vector2i(-8,3),Vector2i(-8,3),5.,
		[-2040.2,804.3,-2043.9,804.3,-2045.6,806.9,-2049.3,806.6,-2051.6,808.6,-2051.3,812.3,
		-2054.0,814.6,-2054.0,818.7,-2052.0,820.0,-2048.3,820.0,-2046.3,818.0,-2041.9,818.0,
		-2041.6,820.7,-2036.5,825.0,-2036.5,828.7,-2034.9,831.1,-2030.5,831.1,-2029.2,829.4,
		-2029.2,825.0,-2026.8,823.4,-2023.1,823.7,-2021.1,821.3,-2017.4,821.3,-2015.4,823.7,
		-2011.4,823.4,-2009.1,825.7,-2009.4,829.0,-2007.4,830.7,-2004.0,830.7,-2002.0,828.7,
		-2002.0,825.7,-1996.7,821.0,-1996.7,818.3,-1992.7,818.3,-1989.6,820.7,-1987.3,820.7,
		-1984.6,818.3,-1984.9,815.0,-1987.0,813.3,-1987.0,808.9,-1989.0,807.3,-1993.0,807.3,
		-1994.7,804.9,-1998.3,804.9,-2000.7,806.9,-2008.7,797.9,-2009.0,781.1,-2030.8,781.1,
		-2030.5,798.6,-2037.9,806.6],
		[-2009.1,777.4,-2030.8,777.1,-2030.8,781.1,-2009.0,781.1],
		Vector2(-2030.8,-2009.0)]
]
var patches:Dictionary={}

static func ring(poly)->PackedVector2Array:
	var points:=PackedVector2Array()
	var values:Array=poly[4]
	for i in range(0,values.size(),2): points.append(Vector2(values[i],values[i+1]))
	return points

static func key(poly)->String:
	return "%.1f,%.1f"%[poly[4][0],poly[4][1]]

static func match_shape(items,height:float,signature:Array)->Array:
	for poly in items:
		if poly[0]==height and poly[1]==0. and poly[2]=="" and poly[3].size()==1 and poly[4]==signature:
			return poly
	return []

static func weld(a:Array,b:Array,ends:Vector2)->Array:
	var first:=ring(a)
	var second:=ring(b)
	for i in second.size():
		var p:=second[i]
		if absf(p.y-CUT_Z)>.04: continue
		p.x=ends.x if absf(p.x-ends.x)<absf(p.x-ends.y) else ends.y
		second[i]=p
	var shapes:=Geometry2D.merge_polygons(first,second)
	if shapes.size()!=1: return []
	var loop:PackedVector2Array=shapes[0]
	# Remove only almost-collinear cuts (≤ 25 cm); keep real corners.
	for i in range(loop.size()-1,-1,-1):
		var point:=loop[i]
		if absf(point.y-CUT_Z)>.04: continue
		var before:=loop[posmod(i-1,loop.size())]
		var after:=loop[(i+1)%loop.size()]
		var on_line:=Geometry2D.get_closest_point_to_segment(point,before,after)
		if point.distance_squared_to(on_line)<.25*.25: loop.remove_at(i)
	if Geometry2D.is_polygon_clockwise(first)!=Geometry2D.is_polygon_clockwise(loop): loop.reverse()
	var ids:=Geometry2D.triangulate_polygon(loop)
	if ids.size()!=(loop.size()-2)*3: return []
	# Geometry2D triangulation produces CCW; data roof faces follow source
	# winding used by mapbox earcut/Godot, so match the incoming roof.
	var src:=ring(a)
	var old_tri:Array=a[5]
	var positive:bool=(src[old_tri[1]]-src[old_tri[0]]).cross(src[old_tri[2]]-src[old_tri[0]])>0.
	if not positive:
		for i in range(0,ids.size(),3):
			var t:=ids[i]
			ids[i]=ids[i+1]
			ids[i+1]=t
	var xy:Array=[]
	for p in loop: xy.append_array([p.x,p.y])
	return [a[0],a[1],a[2],[loop.size()],xy,Array(ids)]

func setup(source)->void:
	patches.clear()
	var cells:Dictionary={}
	for pair in PAIRS:
		for i in 2:
			if not cells.has(pair[i]): cells[pair[i]]=source.cell(pair[i])
		var first=cells[pair[0]]
		var second=cells[pair[1]]
		if first==null or second==null: continue
		var a:=match_shape(first[0],pair[2],pair[3])
		var b:=match_shape(second[0],pair[2],pair[4])
		if a.is_empty() or b.is_empty(): continue
		var joined:=weld(a,b,pair[5])
		if joined.is_empty(): continue
		var keys:=[key(a),key(b)]
		for i in 2:
			var cell:Vector2i=pair[i]
			if not patches.has(cell): patches[cell]={}
			patches[cell][keys[i]]={"source":a if i==0 else b,"joined":joined if i==0 else [],"keys":keys,
				"datum": Vector2(pair[4][0],pair[4][1])}
