extends SceneTree
const Pack=preload("res://art/vehicle_pack.gd")
const Follow=preload("res://world/road_camera.gd")
var failed:=0

class Yard:
	var ceiling:=7.
	var wall:=3.2
	func altitude(_point): return 0.
	func obstacle(pt,_water=false):
		if pt.y>=wall and pt.y<wall+1.3: return [[],"test",Color.WHITE,ceiling]
		return null
	func prop_hit(pt): return pt.x>2.4 and pt.x<2.8

func check(condition,label):
	if not condition:
		failed+=1
		push_error(label)

func _initialize():
	run.call_deferred()

func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	var point=Vector2(-1136.656,550.085)
	g.enter(point)
	while g.city.queue.size(): g.city.pump()
	g.ready_ms=5
	var probe=Yard.new()
	var camera=Follow.new()
	var yard={"city":probe,"region":probe}
	check(camera.clearance(yard,Vector3.UP*1.6,Vector3.BACK*8.,Vector3.RIGHT)<3.15,"wall behind car")
	check(camera.clearance(yard,Vector3.UP*9.,Vector3.BACK*8.,Vector3.RIGHT)>7.9,"sky above wall")
	check(camera.clearance(yard,Vector3.UP*1.6,Vector3.RIGHT*7.,Vector3.BACK)<2.4,"side wall")
	check(camera.clearance(yard,Vector3.UP*1.6,Vector3.DOWN*5.,Vector3.RIGHT)<1.4,"terrain under camera")
	for k in Pack.NAMES.size():
		g.remove_car()
		g.p=point
		g.command(KEY_G)
		check(g.ui.transport_picker.count==7,"picker count")
		g.command(KEY_1+k)
		g.command(KEY_ENTER)
		check(g.driving and g.ui.settings.model==k and g.car.visible,"spawn %d"%k)
		if not g.driving: continue
		g.camera()
		var origin:Vector2=g.p
		var yaw:float=g.car_yaw
		var dir:=Vector2.UP.rotated(-yaw)
		var drive=g.drivetrain
		check(g.driver.visible and g.driver.position.distance_to(Pack.EYES[k])<1.43,"driver %d"%k)
		g.change_view()
		g.camera()
		check(g.cam.position.distance_to(g.car.to_global(Pack.EYES[k]))<.04,"eye %d"%k)
		g.change_view()
		g.camera()
		var camera_pos:Vector3=g.cam.global_position
		var prev:float=g.road_camera.yaw
		for t in 45:
			drive.step(g,1./60.,1.,.32 if t>16 else 0.,false,false)
			g.camera()
			g.road_camera.update(g,1./60.)
			check(g.cam.position.is_finite(),"finite chase")
			check(absf(angle_difference(prev,g.road_camera.yaw))<.27,"abrupt chase turn")
			check(g.cam.position.distance_to(camera_pos)<2.6,"camera jumped")
			camera_pos=g.cam.position
			prev=g.road_camera.yaw
		check(g.p.distance_to(origin)>.25 and g.speed>.9,"road acceleration %d"%k)
		var here:Vector2=g.car_pos
		g.command(KEY_E)
		check(not g.driving and g.car.visible and drive.rolling,"leave moving %d"%k)
		var passenger:Vector2=g.p
		check(not drive.occupies(g,passenger) and not g.city.obstacle(passenger),"open door %d"%k)
		g.show_map()
		g._process(.1)
		check(g.p==passenger and g.car_pos==here,"paused rolling")
		g.resume_from_map()
		g._process(.04)
		check(g.car_pos.distance_to(here)>.01 and g.p==passenger,"empty keeps rolling")
		g.command(KEY_E)
		check(g.driving and g.p==g.car_pos and g.speed>.01,"reboard without reset")
		for t in 200:
			drive.step(g,1./60.,-1.,0.,false,false)
			g.car.position=g.region.point(g.car_pos,.115)
			g.road_camera.update(g,1./60.)
			if g.speed< -2.: break
		check(g.speed< -1. and dir.dot(drive.velocity)<0.,"reverse %d"%k)
		drive.park()
		g.speed=0.
		g.command(KEY_E)
		var parked:Vector2=g.car_pos
		for i in 15: g._process(.016)
		check(parked==g.car_pos and not g.driving and not drive.rolling,"parked %d"%k)
		g.command(KEY_E)
		check(g.driving and g.p==parked,"parked reboard %d"%k)
		print("EW ROAD ",k," door ",passenger," car ",parked)
		g.traffic.clear()
		damage_series(g,k)
	g.remove_car()
	print("EW ROAD TEST failures=",failed)
	g.queue_free()
	await process_frame
	quit(int(failed>0))

