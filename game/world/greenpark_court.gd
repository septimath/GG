extends RefCounted
## 2024 Yandex panorama of the Net Sten fitness area, south of the dry fountain.
## An original ground-level interpretation; see docs/greenpark-fitness.md.
const Models=preload("res://art/models.gd")
const StreetSolids=preload("res://world/street_solids.gd")
const OWNER=Vector2i(0,7)
const CAMERA=Vector2(152.2,1860.6)
const LOOK=Vector2(150.2,1831.7)
const CENTER=Vector2(150.,1844.55)
const ORANGE=Color("d8592c")
const STEEL=Color("babbb4")
const WOOD=Color("9b8263")
const BLACK=Color("363b38")

static func q(x:float,z:float)->Vector2:
	return CENTER+Vector2(x,z)

static func point(region,x:float,z:float,y:float)->Vector3:
	return region.point(q(x,z),y)

static func replaces_tree(p:Vector2)->bool:
	# The old point samples represent landscaping, not 15 m trees in the gym.
	return p.x>=132. and p.x<=166. and p.y>=1836.5 and p.y<=1851.

static func hedges(district,parent)->void:
	var rng=RandomNumberGenerator.new()
	rng.seed=490126
	var poses:Array=[]
	for patch in [[-16.,-6.,-7.7], [2.,14.,-7.65], [-9.,-2.,7.25], [7.,13.,7.25]]:
		for i in range(roundi((patch[1]-patch[0])/.74)+1):
			var x:float=patch[0]+i*.74
			var d:float=patch[2]+.36*sin(x*.52)
			for z in [-.33,.33]:
				var p:=q(x+rng.randf_range(-.17,.17),d+z)
				var scale:=Vector3(rng.randf_range(.89,1.18),rng.randf_range(.48,.69),rng.randf_range(.85,1.13))
				poses.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(scale),district.region.point(p)))
	if not district.props.has("greenpark-low-hedge"):
		district.props["greenpark-low-hedge"]=Models.infill_shrub(district.mat)
	var node=Models.instances(parent,district.props["greenpark-low-hedge"],poses)
	node.visibility_range_end=155.
	node.visibility_range_end_margin=15.
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func greens(rows:Array)->void:
	for plant in [[-14.8,-7.45,5.1],[-5.5,-7.45,4.45],[6.2,-8.19,4.72],[14.3,6.75,5.3]]:
		var p:=q(plant[0],plant[1])
		rows.append([p.x,p.y,plant[2]])

static func build(district,b,bins:Dictionary)->void:
	var r=district.region
	# The bands meet the diagonal mapped paths without changing their widths or routing.
	# Keep the diagonal through-route and the public paths at both edges clear.
	for n in 10:
		var z:float=(n-4.5)*1.17
		var lo:float=-21.0+maxf(0.,-z)*.49
		var hi:float=21.7-maxf(0.,z)*.58
		var color:=Color("686360") if n%2==0 else Color("716b64")
		district.paving(b,q((lo+hi)*.5,z),0.,Vector2(hi-lo,1.168),color,.091,4)
		district.paving(b,q((lo+hi)*.5,z-.53),0.,Vector2(hi-lo,.106),Color("aca087"),.094,4)
	# Warm paving around the two table tennis slabs, alternating with gray ribs.
	for i in 16:
		var z:float=(i-7.5)*.55
		district.paving(b,q(13.55,z),0.,Vector2(12.8,.546),Color("645d55") if i%2==0 else Color("a18b6b"),.101,4)
	# Orange-painted street-workout stations and low pale steel supports.
	var bars=[[-12.4,-9.8,-.75,2.23],[-9.8,-7.53,-.75,2.48],
		[-7.53,-5.25,-.75,1.93],[-12.8,-10.5,2.58,1.06],
		[-10.36,-8.42,3.28,.82],[-8.5,-6.48,3.9,.50],
		[-4.72,-3.04,-1.95,2.12],[-4.72,-3.04,.2,1.54]]
	var supports={}
	for bar in bars:
		for x in bar.slice(0,2):
			var key:=q(x,bar[2])
			if supports.get(key,0.)<bar[3]:
				supports[key]=bar[3]
		Models.limb(b,point(r,bar[0],bar[2],bar[3]-.085),point(r,bar[1],bar[2],bar[3]-.085),.024,.024,STEEL)
	for p in supports:
		var anchor:Vector3=r.point(p,.093)
		Models.limb(b,anchor,anchor+Vector3.UP*supports[p],.044,.044,ORANGE)
		for k in [.125,supports[p]-.097]:
			Models.limb(b,anchor+Vector3.UP*(k-.024),anchor+Vector3.UP*(k+.024),.051,.051,ORANGE.lightened(.12))
		StreetSolids.put(bins,p,.27)
	for x in [-4.72,-3.04]:
		for i in range(1,6):
			Models.limb(b,point(r,x,-1.95,i*.29+.21),point(r,x,.2,i*.26+.18),.022,.022,STEEL)
	for i in 3:
		var x:float=-4.1+i*.67
		for k in 8:
			var a:=PI*k/8.
			var d:=PI*(k+1)/8.
			Models.limb(b,point(r,x,4.05+cos(a)*.43,.112+sin(a)*.48),point(r,x,4.05+cos(d)*.43,.112+sin(d)*.48),.023,.023,STEEL)
		StreetSolids.put(bins,q(x,4.05),.48)
	rock(r,b,bins,-16.7,2.18,1.68,.0)
	rock(r,b,bins,-15.42,-3.31,2.46,.73)
	for x in [10.8,17.1]:
		table(r,b,bins,x,0.)
	# Two backless timber benches and one low lamp line frame the long strip.
	for x in [-5.2,10.24,17.2]:
		# Bench faces the central strip.
		var z:=5.96 if x<0. else -5.98
		for s in [-1.,1.]:
			if s<0.: b.seat_line(point(r,x,z,.464),0. if z>0. else PI,3)
			b.box(point(r,x+s*.76,z,.23),Vector3(.16,.31,.44),BLACK)
			StreetSolids.put(bins,q(x+s*.76,z),.37)
		for i in 5:
			b.box(point(r,x,z+(i-2)*.087,.43),Vector3(2.09,.067,.075),WOOD.lightened(.02*i))
	for l in [[-18.,6.19],[5.7,6.47],[15.1,-7.3]]:
		var p:=point(r,l[0],l[1],.09)
		b.box(p+Vector3.UP*1.65,Vector3(.102,3.3,.102),BLACK)
		b.box(p+Vector3(.20,3.28,0),Vector3(.45,.075,.12),BLACK)
		b.box(p+Vector3(.25,3.236,0),Vector3(.26,.019,.086),Color("c6c5aa"),0.,true)
		StreetSolids.put(bins,q(l[0],l[1]),.24)

