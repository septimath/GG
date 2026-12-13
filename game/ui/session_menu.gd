extends Control

const INK=Color("142f3e")
const PAPER=Color("f2f4ed")
const GOLD=Color("f7be60")
const STEEL=Color("8cd6c0")
const RULE=Color("95a9a6")
const BROWN=Color("9b403b")
const FONT=preload("res://ui/golos/GolosText.ttf")
enum Page { HOME, CHOICE, HOST, JOIN }

var ui
var scroller:=ScrollContainer.new()
var column:=VBoxContainer.new()
var home:=VBoxContainer.new()
var pair:=BoxContainer.new()
var lobby:=VBoxContainer.new()
var choice:=VBoxContainer.new()
var roles:=BoxContainer.new()
var room:=VBoxContainer.new()
var nick:=LineEdit.new()
var code:=LineEdit.new()
var title:Label
var heading:Label
var hint:Label
var connect_btn:Button
var retry:Button
var bold:=FontVariation.new()
var page:=Page.HOME
var pending:=false

func setup(owner_ui) -> void:
	ui=owner_ui
	bold.base_font=FONT
	bold.variation_opentype={TextServerManager.get_primary_interface().name_to_tag("weight"):720.}
	add_child(scroller)
	scroller.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroller.follow_focus=true
	scroller.add_child(column)
	column.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	column.add_child(home)
	home.add_theme_constant_override("separation",12)
	home.add_child(make_label("МОСКВА    /    СЕВЕРО-ВОСТОК",14,true))
	title=make_label("EarthWalk",76)
	var display:=FontVariation.new()
	display.base_font=FONT
	display.variation_opentype={TextServerManager.get_primary_interface().name_to_tag("weight"):800.}
	title.add_theme_font_override("font",display)
	home.add_child(title)
	home.add_child(make_label("Отрадное и окрестности",21))
	var rule:=ColorRect.new()
	rule.color=RULE
	rule.custom_minimum_size.y=2
	home.add_child(rule)
	home.add_child(pair)
	pair.add_theme_constant_override("separation",16)
	tile("01    /    ПРОГУЛКА","Играть одному","Пешком, за рулём или в полёте",ui.open_singleplayer,GOLD)
	tile("02    /    ОНЛАЙН","С друзьями","Создать комнату или войти",show_lobby,STEEL)
	build_lobby()
	column.minimum_size_changed.connect(place_column)
	show_landing()

func build_lobby() -> void:
	column.add_child(lobby)
	lobby.add_theme_constant_override("separation",18)
	var nav:=HBoxContainer.new()
	lobby.add_child(nav)
	var back:=action(nav,"←  Назад",go_back,PAPER)
	back.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
	back.custom_minimum_size.y=40
	var section:=make_label("02    /    ОНЛАЙН",13,true)
	section.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	section.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	nav.add_child(section)
	heading=make_label("С друзьями",42,true)
	lobby.add_child(heading)
	lobby.add_child(choice)
	choice.add_theme_constant_override("separation",12)
	choice.add_child(make_label("Никнейм",17,true))
	entry(choice,nick,"Игрок "+str(randi_range(10,99)),22)
	choice.add_child(roles)
	roles.add_theme_constant_override("separation",12)
	action(roles,"Создать комнату",start_host,GOLD)
	action(roles,"Вступить по коду",start_join,STEEL)
	lobby.add_child(room)
	room.add_theme_constant_override("separation",14)
	entry(room,code,"",4)
	code.virtual_keyboard_type=LineEdit.KEYBOARD_TYPE_NUMBER
	code.alignment=HORIZONTAL_ALIGNMENT_CENTER
	code.custom_minimum_size.y=82
	var numbers:=bold.duplicate() as FontVariation
	numbers.spacing_glyph=6
	code.add_theme_font_override("font",numbers)
	code.add_theme_font_size_override("font_size",44)
	code.text_changed.connect(code_changed)
	code.text_submitted.connect(func(_value): connect_room())
	connect_btn=action(room,"Подключиться",connect_room,STEEL)
	retry=action(room,"Повторить",start_host,GOLD)
	hint=make_label("",16)
	hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	room.add_child(hint)

func make_label(value:String, font_size:int, heavy:=false) -> Label:
	var l:=Label.new()
	l.text=value
	l.add_theme_color_override("font_color",INK)
	l.add_theme_font_size_override("font_size",font_size)
	if heavy: l.add_theme_font_override("font",bold)
	return l

func panel(fill:Color,radius:int,padding:int) -> StyleBoxFlat:
	var style:=StyleBoxFlat.new()
	style.bg_color=fill
	style.set_corner_radius_all(radius)
	style.set_content_margin_all(padding)
	style.set_border_width_all(1)
	style.border_color=Color(INK,.14)
	return style

func tile(badge:String,caption:String,help:String,routine:Callable,fill:Color) -> void:
	# One hit target for the whole card, including its caption and illustration.
	var b:=action(pair,"",routine,fill)
	b.accessibility_name=caption
	b.draw.connect(draw_tile.bind(b,badge,caption,help))

