extends ColorRect
## Rendered once from the game's models. Switching a card never mounts a car
## or runs a second 3D viewport during play.
const CARS=preload("res://art/vehicle_pack.gd").NAMES
const Drive=preload("res://world/driving.gd")
const Flight=preload("res://world/airplane.gd")
const FONT=preload("res://ui/golos/GolosText.ttf")
const PICTURES=[
	preload("res://ui/garage/0.webp"),preload("res://ui/garage/1.webp"),
	preload("res://ui/garage/2.webp"),preload("res://ui/garage/3.webp"),
	preload("res://ui/garage/4.webp"),preload("res://ui/garage/5.webp"),
	preload("res://ui/garage/6.webp"),preload("res://ui/garage/7.webp"),
	preload("res://ui/garage/8.webp"),preload("res://ui/garage/9.webp")]
const TRAITS=["Город","Бездорожье","Нитро","Грузовой","Разгон","Три оси","Манёвры"]
const AIR=["Кукурузник","Су-27","Вертолёт"]
const GAP=12.
var ui
var card:=Control.new()
var strip:=Control.new()
var heading:Label
var count_label:Label
var hint:Label
var previous:Button
var following:Button
var cancel_button:Button
var choose_button:Button
var size_now:=Vector2.ZERO
var kind:=""
var selection:=0
var count:=0
var offset:=0.
var destination:=0.
var tile_width:=224.
var dragging:=false
var start_x:=0.
var origin:=0.
var over:=-1
var normal:StyleBoxFlat
var selected:StyleBoxFlat
var hover:StyleBoxFlat

func setup(interface_ui) -> void:
	ui=interface_ui
	color=Color(0.,0.,0.,.08)
	ui.scrims.append(self)
	mouse_filter=Control.MOUSE_FILTER_STOP
	add_child(card)
	ui.bind_glass(ui.Glass.behind(card,20.,Color(1.,1.,1.,.84)))
	heading=ui.label(card,"Гараж",28)
	count_label=ui.label(card,"",14,ui.MUTED)
	count_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	count_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	previous=ui.button(card,"‹",advance.bind(-1))
	following=ui.button(card,"›",advance.bind(1))
	for arrow in [previous,following]:
		arrow.add_theme_font_size_override("font_size",25)
		for state in ["normal","hover","pressed","focus"]:
			arrow.get_theme_stylebox(state).set_content_margin_all(0)
	previous.accessibility_name="Предыдущая модель"
	following.accessibility_name="Следующая модель"
	strip.clip_contents=true
	strip.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	strip.mouse_filter=Control.MOUSE_FILTER_STOP
	strip.draw.connect(draw_strip)
	strip.gui_input.connect(handle_strip)
	strip.mouse_exited.connect(func(): over=-1;strip.queue_redraw())
	card.add_child(strip)
	normal=ui.themed_surface(Color("ffffff45"),Color("ffffff0e"),14,0)
	hover=ui.themed_surface(Color("ffffff89"),Color("ffffff1f"),14,0)
	selected=ui.themed_surface(Color("ffffffb3"),Color("ffffff22"),14,0)
	selected.set_border_width_all(2)
	selected.border_color=Color("30383fe6")
	ui.themed_surfaces.back()[3]=selected.border_color
	ui.themed_surfaces.back()[4]=Color("eff4f6e8")
	hint=ui.label(card,"",14,ui.MUTED)
	hint.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	cancel_button=ui.button(card,"Отмена",dismiss)
	choose_button=ui.button(card,"Выбрать",submit,true)
	set_process(false)
	hide()
	visibility_changed.connect(_clear_background)

func _clear_background():
	# Keep the real street visible, without a second row of text under the
	# picker on landscape phones. Preserve HUD visibility and pointer state.
	for element in [ui.status,ui.panel,ui.roster,ui.dot,ui.note,ui.stats]:
		element.modulate.a=0. if visible else 1.

