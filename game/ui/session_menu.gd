extends Control

const Glass=preload("res://ui/glass.gd")
const INK=Glass.INK
const HOME_GLASS=Color("ffffff49")
const PAPER=Color("ffffff52")
const SECONDARY=Color("ffffff99")
const PRIMARY=Color("212326f2")
const BROWN=Color("9b2949")
const SKYLINE=preload("res://ui/landing_skyline.svg")
const SKY_PAPER=Color("eff1ea")
var aurora:=ShaderMaterial.new()
var sky:ColorRect
var landing_sky:=ColorRect.new()
var skyline:=TextureRect.new()
var lens_pending:=false
var sheet:ColorRect
var subtitle:Label
var place:Label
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
	bold.variation_opentype={TextServerManager.get_primary_interface().name_to_tag("weight"):650.}
	sky=ColorRect.new()
	aurora.shader=preload("res://ui/aurora.gdshader")
	sky.material=aurora
	sky.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(sky)
	sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	landing_sky.color=SKY_PAPER
	landing_sky.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(landing_sky)
	landing_sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	skyline.texture=SKYLINE
	skyline.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	skyline.mouse_filter=Control.MOUSE_FILTER_IGNORE
	landing_sky.add_child(skyline)
	sheet=Glass.pane(self,34.,Color("ffffff66"))
	add_child(scroller)
	scroller.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroller.follow_focus=true
	var gutter:=StyleBoxEmpty.new()
	gutter.content_margin_left=18
	gutter.content_margin_right=18
	scroller.add_theme_stylebox_override("panel",gutter)
	scroller.add_child(column)
	column.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	column.add_child(home)
	home.add_theme_constant_override("separation",12)
	place=make_label("МОСКВА   ·   СВАО",13,true)
	place.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
	place.add_theme_color_override("font_color",Glass.MUTED)
	var pill:=StyleBoxEmpty.new()
	pill.content_margin_top=9
	pill.content_margin_bottom=9
	pill.content_margin_left=18
	pill.content_margin_right=18
	place.add_theme_stylebox_override("normal",pill)
	home.add_child(place)
	var badge:=Glass.pane(place,20.,HOME_GLASS)
	badge.show_behind_parent=true
	badge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title=make_label("OTRADES",76)
	var display:=FontVariation.new()
	display.base_font=FONT
	display.variation_opentype={TextServerManager.get_primary_interface().name_to_tag("weight"):690.}
	display.spacing_glyph=-3
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font",display)
	home.add_child(title)
	subtitle=make_label("Отрадное и окрестности",22)
	subtitle.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_color_override("font_color",Glass.MUTED)
	home.add_child(subtitle)
	var gap:=Control.new()
	gap.custom_minimum_size.y=12
	home.add_child(gap)
	home.add_child(pair)
	pair.add_theme_constant_override("separation",20)
	tile(false,"Играть одному","Пешком, за рулём или в полёте",ui.open_singleplayer)
	tile(true,"С друзьями","Создать комнату или войти по коду",show_lobby)
	build_lobby()
	column.minimum_size_changed.connect(place_column)
	# The sky bends around the final container layout, never around a shadow
	# sampled from a previously drawn card. Only update these bounds on change.
	for control in [sheet,column,scroller]:
		control.item_rect_changed.connect(queue_lenses)
	visibility_changed.connect(queue_lenses)
	show_landing()

func queue_lenses() -> void:
	if lens_pending or not is_visible_in_tree(): return
	lens_pending=true
	sync_lenses.call_deferred()

func bounds_of(control:Control) -> Vector4:
	var rect:=control.get_global_rect()
	var center:=rect.get_center()-global_position
	return Vector4(center.x,center.y,rect.size.x*.5,rect.size.y*.5)

func sync_lenses() -> void:
	lens_pending=false
	if not is_visible_in_tree() or page==Page.HOME: return
	aurora.set_shader_parameter("pane_a",bounds_of(sheet))
	aurora.set_shader_parameter("clip_y",Vector2(0.,size.y))

func build_lobby() -> void:
	column.add_child(lobby)
	lobby.add_theme_constant_override("separation",18)
	var nav:=HBoxContainer.new()
	lobby.add_child(nav)
	var back:=action(nav,"←  Назад",go_back,PAPER)
	back.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
	back.custom_minimum_size.y=40
	var section:=make_label("OTRADES   ·   ОНЛАЙН",12,true)
	section.add_theme_color_override("font_color",Glass.MUTED)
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
	action(roles,"Создать комнату",start_host,SECONDARY)
	action(roles,"Вступить по коду",start_join,SECONDARY)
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
	connect_btn=action(room,"Подключиться",connect_room,PRIMARY)
	retry=action(room,"Повторить",start_host,SECONDARY)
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

func tile(friends:bool,caption:String,help:String,routine:Callable) -> void:
	var b:=Button.new()
	b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	b.accessibility_name=caption
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	var clear:=StyleBoxEmpty.new()
	for state in ["normal","hover","pressed","disabled"]: b.add_theme_stylebox_override(state,clear)
	var focus:=Glass.surface(Color.TRANSPARENT,30,0)
	focus.draw_center=false
	focus.border_color=Glass.ACCENT
	focus.set_border_width_all(2)
	b.add_theme_stylebox_override("focus",focus)
	pair.add_child(b)
	var glass:=Glass.pane(b,30.,HOME_GLASS)
	glass.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var content:=Control.new()
	content.mouse_filter=Control.MOUSE_FILTER_IGNORE
	b.add_child(content)
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.draw.connect(draw_tile.bind(content,friends,caption,help))
	b.mouse_entered.connect(hover_card.bind(glass,1.))
	b.mouse_exited.connect(hover_card.bind(glass,0.))
	b.pressed.connect(routine)

