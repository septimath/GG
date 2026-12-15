extends CanvasLayer
const DRAW_METERS=[320,490,700,1000,2000,4000,8000]
const Atlas=preload("res://ui/atlas.gd")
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
var session_menu=preload("res://ui/session_menu.gd").new()
var mode_switch:Button
var resume_button:Button
var roster:Label
var online_code=""
var online_players:Array=[]
var root
var guide=preload("res://ui/fort_guide.gd").new()
var map_screen=Control.new()
var atlas=Atlas.new()
var side=ScrollContainer.new()
var options=ScrollContainer.new()
var hud=Control.new()
var lat=LineEdit.new()
var lon=LineEdit.new()
var info
var stats
var status
var note
var meter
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
var banner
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
	b.focus_mode=Control.FOCUS_NONE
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
	bind_glass(Glass.behind(scroll,20.,Color(1.,1.,1.,.82)))
	var inset:=StyleBoxEmpty.new()
	inset.set_content_margin_all(20.)
	scroll.add_theme_stylebox_override("panel",inset)
	var v=VBoxContainer.new()
	v.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation",8)
	scroll.add_child(v)
	return v

func show_group(index:int):
	for i in groups.size():
		groups[i].visible=i==index
		tabs[i].set_pressed_no_signal(i==index)
	options.scroll_vertical=0