func show_picker(requested:String,selected_id:int) -> void:
	kind=requested
	count=2 if kind=="choose" else (3 if kind=="air" else CARS.size())
	selection=clampi(selected_id,0,count-1)
	heading.text={"car":"Гараж","air":"Ангар","choose":"Транспорт"}[kind]
	choose_button.text={"car":"Сесть за руль","air":"На площадку","choose":"Выбрать"}[kind]
	hint.text="Смахните для выбора" if ui.touch_control.enabled else "Стрелки или 1–%d   ·   Enter"%count
	if kind=="choose": hint.text="Выберите вид транспорта"
	dragging=false
	over=-1
	show()
	_relayout()
	print("EW TRANSPORT PICKER ",kind)

func number(i:int)->int:
	if kind=="choose": return 0 if i==0 else 7
	return i+7 if kind=="air" else i

func title(i:int)->String:
	if kind=="choose": return ["Автомобиль","Авиация"][i]
	return AIR[i] if kind=="air" else CARS[i]

func detail(i:int)->String:
	if kind=="choose": return ["7 моделей","3 модели"][i]
	if kind=="air":
		return ["180 км/ч   ·   Биплан","%d км/ч   ·   Форсаж"%roundi(Flight.JET_BOOST*3.6),"%d км/ч   ·   Зависание"%roundi(Flight.HELI_MAX*3.6)][i]
	return "%d км/ч   ·   %s"%[roundi(Drive.TOP[i]*3.6),TRAITS[i]]

func draw_strip():
	if not visible: return
	var height:=strip.size.y
	var tiny:=height<178.
	var night:float=smoothstep(.48,.58,ui.glass_night)
	var ink:=Color("1b2025").lerp(Color("f4f7f8"),night)
	var muted:=Color("444d55").lerp(Color("c5cdd4"),night)
	var paper:=Color.WHITE.lerp(Color("182027"),night)
	for i in count:
		var x:=roundf(i*(tile_width+GAP)-offset)
		if x>=strip.size.x or x+tile_width<=0.: continue
		var r:=Rect2(x,0.,tile_width,height)
		strip.draw_style_box(selected if i==selection else (hover if i==over else normal),r)
		var pad:=12. if tiny else 16.
		var top:=14. if tiny else 24.
		var bottom:=height-(52. if tiny else 65.)
		var width:=minf(tile_width-2.*pad,(bottom-top)*512./264.)
		var photo:=Rect2(Vector2(x+tile_width*.5,(top+bottom)*.5)-Vector2(width,width*264./512.)*.5,Vector2(width,width*264./512.))
		strip.draw_texture_rect(PICTURES[number(i)],photo,false)
		strip.draw_string(FONT,Vector2(x+pad,22. if tiny else 26.),"%02d"%(i+1),HORIZONTAL_ALIGNMENT_LEFT,-1,12,muted)
		if i==selection:
			var dot:=Vector2(x+tile_width-21.,20. if tiny else 22.)
			strip.draw_circle(dot,10.,ink,true,-1.,true)
			strip.draw_polyline(PackedVector2Array([dot+Vector2(-4,0),dot+Vector2(-1,3),dot+Vector2(4,-3)]),paper,1.8,true)
		var fs:=18 if tiny else 20
		while fs>14 and ui.semibold.get_string_size(title(i),0,-1,fs).x>tile_width-pad*2.: fs-=1
		strip.draw_string(ui.semibold,Vector2(x+pad,height-(30. if tiny else 38.)),title(i),HORIZONTAL_ALIGNMENT_LEFT,-1,fs,ink)
		strip.draw_string(FONT,Vector2(x+pad,height-(11. if tiny else 16.)),detail(i),HORIZONTAL_ALIGNMENT_LEFT,-1,13 if tile_width<215. else 14,muted)

func limit()->float:
	return maxf(0.,count*(tile_width+GAP)-GAP-strip.size.x)

func align_card(instant:=false):
	count_label.text="%d  /  %d"%[selection+1,count]
	destination=clampf(selection*(tile_width+GAP)+(tile_width-strip.size.x)*.5,0.,limit())
	if instant: offset=destination
	strip.queue_redraw()
	set_process(absf(offset-destination)>.05)

func _process(dt:float):
	offset=lerpf(offset,destination,1.-exp(-dt*25.))
	if absf(destination-offset)<.34:
		offset=destination
		set_process(false)
	strip.queue_redraw()