func hover_card(glass:ColorRect,level:float):
	if glass.has_meta(&"hover_tween"):
		var previous:Tween=glass.get_meta(&"hover_tween")
		if previous.is_valid(): previous.kill()
	var tween:=glass.create_tween()
	glass.set_meta(&"hover_tween",tween)
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(glass.material,"shader_parameter/hover",level,.2)

func draw_tile(b:Control,friends:bool,caption:String,help:String) -> void:
	var small:=b.size.y<160.
	var pad:=20. if small else 29.
	var center:=Vector2(pad+24,pad+21)
	var ink:=Glass.INK
	var glow:=Color("ffffff85")
	b.draw_circle(center,25,glow,true,-1,true)
	b.draw_circle(center,25,Color("ffffffdd"),false,1.3,true)
	var person:=center+Vector2(-4 if friends else 0,-5)
	b.draw_circle(person,5.,ink,false,2.3,true)
	b.draw_arc(person+Vector2(0,15),9.,PI+.1,TAU-.1,22,ink,2.3,true)
	if friends:
		b.draw_arc(center+Vector2(4,-5),4.6,-1.36,1.36,16,ink,2.2,true)
		b.draw_arc(center+Vector2(5,10),8.,-1.33,-.05,16,ink,2.2,true)
	var arrow:=Vector2(b.size.x-pad-17,center.y)
	b.draw_circle(arrow,18,Color("ffffff66"),true,-1,true)
	b.draw_circle(arrow,18,Color("ffffffaa"),false,1.,true)
	b.draw_line(arrow-Vector2(7,0),arrow+Vector2(6,0),INK,1.9,true)
	b.draw_polyline(PackedVector2Array([arrow+Vector2(1,-5),arrow+Vector2(6,0),arrow+Vector2(1,5)]),INK,1.9,true)
	b.draw_string(bold,Vector2(pad,b.size.y-pad-23),caption,0,-1,23 if small else 28,INK)
	var fs:=16
	while fs>11 and FONT.get_string_size(help,0,-1,fs).x>b.size.x-2*pad: fs-=1
	b.draw_string(FONT,Vector2(pad,b.size.y-pad+4),help,0,-1,fs,Glass.MUTED)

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
		if state=="hover": bg=fill.lightened(.12) if fill==PRIMARY else Color("ffffffef")
		if state=="pressed": bg=fill.darkened(.07) if fill==PRIMARY else Color("ffffff63")
		if state=="disabled": bg=Color("ffffff42")
		var decoration:=Glass.surface(bg,18,10)
		if state=="focus":
			decoration.draw_center=false
			decoration.set_border_width_all(2)
			decoration.border_color=INK
		else:
			decoration.border_color=Color(INK,.11 if state!="hover" else .22)
			if fill==PRIMARY and state in ["normal","hover"]:
				decoration.shadow_color=Color(INK,.08)
				decoration.shadow_size=6
				decoration.shadow_offset=Vector2(0,3)
		b.add_theme_stylebox_override(state,decoration)
		b.add_theme_color_override("font_"+state+"_color" if state!="normal" else "font_color",Color.WHITE if fill==PRIMARY else INK)
	b.add_theme_color_override("font_disabled_color",Color("545b60"))
	b.pressed.connect(routine)
	parent.add_child(b)
	return b

func entry(parent:Control,field:LineEdit,hint_text:String,max_chars:int) -> void:
	field.placeholder_text=hint_text
	field.max_length=max_chars
	field.custom_minimum_size.y=52.
	field.add_theme_font_size_override("font_size",19)
	Glass.edit(field,12)
	for state in ["normal","read_only"]:
		var frame:=field.get_theme_stylebox(state) as StyleBoxFlat
		if frame: frame.border_color=Color(INK,.13)
	parent.add_child(field)

func switch_page(next:Page) -> void:
	page=next
	pending=false
	home.visible=page==Page.HOME
	landing_sky.visible=home.visible
	sky.visible=not home.visible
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
	# Preserve the wide illustration on phones; keep it low on short displays.
	var art_height:=minf(w*440./1913.,h*.41)
	skyline.position=Vector2(0.,h-art_height)
	skyline.size=Vector2(w,art_height)
	var compact:=w<700 or h<550
	pair.vertical=w<700
	roles.vertical=w<530
	title.add_theme_font_size_override("font_size",clampi(floori((w-46.)/4.9),36,66 if compact else (86 if h<740 else 102)))
	subtitle.add_theme_font_size_override("font_size",18 if compact else 22)
	heading.add_theme_font_size_override("font_size",32 if w<490 else 42)
	home.add_theme_constant_override("separation",6 if compact else 10)
	pair.add_theme_constant_override("separation",14 if compact else 22)
	for b in pair.get_children(): b.custom_minimum_size.y=145 if compact else (182 if h<740 else 202)
	place_column()

func place_column() -> void:
	var landing:=page==Page.HOME
	var space:=22. if size.x<530 else 34.
	var width:=minf(size.x-(42. if landing else space*2.+28.),862. if landing else 502.)
	var height:=column.get_combined_minimum_size().y
	var top:=maxf(14. if landing else space+12.,floorf((size.y-height)*.48))
	scroller.position=Vector2(floorf((size.x-width)*.5)-18.,top)
	scroller.size=Vector2(maxf(width,1.)+36.,maxf(1.,size.y-top-(10. if landing else space+12.)))
	sheet.visible=not landing
	sheet.position=scroller.position+Vector2(18,0)-Vector2.ONE*space
	sheet.size=Vector2(width,minf(scroller.size.y,height))+Vector2.ONE*space*2.
	queue_lenses()
