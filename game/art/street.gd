extends RefCounted
const Batch=preload("res://world/batch.gd")
const Models=preload("res://art/models.gd")
const STEEL=Color("394856")
const WOOD=Color("ac764c")
const RED=Color("c04434")
const PALE=Color("ede7d5")
const BLUE=Color("237da1")
const GOLD=Color("efad40")

static func bench(b,p):
	for side in [-.83,.83]:
		b.box(p+Vector3(side,.22,0),Vector3(.095,.44,.53),STEEL)
		b.box(p+Vector3(side,.64,-.24),Vector3(.08,.6,.08),STEEL)
	for i in 4:
		b.box(p+Vector3(0,.47,.19-.122*i),Vector3(2.1,.068,.108),WOOD)
	for i in 3:
		b.box(p+Vector3(0,.63+.113*i,-.195),Vector3(2.1,.095,.046),WOOD)

static func prop(key,mat):
	var b=Batch.new()
	match key:
		"bench": bench(b,Vector3.ZERO)
		"planter":
			b.box(Vector3.UP*.25,Vector3(2.65,.5,.92),Color("83776d"))
			b.box(Vector3.UP*.49,Vector3(2.72,.095,1.),Color("b3a898"))
			b.box(Vector3.UP*.54,Vector3(2.56,.05,.86),Color("403b30"))
			var rng=RandomNumberGenerator.new()
			rng.seed=261
			for j in 54:
				var p=Vector3(rng.randf_range(-1.22,1.22),.54,rng.randf_range(-.39,.39))
				var height=rng.randf_range(.18,.41)
				var tip=p+Vector3.UP*height
				for i in 4:
					var radial=Vector3.RIGHT.rotated(Vector3.UP,j+i*PI*.5)
					b.tint=Color("436535").lightened(rng.randf()*.14)
					b.tri(p-radial*.074,p+radial*.074,tip+radial.cross(Vector3.UP)*.15)
				b.tint=[Color("f8ece2"),Color("b83c69"),Color("8742a3")][j%3]
				var span=Vector3(.065,0,0).rotated(Vector3.UP,j)
				var v=Vector3.UP*.054
				b.quad(tip-span-v,tip+span-v,tip+span+v,tip-span+v,Vector3.UP)
		"terrace":
			Models.limb(b,Vector3.ZERO,Vector3.UP*2.93,.044,.033,STEEL)
			Models.limb(b,Vector3.UP*.71,Vector3.UP*.8,.68,.68,WOOD)
			for i in 12:
				var a=Vector3.RIGHT.rotated(Vector3.UP,TAU*i/12)*1.91+Vector3.UP*2.36
				var c=a.rotated(Vector3.UP,TAU/12)
				b.tint=Color("e9c1a4") if i%2 else Color("d7a481")
				b.tri(a,c,Vector3.UP*2.95)
				b.quad(a,c,c-Vector3.UP*.14,a-Vector3.UP*.14,Vector3.UP)
			for i in 4:
				var yaw=i*PI*.5
				var p=Vector3.BACK.rotated(Vector3.UP,yaw)*1.07
				b.box(p+Vector3.UP*.45,Vector3(.55,.095,.54),WOOD,yaw)
				b.box(p*1.23+Vector3.UP*.74,Vector3(.55,.5,.077),WOOD,yaw)
				for s in [-1,1]:
					b.box(p+Vector3.UP*.23+Vector3.RIGHT.rotated(Vector3.UP,yaw)*s*.21,Vector3(.052,.46,.5),STEEL,yaw)
		"bin":
			Models.limb(b,Vector3.ZERO,Vector3.UP*.8,.21,.26,STEEL)
			Models.limb(b,Vector3.UP*.76,Vector3.UP*.82,.274,.274,PALE)
			Models.limb(b,Vector3.UP*.82,Vector3.UP*.83,.21,.21,Color("171e20"))
			for i in 12:
				var a=i*TAU/12
				b.box(Vector3(.24*sin(a),.44,.24*cos(a)),Vector3(.088,.63,.041),WOOD,a)
		"light":
			Models.limb(b,Vector3.ZERO,Vector3.UP*4.2,.072,.044,STEEL)
			b.box(Vector3.UP*4.28,Vector3(.37,.23,.37),Color("fff0c2"),0,true)
			b.box(Vector3.UP*4.44,Vector3(.57,.08,.57),STEEL)
		"bus_stop":
			bench(b,Vector3(-.7,.1,-.41))
			for i in range(-2,3):
				b.box(Vector3(i,1.43,-.68),Vector3(.061,2.85,.061),STEEL)
			b.box(Vector3(0,2.86,0),Vector3(4.5,.18,1.9),STEEL)
			b.box(Vector3(0,2.745,.79),Vector3(4.23,.06,.12),PALE,0,true)
			b.box(Vector3(0,1.43,-.715),Vector3(4,.04,.07),PALE)
			b.box(Vector3(1.5,1.55,-.575),Vector3(.92,1.8,.13),PALE,0,true)
			b.box(Vector3(1.5,2.27,-.49),Vector3(.95,.29,.05),BLUE)
			for i in 9:
				b.box(Vector3(1.5,.85+.138*i,-.495),Vector3(.68,.021,.03),STEEL)
			b.box(Vector3(-1.9,3.23,.72),Vector3(.51,.55,.08),BLUE)
			b.box(Vector3(-1.9,3.23,.78),Vector3(.34,.34,.04),PALE)
		"subway_entrance":
			for s in [-1,1]:
				b.box(Vector3(1.96*s,.5,0),Vector3(.18,1.1,3.5),Color("989792"))
				for z in [-1.61,1.61]:
					b.box(Vector3(1.96*s,1.92,z),Vector3(.12,3.7,.12),STEEL)
			b.box(Vector3(0,3.74,0),Vector3(4.58,.21,4.13),STEEL)
			b.box(Vector3(0,3.44,1.68),Vector3(4.13,.5,.14),Color("303339"))
			for i in 6:
				b.box(Vector3(0,.055+.11*i,.96-.43*i),Vector3(3.7,.13,.44),Color("787872"))
		"table_tennis":
			for i in [-1,1]:
				b.box(Vector3(.95*i,.4,0),Vector3(.08,.8,1.25),STEEL)
			b.box(Vector3.UP*.82,Vector3(2.74,.075,1.525),BLUE)
			b.box(Vector3.UP*.94,Vector3(.036,.16,1.59),PALE)
			b.box(Vector3.UP*.86,Vector3(2.74,.012,.03),PALE)
		"playground":
			bench(b,Vector3(2.31,0,-3.99))
			# Low sand box, coloured corners and an abacus at toddler height.
			var sand=Vector3(-2.9,.106,-2.86)
			b.box(sand,Vector3(2.46,.19,1.82),Color("dbc08d"))
			for s in [-1.,1.]:
				b.box(sand+Vector3(1.22*s,.036,0),Vector3(.12,.3,1.98),BLUE)
				b.box(sand+Vector3(0,.036,.93*s),Vector3(2.56,.3,.114),RED)
				for t in [-1.,1.]:
					b.box(sand+Vector3(1.034*s,.216,.736*t),Vector3(.5,.064,.52),GOLD)
				b.box(Vector3(.77*s,.54,-2.98),Vector3(.071,1.08,.073),STEEL)
			for j in 3:
				b.box(Vector3(0,.39+j*.26,-2.98),Vector3(1.58,.035,.035),PALE)
				for k in 7:
					var x=-.64+.134*k+(.52 if k>j+1 else 0.)
					b.box(Vector3(x,.39+j*.26,-2.98),Vector3(.103,.176,.14),[BLUE,GOLD,RED][j])
			for x in [-1,1]:
				for z in [-.7,.7]:
					b.box(Vector3(x,1.36,z),Vector3(.13,2.72,.13),BLUE)
				b.box(Vector3(x,2.66,0),Vector3(.24,.15,1.66),GOLD)
			b.box(Vector3.UP*1.31,Vector3(2.12,.13,1.48),RED)
			b.box(Vector3.UP*2.86,Vector3(2.47,.24,1.97),GOLD)
			for i in 7:
				b.box(Vector3(-1.09-.22*i,1.23-.175*i,0),Vector3(.25,.16,.95),WOOD)
				b.box(Vector3(-.88+.3*i,1.87,-.67),Vector3(.063,1.09,.075),GOLD)
			b.tint=RED
			b.quad(Vector3(1,1.37,-.51),Vector3(1,1.37,.51),Vector3(3.5,.16,.51),Vector3(3.5,.16,-.51),Vector3(.45,.89,0))
			for i in [-1,1]:
				b.box(Vector3(-2+i*1.8,1.38,3),Vector3(.12,2.76,.12),BLUE)
				for x in [-.28,.28]:
					b.box(Vector3(-2+i*.8+x,1.67,3),Vector3(.025,2.15,.025),STEEL)
				b.box(Vector3(-2+i*.8,.61,3),Vector3(.7,.12,.4),RED)
			b.box(Vector3(-2,2.76,3),Vector3(3.93,.16,.19),GOLD)
		"soccer","basketball":
			for s in [-1,1]:
				if key=="soccer":
					for x in [-1.5,1.5]:
						b.box(Vector3(x,1,s*6),Vector3(.11,2,.11),PALE)
					b.box(Vector3(0,2,6*s),Vector3(3.1,.11,.11),PALE)
				else:
					b.box(Vector3(0,1.87,6*s),Vector3(.14,3.74,.14),BLUE)
					b.box(Vector3(0,3.45,5.84*s),Vector3(1.8,1.17,.12),PALE)
					for i in 12:
						var a=TAU*i/12
						b.box(Vector3(.23*sin(a),3.05,s*5.54+.23*cos(a)),Vector3(.14,.05,.05),RED,a)
		"skateboard":
			for s in [-1,1]:
				for i in 10:
					var y=.15+1.6*pow(i*.11,2)
					b.box(Vector3((i*.3+3)*s,y*.5,0),Vector3(.31,y,5),Color("9eabae"))
			b.box(Vector3(0,.62,1),Vector3(4,.08,.09),STEEL)
			for x in [-1,1]: b.box(Vector3(x,.3,1),Vector3(.09,.6,.09),STEEL)
	return b.mesh(mat)
