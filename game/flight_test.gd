extends SceneTree
# Deterministic streamed-world regression:
# godot --headless --path game --script res://flight_test.gd
const Pads=preload("res://world/flight_pads.gd")

func _initialize():
	run.call_deferred()

func check(ok,msg):
	if not ok:
		printerr("EW PLANE FAILED ",msg)
		quit(1)
	return ok

func start(g):
	for i in 300:
		await process_frame
		if g.ready_ms>=0: return true
	return false

func key(k,down):
	var e=InputEventKey.new()
	e.pressed=down
	e.keycode=k
	e.physical_keycode=k
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func press(k):
	key(k,true)
	key(k,false)

func takeoff(g):
	var a=g.plane
	var took=-1.
	key(KEY_W,true)
	for i in 260:
		var pitch_before:float=-a.attitude.z.y
		a.tick(g,.02)
		if absf(-a.attitude.z.y-pitch_before)>.045:
			key(KEY_W,false)
			return -2.
		if a.impact or g.ready_ms<0: break
		if not a.grounded:
			took=(i+1)*.02
			break
	key(KEY_W,false)
	return took

func open_flight(g,a):
	var here:Vector2=g.p
	var lifted=takeoff(g)
	if not check(lifted>=3. and lifted<=5.,"open-flight actual takeoff W input"): return false
	key(KEY_W,true)
	for i in 350: a.tick(g,.02)
	key(KEY_W,false)
	if not check(a.active and not a.grounded and g.lift>65.,"open-flight departure"): return false
	press(KEY_X)
	key(KEY_W,true)
	key(KEY_SHIFT,true)
	var left_district=false
	var left_dem=false
	var travelled=0.
	for i in 2200:
		var before:Vector2=g.p
		a.tick(g,.05)
		var delta:float=g.p.distance_to(before)
		if delta>18. or not a.active or a.grounded or a.impact or g.ready_ms<0: break
		travelled+=delta
		if not g.region.contains(g.p): left_district=true
		if g.region.terrain_flat(g.p,g.p): left_dem=true
		if left_dem and travelled>13500.: break
	key(KEY_W,false)
	key(KEY_SHIFT,false)
	if not check(left_district and left_dem and travelled>13500. and a.active and not a.grounded and g.p.distance_to(here)>12000.,"unbroken flight across district and DEM edges: "+str([travelled,g.p])): return false
	# Force the ordinary city streamer to replace the distant tiles and prove
	# it has a visible, finite local terrain ring with no growing data cache.
	g.city.update_area(g.p,a.stream_lead())
	for i in 150:
		g.city.pump()
		if g.city.queue.is_empty(): break
	if not check(not g.city.failure and g.city.queue.is_empty() and g.city.loaded.size()>5 and g.city.loaded.size()<180,"bounded fallback terrain streaming"): return false
	var edge=Vector2(g.region.HALF.x,100.)
	if not check(absf(g.region.altitude(edge+Vector2(.2,0.))-g.region.altitude(edge-Vector2(.2,0.)))<.25,"smooth DEM join"): return false
	if not check(is_equal_approx(g.region.altitude(Vector2(50000.,-50000.)),g.region.FALLBACK_Y),"bounded fallback y"): return false
	print("EW OPEN FLIGHT OK: ",roundi(travelled)," m, ",g.city.loaded.size()," local terrain cells")
	var exit_at:Vector2=g.p
	var altitude:float=a.position.y
	press(KEY_E)
	if not check(not a.active and not g.flying and a.coasting and a.pilot_fall.active and g.p==exit_at and absf(g.region.altitude(g.p)+g.lift-altitude)<.01,"E preserves airborne position"): return false
	# Continue the open flight with the pilot and airframe independent.
	for i in 35:
		g.walk(.035)
		a.tick_empty(g,.035)
	if not check(a.pilot_fall.inflate>.9 and g.p.distance_to(exit_at)>5. and a.position.distance_to(g.region.point(g.p,g.lift))>5.,"outside district parachute"): return false
	a.pilot_fall.cancel()
	a.stop(g)
	return await start(g)

