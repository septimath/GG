extends RefCounted
const Batch = preload("res://world/batch.gd")

# Shared meshes use normalized local coordinates. A vehicle faces -Z.
static func car(mat,paint,suv=false):
	var b=Batch.new()
	var h=.19 if suv else 0.
	var rubber=Color("232934")
	var glass=Color("374e60")
	# A series of chamfered sections along the roof, pillars, sills and bumpers.
	var length=1. if not suv else 1.11
	var rings=[]
	for row in [[.27,.78,-2.09,2.08],[.39,.89,-2.245,2.22],[.66,.955,-2.24,2.23],[.85,.95,-2.16,2.225],[.98,.87,-1.29,1.94],[1.40+h,.725,-.55,1.02*length],[1.47+h,.69,-.47,1.0*length]]:
		var y=row[0]
		var x=row[1]
		var f=row[2]
		var z=row[3]
		rings.append([Vector3(-x+.16,y,f),Vector3(x-.16,y,f),Vector3(x,y,f+.19),Vector3(x,y,z-.18),Vector3(x-.16,y,z),Vector3(-x+.16,y,z),Vector3(-x,y,z-.18),Vector3(-x,y,f+.19)])
	for j in range(1,rings.size()):
		for i in 8:
			var u=rings[j-1][i-1]
			var v=rings[j-1][i]
			var w=rings[j][i]
			var q=rings[j][i-1]
			b.tint=rubber if j==1 else (glass if j==5 and i%2 else paint)
			b.kind=Vector2(6 if j==5 and i%2 else 4,0)
			b.quad(u,v,w,q,(w-u).cross(v-u).normalized())
	for i in 8: b.tri(Vector3(0,1.50+h,.22),rings[-1][i-1],rings[-1][i])
	b.box(Vector3(0,.55,-2.24),Vector3(1.09,.235,.035),rubber)
	b.box(Vector3(0,.57,2.24),Vector3(.53,.124,.035),Color("eeeede"))
	b.box(Vector3(0,.41,2.223),Vector3(1.45,.045,.036),rubber)
	b.box(Vector3(0,.81,2.235),Vector3(1.42,.025,.032),Color("a6acb2"))
	for side in [-1,1]:
		b.box(Vector3(.59*side,.747,-2.195),Vector3(.38,.11,.087),Color("fff1c7"),0,true)
		b.box(Vector3(.57*side,.738,2.22),Vector3(.45,.115,.055),Color("b51323"),0,true)
		b.box(Vector3(.57*side,.736,2.254),Vector3(.35,.024,.012),Color("fc8e6f"),0,true)
		b.box(Vector3(.54*side,.33,2.16),Vector3(.21,.086,.1),rubber)
		b.box(Vector3(.98*side,1.04,-.87),Vector3(.24,.11,.21),paint)
		for pos in [.04,1.03]:
			b.box(Vector3(.929*side,.869,pos),Vector3(.056,.035,.22),rubber)
		var u=Vector3(.876*side,.97,.13)
		var v=Vector3(.73*side,1.4+h,.13)
		b.tint=rubber
		var d=Vector3.BACK*.059
		b.quad(u-d,u+d,v+d,v-d,Vector3.RIGHT*side)
		for z in [-1.42,1.42]:
			var axle=Vector3(side*.87,.345,z)
			for i in 12:
				var a=Vector3.UP.rotated(Vector3.RIGHT,i*TAU/12)
				var c=Vector3.UP.rotated(Vector3.RIGHT,(i+1)*TAU/12)
				var out=Vector3.RIGHT*.146
				b.tint=rubber
				b.kind=Vector2(4,0)
				b.quad(axle-out+a*.35,axle-out+c*.35,axle+out+c*.35,axle+out+a*.35,a)
				var p=axle+side*out
				b.tri(p,p+a*.35,p+c*.35)
				b.tint=Color("a9b1b5")
				p+=side*out*.035
				b.tri(p,p+a*.21,p+c*.21)
	return b.mesh(mat)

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

