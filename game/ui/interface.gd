extends CanvasLayer
const DRAW_METERS=[320,490,700,1000,2000,4000,8000]
const WORLD_KEYS=["light","hour","weather","season","snow","traffic","people","cars","aircraft"]
const Atlas=preload("res://ui/atlas.gd")
const PauseStyle=preload("res://ui/pause_style.gd")
const HudVeil=preload("res://ui/hud_veil.gd")
const Glass=preload("res://ui/glass.gd")
const BG=Color.WHITE
const CARD=Color("ffffff70")
const MINT=Glass.ACCENT
const MUTED=Glass.MUTED
const PAPER=Glass.INK
var semibold:=FontVariation.new()
var groups:Array[VBoxContainer]=[]
var tabs:Array[Button]=[]
signal online_host_requested(nick: String)
signal online_join_requested(nick: String, code: String)
signal online_leave_requested()
signal public_online_requested(nick:String,id:String)
signal public_directory_requested(active:bool)
signal server_world_requested(key:String,value:Variant)
var session_menu=preload("res://ui/session_menu.gd").new()
var mode_switch:Button
var resume_button:Button
var roster:Label
var online_code=""
var public_world:Dictionary={}
var choices:Dictionary={}
var choice_names:Dictionary={}
var local_weather_heading:Label
var pause_menu=preload("res://ui/pause_menu.gd").new()
var settings_back:Button
var settings_shell:=VBoxContainer.new()
var settings_title:Label
var settings_scroll:VBoxContainer
var online_players:Array=[]
var root
var guide=preload("res://ui/fort_guide.gd").new()
var map_screen=Control.new()
var atlas=Atlas.new()
var side=ScrollContainer.new()
var map_sidebar:=PanelContainer.new()
var map_side_style:StyleBoxFlat
var map_sidebar_head:VBoxContainer
var map_title:Label
var map_travel:Button
var map_leave_notice:VBoxContainer
var map_leave_cancel:Button
var options=ScrollContainer.new()
var hud=Control.new()
var lat=LineEdit.new()
var lon=LineEdit.new()
var info
var stats
var stats_veil:=Control.new()
var status
var status_veil:=Control.new()
var note
var flight_meter=preload("res://ui/flight_meter.gd").new()
var dot
var panel
var paint
var color=ColorPickerButton.new()
var selected
var touch_control=preload("res://ui/touch_controls.gd").new()
var settings={}
var quality
var hour_picker
var aircraft_picker
var car_picker
var transport_picker=preload("res://ui/transport_picker.gd").new()
var spawn
var zoom_box
var links
var glass_night:=0.
var night_target:=0.
var theme_band:=0
var themed_surfaces:Array=[]
var themed_colors:Array=[]
var glass_materials:Array[ShaderMaterial]=[]
var scrims:Array[ColorRect]=[]

# Theme transactions are published only when the quantized fade changes.
# Static daytime/nighttime HUD frames do not touch controls or materials.
func set_night(value:float):
	night_target=clampf(value,0.,1.)

func animate_glass(delta:float):
	if is_equal_approx(glass_night,night_target): return
	glass_night=move_toward(glass_night,night_target,delta*1.35)
	var band:=roundi(glass_night*32.)
	if band==theme_band: return
	theme_band=band
	var blend:=float(band)/32.
	for item in themed_surfaces:
		var surface:StyleBoxFlat=item[0]
		surface.bg_color=item[1].lerp(item[2],blend)
		surface.border_color=item[3].lerp(item[4],blend)
	for item in themed_colors:
		item[0].add_theme_color_override(item[1],item[2].lerp(item[3],smoothstep(.48,.58,blend)))
	for mat in glass_materials: mat.set_shader_parameter("night",blend)
	for scrim in scrims: scrim.color=Color(0.,0.,0.,lerpf(.08,.20,blend))
	atlas.self_modulate=Color.WHITE.lerp(Color("a6a6a6"),blend)
	apply_status_light(blend)
	flight_meter.apply_light(blend)
	if transport_picker.visible: transport_picker.strip.queue_redraw()
	if touch_control.enabled: touch_control.queue_redraw()

func bind_glass(body:ColorRect):
	body.material.set_shader_parameter("flat_panel",true)
	glass_materials.append(body.material as ShaderMaterial)

func bind_color(node,key:String,day:Color,night:Color):
	node.add_theme_color_override(key,day)
	themed_colors.append([node,key,day,night])

func themed_surface(day:Color,night:Color,radius:int,pad:int,shadow:=0)->StyleBoxFlat:
	var surface:=Glass.surface(day,radius,pad,shadow)
	surface.border_color=Color("27303724")
	themed_surfaces.append([surface,day,night,surface.border_color,Color("f4f8ff33")])
	return surface

func themed_field(field:LineEdit,pad:int):
	Glass.edit(field,pad)
	for key in ["normal","read_only"]:
		field.add_theme_stylebox_override(key,themed_surface(Color("ffffff8f"),Color("ffffff13"),10,pad))
	var focus:=themed_surface(Color.TRANSPARENT,Color.TRANSPARENT,10,pad)
	focus.draw_center=false
	focus.set_border_width_all(2)
	field.add_theme_stylebox_override("focus",focus)
	for key in ["font_color","font_uneditable_color","caret_color"]:
		bind_color(field,key,PAPER,Color("f4f4f4"))
	bind_color(field,"font_placeholder_color",MUTED,Color("c6c6c6"))
	bind_color(field,"selection_color",Color("a7a7a777"),Color("8888887c"))

