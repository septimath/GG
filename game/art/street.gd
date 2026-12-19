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
	b.seat_line(p+Vector3(0.,.504,.059),PI,3)
	# An open steel saddle, slatted seat and raked back. Keep all three
	# cushion points and clear space over the existing sitting animation.
	for x in [-.881,.881]:
		b.box(p+Vector3(x,.031,0),Vector3(.113,.062,.51),STEEL)
		b.box(p+Vector3(x,.4,.006),Vector3(.078,.075,.51),STEEL)
		for z in [-.193,.193]:
			b.box(p+Vector3(x,.218,z),Vector3(.069,.356,.074),STEEL)
		Models.limb(b,p+Vector3(x,.376,-.205),p+Vector3(x,.932,-.321),.034,.029,STEEL)
	for i in 5:
		var finish:=WOOD.darkened(.039*((i+1)%3))
		b.box(p+Vector3(0,.469+absf(i-2.)*.004,.214-.098*i),Vector3(2.1,.062,.086),finish)
	for i in 3:
		b.box(p+Vector3(0,.619+.116*i,-.197-.024*i),Vector3(2.1,.101,.061),WOOD.darkened(.052*(i%2)))

static func lantern(b):
	Models.limb(b,Vector3.ZERO,Vector3.UP*4.12,.076,.043,STEEL)
	Models.limb(b,Vector3.ZERO,Vector3.UP*.36,.129,.113,STEEL)
	Models.limb(b,Vector3.UP*.36,Vector3.UP*.43,.124,.079,Color("59636a"))
	Models.limb(b,Vector3.UP*4.04,Vector3.UP*4.153,.055,.175,STEEL)
	# Faceted, enclosed diffuser. Only the translucent-looking panels glow.
	var top := Vector3.UP*4.42
	for k in 8:
		var a := Vector3.RIGHT.rotated(Vector3.UP,k*TAU/8.)
		var d := Vector3.RIGHT.rotated(Vector3.UP,(k+1)*TAU/8.)
		var base := Vector3.UP*4.152
		b.kind=Vector2(5,0)
		b.tint=Color("f9ecd0")
		b.quad(base+d*.149,base+a*.149,top+a*.224,top+d*.224,(a+d-Vector3.UP*.48).normalized())
		b.kind=Vector2(4,0)
		b.tint=STEEL
		b.quad(top+d*.288,top+a*.288,top+a*.288+Vector3.UP*.041,top+d*.288+Vector3.UP*.041,(a+d).normalized())
		b.tri(top+d*.288+Vector3.UP*.041,top+a*.288+Vector3.UP*.041,top+Vector3.UP*.132)
		b.tri(top,top+a*.288,top+d*.288)

static func prop(key,mat):
	var b=Batch.new()
	match key:
		"bench": bench(b,Vector3.ZERO)
		"planter":
			b.box(Vector3.UP*.25,Vector3(2.65,.5,.92),Color("83776d"))
			b.box(Vector3.UP*.49,Vector3(2.72,.095,1.),Color("b3a898"))
			b.box(Vector3.UP*.54,Vector3(2.56,.05,.86),Color("403b30"))
			preload("res://art/flower_beds.gd").trough(b)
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
			Models.limb(b,Vector3.ZERO,Vector3.UP*.76,.21,.221,STEEL)
			Models.limb(b,Vector3.UP*.071,Vector3.UP*.131,.268,.268,STEEL)
			Models.limb(b,Vector3.UP*.755,Vector3.UP*.762,.212,.212,Color("171e20"))
			for i in 12:
				var a=i*TAU/12
				b.box(Vector3(.24*sin(a),.44,.24*cos(a)),Vector3(.102,.63,.041),WOOD.darkened((i%3)*.046),a)
				var l := Vector3(sin(a),0,cos(a))
				var r := l.rotated(Vector3.UP,TAU/12.)
				var top := Vector3.UP*.831
				var low := Vector3.UP*.744
				b.tint=STEEL
				b.quad(low+r*.274,low+l*.274,top+l*.274,top+r*.274,(l+r).normalized())
				b.quad(top+r*.194,top+r*.274,top+l*.274,top+l*.194,Vector3.UP)
				b.tint=Color("242d31")
				b.quad(low+l*.194,low+r*.194,top+r*.194,top+l*.194,-(l+r).normalized())
		"light": lantern(b)
		"bus_stop": preload("res://art/shelter.gd").draw(b)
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
	var result=b.mesh(mat)
	if result and b.seats.size(): result.set_meta(&"cushions",b.seats)
	return result
