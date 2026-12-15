extends Node3D
## One reused effect per local vehicle. The three warning puffs exist only
## after a critical impact; their animation follows the simulation clock.
const Wreck=preload("res://world/aircraft_wreck.gd")
const Pack=preload("res://art/vehicle_pack.gd")
var wreck
var steam=[]
var age:=0.
var event:=0
var last_blast:Dictionary={}

func reset():
	for puff in steam: puff.hide()
	age=0.

func warning(g,dt):
	warning_at(g.region.point(g.car_pos,.14),g.car_yaw,g.ui.settings.model,dt)

func warning_at(origin:Vector3,yaw:float,id:int,dt:float):
	if steam.is_empty():
		var sphere=SphereMesh.new()
		sphere.radial_segments=8
		sphere.rings=5
		for i in 3:
			var puff=MeshInstance3D.new()
			puff.mesh=sphere
			puff.material_override=ShaderMaterial.new()
			puff.material_override.shader=Wreck.Haze
			puff.material_override.set_shader_parameter("tint",Color("44444a"))
			puff.material_override.set_shader_parameter("warm",Color("a09483"))
			puff.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			steam.append(puff)
			add_child(puff)
	age+=dt
	var engine:=Vector3(.31,Pack.CABINS[id][4],-Pack.HALF_LENGTH[id]*.74)
	if id==Pack.FORMULA: engine=Vector3(.14,.68,1.15)
	var base:Vector3=origin+engine.rotated(Vector3.UP,yaw)
	for i in 3:
		var t:=fposmod(age*.67+i/3.,1.)
		var puff=steam[i]
		puff.show()
		puff.position=base+Vector3(.2*t+sin(age*2.)*.12,t*1.63,.14*t)
		puff.scale=Vector3.ONE*(.37+t*1.12)
		puff.material_override.set_shader_parameter("opacity",sin(PI*t)*.49)

func tick(g,dt):
	var drive=g.drivetrain
	if not g.car.visible or drive.damage<drive.WARNING:
		if age>0.: reset()
		return
	if not drive.destroyed:
		warning(g,dt)
		return
	reset()
	var driven:bool=g.driving
	var pos:Vector2=g.car_pos
	var id:int=g.ui.settings.model
	var center:Vector3=g.region.point(pos,.63)
	var direction=Vector3.FORWARD.rotated(Vector3.UP,g.car_yaw)
	var color:Color=g.car.get_meta(&"paint",g.ui.paint.color)
	if driven:
		var exit:Vector2=drive.exit_point(g)
		g.p=exit if exit.is_finite() else pos
		g.pitch=-.08
		g.lift=0.
		g.vertical=0.
		g.heading=g.yaw
		g.third=true
	if not wreck:
		wreck=Wreck.new()
		add_child(wreck)
	event+=1
	last_blast={"position":center,"yaw":g.car_yaw,"id":event,"model":id,"time":Time.get_ticks_msec(),"paint":color,"speed":drive.impact_speed}
	wreck.start(g.region,g.city,center,direction,0,drive.impact_speed,false,color,.68 if id==Pack.TRUCK else .46)
	g.remove_car()
	if driven: g.tell("Машина разбита  ·  G  выбрать другую")
	print("EW CAR WRECK ",id," ",pos)