func button_palette(b:Button,primary:=false,floating:=false):
	for state in ["normal","hover","pressed","focus"]:
		var day:=Color("ffffffab") if floating else Color("ffffff66")
		var night:=Color("171b20ad") if floating else Color("ffffff0f")
		if state=="hover":
			day=Color("ffffffdc")
			night=Color("4a5059cf")
		elif state=="pressed":
			day=Color("d1d8debe")
			night=Color("10151bec")
		if primary:
			day=Color("22272bee") if state!="hover" else Color("373f45f2")
			night=Color("eef2f3ec") if state!="hover" else Color("fffffffa")
			if state=="pressed":
				day=Color("101417fa")
				night=Color("d0d7dcec")
		var surface:=themed_surface(day,night,12 if floating else 10,8)
		if floating and not primary:
			surface.border_color=Color("ffffffaa")
			themed_surfaces.back()[3]=surface.border_color
		if state=="focus":
			surface.draw_center=false
			surface.set_border_width_all(2)
		b.add_theme_stylebox_override(state,surface)
		var tint:String="font_color" if state=="normal" else "font_"+state+"_color"
		bind_color(b,tint,Color("fbfcfd") if primary else PAPER,PAPER if primary else Color("f5f7fa"))

func rect(node,x,y,w,h):
	node.position=Vector2(x,y)
	node.size=Vector2(w,h)

func style(bg,radius=0,pad=12):
	return Glass.surface(bg,maxi(radius,14),pad,3)

func label(parent,title,fs=16,col=PAPER,boxed=false):
	var l=Label.new()
	l.text=title
	l.add_theme_font_size_override("font_size",fs)
	if fs>=22 or col==MINT: l.add_theme_font_override("font",semibold)
	if boxed:
		col=PAPER
		l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		var rim:=StyleBoxFlat.new()
		rim.bg_color=Color.TRANSPARENT
		rim.set_content_margin_all(10)
		rim.content_margin_left=14
		rim.content_margin_right=14
		l.add_theme_stylebox_override("normal",rim)
		bind_glass(Glass.instrument(l))
	if col==Color.WHITE: l.add_theme_color_override("font_color",col)
	else: bind_color(l,"font_color",col,Color("c6c6c6") if col==MUTED else Color("f4f4f4"))
	parent.add_child(l)
	return l

func button(parent,title,action,primary=false):
	var b=Button.new()
	b.text=title
	b.focus_mode=Control.FOCUS_NONE if parent in [hud,map_screen,zoom_box] else Control.FOCUS_ALL
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.custom_minimum_size.y=48 if primary else 40
	b.add_theme_font_size_override("font_size",16 if primary else 15)
	var floating:bool=parent in [map_screen,hud,zoom_box]
	if primary or floating: b.add_theme_font_override("font",semibold)
	button_palette(b,primary,floating)
	parent.add_child(b)
	b.pressed.connect(action)
	return b

func column(scroll):
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	var backdrop:ColorRect=Glass.behind(scroll,20.,Color(1.,1.,1.,.82))
	bind_glass(backdrop)
	var inset:=StyleBoxEmpty.new()
	inset.set_content_margin_all(20.)
	scroll.add_theme_stylebox_override("panel",inset)
	var v=VBoxContainer.new()
	v.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation",8)
	scroll.add_child(v)
	return v

# Flat map navigation: retain the native keyboard focus ring without giving
# every destination a persistent background, border, or glass material.
func map_nav(parent:Control,caption:String,action:Callable,align:=HORIZONTAL_ALIGNMENT_LEFT)->Button:
	var b:=Button.new()
	b.text=caption
	b.alignment=align
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.custom_minimum_size.y=38
	b.add_theme_font_size_override("font_size",14)
	b.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	b.tooltip_text=caption
	for state in ["normal","hover","pressed","focus"]:
		var day:=Color.TRANSPARENT
		var night:=Color.TRANSPARENT
		if state=="hover":
			day=Color("172f2c10")
			night=Color("dceddf20")
		elif state=="pressed":
			day=Color("172f2c20")
			night=Color("dceddf3a")
		var box:=themed_surface(day,night,5,5)
		box.content_margin_left=8
		box.content_margin_right=8
		box.set_border_width_all(2 if state=="focus" else 0)
		if state=="focus":
			box.draw_center=false
			box.border_color=Color("285b56")
			themed_surfaces.back()[3]=box.border_color
			themed_surfaces.back()[4]=Color("b7ddd4")
		b.add_theme_stylebox_override(state,box)
		var key:String="font_color" if state=="normal" else "font_"+state+"_color"
		bind_color(b,key,PAPER,Color("f5f7f7"))
	b.pressed.connect(action)
	parent.add_child(b)
	return b

