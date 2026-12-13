extends RefCounted
## Original miniature: an enamel-yellow radial-engined utility biplane.
## Local -Z is forward, origin at the centre of the cabin.
## Only the four windscreen quads use the cutout material.
const Batch=preload("res://world/batch.gd")
const GOLD=Color("f6ae22")
const LEMON=Color("ffd74d")
const TEAL=Color("16414b")
const DARK=Color("172531")
const SILVER=Color("a7b3b0")
const GLASS=Color("416574")
const WHITE=Color("fff2cc")
const RED=Color("cd3d2c")
const RAY=Vector3.RIGHT
const UP=Vector3.UP
const BACK=Vector3.BACK
var b
var windscreen:Batch
var prop
var rudder
var elevator

func face(a,c,d,e,n,color,kind=4):
	b.kind=Vector2(kind,0)
	b.tint=color
	b.quad(a,c,d,e,n.normalized())

func tube(a,c,r,color,r2=-1.,sides=7):
	var axis=a.direction_to(c)
	var tangent=axis.cross(RAY if absf(axis.x)<.96 else UP).normalized()
	var tip=r if r2<0 else r2
	for j in sides:
		var u=tangent.rotated(axis,TAU*j/sides)
		var v=tangent.rotated(axis,TAU*(j+1)/sides)
		face(a+u*r,a+v*r,c+v*tip,c+u*tip,u+v,color)
		b.tri(c,c+v*tip,c+u*tip)
		b.tri(a,a+u*r,a+v*r)

func shell():
	# Radius, lower and upper skin heights vary with each station.
	var stations=[[-1.95,.416,-.39,.45],[-1.77,.48,-.44,.50],
		[-1.45,.49,-.47,.52],[-1.20,.46,-.50,.54],[-.83,.485,-.54,.70],
		[-.47,.50,-.54,.73],[.44,.48,-.50,.66],[1.06,.40,-.41,.56],
		[1.46,.29,-.31,.45],[2.12,.158,-.17,.30],[2.39,.108,-.08,.22],[2.46,.03,-.01,.14]]
	var rings=[]
	for st in stations:
		var ring=[]
		for j in 24:
			var a=TAU*j/24
			ring.append(Vector3(sin(a)*st[1],lerpf(st[2],st[3],.5+.5*cos(a)),st[0]))
		rings.append(ring)
	for i in range(1,rings.size()):
		for j in 24:
			var color=GOLD
			if i==1: color=DARK
			elif i==2: color=TEAL
			elif j in [5,18]: color=WHITE
			elif j in [6,7,16,17]: color=TEAL
			elif j>=9 and j<15: color=Color("c67817")
			if i in [4,5] and (j<=3 or j>=20): continue
			var u=rings[i-1][j]
			var v=rings[i-1][(j+1)%24]
			var w=rings[i][(j+1)%24]
			var q=rings[i][j]
			face(u,v,w,q,(q-u).cross(v-u),color)
	for j in 24: b.tri(Vector3(0,.06,2.46),rings[-1][j-1],rings[-1][j])
	# Radial cooling shutters behind an enamel cowling, paired exhausts below.
	tube(Vector3(0,.03,-1.925),Vector3(0,.03,-1.96),.406,DARK,.405,24)
	for i in 12:
		var d=UP.rotated(BACK,i*TAU/12)
		tube(Vector3(0,.03,-1.97)+d*.14,Vector3(0,.03,-1.97)+d*.375,.032,SILVER,.045,5)
	tube(Vector3(0,.03,-1.97),Vector3(0,.03,-2.085),.187,TEAL,.147,16)
	for side in [-1,1]:
		tube(Vector3(.29*side,-.23,-1.69),Vector3(.32*side,-.47,-1.47),.061,SILVER)
		tube(Vector3(.32*side,-.47,-1.47),Vector3(.32*side,-.49,-1.31),.064,DARK)
		for j in 7:
			var phi=.22+j*.31
			var p=Vector3(.485*sin(phi)*side,.04+.49*cos(phi),-1.566)
			tube(p,p+BACK*.024,.015,SILVER,.015,5)