func each_site(g,a):
	for kind in [0,1,2]:
		var sites=Pads.all(g.region,Pads.ROOF if kind==2 else Pads.STRIP)
		if not check(sites.size()==10,"ten sites per type"): return false
		var local=0
		for site in sites:
			if site.local: local+=1
			g.p=site.p
			a.select(g,kind)
			a.toggle(g)
			var model_id="%d / %s"%[kind,site.name]
			if not check(await start(g) and a.active and g.p.distance_to(site.p)<.01 and a.launch_name==site.name,"site spawn: "+model_id): return false
			var lifted=-1.
			for i in 350:
				a.step(g,.02,1.,0.,0.,0.)
				if not a.grounded and lifted<0.: lifted=(i+1)*.02
				if not check(not a.impact,"clear departure: "+model_id): return false
			if not check(not a.grounded and g.lift>25.,"sustained climb: "+model_id): return false
			if kind!=2 and not check(lifted>=3. and lifted<=5.,"takeoff interval: "+model_id): return false
			a.reset(g,true)
			if not check(await start(g),"approach ready: "+model_id): return false
			for i in 600:
				a.step(g,.02,0.,0.,0.,0.)
				if not check(not a.impact,"clear approach: "+model_id): return false
			if not check(a.grounded and a.speed<.01 and absf(g.lift)<.01,"stable touchdown: "+model_id): return false
			if kind==2 and not check(absf(a.position.y-(site.asl+a.HUBS[2]))<.02,"coincident deck/skids: "+model_id): return false
			a.stop(g)
		if not check(local==5,"five per site type in Otradnoye"): return false
	return true

func verify_boost(g,a):
	# Exercise physical key input and a sustained high-altitude circuit, including
	# cell boundaries. Both flame nozzles use the same single geometry surface.
	g.p=Vector2(-350.,750.)
	g.yaw=0.
	g.lift=340.
	a.position=Vector3(g.p.x,a.get_floor(g,g.p)+g.lift,g.p.y)
	a.attitude=Basis.IDENTITY
	a.rates=Vector3.ZERO
	a.grounded=false
	a.assistance=0
	a.throttle=1.
	a.speed=70.
	g.city.update_area(g.p)
	while not g.city.near_ready(g.p) and not g.city.failure: g.city.pump()
	var top=0.
	var fast_ticks=0
	var traversed={}
	key(KEY_SHIFT,true)
	key(KEY_Q,true)
	for i in 690:
		g.city.update_area(g.p,a.stream_lead())
		g.city.pump()
		a.tick(g,.02)
		if not check(not a.grounded and g.lift>210. and not g.city.failure,"boost traversal: "+str(g.p)): return false
		var cell=Vector2i((g.p/256.).floor())
		if not check(g.city.loaded.has(cell),"streamed cell available at speed: "+str(cell)): return false
		traversed[cell]=true
		top=maxf(top,a.speed)
		if a.speed>284.5 and a.boost>.999: fast_ticks+=1
	if not check(fast_ticks>470 and traversed.size()>=8 and absf(a.attitude.z.y)<.08,"sustained boost and no Shift pitch: "+str([fast_ticks,traversed.size(),a.attitude.z.y])): return false
	var model=a.models[1]
	if not check(model.exhaust.visible and g.cam.fov>79.,"dual exhaust and wider view"): return false
	key(KEY_SHIFT,false)
	for i in 30:
		g.city.update_area(g.p,a.stream_lead())
		g.city.pump()
		a.tick(g,.02)
	key(KEY_Q,false)
	if not check(a.boost==0. and not model.exhaust.visible and a.speed<top,"release turns off both flames and decelerates"): return false
	print("EW JET BOOST OK ",roundi(top*3.6)," km/h, ",traversed.size()," streamed cells")
	return true

