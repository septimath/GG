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
	var x=dir.cross(Vector3.BACK).normalized()
	for i in 9:
		var a=x.rotated(dir,TAU*i/9)
		var d=x.rotated(dir,TAU*(i+1)/9)
		b.quad(p+a*ra,p+d*ra,q+d*rb,q+a*rb,a)
		b.tri(q,q+d*rb,q+a*rb)

static func human(mat,color,walking=false):
	var b=Batch.new()
	var skin=Color("c58660")
	limb(b,Vector3(0,.79,0),Vector3(0,1.28,0),.178,.213,color)
	limb(b,Vector3(0,1.28,0),Vector3(0,1.44,0),.213,.12,color)
	limb(b,Vector3(0,1.42,0),Vector3(0,1.635,-.018),.081,.119,skin)
	limb(b,Vector3(0,1.61,0),Vector3(0,1.72,0),.129,.093,Color("3c2d25"))
	limb(b,Vector3(0,1.29,.029),Vector3(0,1.44,.04),.225,.135,color.darkened(.14))
	for s in [-1,1]:
		if walking: b.stride=s
		var knee=Vector3(s*.108,.47,s*.06-.04)
		var foot=Vector3(s*.12,.109,s*.12)
		limb(b,Vector3(s*.091,.88,0),knee,.105,.084,Color("37455a"))
		limb(b,knee,foot,.082,.058,Color("303e54"))
		b.box(foot+Vector3(0,-.047,-.045),Vector3(.14,.12,.254),Color("25282c"))
		if walking: b.stride=-2*s
		var elbow=Vector3(s*.254,1.07,.063)
		var wrist=Vector3(s*.231,.807,-.048)
		limb(b,elbow,Vector3(s*.17,1.34,0),.074,.092,color)
		limb(b,wrist,elbow,.06,.074,color.darkened(.06))
		limb(b,wrist-Vector3.UP*.105,wrist,.042,.052,skin)
	return b.mesh(mat)

static func tree(mat,variant,far=false):
	var b=Batch.new()
	var rng=RandomNumberGenerator.new()
	rng.seed=234+variant
	var wood=Color("68503d") if variant!=1 else Color("c3bead")
	b.box(Vector3(0,.265,0),Vector3(.028,.53,.028),wood)
	var leaf=[Color("627a36"),Color("7d903c"),Color("43633c")][variant]
	# Crossed, inclined sprays use a masked texture with mipmaps. No alpha sorting.
	var amount=2 if far else 8
	for j in amount:
		var a=j*2.4
		var r=.143 if j<6 else .04
		if variant==1: r*=.58
		var p=Vector3(cos(a)*r,.43+j*.058,sin(a)*r)
		var size=Vector2(.235,.265)*rng.randf_range(.78,1.19)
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
		b.kind=Vector2(7,0)
		b.tint=leaf.darkened(.23-j*.029)
		for i in (1 if far else 2):
			var angle=a+i*1.56
			var x=Vector3(cos(angle),0,sin(angle))*size.x
			var y=Vector3.UP.rotated(x.normalized(),.31 if i==0 else -.62)*size.y
			b.quad(p-x+y,p+x+y,p+x-y,p-x-y,x.cross(y).normalized())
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