func cockpit():
	for side in [-1,1]:
		var f=Vector3(.01*side,.34,-1.38)
		var a=Vector3(.43*side,.31,-1.26)
		var c=Vector3(.36*side,.764,-.829)
		var k=Vector3(.01*side,.78,-.874)
		var m=Vector3(.482*side,.257,-.52)
		var n=Vector3(.357*side,.74,-.45)
		windscreen.quad(f,a,c,k,Vector3(.24*side,.8,-1.).normalized())
		windscreen.quad(a,m,n,c,Vector3(side,.36,-.19).normalized())
		face(k,c,n,Vector3(0,.763,-.462),UP,GOLD)
		for e in [[f,a],[a,c],[c,k],[k,f],[a,m],[m,n],[n,c]]:
			tube(e[0],e[1],.018,TEAL,-1.,5)
		# Rounded portholes, each with a metallic rim and glass inset.
		for j in 4:
			var p=Vector3([.493,.49,.466,.425][j]*side,.206-j*.014,-.29+j*.382)
			var dir=Vector3(side,.16,j*.051).normalized()
			tube(p-dir*.045,p+dir*.018,.14,WHITE,.14,16)
			tube(p+dir*.017,p+dir*.024,.116,GLASS,.116,16)
			tube(p+dir*.025-UP*.088,p+dir*.025+UP*.088,.009,TEAL,-1.,4)
		# Handle, embossed cargo-door surround and tail identification bars.
		var fx=Vector3(.48*side,.36,.33)
		var rx=Vector3(.422*side,.34,.943)
		var fy=Vector3(.44*side,-.255,.33)
		var ry=Vector3(.345*side,-.229,.943)
		for edge in [[fx,rx],[fx,fy],[rx,ry],[fy,ry]]: tube(edge[0],edge[1],.012,TEAL,-1.,5)
		tube(Vector3(.441*side,.008,.78),Vector3(.441*side,.008,.90),.021,SILVER)
		# Recessed hinge plates and a small boarding tread beneath the cabin.
		for z in [.40,.79]:
			b.box(Vector3(.448*side,.292,z),Vector3(.055,.065,.12),DARK)
			b.box(Vector3(.474*side,.292,z-.035),Vector3(.014,.035,.023),SILVER)
		for z in [.57,.87]:
			tube(Vector3(.338*side,-.421,z),Vector3(.559*side,-.593,z),.012,TEAL,-1.,5)
		b.box(Vector3(.537*side,-.591,.72),Vector3(.18,.032,.35),SILVER)
		for z in [.59,.67,.75,.83]:
			b.box(Vector3(.537*side,-.572,z),Vector3(.155,.012,.022),DARK)
		for j in 3:
			var p=Vector3((.323-j*.024)*side,.001,1.37+j*.102)
			tube(p,p+Vector3(-.018*side,.225,.083),.025,WHITE if j==1 else RED)
	tube(Vector3(0,.71,-.037),Vector3(0,.96,.052),.012,TEAL)
	tube(Vector3(0,.96,.052),Vector3(0,1.068,2.30),.005,SILVER,-1.,4)

func wings():
	# Swept, rounded tips. A folded airfoil, twin spar covers and fine ribs
	# read on the upper surface from chase view as well as from below.
	for level in [0,1]:
		var h=.875 if level else -.305
		var z=-.62 if level else -.31
		var span=3.72 if level else 3.08
		for side in [-1,1]:
			var last=[]
			for row in [[0.,1.],[.48,1.],[span-.87,1.],[span-.66,.985],[span-.53,.98],[span-.35,.965],[span-.19,.9],[span-.07,.72],[span,.40]]:
				var xx=row[0]
				var center=Vector3(side*xx,h+xx*.035,z+.036*xx)
				var ring=[]
				for section in [[-.601,-.012],[-.55,.064],[-.335,.09],[.15,.064],[.5,.021],[.63,-.022],[.35,-.061],[-.465,-.064]]:
					ring.append(center+Vector3(0,section[1],section[0])*row[1])
				if last.size():
					for j in ring.size():
						var tint=GOLD if j in [2,3,4,5] else Color("da8620")
						if xx>=span-.35: tint=TEAL
						elif xx>=span-.53: tint=WHITE
						elif j==1: tint=LEMON
						elif j==5: tint=Color("bd6b16")
						var n=(ring[j]-last[j]).cross(ring[j]-ring[j-1])*side
						face(last[j-1],last[j],ring[j],ring[j-1],-n,tint)
				last=ring
			for i in range(1,7): b.tri(last[0],last[i],last[i+1])
			for j in range(2,10 if level else 8):
				var x=j*.304
				var p=Vector3(side*x,h+.035*x,z+.036*x)
				tube(p+Vector3(0,.093,-.332),p+Vector3(0,.063,.17),.007,LEMON,-1.,4)
			if level:
				# Two slate chevrons over the inspection panels. The decal plane
				# follows the cambered upper skin and leaves the hinge line free.
				for x in [1.71,2.01]:
					var base=Vector3(x*side,h+.035*x+.093,z+.036*x)
					var left=Vector3(-.15*side,-.004,.012)
					var right=Vector3(.108*side,.004,0)
					var front=Vector3(0,.011,-.32)
					var rear=Vector3(0,-.013,.16)
					face(base+left+front,base+left+front+right,base+right,base,UP,TEAL)
					face(base,base+right,base+left+rear+right,base+left+rear,UP,TEAL)
			for offset in [.31,.57]:
				tube(Vector3(side*1.14,h+.088,z+offset+.05),Vector3(side*(span-.31),h+.035*span+.039,z+offset+.11),.008,TEAL,-1.,4)
			b.box(Vector3(side*(span-.01),h+.035*span,z+.1),Vector3(.079,.081,.107),Color("e42d2b") if side<0 else Color("3ec68b"),0.,true)
	for s in [-1,1]:
		var a=Vector3(s*2.35,.96,-.94)
		var c=Vector3(s*2.35,.96,-.16)
		var d=Vector3(s*2.27,-.24,-.56)
		var e=Vector3(s*2.27,-.24,.17)
		for pair in [[a,d],[c,d],[c,e]]:
			tube(pair[0],pair[1],.034,TEAL)
			tube(pair[0].lerp(pair[1],.08),pair[0].lerp(pair[1],.92),.035,GOLD)
		for p in [a,c]: tube(p,Vector3(s*.46,-.285,-.39),.006,SILVER,-1.,4)
		for p in [d,e]: tube(p,Vector3(s*.39,.79,-.56),.006,DARK,-1.,4)
		for z in [-.98,-.28]:
			tube(Vector3(.39*s,.46,z),Vector3(.61*s,.91,z-.045),.024,TEAL)
		tube(Vector3(s*1.04,.17,2.126),Vector3(s*.15,-.119,1.89),.019,SILVER)
	# Vertical stabilizer in two colours; rotor and control surfaces animate.
	for s in [-1,1]:
		var v=Vector3(s*.036,0,0)
		face(v+Vector3(0,.19,1.51),v+Vector3(0,.978,2.05),v+Vector3(0,1.059,2.328),v+Vector3(0,.17,2.34),RAY*s,GOLD)
		face(v+Vector3(.004*s,.50,1.717),v+Vector3(.004*s,.641,1.817),v+Vector3(.004*s,.65,2.342),v+Vector3(.004*s,.51,2.342),RAY*s,TEAL)
		face(v+Vector3(.004*s,.71,1.878),v+Vector3(.004*s,.755,1.906),v+Vector3(.004*s,.764,2.34),v+Vector3(.004*s,.719,2.34),RAY*s,WHITE)
		face(Vector3(0,.149,1.72),Vector3(s*1.163,.165,1.995),Vector3(s*1.223,.166,2.25),Vector3(0,.167,2.26),UP,GOLD)
		tube(Vector3(0,.157,1.718),Vector3(1.165*s,.165,1.995),.02,TEAL)

