extends RefCounted
## The 45 m dry fountain on the Green Park pedestrian boulevard. All
## geometry is original, including the striped plaza and nozzle rims.
const StreetSolids=preload("res://world/street_solids.gd")
const Batch=preload("res://world/batch.gd")
const Models=preload("res://art/models.gd")
const CENTER=Vector2(158.3,1827.6)
const CAMERA=Vector2(167.4,1819.4)
const LOOK=Vector2(139.5,1834.0)
const OWNER=Vector2i(0,7)
const AXIS=.025
const JET_HEIGHT=2.8
const LENGTH=45.
const WIDTH=11.8
const STONE=[Color("77787b"),Color("92918e"),Color("a7a19a"),Color("656a70")]
const WOOD=Color("775a40")
const DARK=Color("363e41")

static func q(x:float,z:float)->Vector2:
	return CENTER+Vector2(x,z).rotated(-AXIS)

static func nozzle_sites()->Array[Vector2]:
	var rows:Array[Vector2]=[]
	for column in 28:
		for lane in 5:
			# Procession lanes are staggered with two larger crossing gaps.
			var x=-20.65+float(column)*1.53
			if column>=9: x+=.16
			if column>=18: x+=.18
			var z=(float(lane)-2.)*2.24
			z+=.23*sin(column*.68+lane*1.54)
			rows.append(Vector2(x+(float(lane%2)-.5)*.26,z))
	return rows

static func point(region,x:float,z:float,y:float)->Vector3:
	return region.point(q(x,z),y)

static func plaza(district,b,entry)->void:
	var region=district.region
	var bins:Dictionary=entry.solids
	# Paving registers the full walkable surface for the lawn exclusion mask.
	var long_extents=[-.5,-.32,-.13,.065,.235,.39,.5]
	for i in range(long_extents.size()-1):
		var z:float=(long_extents[i]+long_extents[i+1])*WIDTH*.5
		var w:float=(long_extents[i+1]-long_extents[i])*WIDTH
		district.paving(b,q(0,z),AXIS,Vector2(LENGTH,w),STONE[i%STONE.size()],.098,10)
	for x in [-22.0,22.0]:
		district.paving(b,q(x,0),AXIS,Vector2(.57,WIDTH+.8),Color("c0b6a5"),.112,10)
	for z in [-6.15,6.15]:
		district.paving(b,q(0,z),AXIS,Vector2(45.0,.48),Color("b3aba0"),.104,10)
		for x in [-20.5,-.6,19.5]:
			var drain:=point(region,x,z,.13)
			b.box(drain,Vector3(1.2,.031,.19),DARK,AXIS)
			for i in 6:
				b.box(point(region,x-.51+i*.2,z,.149),Vector3(.025,.012,.174),Color("8a8b85"),AXIS)
	# Eight benches and two low timber terraces leave cross-walking gaps.
	for side in [-1.,1.]:
		for x in [-16.,-7.9,6.3,15.8]:
			var z:float=side*7.5
			for leg in [-1.,1.]:
				b.box(point(region,x+leg*.77,z,.241),Vector3(.22,.45,.56),DARK,AXIS)
				StreetSolids.put(bins,q(x+leg*.62,z),.39)
			b.seat_line(point(region,x,z,.489),AXIS+(0. if side>0. else PI),3)
			for slat in 5:
				b.box(point(region,x,z+(slat-2)*.13,.457),Vector3(2.18,.063,.117),WOOD.lightened(slat*.026),AXIS)
	# The north side has paired simple black promenade lights.
	for x in [-19.,-6.2,7.7,20.2]:
		var p:=point(region,x,-9.4,.035)
		Models.limb(b,p,p+Vector3.UP*3.5,.071,.05,DARK)
		var arm=Vector3.BACK.rotated(Vector3.UP,AXIS)*.43
		Models.limb(b,p+Vector3.UP*3.47,p+Vector3.UP*3.47+arm,.047,.035,DARK)
		b.box(p+arm+Vector3.UP*3.445,Vector3(.2,.055,.29),Color("d8d5c1"),AXIS,true)
		StreetSolids.put(bins,q(x,-9.4),.25)
	for step_id in 3:
		var ht=.26+.17*step_id
		var z=9.29+step_id*.7
		for x in [-11.,10.]:
			b.seat_line(point(region,x,z,ht+.052),AXIS,10,.714)
			b.box(point(region,x,z,ht*.5),Vector3(7.4,ht,.65),STONE[3],AXIS)
			for slat in 4:
				b.box(point(region,x,z+(slat-1.5)*.139,ht+.026),Vector3(7.32,.052,.127),WOOD,AXIS)
			for i in range(-3,4): StreetSolids.put(bins,q(x+i*1.03,z),.39)
	# Flush stainless nozzles in the city batch, one extra no-shadow water mesh.
	var jets=Batch.new()
	for spot in nozzle_sites():
		var c:=point(region,spot.x,spot.y,.133)
		for i in 6:
			var a:=Vector3(cos(TAU*i/6.),0.,sin(TAU*i/6.))
			var d:=Vector3(cos(TAU*(i+1)/6.),0.,sin(TAU*(i+1)/6.))
			b.kind=Vector2(4.,0.)
			b.tint=Color("b6b8ae")
			b.quad(c+a*.14,c+a*.051,c+d*.051,c+d*.14,Vector3.UP)
		jets.kind=Vector2(0.,spot.x*.71+spot.y*.87)
		for i in 6:
			var a:=Vector3(cos(TAU*i/6.),0.,sin(TAU*i/6.))
			var d:=Vector3(cos(TAU*(i+1)/6.),0.,sin(TAU*(i+1)/6.))
			var top:=c+Vector3.UP*JET_HEIGHT
			jets.quad(c+a*.063,c+d*.063,top+d*.024,top+a*.024,(a+d).normalized())
	var spray=jets.attach(entry.node,district.gp_jets)
	spray.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spray.visibility_range_end=126.
	spray.visibility_range_end_margin=12.
