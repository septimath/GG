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

func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.ui.atlas.choose(0)
	g.ui.submit()
	if not check(await start(g),"initial load"): return
	var home=g.p
	var a=g.plane
	a.toggle(g)
	if not check(await start(g),"strip load"): return
	if not check(a.active and a.visible and g.p.distance_to(a.START)<.1,"course entry"): return
	for i in 510:
		a.step(g,.02,1.,0.,0.,0.)
		if not check(not a.impact,"takeoff obstruction "+str(g.p)): return
	if not check(not a.grounded and g.lift>60.,"takeoff"): return
	var inverted=false
	a.key(g,KEY_X)
	for i in 180:
		a.step(g,.02,1.,0.,1.,0.)
		if a.attitude.y.y<-.93: inverted=true
	if not check(inverted and a.attitude.y.y>.75 and not a.impact,"full roll"): return
	a.key(g,KEY_X)
	inverted=false
	for i in 290:
		a.step(g,.02,1.,1.,0.,0.)
		if a.attitude.y.y<-.93: inverted=true
	if not check(inverted and a.attitude.y.y>.75 and not a.impact,"loop"): return
	a.key(g,KEY_L)
	if not check(await start(g),"approach load"): return
	for i in 600:
		a.step(g,.02,0.,0.,0.,0.)
		if not check(not a.impact,"final approach "+str(g.p)): return
	if not check(a.grounded and a.speed<.01 and g.lift<.01,"touchdown"): return
	a.toggle(g)
	if not check(await start(g),"return load"): return
	if not check(not a.active and g.p.distance_to(home)<.1 and not g.driving and not g.flying,"mode restoration"): return
	print("EW PLANE TEST OK")
	quit()
