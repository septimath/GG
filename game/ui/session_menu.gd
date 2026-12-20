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
const SERVER_IDS=["otradnoye-1","otradnoye-2","otradnoye-3"]
const CAPACITY=10
const NICK_PREF="user://online_nick.cfg"
const ONLINE_ACCENT=Color("285b56")
var landing_sky:=ColorRect.new()
var skyline:=TextureRect.new()
var subtitle:Label
var place:Label
const FONT=preload("res://ui/golos/GolosText.ttf")
enum Page { HOME, CHOICE, PRIVATE, HOST, JOIN }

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
var nick_row:=HBoxContainer.new()
var catalogue:=BoxContainer.new()
var server_controls:Dictionary={}
var server_data:Dictionary={}
var directory_hint:Label
var private_link:Button
var section:Label
var back_button:Button
var joining_id:=""
var player
var board:PanelContainer
var board_callback
var prev_scores:Button
var next_scores:Button
var board_page:=0
var board_timer:Timer
var scores:VBoxContainer
var score_scroll:ScrollContainer
var saved_nick:=""
var directory_answered:=false

func setup(owner_ui) -> void:
	ui=owner_ui
	bold.base_font=FONT
	bold.variation_opentype={TextServerManager.get_primary_interface().name_to_tag("weight"):650.}
	landing_sky.color=SKY_PAPER
	landing_sky.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(landing_sky)
	landing_sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	skyline.texture=SKYLINE
	skyline.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	skyline.mouse_filter=Control.MOUSE_FILTER_IGNORE
	landing_sky.add_child(skyline)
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
	tile(true,"Игра на сервере","Выберите один из трёх серверов",show_lobby)
	build_lobby()
	if OS.has_feature("web"):
		player=JavaScriptBridge.get_interface("EWPlayer")
		if player!=null:
			nick.text=player.nick
			save_nick()
			build_board()
	column.minimum_size_changed.connect(place_column)
	visibility_changed.connect(func():
		if not visible and page==Page.CHOICE: ui.request_public_directory(false))
	show_landing()

func score_row(parent:Control,who:String,minutes:String,header:=false,current:=false):
	var row:=HBoxContainer.new()
	parent.add_child(row)
	var name_label:=make_label(who,14 if header else 16,header or current)
	name_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	name_label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.tooltip_text=who
	var value:=make_label(minutes,14 if header else 16,true)
	for label in [name_label,value]:
		label.add_theme_color_override("font_color",Glass.MUTED if header else (ONLINE_ACCENT if current else INK))
		row.add_child(label)
	row.custom_minimum_size.y=28

func build_board():
	board=PanelContainer.new()
	scores=VBoxContainer.new()
	score_scroll=ScrollContainer.new()
	home.add_child(board)
	board.add_theme_stylebox_override("panel",Glass.surface(Color("ffffffda"),20,16))
	var body:=VBoxContainer.new()
	board.add_child(body)
	body.add_theme_constant_override("separation",6)
	var bar:=HBoxContainer.new()
	body.add_child(bar)
	var caption:=make_label("Время в игре",17,true)
	caption.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	bar.add_child(caption)
	prev_scores=text_action(bar,"←",func(): refresh_board(maxi(0,board_page-1)))
	next_scores=text_action(bar,"→",func(): refresh_board(board_page+1))
	for btn in [prev_scores,next_scores]:
		btn.custom_minimum_size=Vector2(44,34)
		btn.add_theme_font_size_override("font_size",20)
	prev_scores.accessibility_name="Предыдущие игроки"
	next_scores.accessibility_name="Следующие игроки"
	score_row(body,"Ник","Минуты",true)
	var line:=ColorRect.new()
	line.color=Color(INK,.12)
	line.custom_minimum_size.y=1
	body.add_child(line)
	body.add_child(score_scroll)
	score_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	score_scroll.add_child(scores)
	scores.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scores.add_theme_constant_override("separation",2)

	board_callback=JavaScriptBridge.create_callback(show_scores)
	board_timer=Timer.new()
	add_child(board_timer)
	board_timer.wait_time=30.
	board_timer.timeout.connect(func():
		if is_visible_in_tree() and home.visible: refresh_board(board_page))
	board_timer.start()

