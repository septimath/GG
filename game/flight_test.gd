extends SceneTree
# Deterministic flight-mode check. Run with --headless --path game --script res://flight_test.gd.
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

func street(g,home):
	var a=g.plane
	if not a.active or not a.visible or g.p.distance_to(home)>120. or g.city.obstacle(g.p): return false
	for entry in g.city.loaded.values():
		for line in entry.roads:
			if line[4]<6.: continue
			var p=Vector2(line[0],line[1])
			var q=Vector2(line[2],line[3])
			if g.p.distance_to(Geometry2D.get_closest_point_to_segment(g.p,p,q))>.1: continue
			var dot=p.direction_to(q).dot(a.along)
			var way=g.traffic.direction_for(p,q,line[4])
			if absf(dot)>.999 and way*dot>=0.: return true
	return false

func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	var a=g.plane
	# Normal B at Kargopolskaya, then a deliberately unavailable road layer.
	g.enter(g.region.project(37.591702,55.863354))
	if not check(await start(g),"walking load"): return
	var home=g.p
	var camera=Vector2(g.yaw,g.pitch)
	g.change_view()
	press(KEY_B)
	if not check(street(g,home) and g.p.distance_to(home)<40.,"B on local street"): return
	if not check(a.reserves(g,g.p+a.along*12.,0,false) and not a.reserves(g,g.p+a.along*80.,0,false),"short traffic hold"): return
	var here=g.p
	press(KEY_R)
	if not check(await start(g) and g.p.distance_to(here)<.1,"local retry"): return
	press(KEY_B)
	if not check(await start(g) and not a.active and g.p==home and g.third and camera==Vector2(g.yaw,g.pitch),"walking view restored"): return
	var saved=g.city.loaded
	g.city.loaded={}
	press(KEY_B)
	g.city.loaded=saved
	if not check(not a.active and g.p==home and g.ui.note.text.contains("120 м"),"no remote fallback"): return
	g.show_map()
	a.quick_start(g)
	if not check(await start(g),"direct link"): return
	await process_frame
	home=g.ui.atlas.pin
	if not check(street(g,home) and g.p.distance_to(home)<40. and g.p.distance_to(here)>300.,"direct start on Khachaturyana"): return
	if not check(a.inside(g.region,Vector2(-897.2866,651.2219)) and not a.inside(g.region,Vector2(7000.,0.)),"flight boundary"): return
	here=g.p
	key(KEY_W,true)
	for i in 510:
		a.tick(g,.02)
		if not check(g.ready_ms>=0,"takeoff obstruction "+str(g.p)): return
	key(KEY_W,false)
	if not check(not a.grounded and g.lift>60. and not a.reserves(g,here,0,false),"takeoff"): return
	for k in [KEY_DOWN,KEY_UP,KEY_SPACE,KEY_SHIFT]:
		press(KEY_X)
		key(k,true)
		for i in 15: a.tick(g,.02)
		key(k,false)
		var sign_=1. if k in [KEY_DOWN,KEY_SPACE] else -1.
		if not check(-a.attitude.z.y*sign_>.1,"pitch input "+str(k)): return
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
	press(KEY_L)
	if not check(await start(g) and g.p.distance_to(here)<56.,"local approach load"): return
	for i in 600:
		a.step(g,.02,0.,0.,0.,0.)
		if not check(not a.impact,"final approach "+str(g.p)): return
	if not check(a.grounded and a.speed<.01 and g.lift<.01 and g.p.distance_to(here)<32.,"touchdown"): return
	press(KEY_B)
	if not check(await start(g),"return load"): return
	if not check(not a.active and g.p.distance_to(home)<.1 and not g.driving and not g.flying,"mode restoration"): return
	print("EW PLANE TEST OK")
	quit()
