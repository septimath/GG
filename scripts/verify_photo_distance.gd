extends SceneTree

func _initialize():
	verify.call_deferred()

func require(condition:bool,message:String)->bool:
	if not condition:
		printerr("EW PHOTO DISTANCE FAILED: ",message)
		quit(1)
	return condition

func verify():
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.set_physics_process(false)
	var ui=game.ui
	var city=game.city
	if not require(ui.settings.distance==3 and city.radius==1000,"1 km remains default"): return
	var p:=Vector2(-1170.,840.)
	game.p=p
	game.active=true
	ui.settings.distance=4
	game.configure("distance")
	var baseline:int=city.queue.size()
	var before_quality:int=city.quality
	ui.settings.distance=5
	game.configure("distance")
	if not require(city.radius==4000 and game.cam.far>=4000. and city.quality==before_quality,"4 km without changing quality"): return
	if not require(city.queue.size()>baseline*3 and game.sky.environment.fog_depth_end>=3900.,"outer cells queued and visible through normal weather"): return
	var landmark:=Vector2i(-6,18)
	var landmark_distance:float=(Vector2(landmark)*256.+Vector2(128.,128.)-p).length()
	if not require(landmark_distance>3000. and landmark in city.queue and not game.region.cell(landmark)[0].is_empty(),"real city data beyond 3 km"): return
	city.queue=[landmark]
	city.pump()
	if not require(city.loaded.has(landmark) and city.loaded[landmark].far,"outer landmark streamed at far LOD"): return
	var four_k_count:int=city.queue.size()
	var outer:=Vector2i(-6,30)
	ui.settings.distance=6
	game.configure("distance")
	if not require(city.radius==8000 and game.cam.far>Vector2(8000.,2000.).length() and city.quality==before_quality,"8 km and enough far clip from the 2 km ceiling"): return
	var eight_k_count:int=city.queue.size()
	if not require(eight_k_count>four_k_count*3 and game.sky.environment.fog_depth_end>=7800.,"8 km ring and fair-weather visibility"): return
	if not require(outer in city.queue and not game.region.cell(outer)[0].is_empty(),"real city data about 7 km away"): return
	city.queue=[outer]
	while not city.queue.is_empty():
		city.pump()
	if not require(city.loaded.has(outer) and city.loaded[outer].far,"7 km building mesh streamed at far LOD"): return
	ui.settings.distance=3
	game.configure("distance")
	if not require(city.radius==1000 and not city.loaded.has(landmark) and not city.loaded.has(outer) and not landmark in city.queue and not outer in city.queue,"return to default unloads outer ring"): return
	game.set_photo_loading(true)
	if not require(game.get_viewport().disable_3d,"8 km preparation suspends only 3D rendering"): return
	game.set_photo_loading(false)
	if not require(not game.get_viewport().disable_3d,"photo preparation can return to live view"): return
	if not verify_ceiling(game): return
	print("EW PHOTO DISTANCE OK ", baseline, " 2 km cells; ", eight_k_count, " 8 km cells; 2 km AGL in four flight modes")
	quit()


func at_ceiling(game,world_y:float)->bool:
	return absf(world_y-game.region.altitude(game.p)-2000.)<.12

func verify_ceiling(game)->bool:
	game.flying=true
	game.lift=2001.
	game.walk(1./60.)
	if not require(absf(game.lift-2000.)<.01,"free flight clamp"): return false
	game.flying=false
	var plane=game.plane
	plane.launch_site={"center":Vector2.ZERO,"length":52.,"radius":3.}
	plane.active=true
	var start:=Vector2(-1170.,840.)
	for craft in 3:
		game.p=start
		game.yaw=0.
		game.lift=1999.99
		plane.selected=craft
		plane.grounded=false
		plane.assistance=0
		plane.throttle=1.
		plane.speed=35.
		plane.lateral_speed=0.
		plane.vertical_speed=10.
		plane.rates=Vector3.ZERO
		plane.position=game.region.point(game.p,game.lift)
		plane.attitude=Basis(Vector3.RIGHT,.55)
		plane.step(game,.10,1.,0.,0.,0.)
		if not require(at_ceiling(game,plane.position.y) and not plane.impact,"2 km climb cap, aircraft %d" % craft): return false
		plane.rates=Vector3.ZERO
		plane.attitude=Basis(Vector3.RIGHT,-.55)
		plane.step(game,.10,-1.,0.,0.,0.)
		if not require(plane.position.y-game.region.altitude(game.p)<1999.95 and not plane.impact,"safe descent from ceiling, aircraft %d" % craft): return false
	return true