func verify_helicopter(g,a):
	# High above the test strip. Exercise the full input path, diagonal limit,
	# hover braking and independent lateral/yaw commands at several rates.
	for dt in [1./120.,1./60.,.05,.085]:
		g.p=a.launch
		a.grounded=false
		g.yaw=0.
		g.lift=230.
		a.position=Vector3(g.p.x,a.get_floor(g,g.p)+g.lift,g.p.y)
		a.attitude=Basis.IDENTITY
		a.speed=0.
		a.lateral_speed=0.
		key(KEY_UP,true)
		for i in ceili(4./dt): a.tick(g,dt)
		if not check(absf(a.speed*3.6-150.)<.01 and not a.impact and g.p.y<a.launch.y-85.,"150 km/h forward at dt "+str(dt)): return false
		key(KEY_C,true)
		var peak=0.
		for i in ceili(1.3/dt):
			a.tick(g,dt)
			peak=maxf(peak,a.travel_speed())
		if not check(peak*3.6<150.01 and a.lateral_speed>10. and absf(g.yaw)<.001,"diagonal speed cap and independent strafe"): return false
		key(KEY_C,false)
		key(KEY_UP,false)
		key(KEY_SPACE,true)
		for i in ceili(1.35/dt): a.tick(g,dt)
		key(KEY_SPACE,false)
		var here:Vector2=g.p
		var altitude:float=a.position.y
		key(KEY_A,true)
		for i in ceili(.65/dt): a.tick(g,dt)
		key(KEY_A,false)
		if not check(g.yaw>.86 and a.travel_speed()<.001 and g.p==here and absf(altitude-a.position.y)<.001,"stationary hover and yaw"): return false
		key(KEY_DOWN,true)
		for i in ceili(2./dt): a.tick(g,dt)
		key(KEY_DOWN,false)
		if not check(a.speed<0. and a.speed>=-18.01,"controlled reverse"): return false
		press(KEY_X)
		for i in ceili(1./dt): a.tick(g,dt)
		if not check(a.travel_speed()<.001 and a.yaw_rate==0. and not a.hover_brake,"X returns to hover"): return false
	print("EW HELI CONTROL OK 150 km/h, 4 frame rates")
	return true