func map_rule(parent:Control)->void:
	var stroke:=Panel.new()
	stroke.mouse_filter=Control.MOUSE_FILTER_IGNORE
	stroke.custom_minimum_size.y=1
	var pigment:=themed_surface(Color("273a4226"),Color("ebf3f328"),0,0)
	pigment.set_corner_radius_all(0)
	pigment.set_border_width_all(0)
	stroke.add_theme_stylebox_override("panel",pigment)
	parent.add_child(stroke)

func map_section(parent:Control,caption:String)->void:
	var l:Label=label(parent,caption,14,MINT)
	var trim:=StyleBoxEmpty.new()
	trim.content_margin_top=10
	trim.content_margin_bottom=3
	l.add_theme_stylebox_override("normal",trim)

func show_group(index:int):
	for i in groups.size():
		groups[i].visible=i==index
		tabs[i].set_pressed_no_signal(i==index)
	options.scroll_vertical=0

func settings_label(parent:Control,value:String,fs:=15,quiet:=false)->Label:
	var item:=Label.new()
	item.text=value
	item.mouse_filter=Control.MOUSE_FILTER_IGNORE
	item.add_theme_font_size_override("font_size",fs)
	PauseStyle.ink(item,PauseStyle.QUIET if quiet else PauseStyle.INK)
	if quiet: item.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(item)
	return item

func settings_section(parent:Control,value:String,first:=false)->Label:
	var section:=VBoxContainer.new()
	section.mouse_filter=Control.MOUSE_FILTER_IGNORE
	section.add_theme_constant_override("separation",5)
	parent.add_child(section)
	if not first:
		var gap:=Control.new()
		gap.custom_minimum_size.y=9.
		gap.mouse_filter=Control.MOUSE_FILTER_IGNORE
		section.add_child(gap)
		PauseStyle.rule(section)
	var item:=settings_label(section,value,13)
	PauseStyle.ink(item,PauseStyle.ACCENT)
	item.add_theme_font_override("font",semibold)
	return item

func settings_action(parent:Control,caption:String,invoke:Callable,tab:=false)->Button:
	var item:=Button.new()
	item.text=caption
	item.custom_minimum_size.y=38. if tab else 41.
	item.add_theme_font_size_override("font_size",14 if tab else 15)
	PauseStyle.action(item,tab)
	parent.add_child(item)
	item.pressed.connect(invoke)
	return item

func sections(column_:VBoxContainer):
	var bar:=HBoxContainer.new()
	bar.add_theme_constant_override("separation",8)
	column_.add_child(bar)
	for title_ in ["Мир","Камера","Авто","Авиация"]:
		var tab:=settings_action(bar,title_,show_group.bind(tabs.size()),true)
		tab.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		tab.toggle_mode=true
		tabs.append(tab)
		var group:=VBoxContainer.new()
		group.add_theme_constant_override("separation",5)
		settings_scroll.add_child(group)
		groups.append(group)
	show_group(0)

func setup_settings():
	hud.add_child(settings_shell)
	settings_shell.mouse_filter=Control.MOUSE_FILTER_IGNORE
	settings_shell.add_theme_constant_override("separation",6)
	settings_back=settings_action(settings_shell,"‹   Назад",func():pause_menu.show_page("main"))
	settings_back.custom_minimum_size.y=33.
	settings_back.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
	settings_title=settings_label(settings_shell,"Настройки",42)
	settings_title.add_theme_font_override("font",semibold)
	settings_shell.add_child(options)
	options.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	options.follow_focus=true
	options.size_flags_vertical=Control.SIZE_EXPAND_FILL
	options.add_theme_stylebox_override("panel",PauseStyle.pad(0.,0.,7.,0.))
	PauseStyle.slim_scroll(options)
	settings_scroll=VBoxContainer.new()
	settings_scroll.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	options.add_child(settings_scroll)
	# Keep the title and tab strip in place while the content scrolls.
	options.hide()
	sections(settings_shell)
	settings_shell.move_child(options,-1)
	PauseStyle.rule(settings_shell)
	settings_shell.move_child(settings_shell.get_child(-1),settings_shell.get_child_count()-2)
	settings_shell.hide()

func show_settings(on:bool):
	settings_shell.visible=on
	options.visible=on

func settings_layout(x:float,y:float,w:float,h:float):
	rect(settings_shell,x,y,w,h)
	settings_title.add_theme_font_size_override("font_size",32 if h<425. else 42)
	settings_back.custom_minimum_size.y=38. if touch_control.enabled else 33.
	for tab in tabs: tab.custom_minimum_size.y=43. if touch_control.enabled else 38.

