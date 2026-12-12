extends Control

const INK=Color("24313a")
const PAPER=Color("f4efdf")
const GOLD=Color("cfb875")
const STEEL=Color("b2c3c7")
const RULE=Color("323c40")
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
	column.add_child(title)
	column.add_child(make_label("Одна карта. Свой маршрут.",19))
	column.add_child(rule())
	column.add_child(pair)
	pair.add_theme_constant_override("separation",12)
	tile(pair,"01  /  СОЛО","Singleplayer","Город в своём темпе",ui.open_singleplayer,GOLD)
	tile(pair,"02  /  ВМЕСТЕ","Multiplayer","Комната для друзей",show_lobby,STEEL)
	column.add_child(lobby)
	lobby.add_theme_constant_override("separation",10)
	action(lobby,"Назад к выбору режима",show_landing,PAPER)
	lobby.add_child(make_label("Multiplayer  /  Лобби",27))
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
	var margin:=Vector2(8,8)
	draw_rect(Rect2(margin,size-margin*2.),INK,false,2.)
	if not landing or size.y<535.: return
	var width=minf(size.x-36.,620.)
	var top=maxf(14.,(size.y-610.)*.50)
	var map_height:=clampf(size.y-top-(313. if size.x>=570. else 453.),62.,200.)
	var map_rect:=Rect2(Vector2((size.x-width)*.5,size.y-map_height-24.),Vector2(width,map_height))
	draw_rect(map_rect,Color("e9e5d8"))
	var grid:=Color("c7c5b8")
	for i in 16:
		var x:=map_rect.position.x+float(i)*map_rect.size.x/16.
		draw_line(Vector2(x,map_rect.position.y),Vector2(x,map_rect.end.y),grid,1.)
	for i in 8:
		var y:=map_rect.position.y+float(i)*map_rect.size.y/8.
		draw_line(Vector2(map_rect.position.x,y),Vector2(map_rect.end.x,y),grid,1.)
	lane(map_rect,[Vector2(.04,.72),Vector2(.41,.70),Vector2(.54,.30),Vector2(.93,.30)],INK,2.5)
	lane(map_rect,[Vector2(.59,.08),Vector2(.56,.58),Vector2(.83,.84),Vector2(.96,.84)],Color("75898b"),2.5)
	lane(map_rect,[Vector2(.12,.36),Vector2(.26,.35),Vector2(.41,.70),Vector2(.48,.89)],Color("9c8852"),2.5)
	for loc in [Vector2(.26,.35),Vector2(.41,.70),Vector2(.56,.47),Vector2(.83,.84),Vector2(.93,.30)]:
		var m:Vector2=map_rect.position+map_rect.size*loc
		draw_rect(Rect2(m-Vector2(4,4),Vector2(8,8)),GOLD)
		draw_rect(Rect2(m-Vector2(4,4),Vector2(8,8)),INK,false,1.)
	draw_rect(map_rect,INK,false,2.)
	draw_string(ThemeDB.fallback_font,map_rect.position+Vector2(10.,18.),"СВАО   /   СХЕМА МАРШРУТОВ",HORIZONTAL_ALIGNMENT_LEFT,-1.,11,INK)

func lane(block:Rect2,stops:Array,color:Color,thickness:float) -> void:
	var points:=PackedVector2Array()
	for stop:Vector2 in stops: points.append(block.position+block.size*stop)
	draw_polyline(points,color,thickness,true)
