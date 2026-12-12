# godot --headless --path game --script "$PWD/scripts/verify_sky.gd"
extends SceneTree

func _initialize():
	run.call_deferred()

func check(ok:bool,what:String)->bool:
	if not ok:
		printerr("EW SKY FAILED: ",what)
		quit(1)
	return ok

func run():
	var sky=preload("res://world/sky.gd").new()
	root.add_child(sky)
	await process_frame
	for season in 5:
		sky.season=season
		sky.apply(0.,1,1,1000.)
		# Sweep every minute, including both sides of the midnight wrap.
		for minute in range(1,1441):
			var before=sky.sun.basis.z
			var power=sky.sun.light_energy
			var night=sky.night
			sky.apply((minute%1440)/60.,1,1,1000.)
			var dir:Vector3=sky.sky_mat.get_shader_parameter("sun_dir")
			if not check(before.distance_to(sky.sun.basis.z)<.005,"shadow direction"):return
			if not check(absf(power-sky.sun.light_energy)<.012 and absf(night-sky.night)<.016,"exposure"):return
			if dir.y>0. and not check(dir.distance_to(sky.sun.basis.z)<.0001,"solar alignment"):return
			if dir.y<-.05 and not check(sky.sky_mat.get_shader_parameter("clear_sky")==0.,"disc at night"):return
	sky.season=1
	sky.apply(20.,1,1,1000.)
	var dusk:Vector3=sky.sky_mat.get_shader_parameter("sun_dir")
	if not check(dusk.x<-.8 and dusk.y>0. and dusk.y<.05 and sky.night<.45,"summer sunset"):return
	sky.apply(21.,1,1,1000.)
	if not check(sky.night>.45 and sky.night<1.,"summer twilight"):return
	sky.season=4
	sky.apply(20.,1,1,1000.)
	if not check(sky.night>.99,"winter night"):return
	for weather in 6:
		for quality in 3:
			sky.apply(16.,weather,quality,1000.)
			if not check(sky.environment.fog_depth_begin<sky.environment.fog_depth_end,"weather fog"):return
			if not check(quality>0 or not sky.sun.shadow_enabled,"economy shadow budget"):return
	sky.clock=23.99
	if not check(sky.advance(.6,0,2,1000.) and is_equal_approx(sky.clock,.01),"automatic clock"):return
	print("EW SKY TEST OK")
	quit()
