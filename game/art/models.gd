extends RefCounted
const Batch = preload("res://world/batch.gd")

# Shared meshes use normalized local coordinates. A vehicle faces -Z.
static func car(mat,paint,suv=false):
	var b=Batch.new()
	var h=.19 if suv else 0.
	var rubber=Color("232934")
	var glass=Color("374e60")
	b.box(Vector3(0,.49,0),Vector3(1.84,.37,4.42),paint)
	b.box(Vector3(0,.80,0),Vector3(1.91,.32,4.31),paint)
	b.box(Vector3(0,1.17+h*.5,.15),Vector3(1.69,.48+h,2.55+h*2),glass)
	b.box(Vector3(0,1.435+h,.22),Vector3(1.62,.085,2.12+h*3),paint)
	b.box(Vector3(0,.57,-2.22),Vector3(.96,.32,.06),rubber)
	b.box(Vector3(0,.6,2.23),Vector3(.5,.135,.03),Color.WHITE)
	for side in [-1,1]:
		b.box(Vector3(.72*side,.80,-2.18),Vector3(.38,.145,.05),Color("fff1c7"),0,true)
		b.box(Vector3(.68*side,.77,2.18),Vector3(.46,.18,.11),Color("c31920"),0,true)
		b.box(Vector3(.85*side,1.17+h*.5,.18),Vector3(.06,.56+h,.11),rubber)
		b.box(Vector3(.98*side,1.04,-.87),Vector3(.24,.11,.21),paint)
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

static func human(mat,color):
	var b=Batch.new()
	b.box(Vector3(0,1.12,0),Vector3(.44,.64,.29),color)
	b.box(Vector3(0,1.58,0),Vector3(.235,.285,.235),Color("cd9674"))
	b.box(Vector3(0,1.72,.01),Vector3(.26,.11,.26),Color("3f3026"))
	for s in [-1,1]:
		b.box(Vector3(s*.119,.45,s*.06),Vector3(.185,.78,.19),Color("303e54"))
		b.box(Vector3(s*.119,.079,s*.06-.05),Vector3(.19,.15,.30),Color("272531"))
		b.box(Vector3(s*.274,1.07,0),Vector3(.124,.61,.17),color.darkened(.15))
	return b.mesh(mat)

static func tree(mat,variant):
	var b=Batch.new()
	var rng=RandomNumberGenerator.new()
	rng.seed=234+variant
	var wood=Color("68503d") if variant!=1 else Color("c3bead")
	b.box(Vector3(0,.265,0),Vector3(.028,.53,.028),wood)
	var leaf=[Color("788e38"),Color("8fa54b"),Color("466e46")][variant]
	# Faceted irregular crowns with darker undersides and distinct silhouettes.
	for j in 8:
		var a=j*2.4
		var r=.14 if j<6 else .04
		if variant==1: r*=.58
		var p=Vector3(cos(a)*r,.45+j*.055,sin(a)*r)
		var size=Vector3(.182,.22,.182)*rng.randf_range(.74,1.16)
		if variant==1: size*=Vector3(.72,1.21,.72)
		var rings=[]
		for row in 5:
			var ring=[]
			var phi=PI*row/4
			for i in 7:
				var angle=TAU*i/7+row*.35
				var d=Vector3(cos(angle)*sin(phi),cos(phi),sin(angle)*sin(phi))
				ring.append(p+size*d*rng.randf_range(.79,1.21))
			rings.append(ring)
		for row in 4:
			for i in 7:
				var k=(i+1)%7
				b.tint=leaf.darkened(row*.09+rng.randf_range(0,.16))
				b.quad(rings[row][i],rings[row][k],rings[row+1][k],rings[row+1][i],(rings[row][i]-p).normalized())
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
