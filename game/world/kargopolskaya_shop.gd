extends RefCounted
## Каргопольская, 14. Shape follows the 5 m OSM footprint. Frontage reference:
## Yandex Street Panoramas 2025; side/back joinery and dimensions are approximate.
const ANCHOR = Vector2(-1710.3,749.9)
const FRONT = Vector3(-.873,0.,-.489)
const PANEL = Color("cbba88")
const FASCIA = Color("ba3931")
const CONCRETE = Color("68696a")
const FRAME = Color("383d41")
const BLUE = Color("224c7b")
const METAL = Color("55595a")

static func build(b, entry, pts: PackedVector2Array, poly, region, key, edits) -> bool:
	if poly[0] < 4. or poly[0] > 6. or poly[1] > .01 or poly[3].size()!=1 or pts.size()!=4: return false
	if not Geometry2D.is_point_in_polygon(ANCHOR,pts): return false
	var base: float = region.altitude(ANCHOR)
	var wall: Color = Color(edits[key]) if edits.has(key) else PANEL
	const HEIGHT = 4.55
	var trim = FASCIA if not edits.has(key) else wall.darkened(.21)
	for i in pts.size():
		var p := pts[i-1]
		var q := pts[i]
		var a := Vector3(p.x,base,p.y)
		var d := Vector3(q.x,base,q.y)
		var axis := (d-a).normalized()
		var outward := Vector3.UP.cross(d-a).normalized()
		if Geometry2D.is_point_in_polygon((p+q)*.5+Vector2(outward.x,outward.z)*.18,pts):
			outward = -outward
		var yaw := atan2(outward.x,outward.z)
		var bottom := minf(-.23,minf(region.altitude(p),region.altitude(q))-base-.3)
		var full := p.distance_to(q)
		var front := outward.dot(FRONT)>.88
		b.tint=wall
		b.kind=Vector2(17,0)
		b.quad(a+Vector3.UP*bottom,d+Vector3.UP*bottom,d+Vector3.UP*HEIGHT,a+Vector3.UP*HEIGHT,
			outward,Vector2(0.,bottom),Vector2(maxf(1.,roundf(full/1.26)),HEIGHT))
		var mid := (a+d)*.5
		b.box(mid + outward*.046 + Vector3.UP*.13,Vector3(full,.41,.13),CONCRETE,yaw)
		b.box(mid + outward*.083 + Vector3.UP*4.11,Vector3(full,.88,.25),trim,yaw)
		b.box(mid + outward*.091 + Vector3.UP*4.57,Vector3(full,.15,.31),METAL,yaw)
		if front:
			for u in [.12,.26,.41,.56,.91]:
				window(b,a.lerp(d,u)+outward*.045,axis,outward,yaw,2.38)
			var door := a.lerp(d,.76)
			b.box(door+outward*.22+Vector3.UP*1.52,Vector3(3.35,3.04,.47),BLUE,yaw)
			b.box(door+outward*.44+Vector3.UP*3.13,Vector3(3.9,.18,1.12),BLUE,yaw)
			window(b,door+outward*.48-Vector3.UP*.65,axis,outward,yaw,2.05,2.34)
			b.box(door+outward*.86+Vector3.UP*.035,Vector3(3.54,.12,1.43),CONCRETE,yaw)
			# The 2025 view shows a raised access walk with dark metal railing.
			# Grade and the small transitions are approximate, not a survey.
			var ramp_start := door-axis*5.2+outward*1.03-Vector3.UP*.18
			var ramp_end := door-axis*1.73+outward*1.03+Vector3.UP*.04
			var w := outward*.55
			b.kind=Vector2(4,0)
			b.tint=CONCRETE
			b.quad(ramp_start-w,ramp_end-w,ramp_end+w,ramp_start+w,Vector3.UP)
			var rail_start := ramp_start+w
			var rail_end := ramp_end+w
			for rise in [.46,.87]:
				beam(b,rail_start+Vector3.UP*rise,rail_end+Vector3.UP*rise,.058,FRAME)
			for u in [0.,.33,.66,1.]:
				var post := rail_start.lerp(rail_end,u)
				b.box(post+Vector3.UP*.43,Vector3(.062,.91,.062),FRAME,yaw)
	var ids = poly[5]
	b.tint = Color("72706c")
	b.kind = Vector2(17,3)
	for i in range(0,ids.size(),3):
		var cap=[]
		for j in 3:
			var p := pts[int(ids[i+j])]
			cap.append(Vector3(p.x,base+HEIGHT,p.y))
		b.tri(cap[0],cap[1],cap[2])
	entry.walls.append([[pts],key,wall,poly[0]])
	return true

static func window(b, origin: Vector3, axis: Vector3, outward: Vector3, yaw: float,
		width: float, height: float = 1.64) -> void:
	var p := origin+Vector3.UP*1.96
	b.box(p,Vector3(width+.16,height+.14,.12),FRAME,yaw)
	var right := axis*width*.5
	var up := Vector3.UP*height*.5
	var face := p+outward*.068
	b.tint = Color("5d6a70")
	b.kind = Vector2(6,0)
	b.quad(face-right-up,face+right-up,face+right+up,face-right+up,outward)
	b.box(face+outward*.006,Vector3(.066,height,.031),FRAME,yaw)
	b.box(face+outward*.006+Vector3.UP*(height*.19),Vector3(width,.042,.032),FRAME,yaw)
	b.box(face-up+outward*.07,Vector3(width+.2,.072,.16),METAL,yaw)


static func beam(b, a: Vector3, d: Vector3, size: float, color: Color) -> void:
	var axis := (d-a).normalized()
	var h := Vector3.UP.cross(axis).normalized()*size*.5
	var v := axis.cross(h).normalized()*size*.5
	b.tint=color
	b.kind=Vector2(4,0)
	for pair in [[h,v],[v,-h],[-h,-v],[-v,h]]:
		var v0: Vector3 = pair[0]
		var v1: Vector3 = pair[1]
		b.quad(a+v0+v1,d+v0+v1,d+v0-v1,a+v0-v1,v0.normalized())