func refresh_board(index:=0):
	if player==null:return
	board_page=index
	if scores.get_child_count()==0:
		score_row(scores,"Загрузка…","")
		score_scroll.custom_minimum_size.y=30
	player.board(index,board_callback)

func show_scores(args:Array):
	var data=JSON.parse_string(args[0])
	for row in scores.get_children():
		scores.remove_child(row)
		row.queue_free()
	var valid:bool=data is Dictionary and data.get("rows") is Array
	var rows:Array=data.rows if valid else []
	prev_scores.visible=board_page>0
	next_scores.visible=valid and data.get("more",false)
	if rows.is_empty():
		score_row(scores,"Пока нет игроков" if valid else "Нет связи с таблицей","")
	for row in rows:
		score_row(scores,row[0],str(int(row[1])),false,row[0].to_lower()==str(player.nick).to_lower())
	score_scroll.custom_minimum_size.y=30*clampi(rows.size(),1,3)

func build_lobby() -> void:
	column.add_child(lobby)
	lobby.add_theme_constant_override("separation",18)
	var nav:=HBoxContainer.new()
	lobby.add_child(nav)
	back_button=action(nav,"←  Назад",go_back,PAPER)
	back_button.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
	back_button.custom_minimum_size.y=40
	var spring:=Control.new()
	spring.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	nav.add_child(spring)
	private_link=text_action(nav,"Приватная комната  →",func(): switch_page(Page.PRIVATE))
	private_link.custom_minimum_size.y=40
	section=make_label("OTRADES   ·   ОНЛАЙН",12,true)
	section.add_theme_color_override("font_color",Glass.MUTED)
	section.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	section.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	section.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	nav.add_child(section)
	heading=make_label("Игра на сервере",42,true)
	lobby.add_child(heading)
	lobby.add_child(nick_row)
	nick_row.add_theme_constant_override("separation",12)
	var nick_caption:=make_label("Никнейм",15,true)
	nick_caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	nick_row.add_child(nick_caption)
	entry(nick_row,nick,"Игрок "+str(randi_range(10,99)),22)
	nick.accessibility_name="Никнейм"
	nick.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	nick.custom_minimum_size.y=44
	var prefs:=ConfigFile.new()
	if prefs.load(NICK_PREF)==OK:
		saved_nick=str(prefs.get_value("online","nick","")).left(22)
		nick.text=saved_nick
	nick.focus_exited.connect(save_nick)
	lobby.add_child(choice)
	choice.add_theme_constant_override("separation",12)
	directory_hint=make_label("",14)
	directory_hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	directory_hint.add_theme_color_override("font_color",Glass.MUTED)
	choice.add_child(directory_hint)
	choice.add_child(catalogue)
	catalogue.add_theme_constant_override("separation",14)
	for i in SERVER_IDS.size():
		build_server_card(SERVER_IDS[i],"Отрадное №"+str(i+1))
	lobby.add_child(roles)
	roles.add_theme_constant_override("separation",12)
	action(roles,"Создать комнату",start_host,PAPER)
	action(roles,"Вступить по коду",start_join,PAPER)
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

