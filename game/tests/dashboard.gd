extends SceneTree

func _initialize():
	run.call_deferred()

func require(ok:bool,problem:String)->bool:
	if ok: return true
	printerr("EW DASHBOARD FAILED ",problem)
	quit(1)
	return false

func run():
	var game:=preload("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	var dial=game.ui.flight_meter
	var viewport_sizes:=[Vector2(1366,768),Vector2(1920,1080),Vector2(390,844),Vector2(844,390),Vector2(320,568)]
	for i in viewport_sizes.size():
		var size:Vector2=viewport_sizes[i]
		dial.fit(size.x,size.y,i>=2)
		var shown:Vector2=dial.size*dial.scale
		var box:=Rect2(dial.position,shown)
		if not require(is_equal_approx(box.get_center().x,size.x*.5) and box.end.y<=size.y,"bounds and horizontal centre %s"%str(size)): return
		if i<2 and not require(is_equal_approx(box.end.y,size.y) and is_equal_approx(box.size.x,228.),"flush desktop %s"%str(size)): return
		if i>=2 and not require(box.end.y>=size.y-8. and box.size.x<223.,"touch position %s"%str(size)): return
	if not require(dial.get_child_count()==2 and dial.face.material==null and dial.readout.material==null,"two vector items without backdrop materials"): return
	game.enter(Vector2(-1220.,965.))
	await process_frame
	if not require(not dial.is_visible_in_tree(),"walking has no dashboard"): return
	game.driving=true
	game.drivetrain.velocity=Vector2(0.,20.)
	game._process(0.)
	if not require(dial.is_visible_in_tree() and dial.kmh==72 and dial.limit==150 and dial.altitude==-1,"car velocity and rolling scale"): return
	game.driving=false
	game.plane.active=true
	for type in range(3):
		game.plane.selected=type
		game.plane.speed=[62.,285.,150./3.6][type]
		game.lift=154.
		game._process(0.)
		if not require(dial.is_visible_in_tree() and dial.kmh==[223,1026,150][type] and dial.altitude==154 and dial.limit==[240,1200,160][type],"aircraft type %d, speed and support clearance"%type): return
	game.show_map()
	if not require(not dial.is_visible_in_tree(),"map masks dashboard"): return
	dial.apply_light(1.)
	if not require(dial.night_mix==1.,"night palette"): return
	game.resume_from_map()
	game.plane.active=false
	game._process(0.)
	if not require(not dial.is_visible_in_tree(),"leaving vehicle hides dashboard"): return
	print("EW DASHBOARD OK")
	quit()
