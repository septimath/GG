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
			var ambient=sky.environment.ambient_light_color
			var fog=sky.environment.fog_light_color
			sky.apply((minute%1440)/60.,1,1,1000.)
			var dir:Vector3=sky.sky_mat.get_shader_parameter("sun_dir")
			if not check(before.distance_to(sky.sun.basis.z)<.005,"shadow direction"):return
			if not check(absf(power-sky.sun.light_energy)<.012 and absf(night-sky.night)<.016,"exposure"):return
			var fog_now=sky.environment.fog_light_color
			var ambient_now=sky.environment.ambient_light_color
			if not check(absf(fog.r-fog_now.r)<.018 and absf(fog.g-fog_now.g)<.018 and absf(fog.b-fog_now.b)<.018,"fog transition"):return
			if not check(absf(ambient.r-ambient_now.r)<.015 and absf(ambient.g-ambient_now.g)<.015 and absf(ambient.b-ambient_now.b)<.015,"ambient transition"):return
			if dir.y>0. and not check(dir.distance_to(sky.sun.basis.z)<.0001,"solar alignment"):return
			if dir.y<-.05 and not check(sky.sky_mat.get_shader_parameter("clear_sky")==0.,"disc at night"):return
	sky.season=1
	sky.apply(16.,1,1,1000.)
	var day_power=sky.sun.light_energy
	var day_ambient=sky.environment.ambient_light_energy
	if not check(is_equal_approx(sky.sun.light_specular,1.),"ordinary daytime specular"):return
	sky.apply(19.5,1,1,1000.)
	var gold_power=sky.sun.light_energy
	var gold_ambient=sky.environment.ambient_light_energy
	var gold_key=sky.sun.light_color
	var gold_fill=sky.environment.ambient_light_color
	if not check(gold_power>0. and gold_power<day_power and gold_ambient<day_ambient,"golden hour energy"):return
	if not check(gold_key.r>gold_key.b and gold_fill.b>gold_fill.r and sky.sun.light_specular<.10,"warm key, cool fill, no dry glare"):return
	sky.apply(20.,1,1,1000.)
	var dusk:Vector3=sky.sky_mat.get_shader_parameter("sun_dir")
	if not check(dusk.x<-.8 and dusk.y>0. and dusk.y<.05 and sky.night<.45,"summer sunset"):return
	sky.apply(21.,1,1,1000.)
	if not check(sky.night>.45 and sky.night<1. and sky.sun.light_energy<gold_power,"summer twilight"):return
	var cool_fog=sky.environment.fog_light_color
	var afterglow:Color=sky.sky_mat.get_shader_parameter("sunset")
	if not check(afterglow.r>cool_fog.r and cool_fog.b>cool_fog.r and sky.environment.ambient_light_energy<gold_ambient,"cool blue hour and isolated afterglow"):return
	# Automatic mode should cross the horizon on the same curve; verify
	# it does not flash a brighter key or a rising sun during sunset.
	sky.clock=19.5
	sky.since_update=0.
	sky.apply(0.,1,1,1000.,true)
	for step in 90:
		var prior_altitude:float=sky.sky_mat.get_shader_parameter("sun_dir").y
		var prior_energy:float=sky.sun.light_energy
		if not check(sky.advance(.5,1,1,1000.),"automatic sunset refresh"):return
		var next_altitude:float=sky.sky_mat.get_shader_parameter("sun_dir").y
		if not check(next_altitude<prior_altitude and absf(sky.sun.light_energy-prior_energy)<.012,"automatic sunset continuity"):return
	if not check(is_equal_approx(sky.clock,21.),"automatic reaches twilight"):return
	sky.season=4
	sky.apply(20.,1,1,1000.)
	if not check(sky.night>.99,"winter night"):return
	for weather in 6:
		for quality in 4:
			sky.apply(16.,weather,quality,1000.)
			if not check(sky.environment.fog_depth_begin<sky.environment.fog_depth_end,"weather fog"):return
			if not check(quality>0 or not sky.sun.shadow_enabled,"economy shadow budget"):return
	sky.clock=23.99
	if not check(sky.advance(.6,0,2,1000.) and is_equal_approx(sky.clock,.01),"automatic clock"):return
	print("EW SKY TEST OK")
	quit()
