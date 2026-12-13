extends Control
## One touch ID per stick or action. UI overlays and keyboard input remain independent.
const FONT=preload("res://ui/golos/GolosText.ttf")
const NONE=-1
const STICK=56.
const INK=Color("f9fbfa")
const PANEL=Color("172a37ac")
const LINE=Color("eff7f78c")
const HIGHLIGHT=Color("bce5dfdd")
var game
var enabled:=false
var mode:=0 # 1 walk, 2 free flight, 3 car, 4 plane, 5 jet, 6 helicopter, 7 FORT
var unit:=1.
var anchors:=[Vector2.ZERO,Vector2.ZERO]
var stick_id:=[NONE,NONE]
var deflections:=[Vector2.ZERO,Vector2.ZERO]
var axes:=[Vector2.ZERO,Vector2.ZERO]
var buttons:Array[Dictionary]=[]
var button_ids:Dictionary={}
var look_id:=NONE
var coach:=true
var idle_style:=StyleBoxFlat.new()
var pressed_style:=StyleBoxFlat.new()

func setup(root,available:bool):
	game=root
	enabled=available
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	hide()

func available() -> bool:
	return enabled and game.active and not game.ui.options.visible and not game.ui.transport_picker.visible and not game.ui.guide.visible and not game.ui.hud.get_node("Facade").visible

func current_mode() -> int:
	if game.plane.active: return 4+game.plane.selected
	if game.driving: return 3
	if game.mall.active: return 7
	if game.flying: return 2
	return 1

func sync():
	if not enabled: return
	if not available():
		if visible:
			clear()
			hide()
		return
	var next:=current_mode()
	if next!=mode:
		clear()
		mode=next
		place()
	if not visible:
		place()
		show()

func fit(w:float,h:float):
	size=Vector2(w,h)
	unit=clampf(minf(w/375.,h/350.),.71,1.65)
	for style:StyleBoxFlat in [idle_style,pressed_style]:
		style.bg_color=HIGHLIGHT if style==pressed_style else PANEL
		style.border_color=LINE
		style.set_border_width_all(1)
		style.set_corner_radius_all(roundi(13.*unit))
	clear()
	place()

func action_button(key:int,title:String,r:Rect2,hold:=false):
	buttons.append({"key":key,"title":title,"rect":r,"hold":hold})

func place():
	anchors=[Vector2(76.,-83.)*unit+Vector2(0,size.y),Vector2(-76.,-83.)*unit+size]
	buttons.clear()
	var top:Array=[["Карта",KEY_M],["Камера",KEY_V],["Сесть" if mode in [1,2] else ("Вход" if mode==7 else "Выйти"),KEY_E]]
	if mode==7: top.append(["FORT",KEY_J])
	var w:=minf((size.x-20.*unit-5.*unit*(top.size()-1))/top.size(),89.*unit)
	for i in top.size():
		var x:float=(size.x-(w*top.size()+5.*unit*(top.size()-1)))*.5+i*(w+5.*unit)
		action_button(top[i][1],top[i][0],Rect2(x,65.*unit,w,44.*unit))
	var left:Array=[]
	var right:Array=[]
	match mode:
		1:
			left=[["Авто",KEY_G],["Авиа",KEY_B]]
			right=[["Прыжок",KEY_SPACE],["Бег",KEY_SHIFT,true],["Полёт",KEY_F]]
		2:
			left=[["Вверх",KEY_SPACE,true],["Вниз",KEY_SHIFT,true]]
			right=[["Ускор.",KEY_CTRL,true],["На землю",KEY_F]]
		3:
			left=[["Фары",KEY_H],["Сброс",KEY_R]]
			right=[["Дрифт",KEY_SPACE,true]]
			if game.ui.settings.model==2: right.append(["Нитро",KEY_SHIFT,true])
		4,5:
			left=[["Посадка",KEY_L],["Сброс",KEY_R]]
			right=[["Ровно",KEY_X]]
			if mode==5: right.append(["Форсаж",KEY_SHIFT,true])
		6:
			left=[["Посадка",KEY_L],["Висеть",KEY_X]]
			right=[["Влево",KEY_Z,true],["Вправо",KEY_C,true]]
		7:
			right=[["Бег",KEY_SHIFT,true]]
	for i in 2:
		var group:Array=left if i==0 else right
		var bw:=74.*unit
		var gap:=5.*unit
		for j in group.size():
			var side_x:=10.*unit+float(j%2)*(bw+gap)
			var x:=side_x if i==0 else size.x-side_x-bw
			var y:=maxf(115.*unit,size.y-(191.+floorf(j/2.)*48.)*unit)
			var b:Array=group[j]
			action_button(b[1],b[0],Rect2(x,y,bw,44.*unit),b.size()==3)
	queue_redraw()