func setup(game):
	root=game
	var typeface:=Theme.new()
	typeface.default_font=preload("res://ui/golos/GolosText.ttf")
	semibold.base_font=typeface.default_font
	semibold.variation_opentype={TextServerManager.get_primary_interface().name_to_tag("weight"):600.}
	typeface.set_stylebox("scroll","VScrollBar",StyleBoxEmpty.new())
	for state in ["grabber","grabber_highlight","grabber_pressed"]:
		var grab:=themed_surface(Color("24242466"),Color("ffffff59"),4,3)
		grab.set_border_width_all(0)
		typeface.set_stylebox(state,"VScrollBar",grab)
	for screen in [session_menu,map_screen,hud,pause_menu]: screen.theme=typeface
	add_child(map_screen)
	map_screen.add_child(atlas)
	atlas.region=root.region
	atlas.clip_contents=true
	atlas.picked.connect(pick)
	atlas.mouse_default_cursor_shape=Control.CURSOR_CROSS
	map_screen.add_child(map_sidebar)
	map_side_style=themed_surface(Color("f5f7f2f7"),Color("1d242aef"),15,17)
	map_side_style.set_border_width_all(0)
	map_sidebar.add_theme_stylebox_override("panel",map_side_style)
	var sidebar_content:=VBoxContainer.new()
	sidebar_content.add_theme_constant_override("separation",9)
	map_sidebar.add_child(sidebar_content)
	map_sidebar_head=VBoxContainer.new()
	map_sidebar_head.add_theme_constant_override("separation",8)
	sidebar_content.add_child(map_sidebar_head)
	var masthead:=HBoxContainer.new()
	map_sidebar_head.add_child(masthead)
	var context:Label=label(masthead,"МОСКВА   /   СВАО",12,MINT)
	context.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	context.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	mode_switch=map_nav(masthead,"Режимы",request_map_modes,HORIZONTAL_ALIGNMENT_CENTER)
	mode_switch.custom_minimum_size=Vector2(82,34)
	map_leave_notice=VBoxContainer.new()
	map_leave_notice.add_theme_constant_override("separation",3)
	map_sidebar_head.add_child(map_leave_notice)
	var leave_text:Label=label(map_leave_notice,"Выйти с сервера и вернуться в меню?",14)
	leave_text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var leave_actions:=HBoxContainer.new()
	map_leave_notice.add_child(leave_actions)
	map_leave_cancel=map_nav(leave_actions,"Остаться",cancel_map_leave,HORIZONTAL_ALIGNMENT_CENTER)
	map_leave_cancel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var confirm_leave:Button=map_nav(leave_actions,"Выйти",confirm_map_leave,HORIZONTAL_ALIGNMENT_CENTER)
	confirm_leave.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	map_leave_notice.hide()
	map_screen.visibility_changed.connect(func():
		if not map_screen.visible: map_leave_notice.hide())
	map_title=label(map_sidebar_head,"Место старта",28)
	var row:=HBoxContainer.new()
	map_sidebar_head.add_child(row)
	row.add_theme_constant_override("separation",6)
	for field in [lat,lon]:
		field.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		field.custom_minimum_size=Vector2(0,40)
		themed_field(field,8)
		field.text_submitted.connect(func(_s):submit())
		field.placeholder_text="Широта" if field==lat else "Долгота"
		field.accessibility_name=field.placeholder_text
		field.tooltip_text=field.placeholder_text
		row.add_child(field)
	var actions:=HBoxContainer.new()
	map_sidebar_head.add_child(actions)
	actions.add_theme_constant_override("separation",6)
	spawn=button(actions,"Начать прогулку",submit,true)
	spawn.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	resume_button=button(actions,"В игру · M",root.resume_from_map,true)
	resume_button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	map_travel=map_nav(actions,"К этой точке",submit,HORIZONTAL_ALIGNMENT_CENTER)
	map_travel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	info=label(map_sidebar_head,"",13,MUTED)
	info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	map_rule(sidebar_content)
	sidebar_content.add_child(side)
	side.size_flags_vertical=Control.SIZE_EXPAND_FILL
	side.custom_minimum_size.y=30
	side.follow_focus=true
	side.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	var v:=VBoxContainer.new()
	v.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation",0)
	side.add_child(v)
	map_section(v,"Места Отрадного")
	for pair in [[6,7],[8,9]]:
		var places=HBoxContainer.new()
		places.add_theme_constant_override("separation",0)
		v.add_child(places)
		for i in pair:
			var place=map_nav(places,["ТЦ FORT","Байконур","Парк · сцена","Аллея"][i-6],atlas.choose.bind(i))
			place.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	map_nav(v,"FORT   ·   Галерея",start_mall.bind("#mall"))
	map_nav(v,"FORT   ·   Фудкорт, 2 этаж",start_mall.bind("#foodcourt"))
	map_nav(v,"Сквер  ·  Аэропорт",atlas.choose.bind(18))
	map_nav(v,"Сквер  ·  Воркаут",atlas.choose.bind(20))
	map_nav(v,"Сквер  ·  Тренажёры",atlas.choose.bind(22))
	map_nav(v,"Хачатуряна, 15Б  ·  ТЦ ВВС",atlas.choose.bind(21))
	map_nav(v,"FORT  ·  вход со стороны метро",atlas.choose.bind(23))
	map_nav(v,"Санникова, 17",atlas.choose.bind(24))
	map_nav(v,"Метро «Отрадное»",atlas.choose.bind(11))
	map_nav(v,"Отрада  ·  мост через Лихоборку",atlas.choose.bind(12))
	map_nav(v,"ЖК  ·  Римского-Корсакова, 11",atlas.choose.bind(13))
	map_nav(v,"ЖК  ·  Green Park",atlas.choose.bind(36))
	map_nav(v,"Каргопольская, 11к1 · угол",atlas.choose.bind(32))
	map_nav(v,"Каргопольская, 11к1 · витрины",atlas.choose.bind(33))
	map_nav(v,"Каргопольская, 14  ·  магазин",atlas.choose.bind(15))
	map_nav(v,"Декабристов  ·  часовня",atlas.choose.bind(16))
	map_nav(v,"Школа Гречанинова",atlas.choose.bind(19))
	map_nav(v,"Школа № 1411 · Северный, 1А",atlas.choose.bind(25))
	map_nav(v,"Школа № 1411 · Северный, 11",atlas.choose.bind(26))
	map_nav(v,"Школа № 962 · Алтуфьевское, 12к1",atlas.choose.bind(27))
	map_nav(v,"Школа № 1554 · Пестеля, 5",atlas.choose.bind(28))
	map_nav(v,"Школа № 1554 · Пестеля, 9А",atlas.choose.bind(29))
	map_nav(v,"Декабристов, 26А · отделение № 950",atlas.choose.bind(30))
	map_nav(v,"Северный бульвар · зелёная полоса",atlas.choose.bind(31))
	map_nav(v,"Хачатуряна  ·  спорткомплекс",atlas.choose.bind(17))
	map_nav(v,"Хачатуряна, 12к1  ·  Титаник",atlas.choose.bind(14))
	map_nav(v,"Хачатуряна  ·  витрины",atlas.choose.bind(10))
	map_rule(v)
	map_section(v,"Маршруты по району")
	for k in root.Walks.SPOTS:
		map_nav(v,root.Walks.SPOTS[k][0],walk.bind(k))
	map_rule(v)
	map_section(v,"Другие места СВАО")
	for i in 6:
		map_nav(v,"0%d    %s"%[i+1,["Отрадное","Останкино  ·  ВДНХ","Бабушкинский","Бибирево","Северный","Отрадное  ·  ул. Хачатуряна"][i]],atlas.choose.bind(i))
	links=HBoxContainer.new()
	v.add_child(links)
	if OS.has_feature("web"):
		map_nav(links,"Классика",open_link.bind("classic.html")).custom_minimum_size.x=84
		map_nav(links,"Лицензии",open_link.bind("credits.txt")).custom_minimum_size.x=84
	else:
		map_nav(links,"Лицензии",open_link.bind("https://septimath.github.io/GG/credits.txt")).custom_minimum_size.x=84
	label(v,"© OpenStreetMap contributors\nOpenMapTiles   ·   Mapzen Terrain",13,MUTED)
	zoom_box=HBoxContainer.new()
	zoom_box.add_theme_constant_override("separation",4)
	map_screen.add_child(zoom_box)
	for mark in ["+","−","СВАО"]:
		var zoom_button:Button=button(zoom_box,mark,zoom_map.bind(mark))
		zoom_button.custom_minimum_size.x=55 if mark=="СВАО" else 39
		zoom_button.accessibility_name={"+":"Приблизить карту","−":"Отдалить карту","СВАО":"Показать весь СВАО"}[mark]
	add_child(session_menu)
	session_menu.setup(self)
	session_menu.hide()
	atlas.choose(0)
	add_child(hud)
	hud.mouse_filter=Control.MOUSE_FILTER_IGNORE
	stats=plain_hud_label("",14)
	stats.hide()
	stats_veil.show_behind_parent=true
	stats_veil.mouse_filter=Control.MOUSE_FILTER_IGNORE
	stats.add_child(stats_veil)
	stats_veil.draw.connect(draw_stats_veil)
	stats.minimum_size_changed.connect(stats_veil.queue_redraw)
	status=plain_hud_label("OTRADES",15)
	status.add_theme_font_override("font",semibold)
	status_veil.show_behind_parent=true
	status_veil.mouse_filter=Control.MOUSE_FILTER_IGNORE
	status.add_child(status_veil)
	status_veil.draw.connect(draw_status_veil)
	status.resized.connect(status_veil.queue_redraw)
	apply_status_light(0.)
	note=label(hud,"",15,MINT,true)
	note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	# The engine reflows wrapped text a frame after the available width changes.
	note.minimum_size_changed.connect(func(): note.size.y=maxf(40.,note.get_combined_minimum_size().y))
	dot=label(hud,"+",22,Color.WHITE)
	hud.add_child(flight_meter)
	panel=button(hud,"Меню",func():root.menu(not pause_menu.visible))
	panel.visible=DisplayServer.is_touchscreen_available()
	panel.tooltip_text="Меню"
	roster=label(hud,"",14,PAPER,true)
	roster.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	roster.hide()
	setup_settings()
	var phone:=DisplayServer.is_touchscreen_available()
	var menu=groups[0]
	settings_section(menu,"Изображение",true)
	quality=choice(menu,"quality","Графика",["Эконом","Баланс","Высокая","Ультра"],1)
	choice(menu,"distance","Дальность",["320 м","490 м","700 м","1 км","2 км","4 км · Фото","8 км · Фото"],3)
	local_weather_heading=settings_section(menu,"Время и погода")
	choice(menu,"light","Ход времени",["Фиксированное","Сутки · 12 мин"],0)
	var hours=[]
	for h in 24: hours.append("%02d:00"%h)
	hour_picker=choice(menu,"hour","Время суток",hours,16)
	choice(menu,"weather","Погода",["Ясно","Переменная облачность","Пасмурно","Дождь","Туман","Снег"],1)
	choice(menu,"season","Сезон",["Весна","Лето","Осень","Зима","Снежная зима"],1)
	choice(menu,"snow","Снегопад",["По погоде","Лёгкий","Сильный","Метель"],0)
	settings_section(menu,"Город")
	choice(menu,"labels","Места",["Скрыть","Показать"],1)
	choice(menu,"traffic","Машины",["0","10","25","40","60"],2)
	choice(menu,"people","Люди",["0","10","25","50","75","100","150","200"],2)
	menu=groups[1]
	settings_section(menu,"Камера и управление",true)
	var row2=HBoxContainer.new()
	menu.add_child(row2)
	settings_action(row2,"Камера  V",root.change_view)
	settings_action(row2,"Полёт  F",root.fly)
	settings_action(row2,"FPS  F3",func():stats.visible=not stats.visible)
	settings_label(menu,"WASD  ·  движение      Shift  ·  бег\nCtrl  ·  присесть      P  ·  лестница\nВ приседе зимой ПКМ по снегу  ·  слепить\nУдерживайте ЛКМ для прицела, отпустите для броска\nПробел ×2  ·  полёт      Ctrl в полёте  ·  быстрее\nПробел / Shift  ·  высота     C  ·  фасад",14,true)
	menu=groups[2]
	settings_section(menu,"Гараж",true)
	car_picker=choice(menu,"model","Кузов",preload("res://art/vehicle_pack.gd").NAMES,0)
	var paint_row:=HBoxContainer.new()
	menu.add_child(paint_row)
	var paint_title:=settings_label(paint_row,"Цвет кузова")
	paint_title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	paint=ColorPickerButton.new()
	paint.color=Color("297699")
	PauseStyle.field(paint,false)
	PauseStyle.color_dialog(paint.get_popup())
	paint.get_picker().theme=hud.theme
	paint.accessibility_name="Цвет кузова"
	paint.custom_minimum_size.x=76.
	paint_row.add_child(paint)
	settings_action(menu,"Гараж или выход   ·   G",root.transport.bind("car"))
	var cars=HBoxContainer.new()
	menu.add_child(cars)
	settings_action(cars,"На дорогу  R",root.reset_car)
	settings_action(cars,"Удалить",root.remove_car)
	choice(menu,"audio","Двигатель",["Без звука","Со звуком"],0)
	settings_label(menu,"E  ·  сесть / выйти      H  ·  фары\nПробел  ·  дрифт      Shift  ·  нитро (спорткар)",14,true)
	menu=groups[3]
	settings_section(menu,"Авиация",true)
	aircraft_picker=choice(menu,"aircraft","Техника",["Кукурузник","Су-27 · игровой","Вертолёт"],0)
	settings_action(menu,"Ангар или выход   ·   B",root.transport.bind("air"))
	settings_label(menu,"E  ·  сесть / выйти\nСамолёты: короткая полоса\nВертолёт: площадка на крыше",14,true)
	settings_label(menu,"W / S  ·  газ       Z / C  ·  курс\nA / D или ← / →  ·  крен\nСтрелка вниз или Пробел  ·  нос вверх\nСтрелка вверх  ·  нос вниз\nShift  ·  форсаж Су-27 / нос вниз на биплане\nX  ·  горизонт      L  ·  заход на посадку\nR  ·  к старту      V  ·  камера",14,true)
	settings_label(menu,"Вертолёт  ·  до 150 км/ч\nW/S  ·  подъём / снижение\nСтрелки вверх и вниз  ·  ход\nA/D или влево и вправо  ·  поворот\nZ/C  ·  боковой ход\nПробел или X  ·  зависнуть",14,true)
	settings_action(groups[0],"Обновить окружение",root.refresh)
	options.hide()
	var edit=VBoxContainer.new()
	hud.add_child(edit)
	edit.name="Facade"
	bind_glass(Glass.behind(edit,23.,Color(1.,1.,1.,.69)))
	label(edit,"Цвет фасада",16,MINT,true)
	edit.add_child(color)
	style_color_picker(color)
	color.custom_minimum_size=Vector2(210,44)
	button(edit,"Сохранить",save_color.bind(false),true)
	button(edit,"Сбросить цвет",save_color.bind(true))
	button(edit,"Отмена",edit.hide)
	edit.hide()
	hud.add_child(touch_control)
	touch_control.setup(root,phone)
	hud.add_child(transport_picker)
	transport_picker.setup(self)
	guide.setup(self)
	hud.add_child(pause_menu)
	pause_menu.setup(self)
	settings_shell.move_to_front()
	root.mall.add_child(guide.marks)
	hud.hide()
	get_viewport().size_changed.connect(layout)
	layout()