func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	var a=g.plane
	g.enter(g.region.project(37.591702,55.863354))
	if not check(await start(g),"walking load"): return
	var home=g.p
	g.change_view()
	var strip=Pads.nearest(g.region,home,0)
	var roof=Pads.nearest(g.region,home,1)
	if not check(not strip.is_empty() and not roof.is_empty(),"typed pad lookup"): return
	press(KEY_B)
	if not check(g.ui.transport_picker.visible and g.ui.transport_picker.kind=="air" and g.p==home and not a.active,"B opens picker without teleport"): return
	press(KEY_3)
	if not check(g.ui.transport_picker.selection==2 and a.selected==0 and g.p==home,"aircraft preview does not commit selection"): return
	press(KEY_ESCAPE)
	if not check(not g.ui.transport_picker.visible and not a.active and g.p==home,"Escape cancels aircraft picker"): return
	press(KEY_E)
	if not check(g.ui.transport_picker.kind=="choose","E offers both vehicle types"): return
	press(KEY_2)
	press(KEY_E)
	if not check(g.ui.transport_picker.kind=="air","E selects aircraft"): return
	press(KEY_E)
	if not check(await start(g) and a.active and a.visible and g.p.distance_to(strip.p)<.01 and a.launch_name==strip.name,"confirmed B uses nearest fixed-wing strip"): return
	a.camera(g)
	var before_touch_camera:Transform3D=g.cam.transform
	var before_touch_attitude:Basis=a.attitude
	var before_touch_position:Vector2=g.p
	a.look_touch(Vector2(88,21))
	a.camera(g)
	if not check(g.cam.transform!=before_touch_camera and a.attitude==before_touch_attitude and g.p==before_touch_position,"aircraft swipe only changes camera"): return
	a.touch_look=Vector2.ZERO
	a.camera(g)
	var windscreen:=a.visuals[0].get_node("Windscreen") as MeshInstance3D
	if not check(windscreen.mesh.surface_get_material(0)==g.city.biplane_glass and windscreen.mesh.surface_get_array_len(0)==16,"four windscreen quads alone use the cutout shader"): return
	if not check(not g.city.mat.shader.code.contains("discard;") and g.city.biplane_glass.shader.code.contains("discard;"),"opaque city does not share the aircraft cutout"): return
	if not check(not a.reserves(g,g.p,0,false) and absf(a.position.y-(strip.asl+a.HUBS[0]))<.02,"no traffic hold, correct surface"): return
	press(KEY_R)
	if not check(await start(g) and g.p.distance_to(strip.p)<.01,"retry at same strip"): return
	for kind in [0,1]:
		a.select(g,kind)
		if not check(await start(g) and a.selected==kind and g.p.distance_to(strip.p)<.01,"aircraft selection at strip "+str(kind)): return
		var seconds=takeoff(g)
		print("EW TAKEOFF ",kind," ",seconds," seconds")
		if not check(seconds>=3. and seconds<=5.,"arcade takeoff within 3 to 5 seconds: "+str([kind,seconds])): return
		for i in 510:
			a.step(g,.02,1.,0.,0.,0.)
			if not check(not a.impact,"takeoff climb clear: "+str([kind,g.p,g.lift])): return
		if not check(not a.grounded and g.lift>55.,"stable climb"): return
		if kind==0:
			for keycode in [KEY_LEFT,KEY_RIGHT]:
				press(KEY_X)
				if keycode==KEY_RIGHT:
					press(KEY_F2)
					key(keycode,true)
					press(KEY_F2)
					for i in 6: a.tick(g,.02)
					key(keycode,false)
					if not check(not g.ui.pause_menu.visible and absf(a.attitude.x.y)<.015,
						"key held through Settings return does not cause accidental roll"): return
				key(keycode,true)
				for i in 15: a.tick(g,.02)
				key(keycode,false)
				var sign_:=1. if keycode==KEY_LEFT else -1.
				if not check(not a.grounded and a.attitude.x.y*sign_>.16,
					"airborne arrow roll "+str([keycode,a.attitude.x.y])): return
		for k in ([KEY_DOWN,KEY_UP,KEY_SPACE,KEY_SHIFT] if kind==0 else [KEY_DOWN,KEY_UP,KEY_SPACE]):
			press(KEY_X)
			key(k,true)
			for i in 15: a.tick(g,.02)
			key(k,false)
			var sign_=1. if k in [KEY_DOWN,KEY_SPACE] else -1.
			if not check(-a.attitude.z.y*sign_>.1,"pitch input "+str([kind,k])): return
		if kind==0:
			var inverted=false
			press(KEY_X)
			for i in 180:
				a.step(g,.02,1.,0.,1.,0.)
				if a.attitude.y.y<-.93: inverted=true
			if not check(inverted and a.attitude.y.y>.75 and not a.impact,"full roll"): return
			press(KEY_X)
			inverted=false
			for i in 290:
				a.step(g,.02,1.,1.,0.,0.)
				if a.attitude.y.y<-.93: inverted=true
			if not check(inverted and a.attitude.y.y>.75 and not a.impact,"loop"): return
		# Use a repeatable position independently of the aerobatics case.
		a.reset(g)
		if not check(await start(g),"road landing takeoff load"): return
		for i in 460:
			a.step(g,.02,1.,0.,0.,0.)
			if not check(not a.impact,"road landing initial climb"): return
		var from:Vector2=g.p
		var asl:float=a.position.y
		var wait_ms:int=g.ready_ms
		var saved=g.city.loaded
		g.city.loaded={}
		press(KEY_L)
		g.city.loaded=saved
		if not check(a.road_phase==0 and g.p==from and not a.impact,"no unsafe road fallback"): return
		press(KEY_L)
		if not check(a.road_phase==1 and g.p==from and a.position.y==asl and g.ready_ms==wait_ms,"L does not teleport or reload"): return
		a.step(g,.02,1.,0.,0.,0.)
		if not check(a.road_phase==0 and g.p.distance_to(from)<4. and not a.grounded,"W cancels in place"): return
		press(KEY_L)
		if not check(a.road_phase==1,"restart road approach"): return
		var road:Vector2=a.road_landing.p
		var elapsed=0.
		for i in 3000:
			var before:Vector2=g.p
			a.step(g,.02,0.,0.,0.,0.)
			elapsed+=.02
			if not check(not a.impact and before.distance_to(g.p)<6.,"continuous road approach "+str([kind,g.p,g.lift])): return
			if a.grounded and a.speed<.01: break
		if not check(a.grounded and a.speed<.01 and g.lift<.01 and a.road_phase==3 and g.p.distance_to(road)<31. and g.p.distance_to(a.launch)>40.,"road touchdown away from original pad"): return
		var baseline:float=[30.52,26.66][kind]
		print("EW ROAD TIME ",kind," ",snappedf(elapsed,.01)," seconds")
		if not check(absf(elapsed*3.-baseline)<1.5,"road assistance timing including rollout"): return
	a.select(g,2)
	if not check(await start(g) and a.selected==2 and g.p.distance_to(roof.p)<.01 and a.launch_name==roof.name,"nearest rooftop from original walking origin"): return
	if not check(absf(a.position.y-(roof.asl+a.HUBS[2]))<.02 and g.lift<.01,"roof is absolute surface, not terrain + roof"): return
	for i in 150:
		a.step(g,.02,1.,0.,0.,0.)
		if not check(not a.impact,"vertical ascent clearance"): return
	if not check(not a.grounded and g.p.distance_to(roof.p)<.01 and g.lift>15.,"vertical liftoff"): return
	if not verify_helicopter(g,a): return
	a.reset(g)
	if not check(await start(g),"return to rooftop after controls test"): return
	for i in 150: a.step(g,.02,1.,0.,0.,0.)
	for i in 160:
		a.step(g,.02,0.,-1.,.3,0.)
	if not check(not a.impact and g.p.distance_to(roof.p)>20.,"helicopter steers and flies forward"): return
	press(KEY_L)
	if not check(await start(g) and g.p.distance_to(roof.p)<.01 and g.lift>8.,"rooftop approach"): return
	for i in 400:
		a.step(g,.02,0.,0.,0.,0.)
		if not check(not a.impact,"rooftop descent"): return
	if not check(a.grounded and g.lift<.01 and absf(a.position.y-(roof.asl+a.HUBS[2]))<.02,"rooftop touchdown"): return
	press(KEY_E)
	if not check(not a.active and a.parked and a.can_board(g) and g.p.distance_to(roof.p)<3. and g.third,"exit beside helicopter on roof"): return
	await process_frame
	if not check(absf(g.region.altitude(g.p)+g.lift-roof.asl)<.02,"walk stays on landing deck"): return
	press(KEY_E)
	if not check(a.active and not a.parked and g.p==roof.p,"re-board parked helicopter in place"): return
	press(KEY_E)
	g.show_map()
	a.quick_start(g,1)
	if not check(await start(g) and a.active and a.selected==1,"jet deep link"): return
	if not verify_boost(g,a): return
	a.reset(g)
	if not check(await start(g),"open-flight reset load"): return
	if not await open_flight(g,a): return
	if not check(g.cam.fov==a.BASE_FOV,"camera restored after boost"): return
	if not check(await start(g),"deep-link exit load"): return
	if not await each_site(g,a): return
	print("EW PLANE TEST OK (30 takeoffs and landings at all 20 sites)")
	quit()