func draw_tile(b:Button,badge:String,caption:String,help:String) -> void:
	var compact:=b.size.y<140.
	var pad:=15. if compact else 20.
	var w:=b.size.x
	var h:=b.size.y
	var band:=Rect2(pad,h*.5-27,w-2*pad,54)
	b.draw_string(bold,Vector2(pad,24 if compact else 31),badge,0,-1,13,INK)
	b.draw_style_box(panel(PAPER,9,0),band)
	b.draw_string(bold,Vector2(pad+14,h*.5+8),caption,0,-1,21 if compact else 23,INK)
	var arrow:=Vector2(band.end.x-24,h*.5)
	b.draw_line(arrow-Vector2(10,0),arrow+Vector2(8,0),INK,2.2,true)
	b.draw_polyline(PackedVector2Array([arrow+Vector2(1,-7),arrow+Vector2(8,0),arrow+Vector2(1,7)]),INK,2.2,true)
	b.draw_string(FONT,Vector2(pad,h-(14 if compact else 20)),help,0,-1,14 if w<300 else 16,INK)

func action(parent:Control,value:String,routine:Callable,fill:Color) -> Button:
	var b:=Button.new()
	b.text=value
	b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y=54.
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font",bold)
	b.add_theme_font_size_override("font_size",18)
	for state in ["normal","hover","pressed","disabled","focus"]:
		var bg:=fill
		if state=="hover": bg=fill.lightened(.12)
		if state=="pressed": bg=fill.darkened(.07)
		if state=="disabled": bg=Color("dce3de")
		var decoration:=panel(bg,15 if parent==pair else 10,10)
		if state=="focus":
			decoration.draw_center=false
			decoration.set_border_width_all(2)
			decoration.border_color=INK
		elif state in ["normal","hover"] and fill!=PAPER:
			decoration.shadow_color=Color(INK,.12)
			decoration.shadow_size=4
			decoration.shadow_offset=Vector2(0,3)
		b.add_theme_stylebox_override(state,decoration)
		b.add_theme_color_override("font_"+state+"_color" if state!="normal" else "font_color",INK)
	b.add_theme_color_override("font_disabled_color",Color("758680"))
	b.pressed.connect(routine)
	parent.add_child(b)
	return b

func entry(parent:Control,field:LineEdit,hint_text:String,max_chars:int) -> void:
	field.placeholder_text=hint_text
	field.max_length=max_chars
	field.custom_minimum_size.y=52.
	field.add_theme_font_size_override("font_size",19)
	var focus:=panel(Color.TRANSPARENT,10,12)
	focus.draw_center=false
	focus.set_border_width_all(2)
	focus.border_color=Color("307969")
	field.add_theme_stylebox_override("normal",panel(Color.WHITE,10,12))
	field.add_theme_stylebox_override("read_only",panel(Color("e0f2ea"),10,12))
	field.add_theme_stylebox_override("focus",focus)
	field.add_theme_color_override("font_color",INK)
	field.add_theme_color_override("font_uneditable_color",INK)
	field.add_theme_color_override("font_placeholder_color",Color("728782"))
	field.add_theme_color_override("caret_color",INK)
	field.add_theme_color_override("selection_color",STEEL)
	parent.add_child(field)

func switch_page(next:Page) -> void:
	page=next
	pending=false
	home.visible=page==Page.HOME
	lobby.visible=not home.visible
	choice.visible=page==Page.CHOICE
	room.visible=page in [Page.HOST,Page.JOIN]
	heading.text=["","С друзьями","Ваш код","Введите код"][page]
	code.clear()
	code.editable=page==Page.JOIN
	code.placeholder_text="••••" if code.editable else "····"
	retry.hide()
	connect_btn.show()
	set_connect_enabled(false)
	scroller.scroll_vertical=0
	fit(size.x,size.y)

func show_landing() -> void:
	var leave:=page!=Page.HOME
	switch_page(Page.HOME)
	if leave: ui.close_online_lobby()
	print("EW MODE MENU")

func show_lobby() -> void:
	switch_page(Page.CHOICE)
	print("EW MODE LOBBY")

func go_back() -> void:
	if page==Page.CHOICE:
		show_landing()
	else:
		show_lobby()
		ui.close_online_lobby()

func nickname() -> String:
	var name_text:=nick.text.strip_edges()
	return nick.placeholder_text if name_text.is_empty() else name_text

func start_host() -> void:
	switch_page(Page.HOST)
	ui.request_online(true,nickname(),"")

func start_join() -> void:
	switch_page(Page.JOIN)
	code_changed("")
	code.grab_focus()

func set_connect_enabled(enabled:bool) -> void:
	connect_btn.disabled=not enabled
	connect_btn.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND if enabled else Control.CURSOR_ARROW

func valid_code(value:String) -> bool:
	if value.length()!=4: return false
	for c in value:
		if not c in "0123456789": return false
	return true

func feedback(message:String,failed:=false) -> void:
	hint.text=message
	hint.add_theme_color_override("font_color",BROWN if failed else INK)