func show_hud_chrome(on:bool):
	for control in [status,stats,dot,note,flight_meter]: control.modulate.a=1. if on else 0.
	guide.open_button.visible=on and root.mall.active

func open_modes():
	if root.active: root.show_map()
	root.discard_walk()
	map_screen.hide()
	session_menu.show()
	session_menu.show_landing()

func open_singleplayer():
	online_code=""
	online_players.clear()
	roster.hide()
	session_menu.hide()
	map_screen.show()
	print("EW MODE SINGLE")

func open_online_world():
	session_menu.hide()
	map_screen.show()
	print("EW MODE ONLINE ",online_code)

func close_online_lobby():
	online_code=""
	online_players.clear()
	roster.hide()
	if not online_leave_requested.get_connections().is_empty(): online_leave_requested.emit()

func request_online(make_room:bool,nick:String,code:String):
	var connected:bool=not (online_host_requested if make_room else online_join_requested).get_connections().is_empty()
	if not connected:
		online_state("error","Сетевой режим пока недоступен в этой сборке.")
		return
	online_state("connecting")
	if make_room: online_host_requested.emit(nick)
	else: online_join_requested.emit(nick,code)

func online_state(state:String,detail:String="",code:String=""):
	if state=="ready":
		online_code=code
		set_roster(online_players)
	elif state=="disconnected":
		online_code=""
		roster.hide()
		if pause_menu.page in ["world","players"]: pause_menu.show_page("main")
		if root.active: root.tell(detail if not detail.is_empty() else "Соединение с лобби закрыто")
	session_menu.network_state(state,detail,code)

