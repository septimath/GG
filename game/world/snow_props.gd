extends Node3D
const Models=preload("res://art/models.gd")
const Flight=preload("res://world/snow_flight.gd")
var snow:=SphereMesh.new()
var ball:=MeshInstance3D.new()
var line:=MeshInstance3D.new()
var left:MeshInstance3D
var right:MeshInstance3D
var previous_point:=Vector3.INF
var previous_velocity:=Vector3.INF
var last_trace:=0.

func _init():
	snow.radial_segments=22
	snow.rings=13
	snow.radius=Flight.RADIUS
	snow.height=2.*Flight.RADIUS
	var powder:=ShaderMaterial.new()
	powder.shader=preload("res://art/snowball.gdshader")
	snow.material=powder
	ball.mesh=snow
	ball.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ball)
	for side in [-1.,1.]:
		var b=Models.Batch.new()
		var skin:=Color("c68e69")
		Models.limb(b,Vector3(side*.17,-.27,.52),Vector3(side*.077,-.095,.13),.085,.057,Color("a14428"))
		Models.limb(b,Vector3(side*.08,-.1,.15),Vector3(side*.07,-.075,.095),.06,.054,Color("48353a"))
		Models.limb(b,Vector3(side*.07,-.077,.098),Vector3(side*.047,-.069,-.015),.042,.048,skin)
		for i in 4:
			var z:float=(i-1.5)*.021
			var joint:=Vector3(-.021*side,-.074+z*z*5.,z)
			Models.limb(b,joint+Vector3(.065*side,.001,.008),joint,.014,.012,skin)
			Models.limb(b,joint,joint+Vector3(-.036*side,.023,.003),.012,.01,skin.lightened(.036))
		var base:=Vector3(.066*side,-.053,.072)
		var knuckle:=Vector3(.053*side,-.007,.065)
		var tip:=Vector3(.027*side,.014,.068)
		Models.limb(b,base,knuckle,.022,.017,skin)
		Models.limb(b,knuckle+Vector3.DOWN*.006,tip,.017,.012,skin.lightened(.034))
		Models.limb(b,tip,tip+Vector3(-.005*side,.005,0.),.012,.007,skin)
		Models.limb(b,tip+Vector3(.012*side,-.006,.012),tip+Vector3(.001*side,.002,.010),.006,.005,Color("e1b596"))
		var mat:=StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo=true
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		var palm:MeshInstance3D=b.attach(self,mat)
		palm.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if side>0.: right=palm
		else: left=palm
	line.mesh=ImmediateMesh.new()
	var ink:=StandardMaterial3D.new()
	ink.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.vertex_color_use_as_albedo=true
	ink.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	line.material_override=ink
	line.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(line)
	line.hide()

func preview(g,dt:float):
	var path:=Flight.new(g)
	last_trace+=dt
	if line.visible and path.point==previous_point and path.velocity==previous_velocity and last_trace<.2: return
	previous_point=path.point
	previous_velocity=path.velocity
	last_trace=0.
	var arc:ImmediateMesh=line.mesh
	arc.clear_surfaces()
	arc.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	arc.surface_set_color(Color(.74,.91,1.,.18))
	arc.surface_add_vertex(path.point)
	for i in 245:
		var hit:=path.advance(g,Flight.STEP)
		if hit or i%2==1:
			arc.surface_set_color(Color(.75,.92,1.,.77-.37*i/245.))
			arc.surface_add_vertex(path.point)
		if hit: break
	arc.surface_end()
	line.show()

func pose(g,progress:float,aiming:bool,dt:float):
	var hand:Vector4=g.stance.snow
	var press:float=sin(progress*PI*5.)*hand.y
	var local:=Vector3(.249,-.174,-.476).lerp(Vector3(.333,-.091,-.492),hand.z)
	local=local.lerp(Vector3(.006,-.122,-.69),hand.y)
	local.y+=.013*press
	var reach:=smoothstep(0.,.5,hand.w)
	if hand.w>0.:
		local=Vector3(.333,-.091,-.492).lerp(Vector3(.101,-.04,-.733),reach)
		local.y-=.42*smoothstep(.45,1.,hand.w)
	ball.visible=progress>.25 and hand.w==0.
	ball.scale=Vector3.ONE*(.25+.75*smoothstep(.25,.86,progress))
	ball.position=g.avatar.to_global(g.stance.ball_local()) if g.third else g.cam.to_global(local)
	left.visible=not g.third and hand.y>.015
	right.visible=not g.third
	if not g.third:
		var twist:=.28*press
		var offset:=Vector3(-.29,-.36,.15)*(1.-hand.y)+Vector3(-.022,.027,-.042)*hand.y
		right.transform=g.cam.transform*Transform3D(Basis(Vector3.FORWARD,twist),local)
		left.transform=g.cam.transform*Transform3D(Basis(Vector3.FORWARD,-twist),local+offset)
	if aiming: preview(g,dt)
	else: line.hide()