func sections(column_:VBoxContainer):
	var bar:=HBoxContainer.new()
	bar.add_theme_constant_override("separation",4)
	column_.add_child(bar)
	for text in ["Мир","Камера","Авто","Авиация"]:
		var tab:Button=button(bar,text,show_group.bind(tabs.size()))
		tab.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		tab.toggle_mode=true
		tab.add_theme_font_size_override("font_size",14)
		var active:=themed_surface(Color("242a30df"),Color("ecf0f4e8"),9,6)
		for name_ in ["pressed","hover_pressed"]:
			tab.add_theme_stylebox_override(name_,active)
			bind_color(tab,"font_"+name_+"_color",Color.WHITE,PAPER)
		tabs.append(tab)
		var group:=VBoxContainer.new()
		group.add_theme_constant_override("separation",8)
		column_.add_child(group)
		groups.append(group)
	show_group(0)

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
	for screen in [session_menu,map_screen,hud]: screen.theme=typeface
	add_child(map_screen)
	map_screen.add_child(atlas)
	atlas.region=root.region
	atlas.clip_contents=true
	atlas.picked.connect(pick)
	atlas.mouse_default_cursor_shape=Control.CURSOR_CROSS
	map_screen.add_child(side)
	var v=column(side)
	label(v,"Москва   /   СВАО",14,MINT)
	label(v,"Место старта",26)
	label(v,"Точка на карте или координаты",14,MUTED)
	var row=HBoxContainer.new()
	v.add_child(row)
	for field in [lat,lon]:
		field.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		field.custom_minimum_size=Vector2(0,40)
		themed_field(field,8)
		field.text_submitted.connect(func(_s):submit())
		field.placeholder_text="Широта" if field==lat else "Долгота"
		row.add_child(field)
	spawn=button(v,"Начать прогулку",submit,true)
	info=label(v,"",14,MUTED)
	info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label(v,"Прогулки по Отрадному",16,MINT)
	for pair in [[6,7],[8,9]]:
		var places=HBoxContainer.new()
		places.add_theme_constant_override("separation",8)
		v.add_child(places)
		for i in pair:
			var place=button(places,["ТЦ FORT","Байконур","Парк · сцена","Аллея"][i-6],atlas.choose.bind(i))
			place.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	button(v,"FORT   ·   Галерея",start_mall.bind("#mall"))
	button(v,"FORT   ·   Фудкорт, 2 этаж",start_mall.bind("#foodcourt"))
	button(v,"Сквер  ·  Аэропорт",atlas.choose.bind(18))
	button(v,"Сквер  ·  Воркаут",atlas.choose.bind(20))
	button(v,"Сквер  ·  Тренажёры",atlas.choose.bind(22))
	button(v,"Хачатуряна, 15Б  ·  ТЦ ВВС",atlas.choose.bind(21))
	button(v,"FORT  ·  вход со стороны метро",atlas.choose.bind(23))
	button(v,"Санникова, 17",atlas.choose.bind(24))
	button(v,"Метро «Отрадное»",atlas.choose.bind(11))
	button(v,"Отрада  ·  мост через Лихоборку",atlas.choose.bind(12))
	button(v,"ЖК  ·  Римского-Корсакова, 11",atlas.choose.bind(13))
	button(v,"ЖК  ·  Green Park",atlas.choose.bind(36))
	button(v,"Каргопольская, 11к1 · угол",atlas.choose.bind(32))
	button(v,"Каргопольская, 11к1 · витрины",atlas.choose.bind(33))
	button(v,"Каргопольская, 14  ·  магазин",atlas.choose.bind(15))
	button(v,"Декабристов  ·  часовня",atlas.choose.bind(16))
	button(v,"Школа Гречанинова",atlas.choose.bind(19))
	button(v,"Школа № 1411 · Северный, 1А",atlas.choose.bind(25))
	button(v,"Школа № 1411 · Северный, 11",atlas.choose.bind(26))
	button(v,"Школа № 962 · Алтуфьевское, 12к1",atlas.choose.bind(27))
	button(v,"Школа № 1554 · Пестеля, 5",atlas.choose.bind(28))
	button(v,"Школа № 1554 · Пестеля, 9А",atlas.choose.bind(29))
	button(v,"Декабристов, 26А · отделение № 950",atlas.choose.bind(30))
	button(v,"Северный бульвар · зелёная полоса",atlas.choose.bind(31))
	button(v,"Хачатуряна  ·  спорткомплекс",atlas.choose.bind(17))
	button(v,"Хачатуряна, 12к1  ·  Титаник",atlas.choose.bind(14))
	button(v,"Хачатуряна  ·  витрины",atlas.choose.bind(10))
	label(v,"Маршруты по району",13,MINT)
	for k in root.Walks.SPOTS:
		button(v,root.Walks.SPOTS[k][0],walk.bind(k))
	label(v,"Другие места СВАО",13,MINT)
	for i in 6:
		var b=button(v,"   0%d     %s"%[i+1,["Отрадное","Останкино  ·  ВДНХ","Бабушкинский","Бибирево","Северный","Отрадное  ·  ул. Хачатуряна"][i]],atlas.choose.bind(i))
		b.alignment=HORIZONTAL_ALIGNMENT_LEFT
	links=HBoxContainer.new()
	v.add_child(links)
	if OS.has_feature("web"):
		button(links,"Классика",open_link.bind("classic.html"))
		button(links,"Лицензии",open_link.bind("credits.txt"))
	else:
		button(links,"Лицензии",open_link.bind("https://septimath.github.io/GG/credits.txt"))
	label(v,"© OpenStreetMap contributors\nOpenMapTiles   ·   Mapzen Terrain",13,MUTED)
	zoom_box=VBoxContainer.new()
	map_screen.add_child(zoom_box)
	for s in ["+","-","СВАО"]:
		button(zoom_box,s,zoom_map.bind(s))
	banner=label(map_screen,"Карта СВАО",15,PAPER,true)
	mode_switch=button(map_screen,"Режимы",open_modes)
	resume_button=button(map_screen,"В игру   ·   M",root.resume_from_map,true)
	add_child(session_menu)
	session_menu.setup(self)
	session_menu.hide()
	atlas.choose(0)
	add_child(hud)
	hud.mouse_filter=Control.MOUSE_FILTER_IGNORE
	status=label(hud,"OTRADES",15,Color.WHITE,true)
	note=label(hud,"",15,MINT,true)
	note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	# The engine reflows wrapped text a frame after the available width changes.
	note.minimum_size_changed.connect(func(): note.size.y=maxf(40.,note.get_combined_minimum_size().y))
	stats=label(hud,"",14,Color.WHITE,true)
	stats.hide()
	dot=label(hud,"+",22,Color.WHITE)
	meter=label(hud,"",16,Color.WHITE,true)
	hud.add_child(flight_meter)
	panel=button(hud,"Настройки   F2",func():root.menu(not options.visible))
	roster=label(hud,"",14,PAPER,true)
	roster.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	roster.hide()
	hud.add_child(options)
	var stack=column(options)
	var phone:=DisplayServer.is_touchscreen_available()
	label(stack,"Настройки",26,PAPER)
	var nav:=HBoxContainer.new()
	nav.add_theme_constant_override("separation",8)
	stack.add_child(nav)
	var resume=button(nav,"Продолжить" if phone else "Продолжить   F2",func():root.menu(false),true)
	resume.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var go_map=button(nav,"Карта" if phone else "Карта   M",root.show_map)
	go_map.custom_minimum_size.x=106.
	sections(stack)
	var menu=groups[0]
	label(menu,"Изображение",14,MINT)
	quality=choice(menu,"quality","Графика",["Эконом","Баланс","Высокая","Ультра"],1)
	choice(menu,"distance","Дальность",["320 м","490 м","700 м","1 км","2 км","4 км · Фото","8 км · Фото"],3)
	label(menu,"Время и погода",14,MINT)
	choice(menu,"light","Ход времени",["Фиксированное","Сутки · 12 мин"],0)
	var hours=[]
	for h in 24: hours.append("%02d:00"%h)
	hour_picker=choice(menu,"hour","Время суток",hours,16)
	choice(menu,"weather","Погода",["Ясно","Переменная облачность","Пасмурно","Дождь","Туман","Снег"],1)
	choice(menu,"season","Сезон",["Весна","Лето","Осень","Зима","Снежная зима"],1)
	choice(menu,"snow","Снегопад",["По погоде","Лёгкий","Сильный","Метель"],0)
	label(menu,"Город",14,MINT)
	choice(menu,"labels","Места",["Скрыть","Показать"],1)
	choice(menu,"traffic","Машины",["0","10","25","40","60"],2)
	choice(menu,"people","Люди",["0","10","25","50","75","100","150","200"],2)
	menu=groups[1]
	label(menu,"Камера и управление",16,MINT)
	var row2=HBoxContainer.new()
	menu.add_child(row2)
	button(row2,"Камера  V",root.change_view)
	button(row2,"Полёт  F",root.fly)
	button(row2,"FPS  F3",func():stats.visible=not stats.visible)
	label(menu,"WASD  ·  движение      Shift  ·  бег\nПробел ×2  ·  полёт      Ctrl  ·  быстрее\nПробел / Shift  ·  высота     C  ·  фасад",14,MUTED)
	menu=groups[2]
	label(menu,"Гараж",16,MINT)
	car_picker=choice(menu,"model","Кузов",preload("res://art/vehicle_pack.gd").NAMES,0)
	label(menu,"Цвет кузова",14,MUTED)
	paint=ColorPickerButton.new()
	paint.color=Color("297699")
	style_color_picker(paint)
	paint.custom_minimum_size.y=32
	menu.add_child(paint)
	button(menu,"Гараж или выход   ·   G",root.transport.bind("car"))
	var cars=HBoxContainer.new()
	menu.add_child(cars)
	button(cars,"На дорогу  R",root.reset_car)
	button(cars,"Удалить",root.remove_car)
	choice(menu,"audio","Двигатель",["Без звука","Со звуком"],0)
	label(menu,"E  ·  сесть / выйти      H  ·  фары\nПробел  ·  дрифт      Shift  ·  нитро (спорткар)",14,MUTED)
	menu=groups[3]
	label(menu,"Авиация",16,MINT)
	aircraft_picker=choice(menu,"aircraft","Техника",["Кукурузник","Су-27 · игровой","Вертолёт"],0)
	button(menu,"Ангар или выход   ·   B",root.transport.bind("air"))
	label(menu,"E  ·  сесть / выйти\nСамолёты: короткая полоса\nВертолёт: площадка на крыше",14,MUTED)
	label(menu,"W / S  ·  газ       A / D  ·  крен       Z / C  ·  курс\nСтрелка вниз или Пробел  ·  нос вверх\nСтрелка вверх  ·  нос вниз\nShift  ·  форсаж Су-27 / нос вниз на биплане\nX  ·  горизонт      L  ·  заход на посадку\nR  ·  к старту      V  ·  камера",14,MUTED)
	label(menu,"Вертолёт  ·  до 150 км/ч\nW/S  ·  подъём / снижение\nСтрелки вверх и вниз  ·  ход\nA/D или влево и вправо  ·  поворот\nZ/C  ·  боковой ход\nПробел или X  ·  зависнуть",14,MUTED)
	button(groups[0],"Обновить окружение",root.refresh)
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
	root.mall.add_child(guide.marks)
	hud.hide()
	get_viewport().size_changed.connect(layout)
	layout()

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
		if root.active: root.tell(detail if not detail.is_empty() else "Соединение с лобби закрыто")
	session_menu.network_state(state,detail,code)

