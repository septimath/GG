extends RefCounted
## Proportions in fractions of a tree's recorded height. One indexed surface
## per prototype, shared by all cells. UV2.x separates wood, foliage and hedge.
const Batch=preload("res://world/batch.gd")
const LINDEN=0
const BIRCH=1
const SPRUCE=2
const FLOWERING=3
const PETAL=4
const HEDGE=4
const INFILL=5
const AVENUE=7
const WOOD=[Color("665346"),Color("c7c4b6"),Color("674e3d")]
const LEAF=[Color("698340"),Color("7f9349"),Color("405e48")]

# Trunks and primary boughs have actual taper and round cross sections. The
# second orthogonal strip on fine twigs keeps them visible in winter.
static func stem(b:Batch,a:Vector3,d:Vector3,r:float,t:float,wood:Color,sides:int):
	var axis:=a.direction_to(d)
	var u:=axis.cross(Vector3.RIGHT if absf(axis.x)<.9 else Vector3.FORWARD).normalized()
	var v:=u.cross(axis)
	b.kind=Vector2(4,0)
	b.tint=wood
	if sides<=2:
		b.quad(a-u*r,a+u*r,d+u*t,d-u*t,-v)
		if sides==2: b.quad(a-v*r,a+v*r,d+v*t,d-v*t,u)
		return
	var tilt:=axis*((r-t)/a.distance_to(d))
	var left:=u
	for i in sides:
		var angle:=TAU*(i+1)/sides
		var right:=u*cos(angle)+v*sin(angle)
		var n:=((left+right).normalized()+tilt).normalized()
		b.quad(a+left*r,a+right*r,d+right*t,d+left*t,n)
		left=right

# A leaf spray folds along the midrib, with continuous texture coordinates.
# The high side of the fold faces the sky even when seen from underneath.
static func spray(b:Batch,p:Vector3,x:Vector3,y:Vector3,bow:Vector3,tint:Color,kind:int):
	b.kind=Vector2(7,kind)
	b.tint=tint
	if bow==Vector3.ZERO:
		b.quad(p-x+y,p+x+y,p+x-y,p-x-y,x.cross(y).normalized())
	else:
		var rib:=p+bow
		b.quad(p-x+y,rib+y,rib-y,p-x-y,(x+bow).cross(y).normalized(),Vector2.ZERO,Vector2(.5,1))
		b.quad(rib+y,p+x+y,p+x-y,rib-y,(x-bow).cross(y).normalized(),Vector2(.5,0),Vector2.ONE)

static func far_tree(b:Batch,kind:int):
	var wood:Color=WOOD[kind]
	var leaf:Color=LEAF[kind]
	stem(b,Vector3.DOWN*.009,Vector3.UP*.81,.016,.004,wood,2)
	if kind==SPRUCE:
		# Two crossed tapered skirts. Retain the pointed top in distant blocks.
		b.kind=Vector2(7,SPRUCE)
		for j in 2:
			for x in [Vector3.RIGHT,Vector3.BACK]:
				var a:=Vector3.UP*(.15+.34*j)
				var d:=Vector3.UP*(.76+.27*j)
				var width:Vector3=x*(.32-.12*j)
				b.tint=leaf.darkened(.13-.13*j)
				b.quad(d-width*.12,d+width*.12,a+width,a-width,x.cross(Vector3.UP))
		return
	for j in 5:
		var out:=Vector3.RIGHT.rotated(Vector3.UP,j*2.4)
		var r:=Vector3.UP*(.235+j*.078)
		var p:=r+out*(.145 if kind==BIRCH else .216)+Vector3.UP*.32
		stem(b,r,p,.009,.001,wood,1)
	for x in [Vector3.RIGHT,Vector3.BACK]:
		spray(b,Vector3.UP*.64,x*(.25 if kind==BIRCH else .36),Vector3.UP*.415,Vector3.ZERO,leaf,kind)