static func table(r,b,bins:Dictionary,x:float,z:float)->void:
	var center:=point(r,x,z,.86)
	for s in [-1.,1.]:
		b.box(center+Vector3(s*.699,0.,0.),Vector3(1.36,.064,1.55),Color("d0d0bf"))
		for leg in [-1.,1.]:
			var base:=point(r,x+s*.45,z+leg*.33,.104)
			Models.limb(b,base,center+Vector3(s*1.14,-.031,leg*.63),.026,.026,STEEL)
			Models.limb(b,base,center+Vector3(s*.28,-.031,leg*.71),.026,.026,STEEL)
		StreetSolids.put(bins,q(x+s*.89,z),.70)
	b.box(center+Vector3.UP*.128,Vector3(.019,.189,1.61),Color("7d817a"))
	for k in 9:
		b.box(center+Vector3(0.,.209,(k-4)*.177),Vector3(.044,.018,.146),STEEL)
	StreetSolids.put(bins,q(x,z),.73)

static func rock(r,b,bins:Dictionary,x:float,z:float,h:float,turn:float)->void:
	# Broad angular panels around an asymmetric freestanding bouldering block.
	var p:=point(r,x,z,.09)
	var radii=[.59,.74,.55,.31]
	var heights=[.025,.29,.71,.94]
	var rings:Array=[]
	for j in 4:
		var ring:Array[Vector3]=[]
		for i in 7:
			var phi:=TAU*i/7.+turn+(j%2)*.245
			var radius:float=radii[j]*(1.+.115*sin(i*2.1+j*.58))
			ring.append(p+Vector3(cos(phi)*radius*h,(heights[j]+.055*sin(i*1.72+j))*h,sin(phi)*radius*h*.81))
		rings.append(ring)
	var colors=[Color("aaab9e"),Color("848784"),Color("b2b0a3"),Color("485b76"),Color("7cb85c"),Color("9ca49a")]
	b.kind=Vector2(4,0)
	for j in 3:
		for i in 7:
			var k:=(i+1)%7
			var a:Vector3=rings[j][i]
			var d:Vector3=rings[j][k]
			var u:Vector3=rings[j+1][i]
			var v:Vector3=rings[j+1][k]
			var color:Color=colors[(i+2*j+roundi(turn*3.))%colors.size()]
			var n:Vector3=(u-a).cross(d-a).normalized()
			b.tint=color
			b.tri(a,d,u)
			b.tint=color.lightened(.055)
			b.tri(d,v,u)
			if j==0: continue
			for fraction in [.24,.59]:
				var site:=a.lerp(d,fraction).lerp(u.lerp(v,fraction),.35+sin(i+fraction)*.19)
				Models.limb(b,site,site+n*.052,.047,.037,Color("535952") if i%2==0 else Color("87794c"))
	var top:=p+Vector3.UP*h
	for i in 7:
		b.tint=colors[i%3]
		b.tri(top,rings[3][i],rings[3][(i+1)%7])
	StreetSolids.put(bins,q(x,z),h*.55)
