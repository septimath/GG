extends SceneTree
const Pads=preload("res://world/flight_pads.gd")
const Surface=preload("res://world/walk_surface.gd")
var failures:=0

func _initialize(): run.call_deferred()

func check(ok,label):
	if ok: return
	failures+=1
	push_error(label)

func ready_at(g,p:Vector2,k:int,y:float,speed:float,up:float):
	var a=g.plane
	a.stop(g)
	g.enter(p)
	while g.city.queue.size(): g.city.pump()
	g.ready_ms=1
	g.yaw=0.
	a.selected=k
	a.find_launch(g,p)
	a.board(g,false)
	a.speed=speed
	a.vertical_speed=up
	a.lateral_speed=0.
	a.grounded=false
	a.position=Vector3(p.x,y,p.y)
	a.attitude=Basis.IDENTITY
	a.basis=a.attitude
	g.p=p
	g.lift=y-g.region.altitude(p)-a.HUBS[k]
	g.camera()
	g.traffic.clear()

func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	var a=g.plane
	var pilot=a.pilot_fall
	var near:=Vector2(-1136.656,550.085)
	var roof=Pads.get_pad(g.region,12)
	var orig:Vector2=roof.p
	ready_at(g,orig,2,roof.asl+34.,0.,-.25)
	var before:Vector3=a.position
	g.command(KEY_E)
	check(pilot.active and pilot.jump and a.coasting and a.visible and not a.active and not a.parked,"independent aircraft")
	check(g.p==orig and pilot.world_y==before.y and a.blast_id==0,"exit in place")
	g.ui.touch_control.axes[0]=Vector2.DOWN
	var prev:=before.y
	var t:=0.
	var canopy_seen:=false
	while (pilot.active or a.coasting) and t<18.:
		a.tick_empty(g,.04)
		if pilot.active:
			g.walk(.04)
			g.pose(orig,.04)
			g.camera()
			check(pilot.world_y<=prev+.003 and prev-pilot.world_y<.43,"no vertical snap")
			prev=pilot.world_y
			if pilot.wing.visible and pilot.inflate>.95: canopy_seen=true
		t+=.04
	check(not pilot.active and canopy_seen and not pilot.wing.visible,"full deployment & stow")
	check(g.p.distance_to(orig)<.01 and absf(g.lift+g.region.altitude(g.p)-roof.asl)<.035 and Surface.grounded(g),"braked landing on a real roof")
	check(not a.visible and a.blast_id==1 and a.crash_fx.visible and not a.coasting,"empty impact independent from pilot")
	g.ui.touch_control.axes[0]=Vector2.ZERO
	g.command(KEY_SPACE)
	check(g.vertical>4.,"walking after canopy")
	a.crash_fx.advance(13.)
	for k in [0,1]:
		var v:=33. if k==0 else 115.
		var dt:=1./60. if k==0 else .082
		ready_at(g,near,k,g.region.altitude(near)+116.,v,1.9)
		before=a.position
		var events:int=a.blast_id
		g.command(KEY_E)
		check(g.p==near and absf(g.lift-116.)<.01 and pilot.initial_velocity==Vector3(0.,1.9,-v),"inherit velocity")
		g._process(dt)
		check(g.p.y<near.y-v*dt*.7 and a.position.z<near.y-v*dt*.7,"carry momentum")
		check(a.visible and not a.cabin.pilots[k].visible and not a.crash_fx.visible,"no early blast")
		var held:Vector3=g.region.point(g.p,g.lift)
		var empty:Vector3=a.position
		g.command(KEY_M)
		g._process(.07)
		check(not g.active and held==g.region.point(g.p,g.lift) and a.position==empty,"map freezes both")
		g.resume_from_map()
		g.command(KEY_E)
		check(pilot.active and not g.ui.transport_picker.visible,"no transport mid-jump")
		t=0.
		var previous:Vector2=g.p
		var at_open:Vector2=near
		while pilot.active and t<36.:
			if t>=1.4 and t<2.2: g.ui.touch_control.axes[0]=Vector2(.8,-.6)
			elif t>2.2: g.ui.touch_control.axes[0]=Vector2(0.,-.75)
			pilot.step(g,dt)
			if t<1.4: at_open=g.p
			a.tick_empty(g,dt)
			check(g.p.distance_to(previous)<dt*v*1.05,"continuous horizontal motion")
			if t>2.25 and t<2.42: check(pilot.inflate>.99 and g.yaw<-.63 and pilot.drift.x>1.,"steer under canopy")
			previous=g.p
			t+=dt
		check(not pilot.active and Surface.grounded(g) and g.p.x>at_open.x+12.,"steered landing")
		check(a.blast_id==events+1 and not a.coasting and not a.visible,"one crash")
		print("EW GLIDE ",k," duration ",t," pilot ",g.p," airframe ",a.position)
		a.crash_fx.advance(13.)
		g.ui.touch_control.axes[0]=Vector2.ZERO
	# Too low to inflate. A slow, shallow empty touchdown remains boardable.
	var field=Pads.get_pad(g.region,0)
	ready_at(g,field.p,0,field.asl+1.45,2.,-.18)
	var count:int=a.blast_id
	g.command(KEY_E)
	check(not pilot.opening and pilot.jump and not pilot.wing.visible,"low exit no fabric")
	for i in 80:
		pilot.step(g,.02)
		a.tick_empty(g,.02)
	check(not pilot.active and a.blast_id==count and a.parked and a.can_board(g),"soft empty landing")
	g.command(KEY_E)
	check(a.active and not a.coasting and not a.parked,"board after touchdown")
	g.command(KEY_E)
	check(a.parked and not pilot.active and a.can_board(g),"ordinary exit at ground")
	print("EW PARACHUTE TEST failures=",failures)
	g.queue_free()
	await process_frame
	quit(int(failures>0))