func text_action(parent:Control,caption:String,routine:Callable) -> Button:
	var b:=Button.new()
	b.text=caption
	b.add_theme_font_override("font",bold)
	b.add_theme_font_size_override("font_size",14)
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.custom_minimum_size.y=42
	var normal:=StyleBoxEmpty.new()
	normal.content_margin_left=3
	normal.content_margin_right=3
	for state in ["normal","hover","pressed","disabled"]:
		b.add_theme_stylebox_override(state,normal)
	var focus:=Glass.surface(Color.TRANSPARENT,4,3)
	focus.draw_center=false
	focus.border_color=ONLINE_ACCENT
	focus.set_border_width_all(2)
	b.add_theme_stylebox_override("focus",focus)
	for state in ["font_color","font_hover_color","font_focus_color","font_pressed_color"]:
		b.add_theme_color_override(state,ONLINE_ACCENT if state!="font_hover_color" else INK)
	b.pressed.connect(routine)
	parent.add_child(b)
	return b

func build_server_card(id:String, name:String) -> void:
	var card:=PanelContainer.new()
	card.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var panel:=Glass.surface(Color("ffffffa6"),16,16)
	panel.border_color=Color(INK,.13)
	panel.shadow_size=0
	card.add_theme_stylebox_override("panel",panel)
	catalogue.add_child(card)
	var content:=VBoxContainer.new()
	content.add_theme_constant_override("separation",9)
	card.add_child(content)
	var top:=HBoxContainer.new()
	top.add_theme_constant_override("separation",8)
	content.add_child(top)
	var title_label:=make_label(name,18,true)
	title_label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	title_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	top.add_child(title_label)
	var count:=make_label("—/10",16,true)
	count.custom_minimum_size.x=45
	count.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	top.add_child(count)
	var ping:=make_label("Пинг  —",13)
	ping.add_theme_color_override("font_color",Glass.MUTED)
	content.add_child(ping)
	var rule:=ColorRect.new()
	rule.color=Color(INK,.15)
	rule.custom_minimum_size.y=1
	rule.mouse_filter=Control.MOUSE_FILTER_IGNORE
	content.add_child(rule)
	var roster_scroll:=ScrollContainer.new()
	roster_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	roster_scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO
	roster_scroll.custom_minimum_size.y=210
	content.add_child(roster_scroll)
	var list:=VBoxContainer.new()
	list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation",0)
	roster_scroll.add_child(list)
	var roster_hint:=make_label("",14)
	roster_hint.add_theme_color_override("font_color",Glass.MUTED)
	list.add_child(roster_hint)
	var rows:Array[HBoxContainer]=[]
	for i in CAPACITY:
		var line:=HBoxContainer.new()
		line.custom_minimum_size.y=21
		line.add_theme_constant_override("separation",8)
		list.add_child(line)
		var sign:=Control.new()
		sign.custom_minimum_size=Vector2(13,16)
		sign.mouse_filter=Control.MOUSE_FILTER_PASS
		sign.tooltip_text="Администратор"
		sign.accessibility_name="Администратор"
		sign.draw.connect(draw_admin_sign.bind(sign))
		line.add_child(sign)
		var label:=make_label("",14)
		label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		line.add_child(label)
		rows.append(line)
	var b:=action(content,"Войти",join_public.bind(id),PRIMARY)
	b.custom_minimum_size.y=44
	b.add_theme_font_size_override("font_size",15)
	server_controls[id]={"title":title_label,"default_name":name,"count":count,"ping":ping,
		"roster_hint":roster_hint,"rows":rows,"button":b,"scroll":roster_scroll,
		"content":content,"panel":panel}

func draw_admin_sign(item:Control) -> void:
	var y:=item.size.y*.5
	item.draw_polyline(PackedVector2Array([
		Vector2(1,y-4),Vector2(4,y-1),Vector2(6.5,y-5),Vector2(9,y-1),
		Vector2(12,y-4),Vector2(10.5,y+4),Vector2(2.5,y+4),Vector2(1,y-4)
	]),ONLINE_ACCENT,1.15,true)

func directory_state(servers:Array) -> void:
	if page!=Page.CHOICE or not visible: return
	server_data.clear()
	directory_answered=true
	for raw in servers:
		if not raw is Dictionary: continue
		var id:=str(raw.get("id",""))
		if id in SERVER_IDS: server_data[id]=raw
	render_directory()