func set_roster(players:Array):
	online_players=players.duplicate()
	if online_code.is_empty():
		roster.hide()
		return
	var lines:Array[String]=["ЛОББИ  "+online_code+"   /   "+str(online_players.size())]
	for data in online_players.slice(0,8):
		if not data is Dictionary: continue
		var name_text=str(data.get("name","Игрок")).left(24)
		var distance:=float(data.get("distance",-1.))
		var label_text:="вы" if data.get("local",false) else ("на карте" if distance<0. else str(roundi(distance))+" м")
		lines.append(name_text+"   ·   "+label_text)
	if online_players.size()>8: lines.append("+"+str(online_players.size()-8)+" ещё")
	roster.text="\n".join(lines)
	roster.show()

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
	info.text="Масштаб   ·   кнопки + и −" if touch_control.enabled else "Масштаб   ·   колесо мыши"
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
	var row=HBoxContainer.new()
	v.add_child(row)
	var txt=label(row,title,15)
	txt.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var sel=OptionButton.new()
	sel.custom_minimum_size=Vector2(156,40)
	sel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	sel.size_flags_stretch_ratio=1.6
	sel.fit_to_longest_item=false
	sel.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	sel.add_theme_font_size_override("font_size",14)
	for item in items: sel.add_item(item)
	sel.select(index)
	sel.focus_mode=Control.FOCUS_NONE
	button_palette(sel)
	sel.add_theme_constant_override("modulate_arrow",1)
	var popup:=sel.get_popup()
	popup.add_theme_stylebox_override("panel",themed_surface(Color("fafafaf8"),Color("1d1d1df8"),16,10,4))
	popup.add_theme_stylebox_override("hover",themed_surface(Color("eeeeee"),Color("3b3b3b"),10,6))
	bind_color(popup,"font_color",PAPER,Color("f4f4f4"))
	bind_color(popup,"font_hover_color",MINT,Color.WHITE)
	row.add_child(sel)
	settings[key]=index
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