# Actual leaves occupy the outer twigs at walking distance. Their normals
# follow different planes and the two leaf ranks have unequal inclinations.
# The parent spray stays underneath as a dense, persistent inner crown.
static func shoot(b:Batch,a:Vector3,d:Vector3,r:float,kind:int,tint:Color,phase:float):
	var axis:=a.direction_to(d)
	var u:=axis.cross(Vector3.UP if absf(axis.y)<.94 else Vector3.RIGHT).normalized()
	var v:=u.cross(axis)
	var wood:=Color("625339")
	var elbow:=a.lerp(d,.54)+u*(r*.32)+v*(r*.19)
	stem(b,a,elbow,r*.11,r*.064,wood,2)
	stem(b,elbow,d,r*.064,r*.017,wood,1)
	b.kind=Vector2(9,kind)
	for i in 10:
		var f:=.14+.089*i
		var p:=a.lerp(elbow,f/.54) if f<.54 else elbow.lerp(d,(f-.54)/.46)
		var tilt:=.67*sin(i*1.69+phase)
		var rank:=(u*cos(tilt)+v*sin(tilt))*(1. if i%2 else -1.)
		var side:=axis.cross(rank)*r*(.284+.094*cos(float(i)))
		var blade:=(rank+axis*.57+Vector3.UP*.14)*r*(.95+.2*sin(i+phase))
		b.tint=tint.darkened(.14*cos(i*1.3+phase))
		var mid:=p+blade*.43
		b.quad(p,mid+side,p+blade,mid-side,blade.cross(side).normalized())
	if kind!=FLOWERING: return
	# Small clusters of pale spring blossoms on the sunny tips.
	b.kind=Vector2(9,PETAL)
	b.tint=Color("f0ebcd")
	for i in 5:
		var q:=u.rotated(axis,TAU*i/5.)
		var across:=axis.cross(q)*(r*.124)
		b.quad(d,d+q*r*.23+across,d+q*r*.33,d+q*r*.23-across,axis)

static func needles(b:Batch,root:Vector3,end:Vector3,side:Vector3,span:float,tint:Color):
	for i in 5:
		var p:=root.lerp(end,.24+.136*i)
		var d:=end-p
		var fork:=p+d*.59+side*(span*(.48-.061*i)*(1. if i%2 else -1.))+Vector3.DOWN*.034
		stem(b,p,fork,.0018,.0004,Color("574a37"),1)
		b.kind=Vector2(9,SPRUCE)
		var crossway:=p.direction_to(fork).cross(Vector3.UP).normalized()
		for j in 9:
			var q:=p.lerp(fork,j*.111)
			var tangent:=(fork-p)*.092
			var outward:=crossway.rotated(p.direction_to(fork),.47*sin(i+j))*(1. if j%2 else -1.)
			b.tint=tint.lightened(.019*(j%4))
			b.tri(q,q+tangent,q+tangent*2.+outward*(.028+.01*cos(i+j)))

