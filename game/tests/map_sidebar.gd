extends SceneTree

func _initialize()->void:
	run.call_deferred()

func check(ok:bool,what:String)->bool:
	if ok: return true
	printerr("EW MAP SIDEBAR FAILED ",what)
	quit(1)
	return false

func run()->void:
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var ui=game.ui
	game.set_process(false)
	game.set_physics_process(false)
	ui.open_singleplayer()
	if not check(ui.spawn.visible and not ui.resume_button.visible and not ui.map_travel.visible,"initial mode exposes a single start action"): return
	var pin:Vector2=game.region.project(37.6021308,55.86409499)
	ui.atlas.choose(6)
	var geo:Vector2=game.region.geo(pin)
	if not check(ui.atlas.pin.distance_to(pin)<.01 and ui.lat.text==("%.6f"%geo.y) and ui.lon.text==("%.6f"%geo.x),"destination keeps exact pin and six decimal coordinates"): return
	ui.lat.text="invalid"
	ui.spawn.pressed.emit()
	if not check(not game.active and "Проверьте" in ui.info.text,"invalid coordinate does not start a walk"): return
	ui.atlas.choose(6)
	ui.start_mall("#foodcourt")
	if not check(game.active and game.mall.requested=="#foodcourt" and game.p.distance_to(pin)<.5,"FORT shortcut keeps original route and coordinates"): return
	var position:Vector2=game.p
	game.show_map()
	if not check(game.map_paused and ui.resume_button.visible and ui.map_travel.visible and not ui.spawn.visible,"resume and deliberate travel are distinct"): return
	ui.atlas.choose(7)
	var press:=InputEventKey.new()
	press.physical_keycode=KEY_M
	press.pressed=true
	game._input(press)
	if not check(game.active and game.p==position,"M resumes the previous position even after selecting a different spot"): return
	game.show_map()
	game.online.connected=true
	ui.mode_switch.pressed.emit()
	if not check(ui.map_screen.visible and ui.map_leave_notice.visible and game.online.connected,"online mode switch waits for confirmation"): return
	ui.map_leave_cancel.pressed.emit()
	if not check(not ui.map_leave_notice.visible and game.online.connected,"cancel does not disconnect"): return
	ui.mode_switch.pressed.emit()
	ui.confirm_map_leave()
	if not check(not game.online.connected and ui.session_menu.visible and not ui.map_screen.visible,"confirmed exit closes server and returns to mode picker"): return
	print("EW MAP SIDEBAR OK")
	quit()
