extends RefCounted
## Street furniture follows public OSM points projected onto rendered lane
## geometry. Markings are terrain-conforming geometry, no floating decals.
const Batch = preload("res://world/batch.gd")
const Road = preload("res://art/road_furniture.gd")
const Pads = preload("res://world/flight_pads.gd")
const Solids = preload("res://world/street_solids.gd")
const Frame = preload("res://world/street_frame.gd")
const Footways = preload("res://world/footways.gd")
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
	railing.shader = preload("res://art/lettering.gdshader")
	railing.set_shader_parameter(&"enclosure",true)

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
	if host.owns(id,Vector2(-42.,1149.7)): clock_stop(b,groups,entry)
	if host.owns(id,Vector2(-1288.,794.)): parking(b,groups,entry,Vector2(-1300.,810.),Vector2(-1283.,779.),-3.8,1.06,true)
	if host.owns(id,Vector2(-932.,314.)): parking(b,groups,entry,Vector2(-946.,321.),Vector2(-921.,308.5),-3.85,.472)
	if host.owns(id,Vector2(24.,1374.)): add_post(groups,entry,"no_stop",Vector2(24.,1374.),0.)
	if host.owns(id,Vector2(-366.,1573.)): add_post(groups,entry,"limit",Vector2(-366.,1573.),-.91)
	var runways = Pads.strips_in(id)
	Footways.build(b,region,entry.roads,layer.get("footways",[]),runways)
	for r in layer.get("junctions",[]): junction(b,groups,entry,r,runways)
	for r in layer.get("bays",[]): bay(b,r)
	enclosures(entry,layer.get("fences",[]),runways)

func clock_stop(b,groups,entry):
	var c:=Vector2(-42.,1149.7)
	var yaw:=-.5186
	var f=Frame.new(b,region.point(c,.115),yaw,letters)
	host.paving(b,c,yaw,Vector2(12.7,3.77),Color("a2998c"),.104)
	var stand=Frame.new(b,f.at(3.34,0,0),yaw+1.17,letters)
	stand.box(0,2.449,0,.155,4.898,.155,Color("425460"))
	stand.box(0,4.725,0,1.281,1.278,.201,Color("18293c"))
	stand.panel(0,4.725,.112,1.151,1.151,Color("eee9d6"),5)
	for i in 12:
		var a:=TAU*i/12.
		stand.bar(.421*sin(a),4.725+.421*cos(a),.51*sin(a),4.725+.51*cos(a),.13,.045,Color("223044"))
	stand.bar(0,4.725,-.239,4.897,.148,.069,Color("213046"))
	stand.bar(0,4.725,.37,4.936,.149,.051,Color("213046"))
	stand.disc(0,4.725,.16,.065,Color("c03525"))
	host.add(groups,"bin",f.at(-2.87,0.,.196),yaw)
	var hut=Frame.new(b,f.at(8.586,-.025,-2.78),yaw+.207,letters)
	hut.box(0,1.42,0,5.12,3.32,3.34,Color("282d30"))
	hut.box(0,3.196,0,5.451,.359,3.856,Color("ce672b"))
	hut.panel(0,1.526,1.686,4.674,1.657,Color("4c6876"),9,0.,Vector2(4,1))
	hut.box(0,.73,1.842,4.916,.142,.428,Color("ed7826"))
	hut.word(0,2.685,1.741,"ШАУРМА by Olcay",.409,4.772,Color("ffb059"))
	for i in range(-4,5):
		var pt=hut.at(i*.562,0,1.581)
		Solids.put(entry.solids,Vector2(pt.x,pt.z),.41)

func play(b,groups,entry,p):
	host.paving(b,p,.19,Vector2(17.,14.),Color("c17987"),.091,4)
	var f=Frame.new(b,region.point(p,.103),.19)
	var wood:=Color("bc844f")
	var green:=Color("61ab52")
	var steel:=Color("c2cdd1")
	for x in [-1.87,1.87]:
		for z in [-1.87,1.87]:
			f.tube(Vector3(x,0,z),Vector3(0,5.594,0),.132,wood)
		for k in 14:
			var t:=k/16.
			f.box(x*(1.-t),k*.35,0,.121,.265,(1.-t)*3.691,wood.lightened((k%3)*.055))
	f.box(0,2.673,0,2.108,.164,2.16,wood)
	var curve:=[Vector3(0,3.25,.691),Vector3(0,3.13,1.906),Vector3(.134,2.799,2.71),Vector3(.89,1.65,3.566),Vector3(1.919,.91,3.98),Vector3(3.035,.658,4.11)]
	for j in range(1,curve.size()): f.tube(curve[j-1],curve[j],.491,steel)
	f.tube(curve[-1],curve[-1]+Vector3.RIGHT*.03,.445,Color("31424c"))
	for j in 12:
		var a:=Vector3(-6.+j*.398,2.126+sin(j*.53)*.603,1.2)
		var c:=Vector3(-6.+(j+1)*.398,2.126+sin((j+1)*.53)*.603,1.2)
		f.tube(a,c,.081,green)
		f.box(a.x,a.y*.5,a.z,.034,a.y,.034,Color("2366b1"))
		if j%4==0: f.box(a.x,a.y*.5,a.z,.116,a.y,.112,green)
	for i in 5: f.box(-3.854,.262+i*.259,1.202,4.434,.03,.028,Color("357ec5"))
	for j in 11:
		f.box(-6.7, .336, -5.+j*.957,.193,.674,.194,[green,wood,YELLOW,Color("4e89cf")][j%4])
	for j in 16:
		for k in 3: f.box(-7.47+j,.064,6.341-k*.43,.969,.069,.412,[WHITE,wood,Color("b86d60")][(j+k*2)%3])
	host.add(groups,"bench",f.at(5.91,0,-3.417),.07)
	Solids.put(entry.solids,p,1.725)
