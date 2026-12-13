extends Control

const INK=Color("142f3e")
const PAPER=Color("f2f4ed")
const GOLD=Color("f7be60")
const STEEL=Color("8cd6c0")
const RULE=Color("95a9a6")
const BROWN=Color("9b403b")

var ui
var scroller:=ScrollContainer.new()
var column:=VBoxContainer.new()
var pair:=BoxContainer.new()
var lobby:=VBoxContainer.new()
var nick:=LineEdit.new()
var code:=LineEdit.new()
var hint:Label
var go:Button
var host_btn:Button
var join_btn:Button
var title:Label
var landing=true

func setup(owner_ui) -> void:
	ui=owner_ui
	add_child(scroller)
	scroller.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroller.add_child(column)
	column.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation",10)
	column.add_child(make_label("МОСКВА   /   СЕВЕРО-ВОСТОК",14))
	title=make_label("EarthWalk",59)
	var heading:=FontVariation.new()
	heading.base_font=preload("res://ui/golos/GolosText.ttf")
	heading.variation_opentype={TextServerManager.get_primary_interface().name_to_tag("weight"):800.}
	title.add_theme_font_override("font",heading)
	column.add_child(title)
	column.add_child(make_label("Отрадное и окрестности",19))
	column.add_child(rule())
	column.add_child(pair)
	pair.add_theme_constant_override("separation",12)
	tile(pair,"01    /    ПРОГУЛКА","Играть одному","Пешком, за рулём или в полёте",ui.open_singleplayer,GOLD)
	tile(pair,"02    /    ОНЛАЙН","С друзьями","Создать комнату или войти",show_lobby,STEEL)
	column.add_child(lobby)
	lobby.add_theme_constant_override("separation",10)
	action(lobby,"Назад к выбору режима",show_landing,PAPER)
	lobby.add_child(make_label("Игровая комната",27))
	lobby.add_child(make_label("Введите никнейм",15))
	entry(lobby,nick,"Имя игрока",24)
	lobby.add_child(make_label("Код лобби",15))
	entry(lobby,code,"4 цифры для подключения",4)
	code.text_submitted.connect(func(_value): request(false))
	var row:=BoxContainer.new()
	row.add_theme_constant_override("separation",10)
	lobby.add_child(row)
	host_btn=action(row,"Создать лобби",request.bind(true),GOLD)
	join_btn=action(row,"Подключиться",request.bind(false),STEEL)
	hint=make_label("",15)
	hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	lobby.add_child(hint)
	go=action(lobby,"Войти в город",ui.open_online_world,GOLD)
	go.hide()
	show_landing()

func make_label(value:String, font_size:int) -> Label:
	var l:=Label.new()
	l.text=value
	l.add_theme_color_override("font_color",INK)
	l.add_theme_font_size_override("font_size",font_size)
	return l

func rule() -> ColorRect:
	var l:=ColorRect.new()
	l.color=RULE
	l.custom_minimum_size.y=2
	return l

func tile(parent:Control,badge:String, name_text:String, help:String, routine:Callable, fill:Color) -> void:
	var shell:=PanelContainer.new()
	parent.add_child(shell)
	shell.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	shell.add_theme_stylebox_override("panel",ui.style(fill,0,14))
	var inside:=VBoxContainer.new()
	inside.add_theme_constant_override("separation",4)
	shell.add_child(inside)
	inside.add_child(make_label(badge,12))
	var b:=action(inside,name_text,routine,PAPER)
	b.alignment=HORIZONTAL_ALIGNMENT_LEFT
	inside.add_child(make_label(help,14))

func action(parent:Control,value:String,routine:Callable,fill:Color) -> Button:
	var b:=Button.new()
	b.text=value
	b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y=41.
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size",16)
	for state in ["normal","hover","pressed","disabled","focus"]:
		var bg:=fill
		if state=="hover": bg=fill.lightened(.10)
		if state=="pressed" or state=="disabled": bg=fill.darkened(.13)
		var decoration:StyleBoxFlat=ui.style(bg,0,8)
		if state=="focus":
			decoration.draw_center=false
			decoration.border_color=Color("7a4f33")
		b.add_theme_stylebox_override(state,decoration)
		b.add_theme_color_override("font_"+state+"_color" if state!="normal" else "font_color",INK)
	b.pressed.connect(routine)
	parent.add_child(b)
	return b

func entry(parent:Control,field:LineEdit,hint_text:String,max_chars:int) -> void:
	field.placeholder_text=hint_text
	field.max_length=max_chars
	field.custom_minimum_size.y=43.
	field.add_theme_stylebox_override("normal",ui.style(PAPER,0,10))
	field.add_theme_stylebox_override("focus",ui.style(Color.WHITE,0,10))
	field.add_theme_color_override("font_color",INK)
	field.add_theme_color_override("font_placeholder_color",INK.darkened(.1).lightened(.24))
	field.add_theme_color_override("caret_color",INK)
	parent.add_child(field)

func show_landing() -> void:
	if not landing: ui.close_online_lobby()
	landing=true
	pair.show()
	lobby.hide()
	queue_redraw()
	scroller.scroll_vertical=0
	print("EW MODE MENU")

func show_lobby() -> void:
	landing=false
	pair.hide()
	lobby.show()
	queue_redraw()
	go.hide()
	hint.text="Создайте комнату или введите код друга."
	hint.add_theme_color_override("font_color",INK)
	host_btn.disabled=false
	join_btn.disabled=false
	print("EW MODE LOBBY")

func request(make_room:bool) -> void:
	var username:=nick.text.strip_edges()
	var number:=code.text.strip_edges()
	if username.is_empty():
		network_state("error","Введите никнейм")
		nick.grab_focus()
		return
	var digits:=number.length()==4
	for i in number.length():
		var ascii:=number.unicode_at(i)
		digits=digits and ascii>=48 and ascii<=57
	if not make_room and not digits:
		network_state("error","Код должен состоять из четырёх цифр")
		code.grab_focus()
		return
	ui.request_online(make_room,username,number)

func network_state(state:String, message:String, room_code:String="") -> void:
	match state:
		"connecting":
			host_btn.disabled=true
			join_btn.disabled=true
			go.hide()
			hint.text=message if not message.is_empty() else "Подключаемся…"
		"ready":
			host_btn.disabled=true
			join_btn.disabled=true
			go.show()
			hint.text="КОМНАТА   "+room_code+"   /   "+(message if not message.is_empty() else "Поделитесь кодом с другом")
		_:
			host_btn.disabled=false
			join_btn.disabled=false
			go.hide()
			hint.text=message
	hint.add_theme_color_override("font_color",BROWN if state=="error" else INK)

func fit(w:float,h:float) -> void:
	size=Vector2(w,h)
	var width=minf(w-36.,620.)
	var top=maxf(14.,(h-610.)*.50)
	scroller.position=Vector2((w-width)*.50,top)
	scroller.size=Vector2(width,h-top-16.)
	pair.vertical=w<570
	title.add_theme_font_size_override("font_size",46 if w<520 else 59)
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),PAPER)
	if not landing: return
	var base:=size.y
	var depth:=minf(base*.405,base-(maxf(14.,(base-610.)*.5)+(319. if size.x>=570 else 469.)))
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