static func broadleaf(b:Batch,kind:int,light:bool,avenue:bool,close:bool=false):
	var pale:=kind==BIRCH
	var leaf:Color=Color("617f44") if avenue else LEAF[kind]
	var wood:Color=WOOD[kind]
	var shoulder:=Vector3(.012,.36 if avenue else .234,-.013)
	var axis:=Vector3(-.015,.70,.008)
	var leader:=Vector3(.019,.926,.012)
	var trunk:=.014 if pale else .019
	var sides:=5 if light else 8
	if not close:
		stem(b,Vector3.DOWN*.01,shoulder,trunk,trunk*.69,wood,sides)
		stem(b,shoulder,axis,trunk*.69,.006,wood,sides)
		stem(b,axis,leader,.006,.001,wood,2)
		if not light:
			for i in 5:
				var toe:=Vector3.RIGHT.rotated(Vector3.UP,i*2.4)*(.033+.007*sin(i))
				stem(b,Vector3.UP*.054,toe-Vector3.UP*.004,.011,.003,wood.darkened(.24),3)
	var n:=6 if light else 9
	for i in n:
		var t:=float(i)/n
		var out:=Vector3.RIGHT.rotated(Vector3.UP,i*2.40+.37*kind+.18*sin(5.*i))
		var crossway:=Vector3(-out.z,0,out.x)
		var base:=shoulder.lerp(axis,t)
		var span:=(.137 if pale else (.169 if avenue else .215))*(1.-.38*t+.12*cos(i))
		var rise:=.21+.044*cos(3.1*i)
		var elbow:=base+out*(span*.55)+crossway*.018+Vector3.UP*(rise*.41)
		var tip:=elbow+out*(span*.45)+Vector3.UP*(rise*.59)
		var branch:=elbow+crossway*(.092-.035*t)+out*.04+Vector3.UP*.133
		if close:
			for j in 6:
				var start:=tip if j<3 else branch
				var reach:=out.rotated(Vector3.UP,2.4*j+.76*i)
				var fall:=-.168 if pale else -.11
				var end:=start+reach*(.096+.021*cos(i+j))+Vector3.UP*(fall if j%2 else .083)
				shoot(b,start,end,.014 if pale else .019,kind,leaf.darkened(.19-.26*t),i+j*.34)
			continue
		stem(b,base,elbow,.008-.004*t,.004,wood,2 if light else 5)
		stem(b,elbow,tip,.004,.0012,wood,2)
		stem(b,elbow,branch,.003,.0006,wood,2)
		if not light:
			for j in 3:
				var fork:=elbow.lerp(tip,.25+.33*j)
				var twig:=fork+crossway*(-.079 if j%2==0 else .071)+out*.053+Vector3.UP*.043
				var end:=twig+out*.023+Vector3.UP*(-.11 if pale else .055)
				stem(b,fork,twig,.0024,.001,wood,2)
				stem(b,twig,end,.001,.0003,wood,2)
				stem(b,twig,twig.lerp(end,.68)-crossway*.031,.0009,.00028,wood,1)
		var width:=(.127 if pale else .181)*(.94+.11*sin(i*4.1))
		var height:=(.22 if pale else .162)*(.93+.09*cos(i))
		var center:=tip-out*.042-Vector3.UP*(.027 if pale else 0.)
		var tint:=leaf.darkened(.21-.25*t)
		var bend:=Vector3.ZERO if light else out*.067
		spray(b,center,crossway*width,(Vector3.UP+out*.29)*height,bend,tint,kind)
		# Underside is visible from the pavement. Keep the two lobes
		# non-coplanar, with a more pendulous outer fan on birches.
		var tilt:=.51 if pale else 1.04
		spray(b,branch,out*width,Vector3.UP.rotated(out,tilt)*height,crossway*.043,tint.darkened(.09),kind)
	if close: return
	for i in 2:
		var x:=Vector3.RIGHT.rotated(Vector3.UP,1.57*i)
		spray(b,axis.lerp(leader,.62),x*.137,Vector3.UP.rotated(x,.44)*.181,Vector3.ZERO,leaf,kind)

static func spruce(b:Batch,close:bool=false):
	var wood:Color=WOOD[SPRUCE]
	var leaf:Color=LEAF[SPRUCE]
	if not close: stem(b,Vector3.DOWN*.011,Vector3.UP*.94,.019,.002,wood,7)
	# Staggered, down-swept whorls get shorter and lighter up the trunk.
	for i in 5:
		var root:=Vector3.UP*(.343+.142*i)
		var span:=.217-.035*i
		for j in 4:
			var out:=Vector3.RIGHT.rotated(Vector3.UP,TAU*j/4.+.87*i)
			var side:=out.cross(Vector3.UP)
			var end:=root+out*span-Vector3.UP*(.099-.011*i+.013*sin(i*4+j))
			if close:
				needles(b,root,end,side,span,leaf.darkened(.16-.047*i))
				continue
			stem(b,root,end,.0047,.001,wood,1)
			var p:=root.lerp(end,.57)
			var tint:=leaf.darkened(.23-.056*i+.035*sin(j+2*i))
			spray(b,p,side*(.78*span),(root-end)*.87,Vector3.UP*.046,tint,SPRUCE)
	if close: return
	for x in [Vector3.RIGHT,Vector3.BACK]:
		spray(b,Vector3.UP*.89,x*.067,Vector3.UP*.131,Vector3.ZERO,leaf,SPRUCE)

