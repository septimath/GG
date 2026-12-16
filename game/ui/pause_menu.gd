extends Control
## Canvas-only scrim: vertex-colored quads, no captured screen or blur.
const Style=preload("res://ui/pause_style.gd")
const INK=Style.INK
const QUIET=Style.QUIET
const ACCENT=Style.ACCENT
var ui
var page:=""
var scroll:=ScrollContainer.new()
var body:=VBoxContainer.new()
var context:Label
var rows:={}
var players_panel:VBoxContainer
var subtitle:Label
var world_panel:VBoxContainer
var notice:Label
var world_fields:={}
var resume:Button
var quit:VBoxContainer
var sub_scrolls:Dictionary={}
var previous_players:Array=[]
var players_fit_width:=0.

func setup(interface):
	ui=interface
	mouse_filter=Control.MOUSE_FILTER_STOP
	add_child(scroll)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus=true
	scroll.add_child(body)
	body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation",3)
	context=_line(body,"",13,QUIET)
	var title=_line(body,"OTRADES",58,INK)
	title.add_theme_font_override("font",ui.semibold)
	_gap(body,17)
	resume=_action(body,"Продолжить",func():ui.root.menu(false))
	rows.players=_action(body,"Игроки",show_page.bind("players"))
	rows.map=_action(body,"Карта",ui.root.show_map)
	rows.settings=_action(body,"Настройки",show_page.bind("settings"))
	rows.world=_action(body,"Мир сервера",show_page.bind("world"))
	rows.exit=_action(body,"В главное меню",show_page.bind("exit"))
	players_panel=_subpage("Игроки")
	subtitle=_line(players_panel,"",15,QUIET)
	world_panel=_subpage("Мир сервера")
	notice=_line(world_panel,"",15,QUIET)
	notice.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	_gap(world_panel,7)
	for key in ui.WORLD_KEYS:
		var source:OptionButton=ui.choices.get(key)
		if source==null and key not in ["cars","aircraft"]: continue
		var title_:String="Личные машины" if key=="cars" else ("Личная авиация" if key=="aircraft" else ui.choice_names.get(key,key))
		var row:=HBoxContainer.new()
		if key in ["light","traffic","cars"]:
			if key!="light":
				_gap(world_panel,5)
				Style.rule(world_panel)
			var section:=_line(world_panel,{"light":"Время и погода","traffic":"Город","cars":"Правила транспорта"}[key],13,ACCENT)
			section.add_theme_font_override("font",ui.semibold)
		world_panel.add_child(row)
		row.add_theme_constant_override("separation",12)
		var text:=_line(row,title_,15,INK)
		text.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		text.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		var entry:=OptionButton.new()
		entry.custom_minimum_size=Vector2(130,40)
		entry.accessibility_name=title_
		entry.fit_to_longest_item=false
		entry.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		entry.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		entry.size_flags_stretch_ratio=1.29
		entry.add_theme_font_size_override("font_size",14)
		Style.field(entry)
		if key in ["cars","aircraft"]:
			entry.add_item("Запрещены")
			entry.add_item("Разрешены")
		else:
			for i in source.item_count: entry.add_item(source.get_item_text(i))
		row.add_child(entry)
		entry.item_selected.connect(_choose.bind(key))
		world_fields[key]=entry
	quit=_subpage("В главное меню")
	_line(quit,"Текущая прогулка завершится.",15,QUIET)
	_action(quit,"Выйти",_leave)
	hide()

func _draw():
	for band in [[0.,.31,.84,.76],[.31,.68,.76,.21],[.68,1.,.21,0.]]:
		var a:=Color(.045,.064,.071,band[2])
		var b:=Color(.045,.064,.071,band[3])
		var end:=.82 if size.x>=700. else 1.75
		var x0:=size.x*minf(1.,band[0]*end)
		var x1:=size.x*minf(1.,band[1]*end)
		if x1-x0<.01: continue
		if band[1]*end>1.: b=a.lerp(b,(1./end-band[0])/(band[1]-band[0]))
		draw_polygon(PackedVector2Array([Vector2(x0,0.),Vector2(x1,0.),Vector2(x1,size.y),Vector2(x0,size.y)]),PackedColorArray([a,b,b,a]))

