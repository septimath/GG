extends RefCounted
## Original civilian sightseeing helicopter, modeled for WebGL.
## Only the visual model; flight controls and skid datum are in airplane.gd.
const Batch=preload("res://world/batch.gd")
const Pearl=Color("e5eef0")
const Teal=Color("185464")
const DarkTeal=Color("103849")
const Ember=Color("f17c3c")
const Silver=Color("9bafba")
const Steel=Color("566a76")
const Seal=Color("26363e")
const Trim=Color("394a52")
const Glass=Color("4d809d")
const Blade=Color("41555b")
const BODY=[
	[-3.29,-.35,.035,.043],[-3.15,-.33,.26,.16],[-2.88,-.275,.51,.28],
	[-2.64,-.159,.675,.433],[-2.34,-.044,.798,.605],[-2.04,.025,.881,.737],
	[-1.67,.061,.955,.813],[-1.25,.078,.993,.839],[-.68,.081,1.006,.836],
	[.05,.085,.991,.823],[.63,.083,.922,.781],[1.12,.100,.788,.708],
	[1.51,.131,.591,.589],[1.91,.191,.390,.413],[2.26,.239,.256,.27],[2.53,.258,.168,.183]]
const BOOM=[
	[1.52,.205,.406,.324],[1.92,.286,.320,.298],[2.37,.328,.275,.248],
	[3.04,.374,.230,.214],[3.77,.456,.191,.178],[4.40,.512,.154,.151],
	[4.80,.598,.137,.129],[5.17,.721,.107,.101],[5.36,.775,.046,.052]]
const ENGINE=[
	[-1.16,.665,.115,.092],[-.97,.731,.282,.213],[-.72,.786,.399,.300],
	[-.40,.801,.487,.355],[.02,.818,.507,.351],[.57,.826,.472,.292],
	[1.02,.830,.400,.232],[1.37,.844,.256,.154],[1.60,.864,.115,.10]]
var b
var rotor: MeshInstance3D
var tail_rotor: MeshInstance3D

func sample(rows:Array,z:float) -> Vector4:
	var i:=0
	while i<rows.size()-2 and float(rows[i+1][0])<z: i+=1
	var a:Array=rows[i]
	var c:Array=rows[i+1]
	var t:=clampf(inverse_lerp(a[0],c[0],z),0.,1.)
	return Vector4(z,lerpf(a[1],c[1],t),lerpf(a[2],c[2],t),lerpf(a[3],c[3],t))

func radial(rows:Array,z:float,theta:float,lift:=0.) -> Vector3:
	var cp:=sample(rows,z)
	return Vector3((cp.z+lift)*sin(theta),cp.y+(cp.w+lift)*cos(theta),z)

func normal(rows:Array,z:float,theta:float) -> Vector3:
	var d:=radial(rows,z,theta+.012)-radial(rows,z,theta-.012)
	var l:=radial(rows,z+.011,theta)-radial(rows,z-.011,theta)
	return l.cross(d).normalized()

func curve_quad(rows:Array,z0:float,z1:float,t0:Vector2,t1:Vector2,lift:float,ink:Color,kind:float) -> void:
	var coordinates:=[Vector2(z0,t0.x),Vector2(z1,t1.x),Vector2(z1,t1.y),Vector2(z0,t0.y)]
	var positions:=[radial(rows,z0,t0.x,lift),radial(rows,z1,t1.x,lift),radial(rows,z1,t1.y,lift),radial(rows,z0,t0.y,lift)]
	for j in range(4):
		var uv:Vector2=coordinates[j]
		b.st.set_normal(normal(rows,uv.x,uv.y))
		b.st.set_tangent(Plane(Vector3.RIGHT,1.))
		b.st.set_color(ink)
		b.st.set_uv(Vector2(posmod(j,3),floorf(j/2.)))
		b.st.set_uv2(Vector2(kind,0.))
		b.st.add_vertex(positions[j])
	for j in [0,2,1,0,3,2]: b.st.add_index(b.count+j)
	b.count+=4

