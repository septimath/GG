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
	if not check(g.p.distance_to(wall)<150. and g.p.distance_to(origin)>30.,"exit is near contact, not original launch point"):return
	if not check(Wreck.clear_ground(g,g.p) and g.lift>0. and g.vertical<0.,"clear spot and brief exit descent"):return
	if not check(aircraft.crash_fx.parts.size()==Wreck.PARTS and aircraft.crash_fx.visible and aircraft.crash_fx.burst.visible,"visible fixed pool and brief flash"):return
	var effect=aircraft.crash_fx
	for i in 640:
		effect.advance(.02)
		if i==180 and not check(not effect.burst.visible and effect.at_rest.count(1)>0,"flash cleared and debris landed"):return
		if i==480 and not check(effect.visible and effect.parts[0].material_override.get_shader_parameter("presence")<1.,"gradual debris dissolve"):return
	if not check(not effect.visible and not effect.playback and effect.get_child_count()==Wreck.PARTS+Wreck.SMOKE+1,"fixed-pool cleanup after 12.4 seconds"):return
	print("EW AIRCRAFT CRASH OK ",q," ",forward," ",wall)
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
