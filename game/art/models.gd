extends RefCounted
const Batch = preload("res://world/batch.gd")

# Parked and moving vehicles use the same meshes and distance thresholds.
static func car(_mat,paint,suv=false):
	return preload("res://art/vehicle_pack.gd").traffic(paint,1 if suv else 0)

static func limb(b,p,q,ra,rb,col):
	b.tint=col
	b.kind=Vector2(4,0)
	var dir=p.direction_to(q)
	var x=dir.cross(Vector3.RIGHT if absf(dir.z)>.98 else Vector3.BACK).normalized()
	for i in 9:
		var a=x.rotated(dir,TAU*i/9)
		var d=x.rotated(dir,TAU*(i+1)/9)
		b.quad(p+a*ra,p+d*ra,q+d*rb,q+a*rb,a)
		b.tri(q,q+d*rb,q+a*rb)

const Person=preload("res://art/person.gd")

static func human(_mat,color,walking=false,variant=0):
	return Person.new().build(color,variant,not walking)

# Crossed tapers stay visible edge-on. Reuse the bark material through the
# winter rather than attaching twig silhouettes to the leaf cards.
static func taper(b,a,d,r,t,col):
	var axis=a.direction_to(d)
	var u=axis.cross(Vector3.RIGHT if absf(axis.x)<.91 else Vector3.FORWARD).normalized()
	var v=u.cross(axis)
	b.kind=Vector2(4,0)
	b.tint=col
	b.quad(a-u*r,a+u*r,d+u*t,d-u*t,v)
	b.quad(a-v*r,a+v*r,d+v*t,d-v*t,u)

static func branchlets(b,start,tip,out,wood,seed_):
	for i in 3:
		var side=1. if i%2==0 else -1.
		var base=start.lerp(tip,.18+i*.26)
		var axis=out.rotated(Vector3.UP,side*(.72+.31*sin(seed_+i)))
		var end=base+axis*(.098-.014*i)+Vector3.UP*(.066+.026*i)
		var bend=base.lerp(end,.52)+out*.017
		taper(b,base,bend,.0034,.002,wood)
		taper(b,bend,end,.002,.00042,wood)
		taper(b,bend,end-axis*.052+Vector3.UP*.047-out*.029,.0013,.00031,wood)

static func tree(mat,variant,far=false):
	var b=Batch.new()
	var rng=RandomNumberGenerator.new()
	rng.seed=234+variant
	var wood=Color("68503d") if variant!=1 else Color("c3bead")
	if far: taper(b,Vector3.ZERO,Vector3.UP*.68,.016,.005,wood)
	else:
		limb(b,Vector3.ZERO,Vector3.UP*.48,.018,.009,wood)
		limb(b,Vector3.UP*.48,Vector3(.018,.75,0),.009,.003,wood)
	var leaf=[Color("627a36"),Color("7d903c"),Color("43633c")][variant]
	# Crossed, inclined sprays use a masked texture with mipmaps. No alpha sorting.
	if variant<2:
		# Deciduous silhouette survives winter, including the distant LOD.
		for j in (5 if far else 8):
			var a=j*2.399+variant*.4
			var h=.24+j*.047
			var out=Vector3(cos(a),0,sin(a))
			var fork=Vector3.UP*(h+.13)+out*(.08 if variant==1 else .13)
			var tip=fork+out*.071+Vector3.UP*.13
			if far:
				var wing=Vector3(-out.z,0,out.x)
				b.tint=wood
				b.kind=Vector2(4,0)
				var root=Vector3.UP*h
				b.quad(root-wing*.011,root+wing*.011,tip+wing*.001,tip-wing*.001,out)
			else:
				limb(b,Vector3.UP*h,fork,.008-j*.00047,.0037,wood)
				taper(b,fork,tip,.0043,.0011,wood)
				branchlets(b,fork,tip,out,wood,j+variant)
				var top=tip+Vector3.UP*(.053+.051*absf(sin(a)))+out*.022
				taper(b,tip,top,.0015,.00039,wood)
				taper(b,tip,top-out*.063,.0011,.00028,wood)
	if not far:
		for j in 5:
			var d=Vector3.RIGHT.rotated(Vector3.UP,j*TAU/5.+.02)
			taper(b,d*.006+Vector3.UP*.067,d*.038-Vector3.UP*.004,.012,.004,wood.darkened(.22))
	var amount=2 if far else 8
	for j in amount:
		var a=j*2.4+rng.randf_range(-.22,.22)
		var r=.143 if j<6 else .04
		if variant==1: r*=.58
		var p=Vector3(cos(a)*r,.43+j*.058,sin(a)*r)
		var size=Vector2(.245,.265)*rng.randf_range(.78,1.19)
		if variant==1: size*=Vector2(.74,1.22)
		if far:
			p=Vector3(0,.64,0)
			size=Vector2(.26 if variant==1 else .38,.434)
		elif j<6:
			var start=Vector3(0,.23+j*.036,0)
			var mid=start.lerp(p,.53)+Vector3(cos(a)*.045,0,sin(a)*.045)
			b.tint=wood.darkened(.2)
			b.kind=Vector2(4,0)
			var side=Vector3(-sin(a),0,cos(a))*.012
			b.quad(start-side,start+side,mid+side*.6,mid-side*.6,Vector3.UP)
			b.quad(mid-side*.6,mid+side*.6,p+side*.2,p-side*.2,Vector3.UP)
		b.kind=Vector2(7,variant)
		b.tint=leaf.darkened(.23-j*.029)
		for i in (1 if far else 2):
			var angle=a+i*1.56
			var x=Vector3(cos(angle),0,sin(angle))*size.x
			var y=Vector3.UP.rotated(x.normalized(),.31 if i==0 else -.62)*size.y
			b.quad(p-x+y,p+x+y,p+x-y,p-x-y,x.cross(y).normalized())
	return b.mesh(mat)