static func tree(mat:Material,kind:int,far:bool=false,light:bool=false,avenue:bool=false):
	var b:=Batch.new()
	if far: far_tree(b,kind)
	elif kind==SPRUCE: spruce(b)
	else: broadleaf(b,kind,light,avenue)
	var mesh=b.mesh(mat)
	if not far: mesh.set_meta(&"sprig_profile",AVENUE if avenue else (INFILL+kind if light else kind))
	return mesh

static func bush(b:Batch,close:bool):
	var wood:=Color("695241")
	for i in 5:
		var d:=Vector3.RIGHT.rotated(Vector3.UP,i*2.4)
		var side:=d.cross(Vector3.UP)
		var fork:=d*.145+Vector3.UP*.38
		var end:=d*(.27+.046*sin(i))+Vector3.UP*(.7+.14*cos(i))
		if close:
			for j in 3:
				var x:=side.rotated(Vector3.UP,2.4*j+.81*i)
				shoot(b,end,end+x*.211+Vector3.UP*(.128-.087*j),.064,FLOWERING,Color("81a44f"),j+i*.53)
			continue
		stem(b,Vector3.DOWN*.04,fork,.023,.012,wood,2)
		stem(b,fork,end,.012,.003,wood,1)
		stem(b,fork,end-d*.16+side*.146,.009,.003,wood,1)
		var tint:=Color("70894d").darkened(.048*i)
		spray(b,fork.lerp(end,.5),side*.342,(Vector3.UP+d*.51)*.419,d*.13,tint,FLOWERING)
		spray(b,fork,d*.302,(Vector3.UP-side*.52)*.319,Vector3.ZERO,tint.darkened(.14),FLOWERING)

static func shrub(mat:Material):
	var b:=Batch.new()
	bush(b,false)
	var mesh=b.mesh(mat)
	mesh.set_meta(&"sprig_profile",FLOWERING)
	return mesh

static func hedge(mat:Material):
	var b:=Batch.new()
	b.kind=Vector2(8,0)
	for sign_ in [-1.,1.]:
		var a:=Vector3(-.504,-.027,.369*sign_)
		var d:=Vector3(-.504,.766,.347*sign_)
		var cap:=Vector3(-.504,.911,.241*sign_)
		var x:=Vector3.RIGHT*1.008
		b.tint=Color("425c38")
		b.quad(a,a+x,d+x,d,Vector3.BACK*sign_)
		b.tint=Color("58764a")
		b.quad(d,d+x,cap+x,cap,Vector3(0,.59,.81*sign_))
		var end:=Vector3(.5*sign_,0,0)
		b.quad(end+Vector3(0,-.027,-.367),end+Vector3(0,-.027,.367),end+Vector3(0,.911,.241),end+Vector3(0,.911,-.241),Vector3.RIGHT*sign_)
	b.tint=Color("69834b")
	b.quad(Vector3(-.504,.911,-.241),Vector3(.504,.911,-.241),Vector3(.504,.911,.241),Vector3(-.504,.911,.241),Vector3.UP)
	for i in 7:
		var p:=Vector3(-.429+.143*i,.823+.066*cos(i),.224*sin(i*8.))
		spray(b,p,Vector3(.147,0,.083),Vector3(0,.194,.19),Vector3.ZERO,Color("66804a"),LINDEN)
	var mesh=b.mesh(mat)
	mesh.set_meta(&"sprig_profile",HEDGE)
	return mesh

static func detail(mat:Material,profile:int):
	var b:=Batch.new()
	match profile:
		SPRUCE: spruce(b,true)
		FLOWERING: bush(b,true)
		HEDGE:
			for i in 12:
				var p:=Vector3(-.46+i*.083,.804,.296 if i%2 else -.296)
				shoot(b,p,p+Vector3(.026,.174,.124*sin(i)),.041,LINDEN,Color("799151"),i*.75)
		AVENUE: broadleaf(b,LINDEN,true,true,true)
		_: broadleaf(b,profile%INFILL,profile>=INFILL,false,true)
	return b.mesh(mat)
