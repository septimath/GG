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
	var status_day:Color=ui.status.get_theme_color("font_color")
	var shade_day:float=ui.status_veil.self_modulate.a
	if not check(ui.glass_night<.01 and status_day.get_luminance()>.87 and ui.status.get_theme_constant("outline_size")==0 and ui.status.get_theme_constant("shadow_outline_size")==0,"solid light HUD with no glyph border during the day"): return
	if not check(ui.status_veil.material==null and ui.status_veil.show_behind_parent and ui.status_veil.mouse_filter==Control.MOUSE_FILTER_IGNORE,"lightweight non-interactive status contrast"): return
	if not check(not ui.stats.visible and not ui.stats_veil.is_visible_in_tree(),"no diagnostics by default"): return
	game.command(KEY_F3)
	if not check(ui.stats_veil.is_visible_in_tree() and ui.stats_veil.mouse_filter==Control.MOUSE_FILTER_IGNORE and ui.stats.get_theme_constant("outline_size")==0 and ui.stats.get_theme_constant("shadow_outline_size")==0,"F3 uses a soft fade, not stroked letters"): return
	game.command(KEY_F3)
	if not check(not ui.stats_veil.is_visible_in_tree(),"closing F3 removes its fade"): return
	game.ui.settings.hour=0
	game.configure("hour")
	ui.animate_glass(.3)
	if not check(game.sky.night>.9 and ui.glass_night>.2 and ui.glass_night<.65,"dusk transitions gradually"): return
	ui.animate_glass(.3)
	if not check(ui.glass_night>.65 and ui.glass_night<1.,"intermediate night fade"): return
	ui.animate_glass(1.)
	var status_night:Color=ui.status.get_theme_color("font_color")
	if not check(status_night.get_luminance()>.58 and status_night.get_luminance()<status_day.get_luminance() and ui.status_veil.self_modulate.a<shade_day and stroke.get_shader_parameter("night")>.9,"HUD dims and surface follows sky"): return
	if not check(ui.flight_meter.night_mix>.9 and ui.flight_meter.face.material==null,"vector dashboard follows night without a shader"): return
	var panel:StyleBoxFlat=ui.hour_picker.get_popup().get_theme_stylebox("panel")
	if not check(panel.bg_color.get_luminance()<.15,"native dropdown follows the palette"): return
	game.ui.settings.hour=16
	game.configure("hour")
	ui.animate_glass(1.)
	if not check(ui.glass_night<.01 and ui.flight_meter.night_mix<.01,"return to day"): return
	ui.status.text=" СВАО   /   Реактивный самолёт    ·    040° "
	var font:Font=ui.status.get_theme_font("font")
	var title_width:=font.get_string_size(ui.status.text,HORIZONTAL_ALIGNMENT_LEFT,-1,ui.status.get_theme_font_size("font_size")).x
	for w in [390,479,480,519,520]:
		root.size=Vector2i(w,600)
		await process_frame
		if not check(ui.status.size.x>=title_width and ui.status.get_rect().end.x<=w-16,"heading fits narrow desktop at %d px"%w): return
	ui.touch_control.enabled=true
	for size in [Vector2i(390,844),Vector2i(844,390)]:
		root.size=size
		await process_frame
		if not check(not ui.status.get_rect().intersects(ui.touch_control.toolbar),"touch status stays clear of controls"): return
		if size.x==390 and not check(ui.status.size.x>=title_width,"portrait uses the second row for the entire heading"): return
	print("EW GLASS OK")
	quit()