func render_directory() -> void:
	for id in SERVER_IDS:
		var data:Dictionary=server_data.get(id,{})
		var card:Dictionary=server_controls[id]
		var fallback:="offline" if directory_answered else "loading"
		if data.get("available",false)==true: fallback="online"
		var state:=str(data.get("status",fallback))
		var available:=state=="online"
		var raw_count=data.get("count",null)
		var has_count:bool=raw_count is int or raw_count is float
		var count:=clampi(int(raw_count),0,CAPACITY) if has_count else 0
		card.title.text=str(data.get("name",card.default_name)).strip_edges().left(36)
		if card.title.text.is_empty(): card.title.text=card.default_name
		card.count.text=(str(count) if available and has_count else "—")+"/"+str(CAPACITY)
		var rtt=data.get("ping",null)
		var measured:bool=available and (rtt is int or rtt is float) and rtt>=0.0 and rtt<60000.0
		card.ping.text="Пинг  "+(str(roundi(float(rtt)))+" мс" if measured else "—")
		var people:Array=[]
		if available and data.get("players",[]) is Array: people=data.get("players",[])
		card.roster_hint.visible=people.is_empty()
		card.roster_hint.text="Пока никого" if available else ("Нет связи" if state=="offline" else "Загрузка…")
		for i in CAPACITY:
			var row:HBoxContainer=card.rows[i]
			row.visible=i<people.size() and people[i] is Dictionary
			if not row.visible: continue
			var guest:Dictionary=people[i]
			var label:Label=row.get_child(1)
			label.text=str(guest.get("nick","")).replace("
"," ").replace("
"," ").left(24)
			var is_admin:bool=bool(guest.get("admin",false))
			row.get_child(0).visible=is_admin
			label.accessibility_name=label.text+(", администратор" if is_admin else "")
		var b:Button=card.button
		var full:=available and count>=CAPACITY
		b.disabled=pending or not available or full
		b.mouse_default_cursor_shape=Control.CURSOR_ARROW if b.disabled else Control.CURSOR_POINTING_HAND
		b.text="Подключение…" if pending and joining_id==id else ("Заполнен" if full else ("Войти" if available else ("Недоступен" if state=="offline" else "Проверяем…")))
		b.accessibility_name=b.text+", "+card.title.text
	private_link.disabled=pending
	nick.editable=not pending
	directory_hint.visible=not directory_hint.text.is_empty()

func join_public(id:String) -> void:
	if page!=Page.CHOICE or pending or not id in SERVER_IDS: return
	if (server_controls[id].button as Button).disabled: return
	save_nick()
	joining_id=id
	pending=true
	directory_hint.text="Подключение к серверу…"
	directory_hint.add_theme_color_override("font_color",Glass.MUTED)
	render_directory()
	ui.request_public_online(nickname(),id)

func save_nick() -> void:
	var value:=nick.text.strip_edges()
	if player!=null:
		player.select(value)
		value=player.nick
		nick.text=value
	if value==saved_nick: return
	var prefs:=ConfigFile.new()
	prefs.set_value("online","nick",value)
	if prefs.save(NICK_PREF)==OK: saved_nick=value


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
	var previous:=page
	if previous==Page.CHOICE:
		ui.request_public_directory(false)
	page=next
	pending=false
	joining_id=""
	home.visible=page==Page.HOME
	lobby.visible=not home.visible
	nick_row.visible=page in [Page.CHOICE,Page.PRIVATE]
	nick.editable=true
	choice.visible=page==Page.CHOICE
	private_link.visible=page==Page.CHOICE
	section.visible=page!=Page.CHOICE
	private_link.disabled=false
	roles.visible=page==Page.PRIVATE
	room.visible=page in [Page.HOST,Page.JOIN]
	heading.text=["","Игра на сервере","Приватная комната","Ваш код","Введите код"][page]
	code.clear()
	code.editable=page==Page.JOIN
	code.placeholder_text="••••" if code.editable else "····"
	retry.hide()
	connect_btn.show()
	set_connect_enabled(false)
	scroller.scroll_vertical=0
	fit(size.x,size.y)
	if page==Page.CHOICE:
		directory_answered=false
		server_data.clear()
		directory_hint.text=""
		render_directory()
		ui.request_public_directory(true)

func show_landing() -> void:
	var leave:=page!=Page.HOME
	save_nick()
	refresh_board()
	switch_page(Page.HOME)
	if leave: ui.close_online_lobby()
	print("EW MODE MENU")

func show_lobby() -> void:
	switch_page(Page.CHOICE)
	print("EW MODE LOBBY")

func go_back() -> void:
	if page==Page.CHOICE:
		show_landing()
	elif page==Page.PRIVATE:
		show_lobby()
	else:
		switch_page(Page.PRIVATE)
		ui.close_online_lobby()

func nickname() -> String:
	var name_text:=nick.text.strip_edges()
	return nick.placeholder_text if name_text.is_empty() else name_text

func start_host() -> void:
	save_nick()
	switch_page(Page.HOST)
	ui.request_online(true,nickname(),"")

func start_join() -> void:
	save_nick()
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
	if not visible: return
	if page==Page.CHOICE:
		if joining_id.is_empty(): return
		pending=state=="connecting"
		match state:
			"connecting":
				directory_hint.text="Подключение к серверу…"
			"ready":
				joining_id=""
				ui.open_online_world()
				return
			_:
				joining_id=""
				directory_hint.text=message if not message.is_empty() else "Не удалось подключиться. Попробуйте ещё раз."
				directory_hint.add_theme_color_override("font_color",BROWN)
		render_directory()
		return
	if page not in [Page.HOST,Page.JOIN]: return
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
	var compact_catalogue:=w<735
	var short:=h<535
	catalogue.vertical=compact_catalogue
	catalogue.add_theme_constant_override("separation",10 if short else 14)
	lobby.add_theme_constant_override("separation",8 if short else 15)
	choice.add_theme_constant_override("separation",6 if short else 11)
	for card in server_controls.values():
		card.scroll.custom_minimum_size.y=79 if short else (101 if compact_catalogue else 210)
		card.content.add_theme_constant_override("separation",6 if short else 9)
		card.panel.set_content_margin_all(10 if short else 16)
		card.button.custom_minimum_size.y=43 if short else 44
	nick_row.custom_minimum_size.y=40 if short else 44
	nick.custom_minimum_size.y=40 if short else 44
	title.add_theme_font_size_override("font_size",clampi(floori((w-46.)/4.9),36,66 if compact else (86 if h<740 else 102)))
	subtitle.add_theme_font_size_override("font_size",18 if compact else 22)
	heading.add_theme_font_size_override("font_size",30 if h<535 else (32 if w<490 else 42))
	home.add_theme_constant_override("separation",6 if compact else 10)
	pair.add_theme_constant_override("separation",14 if compact else 22)
	for b in pair.get_children(): b.custom_minimum_size.y=145 if compact else (182 if h<740 else 202)
	place_column()

func place_column() -> void:
	var landing:=page==Page.HOME
	var browse:=page==Page.CHOICE
	var space:=16. if size.x<530 else 30.
	var preferred:=862. if landing else (900. if browse else 514.)
	var width:=minf(size.x-2.*space,preferred)
	var height:=column.get_combined_minimum_size().y
	var floor_top:=12. if landing or size.y<535 else 18.
	var top:=maxf(floor_top,floorf((size.y-height)*(.42 if browse else .48)))
	scroller.position=Vector2(floorf((size.x-width)*.5)-18.,top)
	scroller.size=Vector2(maxf(width,1.)+36.,maxf(1.,size.y-top-10.))