func _line(parent:Control,value:String,fs:int,color:Color)->Label:
	var item:=Label.new()
	item.text=value
	Style.ink(item,color)
	item.add_theme_font_size_override("font_size",fs)
	item.mouse_filter=Control.MOUSE_FILTER_IGNORE
	item.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	item.custom_minimum_size.y=fs+5
	parent.add_child(item)
	return item

func _gap(parent:Control,h:float):
	var gap:=Control.new()
	gap.custom_minimum_size.y=h
	gap.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(gap)

func _surface(mark:bool,filled:=false,left:=13)->StyleBoxFlat:
	var box:=StyleBoxFlat.new()
	box.bg_color=Color("ffffff12") if filled else Color.TRANSPARENT
	box.border_color=ACCENT
	box.border_width_left=2 if mark else 0
	box.content_margin_left=left
	box.content_margin_right=8
	box.content_margin_top=3
	box.content_margin_bottom=3
	return box

func _style(item:Button,plain:bool):
	for state in ["normal","hover","pressed","hover_pressed","focus","disabled"]:
		item.add_theme_stylebox_override(state,_surface(state in ["hover","pressed","hover_pressed","focus"],not plain and state!="focus",13 if plain else 8))
	item.add_theme_color_override("font_color",INK)
	item.add_theme_color_override("font_hover_color",ACCENT)
	item.add_theme_color_override("font_pressed_color",ACCENT)
	item.add_theme_color_override("font_focus_color",ACCENT)
	item.add_theme_color_override("font_disabled_color",QUIET)
	item.mouse_default_cursor_shape=CURSOR_POINTING_HAND

func _action(parent:Control,value:String,invoke:Callable)->Button:
	var item:=Button.new()
	item.text=value
	item.alignment=HORIZONTAL_ALIGNMENT_LEFT
	item.custom_minimum_size.y=42
	item.add_theme_font_size_override("font_size",20)
	item.clip_text=true
	_style(item,true)
	parent.add_child(item)
	item.pressed.connect(invoke)
	return item

func _subpage(value:String)->VBoxContainer:
	var panel:=VBoxContainer.new()
	panel.add_theme_constant_override("separation",4)
	panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var back:=_action(panel,"‹   Назад",show_page.bind("main"))
	back.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
	back.custom_minimum_size.y=33.
	back.add_theme_font_size_override("font_size",15)
	panel.set_meta("back",back)
	_gap(panel,1)
	var heading:=_line(panel,value,42,INK)
	heading.add_theme_font_override("font",ui.semibold)
	panel.set_meta("title",heading)
	_gap(panel,8)
	var area:=ScrollContainer.new()
	area.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	area.follow_focus=true
	Style.slim_scroll(area)
	add_child(area)
	area.add_child(panel)
	area.hide()
	sub_scrolls[panel]=area
	return panel

func _choose(index:int,key:String):
	var is_policy:=key in ["cars","aircraft"]
	var value:Variant=(index==1) if is_policy else index
	ui.server_world_requested.emit(key,value)
	# The server's acknowledged snapshot, not an optimistic selection, wins.
	update_world()

func _leave():
	ui.open_modes()
	ui.close_online_lobby()

func show_page(next:String):
	page=next
	show()
	scroll.visible=page=="main"
	sub_scrolls[players_panel].visible=page=="players"
	sub_scrolls[world_panel].visible=page=="world"
	sub_scrolls[quit].visible=page=="exit"
	ui.show_settings(page=="settings")
	if page=="main": scroll.scroll_vertical=0
	var online:bool=ui.root.online.connected
	rows.players.visible=online
	rows.world.visible=online and bool(ui.public_world.get("public",false))
	context.text=ui.server_context() if online else "МОСКВА  /  СВАО     ·     ОДИНОЧНАЯ ИГРА"
	_update_positions()
	match page:
		"main": resume.grab_focus()
		"players": refresh_players(); players_panel.get_meta("back").grab_focus()
		"world": update_world(); world_panel.get_meta("back").grab_focus()
		"settings": ui.settings_back.grab_focus()
		"exit": quit.get_meta("back").grab_focus()

