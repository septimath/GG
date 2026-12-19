extends RefCounted
## Reusable traffic heads, cantilevers, crossing signs and stop markers.
const Batch = preload("res://world/batch.gd")
const Frame = preload("res://world/street_frame.gd")
const STEEL = Color("86939b")
const BLACK = Color("162434")
const BLUE = Color("145cbe")
const PEARL = Color("f5f4e9")
const RED = Color("d93237")

static func crossing(f, x, h):
	f.box(x,h,.075,.98,.98,.095,STEEL)
	f.panel(x,h,.126,.961,.961,Color("d7ed33"))
	f.panel(x,h,.129,.856,.856,PEARL)
	f.panel(x,h,.132,.807,.807,BLUE)
	f.b.tint = PEARL
	f.b.tri(f.at(x-.368,h-.303,.142),f.at(x,h+.337,.142),f.at(x+.368,h-.303,.142))
	f.disc(x+.046,h+.107,.162,.043,BLACK,9)
	f.bar(x+.031,h+.054,x-.017,h-.086,.163,.066,BLACK)
	f.bar(x+.01,h+.037,x+.11,h-.052,.164,.031,BLACK)
	f.bar(x+.01,h+.037,x-.1,h-.027,.164,.031,BLACK)
	f.bar(x-.015,h-.059,x+.086,h-.179,.164,.043,BLACK)
	f.bar(x-.015,h-.059,x-.135,h-.179,.164,.043,BLACK)
	for k in range(-2,3):
		f.panel(x+k*.103,h-.239,.168,.063,.051,BLACK)

static func head(f, x, y, group):
	f.box(x,y,.053,.431,1.325,.28,BLACK)
	f.panel(x,y,.194,.477,1.374,Color("465158"))
	f.panel(x,y,.198,.459,1.356,BLACK)
	for i in 3:
		var h: float = y + .424*(1-i)
		# Curved brow with cropped sides. The shared lamp shader retains
		# the intersection's actual phase and a round lens in each cell.
		var last:Vector3 = f.right*-.185
		var center:Vector3 = f.at(x,h,.199)
		var back:Vector3 = f.normal
		var a := center+last
		var front := a+back*.061
		f.b.kind = Vector2(4,0)
		f.b.tint = BLACK
		for k in range(1,7):
			var angle := PI*k/6.
			var radial:Vector3 = f.right*(-.185*cos(angle))+Vector3.UP*(.185*sin(angle))
			var q := center+radial
			var tip := q+back*(.061+.142*sin(angle))
			f.b.quad(a,q,tip,front,(radial+last).normalized())
			last=radial
			front=tip
			a=q
		f.panel(x,h,.203,.34,.34,[Color("ff2936"),Color("ffb620"),Color("13f292")][i],11,float(group*3+i))

static func placard(f, kind):
	f.box(0.,1.49,0.,.066,2.98,.066,STEEL)
	if kind == "parking":
		f.box(0,2.75,.05,.73,.73,.062,PEARL)
		f.panel(0,2.75,.093,.688,.688,BLUE)
		f.bar(-.1,2.53,-.1,2.97,.121,.085,PEARL)
		f.disc(.017,2.842,.12,.149,PEARL)
		f.disc(.017,2.842,.127,.075,BLUE)
		f.panel(-.05,2.884,.128,.083,.12,BLUE)
	elif kind == "limit":
		f.disc(0.,2.675,.064,.38,RED)
		f.disc(0.,2.675,.071,.308,PEARL)
		for j in 2:
			var u: float = -.105+.217*j
			for row in ([-1,0,1] if not j else [-1,1]):
				f.panel(u,2.687+row*.134,.095,.151,.049,BLACK)
			for s in [-1,1]:
				f.panel(u+s*.062,2.687+s*.068,.096,.041,.122,BLACK)
				if j: f.panel(u-s*.062,2.687+s*.068,.096,.041,.122,BLACK)
	else:
		f.disc(0.,2.675,.064,.38,RED)
		f.disc(0.,2.675,.071,.317,BLUE)
		for s in [-1.,1.]: f.bar(-.25,2.675+s*.25,.25,2.675-s*.25,.082,.065,RED)

static func bus_sign(f, x, y, z):
	f.box(x,y,z,.68,.9,.08,BLUE)
	f.panel(x,y+.057,z+.045,.556,.605,PEARL)
	f.panel(x,y+.056,z+.058,.46,.235,BLACK)
	for j in 5: f.panel(x-.173+.085*j,y+.081,z+.073,.063,.091,PEARL)
	for sign_ in [-1.,1.]: f.disc(x+sign_*.143,y-.071,z+.079,.045,BLACK,9)

static func build(key: String, mat):
	var b = Batch.new()
	var f = Frame.new(b)
	if key in ["parking","limit","no_stop"]:
		placard(f,key)
		return b.mesh(mat)
	var controlled := key.begins_with("signal")
	var overhead := key.contains("arm")
	var z := key.contains("zebra")
	var h := 6.31 if overhead else (4.67 if controlled else 3.19)
	f.tube(Vector3.ZERO,Vector3.UP*h,.068,STEEL)
	f.box(0,.049,0,.31,.098,.31,Color("585f63"))
	f.box(0,.295,0,.198,.59,.198,BLACK)
	for i in 3: f.box(0,.114+i*.157,0,.204,.075,.204,PEARL)
	if z: crossing(f,0.,2.638)
	if controlled:
		var group := 1 if key.ends_with("1") else 0
		head(f,0.,3.997 if z else 3.28,group)
		if overhead:
			f.box(-2.334,h-.06,0,4.81,.15,.14,STEEL)
			f.tube(Vector3(0,h-1.21,0),Vector3(-1.62,h,0),.055,STEEL)
			for x in [-1.62,-4.59]:
				f.box(x,h-.072,0,.147,.198,.167,Color("58656d"))
			head(f,-4.59,h-.72,group)
			if z: crossing(f,-2.74,h-.56)
	return b.mesh(mat)
