extends RefCounted
## Raised near-cell section inside the existing 1.65 m sidewalk. Its top
## enters the same walk mesh as the other local aprons. No new bodies.
const Pads = preload("res://world/flight_pads.gd")
const Divided = preload("res://world/khachaturyana_road.gd")
const KERB = Vector2(37,0)
const GRATE = Vector2(39,0)
const GRANITE = Color("afa9a0")
const EDGE = Color("867f77")
const STONE = Color("b8b4ab")
const TAR = Color("787574")
const UP = Vector3.UP

static func section(region, p:Vector2, n:Vector2, rise:float)->PackedVector3Array:
	var toe:Vector3 = region.point(p,rise)
	var shoulder:Vector3 = region.point(p+n*.19,rise)
	var back:Vector3 = region.point(p+n*1.58,rise-.016)
	var bevel := Vector3(n.x,0.,n.y)*.025
	return PackedVector3Array([toe-UP*.34,toe-UP*.019,toe+bevel,
		shoulder,back,back-UP*.34])

static func run(b,region,axis:Vector2,p:Vector2,width:float,length_m:float)->void:
	var n := Vector2(-axis.y,axis.x)
	var side := Vector3(n.x,0.,n.y)
	var heading := Vector3(axis.x,0.,axis.y)
	var level := .05+width*.009
	var asphalt := width<8.
	var pavement := Vector2(38,1 if asphalt else 0)
	var finish := TAR if asphalt else STONE
	var count := ceili((length_m-2.4)/4.8)
	var last := section(region,p,n,level+.032)
	var along := p.dot(axis)
	var low := 0.
	# The two end ramps run down to the existing street at openings. The
	# facade of the kerb reaches below the DEM even on the outside verge.
	b.kind = KERB
	b.tint = EDGE
	b.quad(last[0],last[1],last[2],last[3],-heading)
	b.quad(last[0],last[3],last[4],last[5],-heading)
	for i in range(count+2):
		var high := length_m if i==count+1 else 1.2+(length_m-2.4)*i/count
		var rise := level+(.032 if i==count+1 else .112)
		var next := section(region,p+axis*high,n,rise)
		var u := Vector2(along+low,0.)
		var v := Vector2(along+high,1.)
		b.kind = KERB
		b.tint = EDGE
		b.quad(last[0],next[0],next[1],last[1],-side,u,v)
		b.tint = GRANITE
		b.quad(last[1],next[1],next[2],last[2],(UP*.025-side*.019).normalized(),u,v)
		b.quad(last[2],next[2],next[3],last[3],UP,u,v)
		b.kind = pavement
		b.tint = finish
		b.quad(last[3],next[3],next[4],last[4],UP,u,v)
		b.kind = KERB
		b.tint = EDGE
		b.quad(last[4],next[4],next[5],last[5],side,u,v)
		# Recessed side intake, kept off the lane paint and the walk surface.
		if i==1 and length_m>18.:
			var a := last[1].lerp(next[1],.5)-side*.006-UP*.011
			var t := heading*.354
			b.kind = GRATE
			b.tint = Color("4a4845")
			b.quad(a-t-UP*.073,a+t-UP*.073,a+t,a-t,-side)
		last = next
		low = high
	b.kind = KERB
	b.tint = EDGE
	b.quad(last[5],last[4],last[3],last[0],heading)
	b.quad(last[3],last[2],last[1],last[0],heading)

static func build(b,region,roads,rows,runways)->void:
	for row in rows:
		var i := int(row[0])
		if i<0 or i>=roads.size(): continue
		var line = roads[i]
		var a := Vector2(line[0],line[1])
		var q := Vector2(line[2],line[3])
		var axis := a.direction_to(q)
		var width := float(line[4])
		var divided := Divided.direction_for(a,q,width)!=0
		var sign_ := int(row[1])
		if divided and sign_<0: continue # City.road draws only 9 cm on this median.
		if divided: width=Divided.WIDTH
		var start := float(row[2])
		var end := float(row[3])
		if end-start<4.79 or start<0. or end>a.distance_to(q)+.01: continue
		var d := axis*sign_
		var n := Vector2(-d.y,d.x)
		var p := a+axis*(start if sign_>0 else end)+n*(width*.5+.03)
		var span := end-start
		var blocked := false
		for strip in runways:
			var steps := ceili(span/2.)
			for k in range(steps+1):
				if Pads.within(strip,p+n*.79+d*(span*k/steps),2.):
					blocked=true
					break
			if blocked: break
		if not blocked: run(b,region,d,p,width,span)