func skin(rows:Array,part:int,sides:int) -> void:
	for i in range(rows.size()-1):
		var z0:float=rows[i][0]
		var z1:float=rows[i+1][0]
		for j in sides:
			var a:=TAU*j/sides
			var c:=TAU*(j+1)/sides
			var f:=cos((a+c)*.5)
			# Leave the frame around the windscreen and side windows.
			if part==0 and z0>=-2.64 and z1<=-1.67 and f>.45 and f<.96: continue
			if part==0 and z0>=-1.25 and z1<=-.68 and f>.16 and f<.71: continue
			var color:=Pearl
			if part==0:
				color=DarkTeal if f<-.56 else (Teal if f<-.32 else Pearl)
			elif part==1:
				color=DarkTeal if f<-.54 else (Teal if f<.36 else Pearl)
			else:
				color=Teal if f<.19 else Pearl
			curve_quad(rows,z0,z1,Vector2(a,c),Vector2(a,c),0.,color,1.)

func pane(rows:Array,z0:float,z1:float,t0:float,t1:float,leading:float,side:float) -> void:
	# A curved bevel at each corner; the front windscreen sweeps into the
	# meeting post rather than drawing a flat sheet across the fuselage.
	for layer in [0,1]:
		var inset:=.030 if layer==1 else 0.
		var panels:=[0.,.065,.16,.36,.61,.84,.94,1.]
		for i in range(panels.size()-1):
			var f:float=panels[i]
			var g:float=panels[i+1]
			var za:=lerpf(z0+inset,z1-inset,f)
			var zc:=lerpf(z0+inset,z1-inset,g)
			var c0:=.18*pow(absf(f*2.-1.),9.)
			var c1:=.18*pow(absf(g*2.-1.),9.)
			var r0:=Vector2(t0+c0+inset+f*leading,t1-c0-inset+f*leading)
			var r1:=Vector2(t0+c1+inset+g*leading,t1-c1-inset+g*leading)
			for j in range(6):
				var v:=Vector2(j/6.,(j+1)/6.)
				var a:=Vector2(lerpf(r0.x,r0.y,v.x),lerpf(r0.x,r0.y,v.y))*side
				var d:=Vector2(lerpf(r1.x,r1.y,v.x),lerpf(r1.x,r1.y,v.y))*side
				if side<0.:
					a=Vector2(a.y,a.x)
					d=Vector2(d.y,d.x)
				if not layer and i>0 and i<6 and j>0 and j<5 and rows==BODY: continue
				curve_quad(rows,za,zc,a,d,.021+.013*layer,Seal if layer==0 else Glass,4. if layer==0 else 2.)

func solid_quad(a:Vector3,c:Vector3,d:Vector3,e:Vector3,n:Vector3,color:Color,kind:=1.) -> void:
	b.tint=color
	b.kind=Vector2(kind,0.)
	if (d-a).cross(c-a).dot(n)<0.:
		b.quad(a,e,d,c,n.normalized())
	else:
		b.quad(a,c,d,e,n.normalized())

func tube(a:Vector3,c:Vector3,r0:float,r1:float,color:Color,sides:=8,kind:=3.) -> void:
	var dir:=a.direction_to(c)
	var ref:=dir.cross(Vector3.RIGHT if absf(dir.x)<.9 else Vector3.UP).normalized()
	for j in sides:
		var s:=ref.rotated(dir,TAU*j/sides)
		var t:=ref.rotated(dir,TAU*(j+1)/sides)
		solid_quad(a+s*r0,a+t*r0,c+t*r1,c+s*r1,s+t,color,kind)

func form(points:Array,n:Vector3,thickness:float,color:Color,dark:Color,kind:=1.) -> void:
	var o:=n.normalized()*thickness
	solid_quad(points[0]+o,points[1]+o,points[2]+o,points[3]+o,n,color,kind)
	solid_quad(points[0]-o,points[1]-o,points[2]-o,points[3]-o,-n,dark,kind)
	var mid:Vector3=(points[0]+points[1]+points[2]+points[3])*.25
	for j in 4:
		var u:Vector3=points[j]
		var v:Vector3=points[(j+1)%4]
		solid_quad(u-o,v-o,v+o,u+o,(u+v)*.5-mid,dark,kind)

