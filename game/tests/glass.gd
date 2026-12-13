extends SceneTree

func _initialize():
	run.call_deferred()

func check(ok:bool,reason:String)->bool:
	if ok: return true
	printerr("EW GLASS TEST FAILED ",reason)
	quit(1)
	return false

func run():
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var ui=game.ui
	var stroke:ShaderMaterial=ui.glass_materials.back()
	ui.session_menu.hide()
	ui.hud.show()
	game.set_process(false)
	game.set_physics_process(false)
	if not check(ui.glass_night<.01 and ui.status.get_theme_color("font_color").get_luminance()<.13,"day palette"): return
	game.ui.settings.hour=0
	game.configure("hour")
	ui.animate_glass(.3)
	if not check(game.sky.night>.9 and ui.glass_night>.2 and ui.glass_night<.65,"dusk transitions gradually"): return
	ui.animate_glass(.3)
	if not check(ui.glass_night>.65 and ui.glass_night<1.,"intermediate night fade"): return
	ui.animate_glass(1.)
	if not check(ui.status.get_theme_color("font_color").get_luminance()>.8 and stroke.get_shader_parameter("night")>.9,"HUD and surface follow sky"): return
	if not check(ui.flight_meter.ink.get_luminance()>.8 and ui.flight_meter.glass_parts[0].material.get_shader_parameter("night")>.9,"flight dial and values use the same palette"): return
	var panel:StyleBoxFlat=ui.hour_picker.get_popup().get_theme_stylebox("panel")
	if not check(panel.bg_color.get_luminance()<.15,"native dropdown follows the palette"): return
	game.ui.settings.hour=16
	game.configure("hour")
	ui.animate_glass(1.)
	if not check(ui.glass_night<.01 and ui.flight_meter.ink.get_luminance()<.13,"return to day"): return
	print("EW GLASS OK")
	quit()