func wheel(p,r,w):
	tube(p-RAY*w,p+RAY*w,r,DARK,r,20)
	for s in [-1,1]:
		var a=p+RAY*s*w
		var d=RAY*s*w
		tube(a,a+d*.27,r*.997,Color("333c40"),r*.865,20)
		tube(a+d*.27,a+d*.33,r*.53,SILVER,r*.51,16)
		tube(a+d*.33,a+d*.43,r*.29,TEAL,r*.26,12)

func gear():
	for s in [-1,1]:
		var p=Vector3(s*.84,-.832,-.71)
		for z in [-1.12,-.07]:
			tube(Vector3(.35*s,-.29,z),p,.039,TEAL)
		tube(Vector3(.297*s,-.31,-.72),p,.05,SILVER)
		wheel(p,.218,.084)
	tube(Vector3(0,-.076,2.164),Vector3(0,-.395,2.314),.042,DARK)
	wheel(Vector3(0,-.449,2.32),.127,.047)

func build(parent,material,windscreen_material):
	b=Batch.new()
	windscreen=Batch.new()
	windscreen.tint=GLASS
	shell()
	cockpit()
	wings()
	gear()
	b.attach(parent,material)
	var glass_node:=windscreen.attach(parent,windscreen_material) as MeshInstance3D
	glass_node.name="Windscreen"
	windscreen=null
	b=Batch.new()
	for i in 3:
		var u=UP.rotated(BACK,TAU*i/3.)
		var d=RAY.rotated(BACK,TAU*i/3.)
		face(u*.09-d*.019,u*.125+d*.046,u*.747+d*.031,u*.747-d*.066,-BACK,DARK)
		face(u*.747-d*.066,u*.747+d*.031,u*.859-d*.008,u*.86-d*.075,-BACK,RED)
		face(u*.86-d*.075,u*.859-d*.008,u*.944-d*.054,u*.924-d*.09,-BACK,WHITE)
	tube(Vector3.ZERO,-BACK*.21,.156,LEMON,.029,16)
	prop=b.attach(parent,material)
	prop.position=Vector3(0,.03,-2.108)
	b=Batch.new()
	face(Vector3(0,-.079,0),Vector3(.002,.899,0),Vector3(0,.803,.26),Vector3(0,-.08,.165),RAY,TEAL)
	tube(Vector3.ZERO,Vector3(0,.891,0),.023,SILVER)
	rudder=b.attach(parent,material)
	rudder.position=Vector3(0,.16,2.346)
	b=Batch.new()
	for s in [-1,1]:
		face(Vector3(.095*s,0,0),Vector3(1.216*s,0,0),Vector3(s*1.147,0,.219),Vector3(.119*s,0,.272),UP,TEAL)
		tube(Vector3(.117*s,0,.27),Vector3(1.144*s,0,.22),.014,WHITE)
	elevator=b.attach(parent,material)
	elevator.position=Vector3(0,.167,2.268)
	b=null

func animate(dt,speed,throttle,turn,pitch):
	prop.rotation.z=fposmod(prop.rotation.z+dt*(6.+minf(speed,32.)*.64+15.*throttle),TAU)
	rudder.rotation.y=lerpf(rudder.rotation.y,-turn*.33,dt*8.)
	elevator.rotation.x=lerpf(elevator.rotation.x,-pitch*.31,dt*8.)
