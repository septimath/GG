extends RefCounted
## Street furniture follows public OSM points projected onto rendered lane
## geometry. Markings are terrain-conforming geometry, no floating decals.
const Batch = preload("res://world/batch.gd")
const Road = preload("res://art/road_furniture.gd")
const Pads = preload("res://world/flight_pads.gd")
const Solids = preload("res://world/street_solids.gd")
const Frame = preload("res://world/street_frame.gd")
const WHITE = Color("f0eee2")
const YELLOW = Color("f7c13d")
const PARK = Color("5389c7")
var railing := ShaderMaterial.new()
var region
var host
var letters

func _init(district, lettering):
	host = district
	region = host.region
	letters = lettering
	railing.shader = preload("res://art/fence.gdshader")

func mark(b, center: Vector2, across: Vector2, along: Vector2, lift: float, color := WHITE):
	b.tint = color
	b.kind = Vector2(4,0)
	var a := center-across*.5
	var d := center+across*.5
	var v := along*.5
	b.quad(region.point(a-v,lift),region.point(d-v,lift),region.point(d+v,lift),region.point(a+v,lift),Vector3.UP)

func line(b, a: Vector2, d: Vector2, w: float, y: float, color := WHITE):
	var right := Vector2(a.y-d.y,d.x-a.x).normalized()
	mark(b,(a+d)*.5,right*w,d-a,y,color)

func arrow(b, p: Vector2, d: Vector2, h: float, bend := 0.):
	var n := Vector2(-d.y,d.x)
	mark(b,p,n*.158,d*2.92,h)
	var tip := p+d*1.85
	if bend:
		tip = p+d*1.32+n*bend*1.08
		d = n*bend
		n = Vector2(-d.y,d.x)
		mark(b,tip-d*.52,n*.165,d*1.04,h)
	b.tint = WHITE
	b.kind = Vector2(4,0)
	b.tri(region.point(tip,h),region.point(tip-d*1.11+n*.4,h),region.point(tip-d*1.11-n*.4,h))

func add_post(groups,entry,key: String,p: Vector2,yaw: float):
	if not host.props.has(key): host.props[key] = Road.build(key,host.mat)
	host.add(groups,key,region.point(p,.085),yaw)
	Solids.put(entry.solids,p,.235)

func junction(b,groups,entry,r,runways):
	var p := Vector2(r[0],r[1])
	var dir := Vector2(r[2],r[3]).normalized()
	var w: float = r[4]
	var signalized := bool(r[5])
	var zebra := bool(r[6])
	var directed := bool(r[7])
	var group := int(r[8])
	var y := .083+w*.009
	var side := Vector2(-dir.y,dir.x)
	if Pads.clear_trees(runways,p): return
	if zebra:
		var count := roundi(w/.96)
		for j in count:
			var pos := p + side*((j+.5)*w/count-w*.5)
			mark(b,pos,side*(w/count*.513),dir*3.92,y)
	if signalized: entry.signals.append([p,dir,w*.5+.19,group])
	for turn in ([1.] if directed else [1.,-1.]):
		var d: Vector2 = dir*turn
		var n: Vector2 = side*turn
		var approach := p-d*(2.46 if zebra else 1.6)
		var post := approach+n*(w*.5+.64)
		var key := "zebra"
		if signalized:
			key = "signal"+("_arm" if w>=8 else "")+("_zebra" if zebra else "")+str(group)
			var span := (w if directed else w*.5)-.47
			var offset := Vector2.ZERO if directed else n*w*.25
			mark(b,p-d*4.88+offset,n*span,d*.327,y+.006)
			var lanes := maxi(1,roundi(span/3.1))
			for j in lanes:
				var lift := n*span*((j+.5)/lanes-.5)
				arrow(b,p-d*10.8+offset+lift,d,y)
		if not Pads.clear_trees(runways,post):
			add_post(groups,entry,key,post,atan2(-d.x,-d.y))

func bay(b,r):
	var p := Vector2(r[0],r[1])
	var d := Vector2(r[2],r[3]).normalized()
	var n := Vector2(-d.y,d.x)
	var y: float = .081+r[4]*.009
	var outside: Vector2 = p+n*(r[4]*.5-.185)
	var span: float = r[5]
	var steps := maxi(2,roundi(span/2.1))*2
	var start := outside-d*span
	for i in range(1,steps+1):
		var q := outside+d*span*(float(i)/steps*2.-1.)-n*(2.19 if i%2 else 0.)
		line(b,start,q,.173,y,YELLOW)
		start = q
	var pieces := ceili(span*.49)
	for i in pieces:
		mark(b,outside+d*((i+.5)*span*2./pieces-span),n*.154,d*(span*2./pieces),y+.003,YELLOW)

func parking(b,groups,entry,a: Vector2,d: Vector2,depth: float,slanted: float,blue := false):
	# Ticks and end caps, with a keep-clear strip at the accessible end.
	var axis := a.direction_to(d)
	var n := Vector2(-axis.y,axis.x)
	var count := maxi(1,roundi(a.distance_to(d)/2.69))
	var length := a.distance_to(d)/count
	var width := n*depth+axis*slanted
	var tone := PARK if blue else WHITE
	for i in range(count+1):
		var p := a+axis*i*length
		if i<count: mark(b,p+axis*length*.5,axis*length*.68,n*.112,.155,tone)
		line(b,p,p+width*(1. if i in [0,count] else .22),.094,.157,tone)
		line(b,p+width*.79,p+width,.086,.157,WHITE)
	for i in 6:
		var m := a.lerp(a+width,i/6.)
		line(b,m,m+axis*length*.73+width*.17,.122,.16)
	add_post(groups,entry,"parking",a+width+n*signf(depth)*.44,atan2(-axis.x,-axis.y))

func enclosures(entry,rows,runways):
	if not rows: return
	var fences := Batch.new()
	for r in rows:
		var a := Vector2(r[0],r[1])
		var q := Vector2(r[2],r[3])
		if Pads.clear_trees(runways,a) or Pads.clear_trees(runways,q) or Pads.clear_trees(runways,(a+q)*.5): continue
		var kind := int(r[4])
		var h: float = [1.63,2.18,2.22][kind]
		fences.tint = [Color("2c4640"),Color("657470"),Color("949795")][kind]
		var u: Vector3 = region.point(a,.038)
		var v: Vector3 = region.point(q,.038)
		var up := Vector3.UP*h
		fences.kind = Vector2(1,kind)
		fences.quad(u,v,v+up,u+up,(v-u).cross(up).normalized(),Vector2.ZERO,Vector2(maxf(1.,roundf(a.distance_to(q)/2.45)),1.))
		# A line of overlapping footprints leaves mapped gates and paths open.
		var parts := ceili(a.distance_to(q)/.52)
		for k in parts: Solids.put(entry.solids,a.lerp(q,(k+.5)/parts),.307)
	var mesh = fences.attach(entry.node,railing)
	if mesh:
		mesh.name="CourtyardFences"
		mesh.visibility_range_end=147.
		mesh.visibility_range_end_margin=18.
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func build(id,b,groups,entry,layer):
	var runways = Pads.strips_in(id)
	for r in layer.get("junctions",[]): junction(b,groups,entry,r,runways)
	for r in layer.get("bays",[]): bay(b,r)
	enclosures(entry,layer.get("fences",[]),runways)