func set_roster(players:Array):
	online_players=players.duplicate()
	roster.hide()
	pause_menu.refresh_players()

func request_public_online(nick:String,id:String):
	public_online_requested.emit(nick,id)

func request_public_directory(active:bool):
	public_directory_requested.emit(active)

func set_public_world(info:Dictionary):
	public_world=info.duplicate(true)
	var online_policy:bool=info.get("public",false)
	for key in WORLD_KEYS:
		# aircraft is an online bool policy and also an unrelated local model selector.
		if choices.has(key) and key!="aircraft":
			choices[key].disabled=online_policy
			choices[key].get_parent().visible=not online_policy
			if settings.has(key): choices[key].select(int(settings[key]))
	local_weather_heading.get_parent().visible=not online_policy
	pause_menu.update_world()

func server_context()->String:
	if public_world.get("public",false):
		return str(public_world.get("name","Сервер"))
	return "Комната "+online_code if not online_code.is_empty() else "Сетевая игра"

func draw_status_veil():
	var span:float=status.size.x
	HudVeil.draw(status_veil,Vector2(span*.42,10.),Vector2(span*.90+14.,26.),1.)

func draw_stats_veil():
	# F3 alone: fade out around the actual rows, not a fixed panel or a
	# permanent corner wash. The readout shrinks when leaving a vehicle.
	var span:Vector2=stats.get_combined_minimum_size()
	if span.x>0.: HudVeil.draw(stats_veil,span*.5,span*.96,.55)