func pick(i:int):
	selection=clampi(i,0,count-1)
	dragging=false
	align_card()

func advance(step:int):
	pick(posmod(selection+step,count))

func handle_strip(e:InputEvent):
	if e is InputEventPanGesture:
		var dx:float=e.delta.x if absf(e.delta.x)>absf(e.delta.y) else e.delta.y
		if absf(dx)>.05: pick(selection+int(signf(dx)))
		return
	if e is InputEventMouseButton and e.pressed and e.button_index in [4,5,6,7]:
		pick(selection+(-1 if e.button_index in [4,6] else 1))
		return
	if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT: return
	if e is InputEventScreenTouch or e is InputEventMouseButton:
		if e.pressed:
			if dragging: return
			dragging=true
			start_x=e.position.x
			origin=offset
			set_process(false)
		elif dragging:
			var move:float=start_x-e.position.x
			if absf(move)>18.:
				var steps:=maxi(1,roundi(absf(move)/(tile_width+GAP)))
				pick(selection+int(signf(move))*steps)
			else:
				var item:=floori((e.position.x+offset)/(tile_width+GAP))
				pick(item)
	elif e is InputEventScreenDrag or e is InputEventMouseMotion:
		if dragging:
			offset=clampf(origin+start_x-e.position.x,0.,limit())
			strip.queue_redraw()
		elif e is InputEventMouseMotion:
			var i:=floori((e.position.x+offset)/(tile_width+GAP))
			if over!=i:
				over=i
				strip.queue_redraw()

func key(k:Key) -> bool:
	if k in [KEY_ESCAPE,KEY_F2,KEY_G,KEY_B]: dismiss()
	elif k in [KEY_E,KEY_ENTER,KEY_KP_ENTER]: submit()
	elif k in [KEY_UP,KEY_LEFT,KEY_DOWN,KEY_RIGHT]: advance(-1 if k in [KEY_UP,KEY_LEFT] else 1)
	elif k>=KEY_1 and k<KEY_1+count: pick(k-KEY_1)
	else: return false
	return true

func dismiss() -> void:
	if not visible: return
	dragging=false
	set_process(false)
	hide()
	print("EW TRANSPORT CANCEL ",kind)

func submit() -> void:
	if not visible: return
	dragging=false
	set_process(false)
	hide()
	ui.root.confirm_transport(kind,selection)

func fit(w:float,h:float) -> void:
	size_now=Vector2(w,h)
	size=size_now
	if visible and count: _relayout()

func _relayout() -> void:
	var compact:=size_now.y<450. or size_now.x<580.
	var pad:=16. if compact else 24.
	var w:=minf(560. if kind=="choose" else (752. if compact else 820.),size_now.x-24.)
	var h:=minf(400.,size_now.y-24.)
	var inner:=w-2.*pad
	var n:=mini(count,3 if inner>=604. else (2 if inner>=402. else 1))
	var gap:=12. if compact else 16.
	tile_width=(inner-GAP*(n-1))/n
	if n==1 and count>1 and inner>=275.: tile_width=inner-48.
	var base:float=h-pad-48.
	ui.rect(card,roundf((size_now.x-w)*.5),roundf((size_now.y-h)*.5),w,h)
	ui.rect(heading,pad,pad+2.,inner-146.,40.)
	heading.add_theme_font_size_override("font_size",22 if w<420. else 28)
	ui.rect(previous,w-pad-136.,pad,40.,40.)
	ui.rect(count_label,w-pad-96.,pad,56.,40.)
	ui.rect(following,w-pad-40.,pad,40.,40.)
	ui.rect(strip,pad,pad+40.+gap,inner,base-pad-40.-2.*gap)
	var submit_width:=minf(264.,roundf((inner-8.)*.56))
	var cancel_width:=minf(128.,inner-submit_width-8.)
	ui.rect(choose_button,w-pad-submit_width,base,submit_width,48.)
	ui.rect(cancel_button,w-pad-submit_width-cancel_width-8.,base,cancel_width,48.)
	hint.visible=inner-submit_width-cancel_width>=224.
	ui.rect(hint,pad,base,maxf(0.,inner-submit_width-cancel_width-16.),48.)
	align_card(true)