func ribbon(rows:Array,z0:float,z1:float,t0:float,t1:float,width:float,color:Color,side:float,steps:int) -> void:
	for j in steps:
		var f:=float(j)/steps
		var g:=float(j+1)/steps
		var a:=Vector2(lerpf(t0,t1,f),lerpf(t0,t1,f)+width)*side
		var c:=Vector2(lerpf(t0,t1,g),lerpf(t0,t1,g)+width)*side
		if side<0.:
			a=Vector2(a.y,a.x)
			c=Vector2(c.y,c.x)
		curve_quad(rows,lerpf(z0,z1,f),lerpf(z0,z1,g),a,c,.014,color,1.)

func shell() -> void:
	skin(BODY,0,40)
	skin(BOOM,1,24)
	skin(ENGINE,2,28)
	for handed in [-1.,1.]:
		pane(BODY,-2.72,-1.62,.065,1.33,-.027,handed)
		pane(BODY,-1.56,-.43,.665,1.53,-.09,handed)
		pane(BODY,-.31,.77,.56,1.40,.14,handed)
		pane(ENGINE,-.92,-.42,.70,1.34,.18,handed)
		ribbon(BODY,-2.80,.42,1.83,1.95,.065,Ember,handed,24)
		ribbon(BODY,.42,1.86,1.95,1.18,.065,Ember,handed,15)
		ribbon(BOOM,2.02,5.15,1.15,1.18,.09,Ember,handed,18)
		for panel in [-1.575,-.36,.84]:
			tube(radial(BODY,panel,1.49*handed,.015),radial(BODY,panel,1.99*handed,.015),.014,.015,Trim,6,4.)
		for value in [[-1.42,1.81],[-.21,1.70]]:
			var d:Vector3=radial(BODY,value[0],value[1]*handed,.027)
			tube(d-Vector3.BACK*.105,d+Vector3.BACK*.098,.027,.025,Steel,8,3.)
		var y:float=handed
		# Curved landing skids. The straight bottom run is exactly -1.19.
		var skid:=[Vector3(1.18*y,-.874,-2.47),Vector3(1.22*y,-1.001,-2.30),
			Vector3(1.27*y,-1.112,-1.97),Vector3(1.282*y,-1.116,-1.60),
			Vector3(1.282*y,-1.116,1.37),Vector3(1.26*y,-1.089,1.75),Vector3(1.23*y,-1.042,1.94)]
		for j in range(skid.size()-1):
			tube(skid[j],skid[j+1],.074,.074,Seal,12)
		for z in [-1.03,.97]:
			var frame:=[Vector3(.48*y,-.5,z),Vector3(.76*y,-.59,z),
				Vector3(1.00*y,-.76,z),Vector3(1.148*y,-.988,z+.063),Vector3(1.282*y,-1.096,z+.107)]
			for j in range(frame.size()-1): tube(frame[j],frame[j+1],.076,.060,Steel,10)
			tube(Vector3(1.282*y,-1.119,z+.03),Vector3(1.282*y,-1.119,z+.19),.067,.067,Trim,10)
		b.box(Vector3(1.028*y,-.784,-.735),Vector3(.59,.066,.225),Seal)
		b.box(Vector3(1.045*y,-.741,-.736),Vector3(.40,.035,.178),Steel)
		tube(Vector3(.78*y,-.61,-.98),Vector3(.92*y,-.777,-.735),.047,.038,Steel)
		b.box(Vector3(.92*y,-.105,-1.42),Vector3(.052,.053,.135),Seal)
		for j in range(6):
			var r:=radial(ENGINE,.24+j*.105,1.49*y,.025)
			tube(r+Vector3.UP*.057,r-Vector3.UP*.047,.021,.018,Seal,5,4.)
		# Swept stabilizer and varnished wingtip, built as a volume.
		form([Vector3(.095*y,.612,3.88),Vector3(.92*y,.64,3.84),Vector3(1.09*y,.61,4.38),Vector3(.095*y,.574,4.53)],Vector3.UP,.052,Teal,DarkTeal)
		form([Vector3(.86*y,.651,3.875),Vector3(.92*y,.651,3.84),Vector3(1.09*y,.62,4.38),Vector3(.925*y,.62,4.412)],Vector3.UP,.053,Ember,Teal)
		tube(Vector3(.991*y,.62,4.04),Vector3(1.009*y,.62,4.18),.043,.044,Color("e2432f") if y<0. else Color("67cf9a"),8,5.)
	# Tail fin and lower keel with a lit beacon at the top.
	form([Vector3(0,.61,4.32),Vector3(.047,1.77,4.89),Vector3(.044,1.76,5.13),Vector3(0,.67,5.39)],Vector3.RIGHT,.062,Pearl,Teal)
	form([Vector3(.047,1.59,4.805),Vector3(.047,1.77,4.89),Vector3(.044,1.76,5.13),Vector3(.044,1.58,5.18)],Vector3.RIGHT,.063,Ember,Ember)
	form([Vector3(0,.57,4.75),Vector3(0,.58,5.35),Vector3(0,.09,5.33),Vector3(0,.205,5.17)],Vector3.RIGHT,.051,Teal,DarkTeal)
	tube(Vector3(.045,1.77,4.94),Vector3(.043,1.791,5.04),.038,.046,Color("e74b35"),9,5.)
	tube(Vector3(0,.96,.008),Vector3(0,1.62,.008),.068,.071,Steel)
	tube(Vector3(0,1.166,.008),Vector3(0,1.272,.008),.157,.131,Seal,14)
	for side in [-1.,1.]:
		tube(Vector3(side*.117,1.17,.119),Vector3(side*.043,1.54,.045),.032,.024,Silver)
	tube(Vector3(-.21,1.06,5.12),Vector3(-.025,1.06,5.12),.153,.105,Steel,12)
	tube(Vector3(0,-.445,-2.81),Vector3(0,-.513,-2.98),.100,.100,Trim,12,4.)
	tube(Vector3(0,-.512,-2.965),Vector3(0,-.515,-3.023),.077,.076,Color("d1edee"),12,5.)
	# Exterior windshield wipers sit above the glass, not baked into it.
	for side in [-1.,1.]:
		var a:=radial(BODY,-2.52,1.11*side,.056)
		var c:=radial(BODY,-2.21,.87*side,.053)
		tube(a,c,.016,.012,Seal,6,4.)
		tube(c-Vector3.BACK*.075,c+Vector3.BACK*.112,.014,.014,Seal,5,4.)

