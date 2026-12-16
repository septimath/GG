extends Control
## One touch ID per stick or action. UI overlays and keyboard input remain independent.
const FONT=preload("res://ui/golos/GolosText.ttf")
const NONE=-1
const STICK=56.
const INK=Color("f9fbfa")
const LINE=Color("eff7f78c")
const HIGHLIGHT=Color("bce5dfdd")
const BUTTON_IDLE=Color("10202a38")
const BUTTON_EDGE=Color("eff7f74a")
const LABEL_SHADOW=Color("0b151ad9")
const STICK_IDLE=Color("172a377a")
var game
var enabled:=false
var mode:=0 # 1 walk, 2 free flight, 3 car, 4 plane, 5 jet, 6 helicopter, 7 FORT
var unit:=1.
var anchors:=[Vector2.ZERO,Vector2.ZERO]
var stick_id:=[NONE,NONE]
var deflections:=[Vector2.ZERO,Vector2.ZERO]
var axes:=[Vector2.ZERO,Vector2.ZERO]
var buttons:Array[Dictionary]=[]
var toolbar:=Rect2()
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
	return enabled and game.active and not game.ui.pause_menu.visible and not game.ui.transport_picker.visible and not game.ui.guide.visible and not game.ui.hud.get_node("Facade").visible

func current_mode() -> int:
	if game.seating.active: return 9
	if game.plane.pilot_fall.active: return 8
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

func fit(w:float,h:float,bar:=Rect2()):
	size=Vector2(w,h)
	toolbar=bar if bar.has_area() else Rect2(12.,14.,w-24.,44.)
	unit=clampf(minf(w/375.,h/350.),.71,1.65)
	for style:StyleBoxFlat in [idle_style,pressed_style]:
		style.bg_color=HIGHLIGHT if style==pressed_style else BUTTON_IDLE
		style.border_color=LINE if style==pressed_style else BUTTON_EDGE
		style.set_border_width_all(1)
		style.set_corner_radius_all(roundi(11.*unit))
	clear()
	place()

func action_button(key:int,title:String,r:Rect2,hold:=false):
	buttons.append({"key":key,"title":title,"rect":r,"hold":hold})

func stick_count() -> int:
	return 0 if mode==9 else (2 if mode in [4,5] else 1)

func place():
	# Same stick centers, diameter, hit range and response as before.
	anchors=[Vector2(76.,-83.)*unit+Vector2(0,size.y),Vector2(-76.,-83.)*unit+size]
	buttons.clear()
	var top:Array=[["Карта",KEY_M],["Вид",KEY_V],["Сесть" if mode in [1,2] else ("Вход" if mode==7 else "Выйти"),KEY_E]]
	if mode==7: top.append(["FORT",KEY_J])
	if mode==8: top.pop_back()
	if mode==9: top[2][0]="Встать"
	var hit_h:=maxf(44.,40.*unit)
	var gap:=4.*unit
	var utility_count:=top.size()
	var utility_gap:=minf(gap,maxf(1.,(toolbar.size.x-44.*utility_count)/maxi(1,utility_count-1)))
	var w:=minf((toolbar.size.x-utility_gap*(utility_count-1))/utility_count,maxf(50.,64.*unit))
	var span:=utility_count*w+utility_gap*(utility_count-1)
	var start_x:=clampf((size.x-span)*.5,toolbar.position.x,toolbar.end.x-span)
	for i in utility_count:
		var x:=start_x+i*(w+utility_gap)
		action_button(top[i][1],top[i][0],Rect2(x,toolbar.get_center().y-hit_h*.5,w,hit_h))
	var left:Array=[]
	var right:Array=[]
	match mode:
		1:
			left=[["Авто",KEY_G],["Авиа",KEY_B],["Полёт",KEY_F]]
			right=[["Прыжок",KEY_SPACE],["Бег",KEY_SHIFT,true],["Удар",game.hand_action.TOUCH]]
		2:
			left=[["На землю",KEY_F]]
			right=[["Выше",KEY_SPACE,true],["Ниже",KEY_SHIFT,true],["Ускор.",KEY_CTRL,true]]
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
			right=[["Выше",KEY_W,true],["Ниже",KEY_S,true],["Вправо",KEY_D,true],["Влево",KEY_A,true]]
		7:
			right=[["Бег",KEY_SHIFT,true],["Удар",game.hand_action.TOUCH]]
	for i in 2:
		var group:Array=left if i==0 else right
		var bw:=maxf(48.,62.*unit)
		for j in group.size():
			var row:=floori(float(j)*.5)
			var count:=mini(2,group.size()-row*2)
			var start:float=clampf(anchors[i].x-(count*bw+(count-1)*gap)*.5,5.*unit,size.x-(count*bw+(count-1)*gap)-5.*unit)
			var column: int=j%2 if i==0 else count-1-j%2
			var x:=start+column*(bw+gap)
			# Replace the right stick with actions in the same thumb zone.
			var offset:=-(STICK+13.)*unit-hit_h if i<stick_count() else 8.*unit-hit_h*.5
			var y:float=anchors[i].y+offset-float(row)*(hit_h+gap)
			var b:Array=group[j]
			action_button(b[1],b[0],Rect2(x,y,bw,hit_h),b.size()==3)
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
			# Native Settings must reach its own Control.
			if game.ui.panel.get_rect().has_point(point): return false
			for i in buttons.size():
				if buttons[i].rect.has_point(point):
					button_ids[id]=i
					queue_redraw()
					return true
			for i in stick_count():
				if point.distance_to(anchors[i])<=(STICK+12.)*unit:
					if stick_id[i]==NONE:
						stick_id[i]=id
						stick(i,point)
					return true
			if look_id==NONE:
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
			game.touch_look(from_viewport.basis_xform(event.relative)/unit)
			return true
	return false

