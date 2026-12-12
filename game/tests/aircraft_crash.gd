extends SceneTree
const Wreck=preload("res://world/aircraft_wreck.gd")

func _initialize():
	run.call_deferred()

func check(ok:bool,why:String)->bool:
	if not ok:
		printerr("EW AIRCRAFT CRASH FAILED ",why)
		quit(1)
	return ok

func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	var aircraft=g.plane
	g.enter(g.region.project(37.591702,55.863354))
	for _i in 300:
		await process_frame
		if g.ready_ms>=0: break
	if not check(g.ready_ms>=0,"walk start"):return
	aircraft.selected=1
	aircraft.toggle(g)
	for _i in 300:
		await process_frame
		if g.ready_ms>=0: break
	if not check(aircraft.active and g.ready_ms>=0,"aircraft ready"):return
	g.city.update_area(g.p)
	while g.city.queue.size(): g.city.pump()
	g.set_process(false)
	var origin:Vector2=g.p
	var runup=find_approach(g,origin)
	if not check(not runup.is_empty(),"verified building edge and parkable airspace"):return
	var q:Vector2=runup[0]
	var forward:Vector2=runup[1]
	var wall:Vector2=runup[2]
	g.p=q
	g.yaw=atan2(-forward.x,-forward.y)
	g.lift=3.5
	aircraft.position=g.region.point(q,g.lift+aircraft.HUBS[1])
	aircraft.attitude=Basis(Vector3.UP,g.yaw)
	aircraft.chase=aircraft.attitude
	aircraft.grounded=false
	aircraft.assistance=0
	aircraft.throttle=.6
	aircraft.speed=32.
	for _i in 120:
		if not aircraft.active: break
		aircraft.tick(g,.02)
	if not check(not aircraft.active and aircraft.crash_fx!=null,"mapped footprint collision, not launch reset"):return
	if not check(g.p.distance_to(wall)<12. and g.p.distance_to(origin)>30.,"exit starts at impact, not original launch point"):return
	if not check(aircraft.pilot_fall.active and g.lift>0. and g.vertical<0. and g.third,"immediate airborne ejection"):return
	var effect=aircraft.crash_fx
	if not check(effect.parts.size()==Wreck.PARTS and effect.visible and effect.burst.visible and effect.flare.visible,"visible pooled twin flame and larger debris"):return
	var fell:=false
	for i in 640:
		var before:Vector2=g.p
		g.walk(.02)
		effect.advance(.02)
		if not check(before.distance_to(g.p)<.37,"no horizontal snap during release"):return
		if not aircraft.pilot_fall.active:
			fell=true
		if i==200 and not check(not effect.burst.visible and effect.at_rest.count(1)>0,"flash cleared and debris landed"):return
		if i==480 and not check(effect.visible and effect.parts[0].material_override.get_shader_parameter("presence")<1.,"gradual debris dissolve"):return
	if not check(fell and Wreck.clear_ground(g,g.p) and g.lift==0. and not g.third,"player landed clear and walking view restored"):return
	if not check(not effect.visible and not effect.playback and effect.get_child_count()==Wreck.PARTS+Wreck.SMOKE+2,"fixed-pool cleanup after 12.4 seconds"):return
	# The same public hook is used when an online peer touches this
	# aircraft high above the ground. Peer coordinates do not move the pilot.
	var outside:Vector2=g.p
	aircraft.toggle(g)
	if not check(aircraft.active,"aircraft after safe recovery"):return
	g.p=outside
	g.yaw=PI*.5
	g.lift=320.
	aircraft.position=g.region.point(outside,g.lift)
	aircraft.attitude=Basis(Vector3.UP,g.yaw)
	aircraft.grounded=false
	aircraft.speed=160.
	var old_y:float=aircraft.position.y
	if not check(aircraft.crash_in_air(g,aircraft.position+Vector3(2,0,1)),"online entrypoint accepted"):return
	if not check(g.p==outside and absf(g.region.altitude(g.p)+g.lift-old_y)<.001 and g.vertical<0. and not aircraft.active,"320 m remains real starting height"):return
	if not check(not aircraft.crash_in_air(g),"duplicate crash ignored"):return
	var first_debris:Vector3=effect.parts[0].position
	var old=old_y
	var steps:=0
	while aircraft.pilot_fall.active and steps<800:
		var before:Vector2=g.p
		g.walk(.02)
		effect.advance(.02)
		var y:float=g.region.altitude(g.p)+g.lift
		if not check(y<=old+.03 and old-y<1.30 and before.distance_to(g.p)<.37,"continuous high fall: "+str([steps,old,y])):return
		old=y
		steps+=1
		if steps==100 and not check(effect.parts[0].position.distance_to(first_debris)>7. and effect.parts[0].position.y<first_debris.y-5.,"large debris spreads and falls"):return
	if not check(not aircraft.pilot_fall.active and g.lift==0. and steps>200 and Wreck.clear_ground(g,g.p),"high fall safely recovers on terrain"):return
	print("EW AIRCRAFT CRASH OK low wall and high fall formerly 320 m, ",steps,"x20ms")
	quit()

func find_approach(g,origin:Vector2)->Array:
	for key in g.city.loaded:
		var entry=g.city.loaded[key]
		if entry.far: continue
		for wall in entry.walls:
			if wall[3]<14.: continue
			var ring=wall[0][0]
			for i in ring.size():
				var a:Vector2=ring[i]
				var b:Vector2=ring[(i+1)%ring.size()]
				if a.distance_to(b)<8.: continue
				var center=(a+b)*.5
				if center.distance_to(origin)>215. or center.distance_to(origin)<58.: continue
				for sign_ in [1.,-1.]:
					var forward:Vector2=a.direction_to(b).orthogonal()*sign_
					var hit:Vector2=center+forward*2.
					var outside:Vector2=center-forward*15.
					if not g.city.obstacle(hit,false) or not Wreck.clear_ground(g,outside): continue
					var lo:float=g.region.altitude(outside)
					if absf(g.region.altitude(hit)-lo)>2.2: continue
					if g.city.obstacle(center-forward*8.,false) or g.city.obstacle(center-forward*3.,false): continue
					return [outside,forward,hit]
	return []
