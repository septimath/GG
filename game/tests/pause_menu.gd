extends SceneTree

func _initialize():
	run.call_deferred()

func check(value:bool,what:String)->bool:
	if value: return true
	printerr("EW PAUSE FAILED ",what)
	quit(1)
	return false

func run():
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var ui=game.ui
	var menu=ui.pause_menu
	ui.session_menu.hide()
	game.enter(Vector2(-1100.,850.))
	game.ready_ms=0
	game.set_process(false)
	game.command(KEY_ESCAPE)
	if not check(menu.visible and menu.page=="main" and not ui.options.visible and not ui.panel.visible,"first Escape opens menu, no floating Settings"): return
	menu.rows.settings.pressed.emit()
	if not check(menu.page=="settings" and ui.options.visible,"settings nested on left"): return
	game.command(KEY_ESCAPE)
	if not check(menu.page=="main" and not ui.options.visible,"Escape goes back from settings"): return
	menu.rows.map.pressed.emit()
	if not check(game.map_paused and not menu.visible,"map remains separate from pause"): return
	var press:=InputEventKey.new()
	press.physical_keycode=KEY_ESCAPE
	press.pressed=true
	game._input(press)
	if not check(game.active and not game.map_paused and not menu.visible,"Escape closes map without respawn"): return
	ui.touch_control.enabled=true
	game.menu(true)
	if not check(not ui.touch_control.available(),"touch gameplay blocked under pause"): return
	game.online.connected=true
	ui.set_public_world({"public":true,"admin":false,"name":"Отрадное №1","settings":{"snow":2,"weather":3,"traffic":0,"cars":true}})
	ui.set_roster([{"name":"Лев","local":true,"admin":true,"distance":0.}])
	menu.show_page("players")
	if not check(menu.players_panel.get_child_count()==6,"roster row is shown only in players view"): return
	menu.show_page("world")
	if not check(menu.world_fields.weather.disabled and menu.world_fields.weather.selected==3 and ui.choices.weather.disabled,"guest sees server data read-only"): return
	var changed:=[]
	ui.server_world_requested.connect(func(key,value):changed.append([key,value]))
	ui.set_public_world({"public":true,"admin":true,"name":"Отрадное №1","settings":{"snow":2,"weather":3,"traffic":0,"cars":true}})
	if not check(not menu.world_fields.cars.disabled and menu.world_fields.snow.selected==2,"admin can use available settings"): return
	menu.world_fields.cars.item_selected.emit(0)
	if not check(changed==[["cars",false]] and menu.world_fields.cars.selected==1,"policy is a bool; wait for acknowledgment"): return
	ui.set_public_world({})
	if not check(menu.page=="main" and not ui.choices.weather.disabled,"disconnect returns to safe screen and restores local settings"): return
	game.menu(false)
	if not check(not menu.visible and ui.touch_control.available(),"normal mobile controls return"): return
	print("EW PAUSE MENU OK")
	quit()