func code_changed(value:String) -> void:
	if page!=Page.JOIN or pending: return
	set_connect_enabled(valid_code(value))
	feedback("Код комнаты состоит из четырёх цифр.")

func connect_room() -> void:
	if pending or connect_btn.disabled: return
	if page==Page.HOST and not ui.online_code.is_empty():
		ui.open_online_world()
	elif page==Page.JOIN and valid_code(code.text):
		ui.request_online(false,nickname(),code.text)

func network_state(state:String,message:String,room_code:String="") -> void:
	if not visible or page not in [Page.HOST,Page.JOIN]: return
	var hosting:=page==Page.HOST
	pending=state=="connecting"
	code.editable=not hosting and not pending
	match state:
		"connecting":
			set_connect_enabled(false)
			feedback("Создаём комнату…" if hosting else "Подключаемся…")
		"ready":
			if hosting:
				code.text=room_code
				set_connect_enabled(true)
				feedback("Поделитесь кодом с друзьями.")
			else:
				ui.open_online_world()
		_:
			if hosting:
				code.clear()
				connect_btn.hide()
				retry.show()
			set_connect_enabled(not hosting and valid_code(code.text))
			feedback(message if not message.is_empty() else "Связь прервалась. Попробуйте ещё раз.",true)

func fit(w:float,h:float) -> void:
	size=Vector2(w,h)
	var compact:=w<670 or h<690
	pair.vertical=w<670
	roles.vertical=w<510
	title.add_theme_font_size_override("font_size",clampi(floori((w-44.)/5.2),38,58 if compact else 78))
	heading.add_theme_font_size_override("font_size",32 if w<490 else 42)
	home.add_theme_constant_override("separation",9 if compact else 14)
	for b in pair.get_children(): b.custom_minimum_size.y=128 if compact else 154
	place_column()

func place_column() -> void:
	var width:=minf(size.x-32.,820. if page==Page.HOME else 544.)
	var top:=maxf(10.,floorf((size.y*.75-column.get_combined_minimum_size().y)*.5))
	scroller.position=Vector2(floorf((size.x-width)*.5),top)
	scroller.size=Vector2(maxf(width,1.),maxf(1.,size.y-top-10.))
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),PAPER)
	var base:=size.y
	var content_bottom:=scroller.position.y+column.get_combined_minimum_size().y
	var depth:=minf(base*.405,base-content_bottom-22.)
	if depth<38.: return
	for i in 54:
		var t:=float(i)/53.
		draw_rect(Rect2(0,base-depth+t*depth,size.x,depth/53.+1.),PAPER.lerp(Color("91c7d5"),t))
	draw_circle(Vector2(size.x*.727,base-depth*.581),depth*.202,Color("ffbc61"),true,-1,true)
	var scale:=clampf(depth/236.,.45,1.53)
	var floor_y:=base-depth*.137
	for i in range(ceili(size.x/(49.*scale))+1):
		var h:float=scale*(46.+36.*absf(sin(i*17.35)))
		draw_rect(Rect2(i*49.*scale,floor_y-h,51.*scale,h+19),Color("96afb1"))
	var x0:=size.x*.6
	for i in 4:
		var h:float=[89.,113.,145.,123.][i]*scale
		var x:=x0+(i-2)*49.*scale
		draw_rect(Rect2(x,floor_y-h,36.*scale,h),Color("e6e6d7"))
		draw_rect(Rect2(x+26.*scale,floor_y-h,10.*scale,h),Color("74939e"))
		for j in floori(h/(7.*scale))-1:
			for k in 3: draw_rect(Rect2(x+(3.+k*7.)*scale,floor_y-h+(6.+j*7.)*scale,4.*scale,4.*scale),Color("527985"))
		if i<3:
			draw_rect(Rect2(x+28.*scale,floor_y-75.*scale,21.*scale,75.*scale),Color("335664"))
			for j in 9: draw_rect(Rect2(x+28.*scale,floor_y-(j*8.+3.)*scale,21.*scale,2.*scale),Color("7cabba"))
	var tower:=Vector2(size.x*.221,floor_y)
	draw_line(tower,tower-Vector2.UP*-168.*scale,INK,2.,true)
	draw_colored_polygon(PackedVector2Array([tower-Vector2(16,0)*scale,tower-Vector2(0,119)*scale,tower+Vector2(16,0)*scale]),INK)
	for j in 3: draw_rect(Rect2(tower-Vector2(10,112+j*6)*scale,Vector2(20,4)*scale),INK)
	for row in 2:
		var tone:=Color("477b72") if row==0 else Color("194750")
		for i in range(ceili(size.x/19.)+1):
			draw_circle(Vector2(i*19.,base-depth*(.137-.091*row)),scale*(22.+17.*absf(sin(i*.764+row))),tone,true,-1,true)
	draw_rect(Rect2(0,base-14.*scale,size.x,14.*scale),Color("194750"))
	if depth>140.:
		draw_string(preload("res://ui/golos/GolosText.ttf"),Vector2(21,base-15),"55.858° С   37.595° В      /      МОСКВА",HORIZONTAL_ALIGNMENT_LEFT,-1,12,PAPER)
