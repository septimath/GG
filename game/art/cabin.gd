extends RefCounted
## Local cosmetic parts. Never change the flight body's transform or ground datum.
const Batch=preload("res://world/batch.gd")
const Frame=preload("res://world/street_frame.gd")
const Models=preload("res://art/models.gd")
const DARK=Color("192c3a")
const PALE=Color("ddede5")
const SKY=Color("478baf")
var instruments:MeshInstance3D
var needles:Array=[]
var wash={}
var beacons={}
var pilots={}

func install(parent,g,kind,craft):
	var b=Batch.new()
	var actor=MeshInstance3D.new()
	actor.mesh=g.avatar.mesh
	Models.Person.drive(actor,0.,0.)
	actor.material_override.set_shader_parameter("sitting",1.)
	actor.material_override.set_shader_parameter("piloting",1.)
	actor.scale=Vector3.ONE*[.559,.833,.873][kind]
	var eye:Vector3=[Vector3(0,.588,-.767),Vector3(0,1.061,-3.89),Vector3(-.324,.467,-1.287)][kind]
	actor.position=eye-Vector3.UP*1.646*actor.scale.y
	parent.add_child(actor)
	pilots[kind]=actor
	var s:float=actor.scale.y
	b.box(eye+Vector3(0,-.42,.228)*s,Vector3(.487,.926,.113)*s,DARK)
	b.box(eye+Vector3(0,-.79,-.015)*s,Vector3(.488,.121,.49)*s,DARK)
	b.box(eye+Vector3(0,-.044,.195)*s,Vector3(.314,.26,.125)*s,Color("344d62"))
	for side in [-1.,1.]:
		var ear:Vector3=eye+Vector3(.099*side,-.016,.039)*s
		Models.limb(b,ear,ear+Vector3.RIGHT*side*.044*s,.076*s,.069*s,DARK)
		Models.limb(b,ear,eye+Vector3(.055*side,.143,.04)*s,.011,.014,PALE)
		Models.limb(b,eye+Vector3(.138*side,-.274,-.144)*s,eye+Vector3(.068*side,-.576,-.194)*s,.024,.027,Color("5e5749"))
	if kind==2:
		for side in [-1.,1.]:
			for z in [-1.3,-.62]:
				b.box(Vector3(side*1.011,-.144,z),Vector3(.035,.084,.167),Color("a9b1ad"))
			for j in 5: b.box(Vector3(side*1.041,-.72,-.826+.05*j),Vector3(.334,.018,.022),DARK)
	elif kind==0:
		for side in [-1.,1.]:
			Models.limb(b,Vector3(side*.344,.746,-.469),Vector3(side*.452,.309,-.486),.018,.014,DARK)
	else:
		for side in [-1.,1.]:
			Models.limb(b,Vector3(side*.458,.912,-4.203),Vector3(side*.472,.898,-3.701),.018,.014,Color("253952"))
	b.attach(parent,g.city.mat)
	b=Batch.new()
	var nav:Vector3=[Vector3(3.238,.98,-.336),Vector3(5.743,.039,1.12),Vector3(1.279,-.995,1.688)][kind]
	if kind==0: nav=Vector3(0.,1.056,2.379)
	if kind==1: nav=Vector3(0.,1.28,-3.937)
	b.box(nav,Vector3(.082,.076,.091),Color("ff4537"))
	var light=b.attach(parent,g.city.mat)
	var led:=StandardMaterial3D.new()
	led.albedo_color=Color("ff5236")
	led.emission_enabled=true
	led.emission=Color("ff3216")
	led.emission_energy_multiplier=3.
	light.material_override=led
	light.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beacons[kind]=light
	if kind!=1:
		var rotor=craft.prop if kind==0 else craft.rotor
		var veil=MeshInstance3D.new()
		var ring:=CylinderMesh.new()
		ring.height=.004
		ring.radial_segments=48
		ring.top_radius=.934 if kind==0 else 5.19
		ring.bottom_radius=ring.top_radius
		veil.mesh=ring
		var glass:=StandardMaterial3D.new()
		glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		glass.roughness=.44
		glass.albedo_color=Color(.59,.68,.72,0.)
		veil.material_override=glass
		veil.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rotor.add_child(veil)
		if kind==0: veil.rotation.x=PI*.5
		wash[kind]=glass
	if not instruments: panel(g)

func panel(g):
	var b=Batch.new()
	var f=Frame.new(b)
	f.box(0,-.475,-.714,1.078,.344,.081,DARK)
	f.box(0,-.306,-.691,1.084,.016,.122,Color("52616b"))
	for side in [-1.,1.]:
		f.tube(Vector3(.628*side,-.544,-.72),Vector3(.462*side,-.323,-.72),.028,DARK)
		f.tube(Vector3(.469*side,-.321,-.72),Vector3(.676*side,.559,-.72),.019,DARK)
	for i in 3:
		var x:float=(i-1)*.244
		f.disc(x,-.405,-.666,.101,Color("6a818b"),32)
		f.disc(x,-.405,-.664,.094,Color("0c1924"),32)
		for k in 23:
			var a:=(-.81+1.62*k/22.)*PI
			var r:=.067 if k%2==0 else .075
			f.bar(x+r*sin(a),-.405+r*cos(a),x+.085*sin(a),-.405+.085*cos(a),-.66,.003,PALE)
		if i==1:
			f.disc(x,-.405,-.657,.058,SKY,24)
			f.panel(x,-.429,-.655,.091,.045,Color("a77649"))
		var hand=Batch.new()
		hand.box(Vector3(0,.032,0),Vector3(.005,.081,.005),Color("ff9d42"),0.,true)
		var ptr=hand.attach(g.cam,g.city.mat)
		ptr.position=Vector3(x,-.405,-.645)
		ptr.hide()
		needles.append(ptr)
	for i in 4:
		f.panel(-.462+i*.023,-.353,-.666,.016,.018,Color("81e0c1"),5)
		f.panel(.422+i*.023,-.353,-.666,.016,.018,Color("ffb64d"),5)
	instruments=b.attach(g.cam,g.city.mat)
	instruments.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instruments.hide()

func hide_panel():
	if instruments: instruments.hide()
	for ptr in needles: ptr.hide()

func update(plane,g):
	var i:int=plane.selected
	if not pilots.has(i): return
	pilots[i].visible=not plane.cockpit
	beacons[i].visible=Time.get_ticks_msec()%1230<155
	if wash.has(i):
		var t:float=clampf(plane.throttle+plane.travel_speed()*.018,0.,1.)
		wash[i].albedo_color=Color(.64,.72,.78,t*.126)
	instruments.visible=plane.cockpit
	for p in needles: p.visible=plane.cockpit
	if not plane.cockpit: return
	needles[0].rotation.z=2.41-clampf(plane.travel_speed()/[46.,285.,41.667][i],0.,1.)*4.82
	needles[1].rotation.z=plane.attitude.get_euler().z
	needles[2].rotation.z=2.41-clampf(g.lift/640.,0.,1.)*4.82