func apply_status_light(night:float):
	status.add_theme_color_override("font_color",Color("f6f7f3").lerp(Color("d6e2dd"),night))
	status_veil.self_modulate.a=lerpf(.16,.07,night)

func plain_hud_label(value:String,fs:int)->Label:
	var node:Label=label(hud,value,fs,Color.WHITE)
	node.mouse_filter=Control.MOUSE_FILTER_IGNORE
	node.add_theme_color_override("font_shadow_color",Color("13222066"))
	node.add_theme_constant_override("shadow_offset_x",0)
	node.add_theme_constant_override("shadow_offset_y",1)
	node.add_theme_constant_override("shadow_outline_size",0)
	node.add_theme_constant_override("outline_size",0)
	return node

func open_link(path):
	if OS.has_feature("web"):
		JavaScriptBridge.get_interface("window").open(path,"_blank")
	else: OS.shell_open(path)

func zoom_map(s):
	if s=="СВАО":
		atlas.center=Vector2.ZERO
		atlas.zoom=minf(atlas.map_area.size.y/21000,atlas.map_area.size.x/15000)
		atlas.queue_redraw()
	else: atlas.scale_at(1.5 if s=="+" else .66667,atlas.map_area.get_center())

func pick(point):
	if not root.region.contains(point):
		info.text="Выберите место внутри границы СВАО"
		return false
	var geo=root.region.geo(point)
	lat.text="%.6f"%geo.y
	lon.text="%.6f"%geo.x
	atlas.pin=point
	atlas.queue_redraw()
	info.text="Коснитесь карты, чтобы выбрать точку" if touch_control.enabled else "Точка на карте или координаты"
	return true

func walk(key):
	var pt:Vector2=root.Walks.point(root.region,key)
	if pick(pt):
		root.enter(pt)
		root.Walks.face(root,key)

func start_mall(route):
	atlas.choose(6)
	submit(route)

func submit(route:=""):
	if not lat.text.is_valid_float() or not lon.text.is_valid_float() or absf(lat.text.to_float())>85:
		info.text="Проверьте широту и долготу"
		return
	var pos=root.region.project(lon.text.to_float(),lat.text.to_float())
	if pick(pos): root.enter(pos,route)