func centered(pos:Vector2,title:String,fs:int,color:Color):
	var text_size:=FONT.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,fs)
	draw_string(FONT,(pos+Vector2(-text_size.x*.5,(FONT.get_ascent(fs)-FONT.get_descent(fs))*.5)).round(),title,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,color)

func _draw():
	if not enabled: return
	for i in stick_count():
		var pt:Vector2=anchors[i]
		draw_circle(pt,STICK*unit,STICK_IDLE,true,-1.,true)
		draw_circle(pt,STICK*unit,LINE,false,1.2*unit,true)
		draw_arc(pt,(STICK-8.)*unit,0.,TAU,52,Color("f0fcf936"),1.*unit,true)
		for j in 4:
			var d:=Vector2.from_angle(j*PI*.5)
			draw_line(pt+d*48.*unit,pt+d*53.*unit,LINE,1.5*unit,true)
		var knob:Vector2=pt+deflections[i]*STICK*.62*unit
		draw_circle(knob,22.*unit,HIGHLIGHT if stick_id[i]!=NONE else Color("d1e5e6c9"),true,-1.,true)
		draw_circle(knob,22.*unit,INK,false,1.15*unit,true)
		var labels=["Ход","Обзор"] if mode in [1,2,7] else (["Руль · газ","Обзор"] if mode==3 else (["Ход · сдвиг",""] if mode==6 else ["Тяга · курс","Нос · крен"]))
		if mode==8: labels[0]="Курс · спуск"
		if mode==9: labels[0]="Обзор"
		centered(pt+Vector2(0.,68.)*unit,labels[i],roundi(11.*unit),INK)
	var night:float=game.ui.glass_night
	idle_style.bg_color=Color("f6f8f994").lerp(Color("151a20ac"),night)
	idle_style.border_color=Color("ffffffaf").lerp(Color("ffffff50"),night)
	pressed_style.bg_color=Color("242c32e6").lerp(Color("f2f6f9e6"),night)
	var text_ink:=Color("191c20").lerp(INK,smoothstep(.48,.58,night))
	var pressed_ids:=button_ids.values()
	for i in buttons.size():
		var b:=buttons[i]
		var pressed:=pressed_ids.has(i)
		var hit:Rect2=b.rect
		var face_size:=Vector2(hit.size.x-7.*unit,clampf(29.*unit,25.,34.))
		var face:=Rect2(hit.get_center()-face_size*.5,face_size)
		draw_style_box(pressed_style if pressed else idle_style,face)
		var fs:=clampi(roundi(11.5*unit),11,14)
		centered(face.get_center(),b.title,fs,Color.WHITE.lerp(Color("191c20"),smoothstep(.48,.58,night)) if pressed else text_ink)
	if coach:
		centered(Vector2(size.x*.5,111.*unit),"Свайп по сцене — обзор",roundi(11.*unit),INK)