# Lightweight infill: 6 canopy planes and just four permanent, low-poly
# branches. Shares the seasonal material with original trees.
static func infill_tree(mat,variant):
	var b=Batch.new()
	var wood=Color("706052") if variant==0 else Color("b7b2a1")
	var foliage=Color("677d4a") if variant==0 else Color("6f874c")
	limb(b,Vector3.ZERO,Vector3.UP*.52,.017,.008,wood)
	taper(b,Vector3.UP*.52,Vector3(.016,.93,0),.008,.001,wood)
	for i in 4:
		var d=Vector3.RIGHT.rotated(Vector3.UP,TAU*i/4.+.32)
		var a=Vector3.UP*(.25+.054*i)
		var e=Vector3.UP*(.64+.034*i)+d*.18
		var elbow=a.lerp(e,.48)+d*.034
		taper(b,a,elbow,.009,.006,wood)
		taper(b,elbow,e,.006,.0026,wood)
		branchlets(b,elbow,e,d,wood,i)
	for i in 6:
		var u=Vector3.RIGHT.rotated(Vector3.UP,i*2.4)
		var p=Vector3.UP*(.56+i*.052)+u*(.1 if i<4 else .029)
		var right=u*(.244 if variant==0 else .208)
		var up=Vector3.UP.rotated(u,(-1 if i%2==0 else 1)*.4)*(.19+.009*i)
		b.kind=Vector2(7,variant)
		b.tint=foliage.darkened(.16-.024*i)
		b.quad(p-right+up,p+right+up,p+right-up,p-right-up,right.cross(up).normalized())
	return b.mesh(mat)

static func infill_shrub(mat):
	var b=Batch.new()
	for i in 4:
		var d=Vector3.RIGHT.rotated(Vector3.UP,i*2.39)
		var p=Vector3.UP*.49+d*.17
		var right=d*.50
		var up=Vector3.UP.rotated(d,.45)*.49
		b.kind=Vector2(7,2 if i==3 else 0)
		b.tint=Color("6b8447").darkened(.083*i)
		b.quad(p-right+up,p+right+up,p+right-up,p-right-up,right.cross(up).normalized())
	return b.mesh(mat)

static func lamp(mat):
	var b=Batch.new()
	b.box(Vector3(0,4,0),Vector3(.13,8,.13),Color("68737b"))
	b.box(Vector3(0,8,-.92),Vector3(.11,.1,1.95),Color("526071"))
	b.box(Vector3(0,7.93,-1.88),Vector3(.42,.17,.89),Color("fff1cb"),0,true)
	return b.mesh(mat)

static func instances(parent,model,poses):
	if poses.is_empty(): return
	var m=MultiMesh.new()
	m.transform_format=MultiMesh.TRANSFORM_3D
	m.mesh=model
	m.instance_count=poses.size()
	for i in poses.size(): m.set_instance_transform(i,poses[i])
	var node=MultiMeshInstance3D.new()
	node.multimesh=m
	if model and model.get_surface_count(): Batch.preserve_shadow_sides(node,model.surface_get_material(0))
	# The headless dummy renderer returns identity transforms on readback.
	if Engine.has_meta(&"ew_census"): node.set_meta(&"source_poses",poses)
	parent.add_child(node)
	return node

static func balcony(mat):
	var b=Batch.new()
	var white=Color("dcd9cb")
	b.box(Vector3(0,0,.43),Vector3(2.78,.17,.96),white)
	b.box(Vector3(0,.49,.88),Vector3(2.73,.89,.073),Color("a8b1b2"))
	b.box(Vector3(0,1.71,.84),Vector3(2.67,1.55,.06),Color("4f6a7e"))
	b.box(Vector3(0,2.56,.44),Vector3(2.8,.14,.98),white)
	b.box(Vector3(0,.95,.9),Vector3(2.75,.06,.085),white)
	for x in [-1.32,-.44,.44,1.32]:
		b.box(Vector3(x,1.7,.895),Vector3(.045,1.59,.06),white)
	for x in [-1.32,1.32]:
		b.box(Vector3(x,1.27,.43),Vector3(.075,2.54,.87),white)
	return b.mesh(mat)