static func human(mat,color,walking=false,variant=0):
	var b=Batch.new()
	var shape=variant%6
	var skin=Color(["c58660","9c664b","e1ad87","825644","bc8466","d49b76"][shape])
	var hair=Color(["3c2d25","2e2625","79452d","24201f","564031","3a3028"][shape])
	var pants=Color(["36445b","484b50","7b7062","34404d","465957","30333d"][shape])
	var width=[.211,.175,.221,.187,.158,.200][shape]
	limb(b,Vector3(0,.82,0),Vector3(0,1.255,0),width*.77,width,color)
	limb(b,Vector3(0,1.24,0),Vector3(0,1.40,0),width,.105,color.lightened(.08))
	limb(b,Vector3(0,1.39,0),Vector3(0,1.50,0),.074,.070,skin.darkened(.13))
	limb(b,Vector3(0,1.47,-.025),Vector3(0,1.65,-.018),.081,.113,skin)
	limb(b,Vector3(0,1.60,.002),Vector3(0,1.72,.007),.112,.084,hair)
	if shape in [1,4,5]:
		limb(b,Vector3(0,1.39,.068),Vector3(0,1.68,.041),.073,.099,hair)
	if shape==2:
		limb(b,Vector3(0,1.648,-.018),Vector3(0,1.746,.004),.121,.086,color.darkened(.33))
		b.box(Vector3(0,1.656,-.118),Vector3(.171,.025,.17),color.darkened(.33))
	if shape in [0,5]:
		b.box(Vector3(0,1.105,.157),Vector3(.27,.40,.148),Color("3c4748") if shape==0 else Color("86654b"))
	if shape in [3,4]:
		b.box(Vector3(.12,.977,-.122),Vector3(.135,.13,.035),color.darkened(.23),.24)
		b.box(Vector3(-.12,.977,-.122),Vector3(.135,.13,.035),color.darkened(.23),-.24)
	b.box(Vector3(0,1.077,-.191),Vector3(.016,.44,.022),color.darkened(.28))
	b.box(Vector3(0,1.563,-.120),Vector3(.043,.056,.046),skin.lightened(.03))
	for side in [-1,1]:
		b.box(Vector3(side*.041,1.603,-.118),Vector3(.020,.010,.011),hair)
		if walking: b.stride=side
		var knee=Vector3(side*.10,.47,-.037)
		var foot=Vector3(side*.107,.109,.013)
		limb(b,Vector3(side*.09,.86,0),knee,.103,.071,pants)
		limb(b,knee,foot,.074,.048,pants.darkened(.13))
		b.box(foot+Vector3(0,-.055,-.05),Vector3(.128,.102,.23),Color("27282a"))
		b.box(foot+Vector3(0,-.09,-.044),Vector3(.13,.027,.24),Color("70767a"))
		if walking: b.stride=-2*side
		var elbow=Vector3(side*(width+.04),1.075,.042)
		var wrist=Vector3(side*(width+.047),.86,-.026)
		limb(b,elbow,Vector3(side*(width-.03),1.315,0),.065,.083,color)
		limb(b,wrist,elbow,.046,.066,color.darkened(.08))
		limb(b,wrist-Vector3.UP*.096,wrist,.037,.045,skin)
	return b.mesh(mat)

static func tree(mat,variant,far=false):
	var b=Batch.new()
	var rng=RandomNumberGenerator.new()
	rng.seed=234+variant
	var wood=Color("68503d") if variant!=1 else Color("c3bead")
	if far: b.box(Vector3(0,.265,0),Vector3(.026,.53,.026),wood)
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
			limb(b,Vector3.UP*h,fork,.008-j*.00047,.0037,wood)
			limb(b,fork,tip,.0037,.0011,wood)
			if not far:
				for side in [-1,1]:
					var split=out.rotated(Vector3.UP,side*.6)
					limb(b,fork.lerp(tip,.42),tip+split*.052,.0027,.00065,wood)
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
	b.box(Vector3(0.,.29,0.),Vector3(.036,.58,.034),wood)
	for i in 4:
		var d=Vector3.RIGHT.rotated(Vector3.UP,TAU*i/4.+.32)
		var a=Vector3.UP*(.25+.054*i)
		var e=Vector3.UP*(.64+.034*i)+d*.18
		limb(b,a,e,.015,.0026,wood)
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
static func bus(mat):
	var b=Batch.new()
	var blue=Color("167bc3")
	var ink=Color("152332")
	var glass=Color("365568")
	var trim=Color("cad6d8")
	var amber=Color("ffb745")
	b.box(Vector3(0,.8,0),Vector3(2.39,1.04,10.58),blue)
	b.box(Vector3(0,1.98,0),Vector3(2.36,1.54,10.49),ink)
	b.box(Vector3(0,2.78,0),Vector3(2.41,.19,10.55),blue)
	b.box(Vector3(0,2.93,.55),Vector3(2.12,.22,7.43),trim)
	b.box(Vector3(0,3.11,1.34),Vector3(1.64,.17,2.82),Color("81939d"))
	for s in [-1,1]:
		var x=s*1.2
		for i in 8:
			var z=-4.55+i*1.3
			b.box(Vector3(x,1.94,z),Vector3(.037,1.27,1.22),glass)
			b.box(Vector3(x,2.31,z),Vector3(.052,.044,1.25),ink)
			b.box(Vector3(x,.93,z),Vector3(.047,.044,1.29),trim)
			if i%2==0: b.box(Vector3(x,.44,z),Vector3(.049,.055,.15),amber,0,true)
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
		b.box(Vector3(.88*s,.71,-5.31),Vector3(.39,.14,.11),Color("fff2cf"),0,true)
		b.box(Vector3(.98*s,.78,5.31),Vector3(.17,.51,.058),Color("dc2936"),0,true)
		b.box(Vector3(s*1.23,2.48,-5.17),Vector3(.53,.066,.08),ink)
		b.box(Vector3(s*1.45,2.21,-5.17),Vector3(.18,.49,.16),ink)
	for z in [-4.41,-.46,4.3]:
		for side in [-1,1]:
			b.box(Vector3(1.226,1.49,z+side*.33),Vector3(.058,2.32,.646),ink)
			b.box(Vector3(1.26,1.56,z+side*.33),Vector3(.03,1.91,.536),glass)
			b.box(Vector3(1.267,.43,z+side*.33),Vector3(.031,.072,.61),amber)
	b.box(Vector3(0,1.67,-5.29),Vector3(2.27,1.36,.065),glass)
	b.box(Vector3(0,2.53,-5.28),Vector3(2.28,.34,.074),ink)
	for i in 15:
		b.box(Vector3((i-7)*.103,2.52,-5.33),Vector3(.064,.085+.037*(i%3),.025),amber,0,true)
	for i in 6:
		b.box(Vector3(0,1.69+.094*i,5.26),Vector3(1.92,.042,.053),trim)
	return b.mesh(mat)