func choice(v,key,title,items,index):
	var row:=HBoxContainer.new()
	row.add_theme_constant_override("separation",12)
	v.add_child(row)
	var txt:=settings_label(row,title,15)
	txt.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	txt.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	txt.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	var sel:=OptionButton.new()
	sel.accessibility_name=title
	sel.custom_minimum_size=Vector2(130,40)
	sel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	sel.size_flags_stretch_ratio=1.29
	sel.fit_to_longest_item=false
	sel.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	sel.add_theme_font_size_override("font_size",14)
	for item in items: sel.add_item(item)
	sel.select(index)
	PauseStyle.field(sel)
	row.add_child(sel)
	settings[key]=index
	choices[key]=sel
	choice_names[key]=title
	sel.item_selected.connect(func(i):settings[key]=i;root.configure(key))
	return sel

func style_color_picker(picker:ColorPickerButton):
	button_palette(picker)
	picker.get_popup().add_theme_stylebox_override("panel",themed_surface(Color("fafafafa"),Color("202020fa"),16,12,4))
	picker.get_picker().theme=hud.theme

func edit_facade(wall):
	selected=wall[1]
	color.color=wall[2]
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	hud.get_node("Facade").show()

func save_color(reset):
	root.city.paint(selected,"" if reset else color.color.to_html(false))
	hud.get_node("Facade").hide()

func request_map_modes():
	if root.online.connected:
		map_leave_notice.show()
		map_leave_cancel.grab_focus()
	else:
		open_modes()

func cancel_map_leave():
	map_leave_notice.hide()
	mode_switch.grab_focus()

func confirm_map_leave():
	map_leave_notice.hide()
	open_modes()
	if root.online.connected: close_online_lobby()

func update_map_actions():
	var returning:bool=root.map_paused
	resume_button.visible=returning
	map_travel.visible=returning
	spawn.visible=not returning
	map_title.text="Карта СВАО" if returning else "Место старта"

func fit_note():
	var font:Font=note.get_theme_font("font")
	var width:=font.get_multiline_string_size(note.text,HORIZONTAL_ALIGNMENT_LEFT,-1,note.get_theme_font_size("font_size")).x
	var span:=minf(hud.size.x-32.,minf(645.,ceilf(width)+34.))
	note.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER if root.plane.active else HORIZONTAL_ALIGNMENT_LEFT
	var x:=roundf((hud.size.x-span)*.5) if root.plane.active or touch_control.enabled else 16.
	var y:float=138.*touch_control.unit if touch_control.enabled else hud.size.y-94.
	rect(note,x,y,span,40.)

func layout():
	var size=get_viewport().get_visible_rect().size
	var density:=1.
	# Godot's Web canvas can be several framebuffer pixels per CSS pixel.
	# Scale only the interface, leaving the 3D viewport at native resolution.
	if touch_control.enabled and OS.has_feature("web"):
		var css_width:float=float(JavaScriptBridge.eval("document.querySelector('#canvas').clientWidth || window.innerWidth"))
		if css_width>0.: density=clampf(size.x/css_width,1.,4.)
	scale=Vector2.ONE*density
	size/=density
	var w=size.x
	var h=size.y
	rect(map_screen,0,0,w,h)
	rect(hud,0,0,w,h)
	guide.layout(w,h)
	session_menu.fit(w,h)
	transport_picker.fit(w,h)
	var small=w<730
	rect(atlas,0,0,w,h)
	if small:
		var map_height:=minf(h*.46,maxf(110.,h-252.))
		atlas.map_area=Rect2(0,0,w,map_height)
		rect(map_sidebar,8,map_height,w-16,h-map_height-8)
	else:
		var sidebar_width:=clampf(w*.25,320.,362.)
		atlas.map_area=Rect2(sidebar_width+24.,0,w-sidebar_width-24.,h)
		rect(map_sidebar,12,12,sidebar_width,h-24)
	map_side_style.set_content_margin_all(13 if small else 17)
	map_sidebar_head.add_theme_constant_override("separation",5 if h<520 else 8)
	atlas.queue_redraw()
	rect(zoom_box,w-159,12,141,40)
	update_map_actions()
	status.clip_text=w<520
	status.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS if w<520 else TextServer.OVERRUN_NO_TRIMMING
	# A narrow desktop no longer has a settings button to reserve space for.
	rect(status,16,15,minf(w-32.,400.) if w<520 else 200.,42)
	rect(stats,16,66,294,100)
	fit_note()
	rect(dot,w*.5-7,h*.5-15,18,32)
	panel.text="Меню"
	rect(panel,w-86.,14.,72.,44.)
	rect(roster,w-186,66,170,42)
	roster.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	pause_menu.fit(w,h)
	flight_meter.fit(w,h,touch_control.enabled)
	if touch_control.enabled:
		resume_button.text="Вернуться в игру"
		panel.text="Меню"
		# The utility actions share the first row with Settings. On a narrow
		# phone the passive status moves below, not the controls.
		var narrow:bool=w<620.
		var status_width:=minf(w-32.,400.) if narrow else minf(270.,w*.34)
		status.clip_text=true
		status.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		rect(status,16.,59. if narrow else 15.,status_width,42.)
		if narrow:
			stats.position.y=108.
			roster.position.y=106.
		var bar_left:float=12. if narrow else status.position.x+status_width+8.
		touch_control.fit(w,h,Rect2(bar_left,14.,panel.position.x-bar_left-4.,44.))
	rect(hud.get_node("Facade"),w*.5-110,h*.5-116,220,232)