func damage_series(g,k:int):
	var drive=g.drivetrain
	var kit=g.car.get_meta(&"road_pack")
	var fx=g.car_incident
	var initial:int=fx.event
	var normal:=Vector2(1.,0.)
	var forward:=Vector2.UP
	# Full speed almost parallel to a wall is just a graze.
	var ring:=PackedVector2Array([Vector2(1.,1.),Vector2(1.,-20.),Vector2(5.,-20.),Vector2(5.,1.)])
	var wall:Vector2=drive._normal(g,Vector2.ZERO,Vector2(1.01,-2.),[[ring],"wall"])
	drive.velocity=Vector2(1.3,-42.)
	drive._impact(g,wall,forward,k,drive.velocity.dot(wall))
	check(wall==normal and not drive.destroyed and drive.damage==0.,"grazing wall")
	drive.velocity=normal*11.
	drive._impact(g,normal,forward,k,11.,Vector2(.9,-.3))
	var first:float=drive.damage
	check(first>0. and first<.22 and kit.damage.w>kit.damage.x and kit.damage.y==0. and kit.crease.w<0.,"crease location")
	drive._impact(g,normal,forward,k,16.)
	check(drive.damage==first and not drive.destroyed,"single event per impact")
	for j in 20:
		if drive.damage>=drive.WARNING: break
		drive._cooldown=0.
		drive.velocity=forward*13.
		drive._impact(g,forward,forward,k,13.)
	fx.tick(g,.1)
	check(fx.steam.size()==3 and fx.steam[0].visible and g.car.visible and not drive.destroyed,"critical warning")
	if k%2:
		drive.park()
		g.command(KEY_E)
	var witness:Vector2=g.p
	for j in 20:
		if drive.destroyed: break
		drive._cooldown=0.
		drive.velocity=forward*13.
		drive._impact(g,forward,forward,k,13.)
	fx.tick(g,.1)
	check(not g.driving and not g.car.visible and fx.wreck.playback and not fx.steam[0].visible,"cumulative wreck")
	check(fx.event==initial+1 and (g.p==witness if k%2 else g.p.distance_to(witness)<6.),"exit after wreck")
	check(not g.city.obstacle(g.p) and fx.wreck.flash.visible,"clear exit")
	fx.wreck.advance(.5)
	check(not fx.wreck.flash.visible and fx.wreck.burst.visible and fx.wreck.puffs[0].visible,"timed flames")
	fx.wreck.advance(10.)
	check(not fx.wreck.burst.visible and fx.wreck.parts[0].material_override.get_shader_parameter("presence")<1.,"debris dissolve")
	fx.wreck.advance(2.)
	check(not fx.wreck.visible and not fx.wreck.playback,"cleanup")
	g.vehicle()
	check(g.driving and drive.damage==0.,"new car clears dents")
	drive.velocity=forward*37.
	drive._impact(g,forward,forward,k,37.)
	fx.tick(g,.01)
	check(fx.event==initial+2 and fx.wreck.get_child_count()==19,"one bounded pool")
	fx.wreck.advance(13.)