# A 10.8 m low-floor city bus. Same forward axis as the car meshes.
static func bus(_mat):
	var b=Batch.new()
	var blue=Color("0e82cb")
	var ink=Color("152332")
	var glass=Color("234253")
	var trim=Color("cad6d8")
	var amber=Color("ffb745")
	b.box(Vector3(0,.8,0),Vector3(2.39,1.04,10.58),blue)
	b.box(Vector3(0,1.98,0),Vector3(2.36,1.54,10.49),ink)
	b.box(Vector3(0,2.78,0),Vector3(2.41,.19,10.55),blue)
	b.box(Vector3(0,2.93,.55),Vector3(2.12,.22,7.43),trim)
	b.box(Vector3(0,3.11,1.34),Vector3(1.64,.17,2.82),Color("81939d"))
	for s in [-1,1]:
		var x=s*1.2
		b.box(Vector3(x,2.675,0),Vector3(.034,.073,10.4),blue)
		b.box(Vector3(x,.344,0),Vector3(.04,.095,10.46),ink)
		for i in 8:
			var z=-4.55+i*1.3
			b.kind=Vector2(1,0)
			b.tint=glass
			var at=Vector3(x+s*.019,1.94,z)
			var h=Vector3.UP*.635
			var l=Vector3.BACK*.603*s
			b.quad(at-l-h,at+l-h,at+l+h,at-l+h,Vector3.RIGHT*s)
			b.box(Vector3(x,2.31,z),Vector3(.052,.044,1.25),ink)
			b.box(Vector3(x,.93,z),Vector3(.047,.044,1.29),trim)
			if i%2==0: b.box(Vector3(x,.44,z),Vector3(.049,.055,.15),amber,0,true)
			for j in 4:
				var p=Vector3(x+s*.016,1.07,z+(.16*j-.47))
				var dir=Vector3(.0,.018,.041)
				var span=Vector3.BACK*.082
				b.tint=Color("6bbce8")
				b.kind=Vector2(4,0)
				b.quad(p-dir-span,p-dir+span,p+dir+span,p+dir-span,Vector3.RIGHT*s)
		for z in [-2.97,3.]:
			var axle=Vector3(s*1.11,.5,z)
			for i in 16:
				var a=Vector3.UP.rotated(Vector3.RIGHT,i*TAU/16)
				var c=Vector3.UP.rotated(Vector3.RIGHT,(i+1)*TAU/16)
				var out=Vector3.RIGHT*s*.143
				b.tint=ink
				b.quad(axle-out+a*.5,axle-out+c*.5,axle+out+c*.5,axle+out+a*.5,a)
				var p=axle+out
				b.tri(p,p+a*.5,p+c*.5)
				b.tint=trim
				p+=out*.05
				b.tri(p,p+a*.29,p+c*.29)
				if i%2==0:
					var k=p+a*.175+out*.06
					var h=Vector3.UP*.034
					var w=Vector3.BACK*.034
					b.tint=ink
					b.quad(k-h,k-w,k+h,k+w,Vector3.RIGHT*s)
		b.box(Vector3(.88*s,.71,-5.31),Vector3(.39,.14,.11),Color("fff2cf"),0,true)
		b.box(Vector3(.98*s,.78,5.31),Vector3(.17,.51,.058),Color("dc2936"),0,true)
		b.box(Vector3(s*1.23,2.48,-5.17),Vector3(.53,.066,.08),ink)
		b.box(Vector3(s*1.45,2.21,-5.17),Vector3(.18,.49,.16),ink)
	for z in [-4.41,-.46,4.3]:
		for side in [-1,1]:
			b.box(Vector3(1.226,1.49,z+side*.33),Vector3(.058,2.32,.646),ink)
			b.box(Vector3(1.26,1.56,z+side*.33),Vector3(.03,1.91,.536),glass)
			b.box(Vector3(1.267,.43,z+side*.33),Vector3(.031,.072,.61),amber)
	b.tint=glass
	b.kind=Vector2(1,0)
	b.quad(Vector3(-1.14,.99,-5.316),Vector3(-1.14,2.35,-5.316),Vector3(1.14,2.35,-5.316),Vector3(1.14,.99,-5.316),Vector3.FORWARD)
	b.box(Vector3(0,.918,-5.317),Vector3(2.27,.034,.046),trim)
	b.box(Vector3(0,.526,-5.317),Vector3(2.27,.047,.046),ink)
	for s in [-1.,1.]:
		var pivot=Vector3(s*.494,1.02,-5.343)
		b.box(Vector3(s*.833,.553,-5.33),Vector3(.415,.029,.071),trim)
		limb(b,pivot,pivot+Vector3(.373,.29,0),.013,.014,ink)
		limb(b,pivot+Vector3(-.353,.149,0),pivot+Vector3(.518,.329,0),.019,.019,ink)
	b.box(Vector3(0,.655,-5.318),Vector3(.528,.117,.016),Color("e4c041"))
	b.box(Vector3(0,2.53,-5.28),Vector3(2.28,.34,.074),ink)
	# Dot-matrix destination board. One surface, including the lit pixels.
	var letters=[[17,27,21,21,17,17,17],[31,16,16,30,16,16,31],[31,4,4,4,4,4,4],
		[30,17,17,30,16,16,16],[14,17,17,17,17,17,14]]
	b.kind=Vector2(3,0)
	b.tint=amber
	var h=Vector3.UP*.015
	var r=Vector3.RIGHT*.018
	for i in letters.size():
		for j in 7:
			for k in 5:
				if (letters[i][j]&(1<<(4-k)))==0: continue
				var point=Vector3((14-i*6-k)*.047,2.53+(3-j)*.039,-5.329)
				b.quad(point-h-r,point-h+r,point+h+r,point+h-r,Vector3.FORWARD)
	for i in 6:
		b.box(Vector3(0,1.69+.094*i,5.26),Vector3(1.92,.042,.053),trim)
	var material=ShaderMaterial.new()
	material.shader=preload("res://art/vehicle_finish.gdshader")
	material.set_shader_parameter(&"size_xz",Vector2(1.27,5.33))
	return b.mesh(material)

