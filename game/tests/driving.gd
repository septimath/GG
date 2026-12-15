extends SceneTree
# Run with: godot --headless --path game --script res://tests/driving.gd
const Pack=preload("res://art/vehicle_pack.gd")
const Drive=preload("res://world/driving.gd")
const Models=preload("res://art/models.gd")

class TestGround:
	var barrier=false
	func contains(_p): return true
	func obstacle(pt):
		return barrier and pt.distance_squared_to(Vector2(.41,-12.))<.34*.34
	func point(pt,h): return Vector3(pt.x,h,pt.y)

func check(test:bool,label:String)->bool:
	if test: return true
	printerr("FAILED driving: ",label)
	quit(1)
	return false

func _initialize():
	run.call_deferred()

func run():
	var sim=Drive.new()
	var flat=TestGround.new()
	var car=MeshInstance3D.new()
	root.add_child(car)
	var g={"ui":{"settings":{"model":0,"season":1,"weather":1}},"p":Vector2.ZERO,"car_pos":Vector2.ZERO,
		"car_yaw":0.,"yaw":0.,"city":flat,"region":flat,"car":car,"audio":{"pitch_scale":1.},"speed":0.,"traffic":{"agents":[]}}
	var speeds:=[]
	for model in Pack.NAMES.size():
		sim.reset()
		g.ui.settings.model=model
		Pack.mount(car,Color("1966aa"),model)
		g.p=Vector2.ZERO
		for i in 45: sim.step(g,1./30.,1.,0.,false,true)
		if not check(sim.nitro==(model==2) and (sim.reserve<1.)==(model==2),"sport-only boost"): return
		speeds.append(g.speed)
		if not check(g.speed>4.6 and g.p.y< -3.38,"acceleration %d"%model): return
		sim.velocity=Vector2.UP*18.
		g.speed=18.
		for i in 36: sim.step(g,1./60.,1.,1.,true,false)
		if not check(sim.drifting and g.car_yaw>0. and sim.braking,"handbrake slip %d"%model): return
		for i in 108: sim.step(g,1./60.,.6,-.34 if i<12 else 0.,false,false)
		var drift=sim.velocity.dot(Vector2.RIGHT.rotated(-g.car_yaw))
		if not check(absf(drift)<.45 and not sim.drifting,"grip recovery %d"%model): return
		var foot:Vector2=g.p+Vector2(2.,0.)
		var from:Vector2=g.car_pos
		sim.leave()
		g.p=foot
		sim.coast(g,1./30.)
		if not check(g.p==foot and g.car_pos.distance_to(from)>.04 and sim.rolling,"independent coast %d"%model): return
		for i in 960: sim.coast(g,1./30.)
		if not check(not sim.rolling and g.p==foot and g.speed==0.,"rolling stop"): return
		g.car_yaw=0.
		g.yaw=0.
	if not check(speeds[2]>speeds[0]*1.4,"boost magnitude"): return
	if not check(speeds[4]>speeds[6] and speeds[6]>speeds[0] and speeds[0]>speeds[5]*1.5,"power to weight"): return
	g.ui.settings.model=0
	Pack.mount(car,Color("1966aa"),0)
	sim.reset()
	for i in 45: sim.step(g,1./60.,-1.,0.,false,true)
	if not check(g.speed<0. and not sim.nitro,"reverse gear"): return
	sim.reset()
	g.p=Vector2.ZERO
	flat.barrier=true
	sim.velocity=Vector2.UP*55.
	for i in 4: sim.step(g,.085,0.,0.,false,false)
	if not check(g.p.y> -10. and sim.damage>0. and g.speed<=0.,"small pole at low FPS"): return
	var npc=MeshInstance3D.new()
	npc.mesh=Pack.traffic(Color.WHITE,0)
	root.add_child(npc)
	var a={"kind":0,"bus":false,"speed":7.,"route":[Vector2.ZERO,Vector2.UP],"node":npc,"pos":Vector2(0,-8)}
	flat.barrier=false
	g.traffic.agents=[a]
	sim.reset()
	g.p=Vector2.ZERO
	sim.velocity=Vector2.UP*18.
	for i in 15:
		sim.step(g,1./60.,0.,0.,false,false)
		sim.recover_agent(g,a,1./60.)
	if not check(a.has("impact") and sim.damage>0. and g.speed<1.,"car rebound"): return
	for i in 61: sim.recover_agent(g,a,1./60.)
	if not check(not a.has("impact") and a.pos==Vector2(0,-8),"traffic recovery"): return
	var pedestrian=Models.human(StandardMaterial3D.new(),Color("bc7536"),true)
	npc.mesh=pedestrian
	npc.material_override=null
	a.kind=1
	a.pos=Vector2(0,-3.5)
	a.route=[Vector2.RIGHT, Vector2.LEFT]
	sim.reset()
	g.p=Vector2.ZERO
	sim.velocity=Vector2.UP*8.
	for i in 28:
		sim.step(g,1./60.,0.,0.,false,false)
		sim.recover_agent(g,a,1./60.)
	if not check(a.has("impact") and npc.mesh==pedestrian and npc.material_override.get_shader_parameter(&"fold")>.3
		and npc.material_override!=pedestrian.surface_get_material(0) and absf(npc.rotation.x)>.3,"soft fall"): return
	for i in 180: sim.recover_agent(g,a,1./60.)
	if not check(not a.has("impact") and npc.mesh==pedestrian and npc.material_override.get_shader_parameter(&"fold")==0.
		and absf(npc.rotation.x)<.001,"pedestrian recovery"): return
	npc.queue_free()
	car.queue_free()
	print("EW DRIVE OK ",speeds)
	quit()
