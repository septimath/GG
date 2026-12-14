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
	ui.settings.distance=3
	game.configure("distance")
	if not require(city.radius==1000 and not city.loaded.has(landmark) and not landmark in city.queue,"return to default unloads outer ring"): return
	print("EW PHOTO DISTANCE OK ", baseline, " 2 km cells; landmark at ", snappedf(landmark_distance,.1), " m")
	quit()