# One surface for the second line of trees. Bent taper, six unlocked
# branch forks, inner sprays and a windward crown. Small branches stay in winter.
static func avenue_tree(mat):
	var b=Batch.new()
	var wood=Color("776456")
	var leaf=Color("598042")
	var elbow=Vector3(.012,.32,-.015)
	var trunk=Vector3(-.018,.61,.009)
	limb(b,Vector3(0,-.012,0),elbow,.019,.012,wood)
	taper(b,elbow,trunk,.012,.006,wood)
	taper(b,trunk,Vector3(.021,.923,.016),.006,.001,wood)
	for i in 7:
		var d=Vector3.RIGHT.rotated(Vector3.UP,2.4*i)
		var base=elbow.lerp(trunk,i*.132)
		var fork=base+d*(.105+.026*sin(i*4.1))+Vector3.UP*(.096+.012*i)
		var tip=fork+d*(.095-.009*i)+Vector3.UP*(.132+.03*sin(i))
		taper(b,base,fork,.007,.004,wood)
		taper(b,fork,tip,.004,.001,wood)
		taper(b,fork,tip-d.rotated(Vector3.UP,.72)*.102+Vector3.UP*.049,.0036,.0006,wood)
		var center=tip-d*.073
		for side in 2:
			var x=d.rotated(Vector3.UP,.58+side*1.46)*(.18+.031*cos(i))
			var y=Vector3.UP.rotated(x.normalized(),.53-side*.81)*(.189+.021*i/7.)
			b.kind=Vector2(7,1)
			b.tint=leaf.darkened(.20-.041*i)
			b.quad(center-x+y,center+x+y,center+x-y,center-x-y,x.cross(y).normalized())
	return b.mesh(mat)

static func hedge(mat):
	var b=Batch.new()
	# Sloping shoulders, shaded base and a broken, clipped top.
	for side in [-1.,1.]:
		var a=Vector3(-.504,.04,.38*side)
		var d=Vector3(-.504,.89,.305*side)
		b.kind=Vector2(8,0)
		b.tint=Color("456037")
		b.quad(a,a+Vector3.RIGHT*1.008,d+Vector3.RIGHT*1.008,d,Vector3.BACK*side)
		var end=Vector3(.5*side,0,0)
		b.quad(end+Vector3(0,.04,-.38),end+Vector3(0,.04,.38),end+Vector3(0,.89,.31),end+Vector3(0,.89,-.31),Vector3.RIGHT*side)
	b.tint=Color("63804c")
	b.quad(Vector3(-.505,.892,-.31),Vector3(.505,.892,-.31),Vector3(.505,.892,.31),Vector3(-.505,.892,.31),Vector3.UP)
	for i in 5:
		var p=Vector3(-.41+.203*i,.78,.073*sin(i*8.))
		var x=Vector3(.18,0,.07)
		var y=Vector3(0,.204,.21)
		b.kind=Vector2(7,0)
		b.tint=Color("64824a")
		b.quad(p-x+y,p+x+y,p+x-y,p-x-y,Vector3.UP)
	return b.mesh(mat)