func build(parent:Node3D) -> void:
	var material:=ShaderMaterial.new()
	material.shader=preload("res://art/civil_helicopter.gdshader")
	b=Batch.new()
	shell()
	b.attach(parent,material)
	b=Batch.new()
	tube(Vector3.DOWN*.068,Vector3.UP*.113,.223,.175,Steel,16)
	tube(Vector3.UP*.112,Vector3.UP*.155,.159,.154,Silver,16)
	for i in 3:
		var radial_axis:=Vector3.RIGHT.rotated(Vector3.UP,TAU*i/3.)
		var chord:=radial_axis.cross(Vector3.UP)
		tube(radial_axis*.125-Vector3.UP*.074,radial_axis*.53+chord*.052,.068,.055,Silver,10)
		var ext:=[.47,1.13,2.44,3.78,4.68,4.87,5.15,5.22]
		var lead:=[.083,.132,.142,.148,.145,.145,.130,.056]
		var trail:=[.119,.191,.223,.225,.224,.224,.159,.068]
		for j in range(ext.size()-1):
			var s:=radial_axis*float(ext[j])-Vector3.UP*(float(ext[j])*.010)
			var t:=radial_axis*float(ext[j+1])-Vector3.UP*(float(ext[j+1])*.010)
			var color:=Blade if j<5 else (Pearl if j==5 else Ember)
			form([s-chord*lead[j],t-chord*lead[j+1],t+chord*trail[j+1],s+chord*trail[j]],Vector3.UP,.032-.0026*j,color,Seal,4.)
	rotor=b.attach(parent,material)
	rotor.position=Vector3(0,1.615,.008)
	b=Batch.new()
	tube(Vector3.LEFT*.13,Vector3.ZERO,.109,.066,Silver,12)
	for i in 2:
		var v:=Vector3.UP.rotated(Vector3.RIGHT,PI*i)
		var c:=v.cross(Vector3.RIGHT)
		form([v*.09-c*.068,v*.56-c*.091,v*.602+c*.071,v*.101+c*.085],Vector3.RIGHT,.020,Blade,Seal,4.)
		form([v*.48-c*.086,v*.56-c*.091,v*.60+c*.071,v*.51+c*.075],Vector3.RIGHT,.022,Ember,Seal,4.)
	tail_rotor=b.attach(parent,material)
	tail_rotor.position=Vector3(-.234,1.06,5.12)
	b=null