func update_map_actions():
	resume_button.visible=root.map_paused
	banner.visible=map_screen.size.x>840 and not root.map_paused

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
		atlas.map_area=Rect2(0,0,w,h*.48)
		rect(side,9,h*.48,w-18,h*.52-9)
	else:
		atlas.map_area=Rect2(372,0,w-372,h)
		rect(side,12,12,350,h-24)
	atlas.queue_redraw()
	rect(zoom_box,w-85,22,62,145)
	rect(mode_switch,w-135,171,112,39)
	update_map_actions()
	rect(resume_button,16 if small else 383,22,140,47)
	rect(banner,383,22,132,42)
	status.clip_text=w<520
	status.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS if w<520 else TextServer.OVERRUN_NO_TRIMMING
	rect(status,16,15,w-140 if w<480 else 200,42)
	rect(stats,16,66,294,100)
	fit_note()
	rect(dot,w*.5-7,h*.5-15,18,32)
	panel.text="F2 · Меню" if w<480 else "Настройки   F2"
	rect(panel,w-112 if w<480 else w-178,15,96 if w<480 else 162,42)
	rect(roster,w-186,66,170,42)
	roster.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	rect(options,w-minf(396,w)+10,10,minf(396,w)-20,h-20)
	meter.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	meter.add_theme_font_size_override("font_size",13 if w<520 else 16)
	rect(meter,(w-minf(w-32.,348.))*.5,68,minf(w-32.,348.),42)
	flight_meter.fit(w,h,touch_control.enabled)
	if touch_control.enabled:
		resume_button.text="Вернуться в игру"
		panel.text="Настройки"
		# The utility actions share the first row with Settings. On a narrow
		# phone the passive status moves below, not the controls.
		var narrow:bool=w<620.
		var status_width:=minf(w-32.,270. if narrow else minf(270.,w*.34))
		status.clip_text=true
		status.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		rect(status,16.,59. if narrow else 15.,status_width,42.)
		if narrow:
			stats.position.y=108.
			roster.position.y=106.
		var bar_left:float=12. if narrow else status.position.x+status_width+8.
		touch_control.fit(w,h,Rect2(bar_left,14.,panel.position.x-bar_left-4.,44.))
		meter.position.y=maxf(113.*touch_control.unit,h-(70. if w>530.*touch_control.unit else 248.)*touch_control.unit)
	rect(hud.get_node("Facade"),w*.5-110,h*.5-116,220,232)