func close():
	page=""
	ui.show_settings(false)
	hide()

func fit(w:float,h:float):
	size=Vector2(w,h)
	_update_positions()
	queue_redraw()

func _update_positions():
	if not is_instance_valid(ui): return
	var margin:=clampf(size.x*.052,17.,76.)
	var width:=minf(size.x-2.*margin,maxf(345.,size.x*.39))
	var y:=clampf(size.y*.15,16.,110.) if page=="main" else clampf(size.y*.07,12.,54.)
	scroll.position=Vector2(margin,y)
	scroll.size=Vector2(width,maxf(1.,size.y-y-12.))
	context.visible=size.y>270.
	body.get_child(1).add_theme_font_size_override("font_size",roundi(clampf(size.x*.058,35.,70.)))
	if not is_equal_approx(players_fit_width,width):
		players_fit_width=width
		previous_players=[null]
		if page=="players": refresh_players()
	# Use a scroll viewport for peer and world rows, including landscape phones.
	for key in sub_scrolls:
		var area:ScrollContainer=sub_scrolls[key]
		area.position=Vector2(margin,y)
		area.size=Vector2(minf(width,460.) if key==world_panel else width,maxf(1.,size.y-y-12.))
		key.get_meta("title").add_theme_font_size_override("font_size",32 if size.y<425. else 42)
	ui.settings_layout(margin,y,minf(width,460.),maxf(1.,size.y-y-12.))

func refresh_players():
	if page!="players": return
	var players:Array=[]
	for player in ui.online_players:
		if not player is Dictionary: continue
		var distance:=float(player.get("distance",-1.))
		players.append([
			str(player.get("name","Игрок")).left(24),bool(player.get("admin",false)),
			"Вы" if player.get("local",false) else ("На карте" if distance<0. else "%d м"%roundi(distance)),
		])
	subtitle.text="%s  ·  %d в игре"%[ui.server_context(),players.size()]
	if previous_players==players: return
	previous_players=players
	for node in players_panel.get_children().slice(5):
		players_panel.remove_child(node)
		node.queue_free()
	for player in players:
		var row:=HBoxContainer.new()
		players_panel.add_child(row)
		var name_:String=player[0]
		var nick:=_line(row,name_,16,INK)
		var name_width:=nick.get_theme_font("font").get_string_size(name_,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x
		nick.custom_minimum_size.x=minf(ceilf(name_width)+1.,maxf(75.,players_fit_width-116.))
		if player[1]: _admin_mark(row)
		var spacer:=Control.new()
		spacer.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		spacer.mouse_filter=Control.MOUSE_FILTER_IGNORE
		row.add_child(spacer)
		_line(row,player[2],14,QUIET)

func update_world():
	if not is_instance_valid(notice): return
	if page=="world" and not ui.public_world.get("public",false):
		show_page("main")
		return
	var can_edit:bool=ui.public_world.get("admin",false)
	var values:Dictionary=ui.public_world.get("settings",{})
	notice.text="Изменения видны всем игрокам." if can_edit else "Меняет администратор"
	for key in world_fields:
		var entry:OptionButton=world_fields[key]
		entry.disabled=not can_edit or not values.has(key)
		if not values.has(key):
			entry.select(-1)
		elif key in ["cars","aircraft"]:
			entry.select(int(bool(values[key])))
		else:
			entry.select(clampi(int(values[key]),0,entry.item_count-1))

func _admin_mark(row:HBoxContainer):
	var mark:=Control.new()
	mark.custom_minimum_size=Vector2(17.,22.)
	mark.tooltip_text="Администратор"
	mark.accessibility_name="Администратор"
	mark.mouse_filter=Control.MOUSE_FILTER_PASS
	row.add_child(mark)
	mark.draw.connect(func():
		var middle:=mark.size*.5
		var d:=Vector2(5.,6.)
		mark.draw_polyline(PackedVector2Array([
			middle+Vector2(0.,-d.y),middle+Vector2(d.x,0.),
			middle+Vector2(0.,d.y),middle+Vector2(-d.x,0.),middle+Vector2(0.,-d.y)
		]),ACCENT,1.25,true)
		mark.draw_circle(middle,1.3,ACCENT,true,-1.,true)
	)
