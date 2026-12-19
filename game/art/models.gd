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

const Plants=preload("res://art/plant_mesh.gd")

static func tree(mat,variant,far=false):
	return Plants.tree(mat,variant,far)

static func infill_tree(mat,variant):
	return Plants.tree(mat,variant,false,true)

static func infill_shrub(mat):
	return Plants.shrub(mat)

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
	# Keep the same CPU transforms only on full cells with close foliage.
	# No buffer readbacks from the WebGL driver during a walk.
	if model and model.has_meta(&"sprig_profile"):
		if not parent.has_meta(&"sprig_groups"): parent.set_meta(&"sprig_groups",[])
		parent.get_meta(&"sprig_groups").append([m,poses,model.get_meta(&"sprig_profile")])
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

static func avenue_tree(mat):
	return Plants.tree(mat,Plants.LINDEN,false,true,true)

static func hedge(mat):
	return Plants.hedge(mat)