func clear():
	stick_id=[NONE,NONE]
	deflections=[Vector2.ZERO,Vector2.ZERO]
	axes=[Vector2.ZERO,Vector2.ZERO]
	button_ids.clear()
	look_id=NONE
	if visible: queue_redraw()

func _notification(what:int):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		clear()

func held(key:int) -> bool:
	if button_ids.is_empty(): return false
	for index in button_ids.values():
		var b:Dictionary=buttons[index]
		if b.hold and b.key==key: return true
	return false

func stick(i:int,point:Vector2):
	var value:Vector2=((point-anchors[i])/(STICK*.82*unit)).limit_length()
	deflections[i]=value
	var magnitude:=value.length()
	axes[i]=value.normalized()*clampf((magnitude-.13)/.87,0.,1.) if magnitude>.13 else Vector2.ZERO
	queue_redraw()

func consume(event:InputEvent) -> bool:
	if not enabled or not (event is InputEventScreenTouch or event is InputEventScreenDrag): return false
	sync()
	if not available(): return false
	var id:int=event.index
	var from_viewport:=get_global_transform_with_canvas().affine_inverse()
	var point:Vector2=from_viewport*event.position
	if event is InputEventScreenTouch:
		if event.pressed and not event.canceled:
			for i in buttons.size():
				if buttons[i].rect.has_point(point):
					button_ids[id]=i
					queue_redraw()
					return true
			for i in 2:
				if stick_id[i]==NONE and point.distance_to(anchors[i])<=(STICK+12.)*unit:
					stick_id[i]=id
					stick(i,point)
					return true
			if mode in [4,5,6] and point.y>=115.*unit and look_id==NONE:
				look_id=id
				coach=false
				queue_redraw()
				return true
		else:
			var i:=stick_id.find(id)
			if i>=0:
				stick_id[i]=NONE
				stick(i,anchors[i])
				return true
			if button_ids.has(id):
				var b:Dictionary=buttons[button_ids[id]]
				button_ids.erase(id)
				if not event.canceled and not b.hold and b.rect.has_point(point):
					game.command(b.key)
				queue_redraw()
				return true
			if look_id==id:
				look_id=NONE
				return true
	else:
		var i:=stick_id.find(id)
		if i>=0:
			stick(i,point)
			return true
		if button_ids.has(id): return true
		if look_id==id:
			game.plane.look_touch(from_viewport.basis_xform(event.relative)/unit)
			return true
	return false

func centered(pos:Vector2,title:String,fs:int,color:Color):
	var text_size:=FONT.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,fs)
	draw_string(FONT,(pos+Vector2(-text_size.x*.5,(FONT.get_ascent(fs)-FONT.get_descent(fs))*.5)).round(),title,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,color)

func _draw():
	if not enabled: return
	for i in 2:
		var pt:Vector2=anchors[i]
		draw_circle(pt,STICK*unit,PANEL,true,-1.,true)
		draw_circle(pt,STICK*unit,LINE,false,1.2*unit,true)
		draw_arc(pt,(STICK-8.)*unit,0.,TAU,52,Color("f0fcf936"),1.*unit,true)
		for j in 4:
			var d:=Vector2.from_angle(j*PI*.5)
			draw_line(pt+d*48.*unit,pt+d*53.*unit,LINE,1.5*unit,true)
		var knob:Vector2=pt+deflections[i]*STICK*.62*unit
		draw_circle(knob,22.*unit,HIGHLIGHT if stick_id[i]!=NONE else Color("d1e5e6c9"),true,-1.,true)
		draw_circle(knob,22.*unit,INK,false,1.15*unit,true)
		var labels=["Ход","Обзор"] if mode in [1,2,7] else (["Руль · газ","Обзор"] if mode==3 else (["Высота · сдвиг","Ход · курс"] if mode==6 else ["Тяга · курс","Нос · крен"]))
		centered(pt+Vector2(0.,68.)*unit,labels[i],roundi(11.*unit),INK)
	var pressed_ids:=button_ids.values()
	for i in buttons.size():
		var b:=buttons[i]
		var pressed:=pressed_ids.has(i)
		draw_style_box(pressed_style if pressed else idle_style,b.rect)
		centered(b.rect.get_center(),b.title,roundi(12.5*unit),Color("142833") if pressed else INK)
	if coach and mode in [4,5,6]:
		centered(Vector2(size.x*.5,125.*unit),"Свайп по сцене — обзор",roundi(12.*unit),INK)
