extends ColorRect
## Temporary selection only: the world changes on confirmation.
const CARS=preload("res://art/vehicle_pack.gd").NAMES
const CAR_NOTES=["Городской", "Для неровных улиц", "Нитро на Shift", "С открытым кузовом", "Открытые колёса", "Три оси", "Быстрые повороты"]
const AIR=["Кукурузник", "Су-27 · игровой", "Вертолёт"]
const AIR_NOTES=["Лёгкий биплан", "Форсаж на Shift", "Зависание · 150 км/ч"]

var ui
var card:=ScrollContainer.new()
var stack:VBoxContainer
var heading:Label
var subtitle:Label
var shortcuts:Label
var choices:=GridContainer.new()
var rows:Array[Button]=[]
var choose_button:Button
var size_now:=Vector2.ZERO
var kind:=""
var selection:=0
var count:=0

func setup(interface_ui) -> void:
	ui=interface_ui
	color=Color(0.,0.,0.,.08)
	ui.scrims.append(self)
	mouse_filter=Control.MOUSE_FILTER_STOP
	add_child(card)
	stack=ui.column(card)
	stack.add_theme_constant_override("separation",7)
	ui.label(stack,"OTRADES   /   ТРАНСПОРТ",12,ui.MINT)
	heading=ui.label(stack,"",27,ui.PAPER)
	subtitle=ui.label(stack,"",14,ui.MUTED)
	subtitle.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	choices.add_theme_constant_override("h_separation",6)
	choices.add_theme_constant_override("v_separation",7)
	stack.add_child(choices)
	for i in CARS.size():
		var row:Button=ui.button(choices,"",pick.bind(i))
		row.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		row.alignment=HORIZONTAL_ALIGNMENT_LEFT
		row.custom_minimum_size.y=43.
		rows.append(row)
	var actions:=HBoxContainer.new()
	actions.add_theme_constant_override("separation",10)
	stack.add_child(actions)
	var cancel_button:Button=ui.button(actions,"Отмена",dismiss)
	cancel_button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	choose_button=ui.button(actions,"Подтвердить",submit,true)
	choose_button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	shortcuts=ui.label(stack,"",12,ui.MUTED)
	shortcuts.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	hide()

func show_picker(requested:String,selected:int) -> void:
	kind=requested
	count=2 if kind=="choose" else (3 if kind=="air" else CARS.size())
	selection=clampi(selected,0,count-1)
	heading.text="Выберите авиацию" if kind=="air" else "Выберите автомобиль"
	subtitle.text="После подтверждения вы окажетесь на ближайшей площадке для этой техники." if kind=="air" else "После подтверждения автомобиль появится на ближайшей свободной дороге."
	choose_button.text="На площадку" if kind=="air" else "Сесть за руль"
	if kind=="choose":
		heading.text="Транспорт"
		subtitle.text="Выберите вид транспорта. Нажмите E рядом с припаркованной техникой, чтобы вернуться в неё."
		choose_button.text="Выбрать"
	shortcuts.text="Коснитесь модели и подтвердите выбор." if ui.touch_control.enabled else "Стрелки / 1–%d выбор   ·   E или Enter подтвердить   ·   Esc закрыть"%count
	if kind=="choose" and ui.touch_control.enabled:
		subtitle.text="Выберите вид транспорта. Чтобы вернуться в припаркованный транспорт, подойдите к нему и нажмите «Сесть»."
	redraw_rows()
	show()
	card.scroll_vertical=0
	_relayout()
	print("EW TRANSPORT PICKER ",kind)

func redraw_rows() -> void:
	var names:Array=AIR if kind=="air" else CARS
	var notes:Array=AIR_NOTES if kind=="air" else CAR_NOTES
	if kind=="choose":
		names=["Автомобиль","Авиация"]
		notes=["G","B"]
	if ui.touch_control.enabled:
		if kind=="choose": notes=["",""]
		elif kind=="air": notes=[notes[0],"Форсаж",notes[2]]
		else:
			notes=CAR_NOTES.duplicate()
			notes[2]="Нитро"
	for i in rows.size():
		var row:Button=rows[i]
		row.visible=i<names.size()
		if not row.visible: continue
		row.text="%02d   %s"%[i+1,names[i]]
		if notes[i]!="" and choices.columns==1: row.text+="   /   "+notes[i]
		row.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		if i==selection: row.text=("•  " if ui.touch_control.enabled else "✓  ")+row.text

func pick(i:int) -> void:
	if i<0 or i>=count: return
	selection=i
	redraw_rows()
	card.ensure_control_visible(rows[i])

func key(k:Key) -> bool:
	if k==KEY_ESCAPE or k==KEY_F2 or k==KEY_G or k==KEY_B:
		dismiss()
	elif k in [KEY_E,KEY_ENTER,KEY_KP_ENTER]:
		submit()
	elif k in [KEY_UP,KEY_LEFT,KEY_DOWN,KEY_RIGHT]:
		var step:=-1 if k in [KEY_UP,KEY_LEFT] else 1
		pick(posmod(selection+step,count))
	elif k>=KEY_1 and k<=KEY_7:
		pick(k-KEY_1)
	else:
		return false
	return true

func dismiss() -> void:
	if not visible: return
	hide()
	print("EW TRANSPORT CANCEL ",kind)

func submit() -> void:
	if not visible: return
	hide()
	ui.root.confirm_transport(kind,selection)

func fit(w:float,h:float) -> void:
	size_now=Vector2(w,h)
	size=size_now
	_relayout()

func _relayout() -> void:
	var w:=minf(510.,size_now.x-22.)
	# A fixed outer viewport avoids a wrap/scrollbar feedback loop when
	# the subtitle or shortcut line wraps on a small screen.
	var h:=minf(234.+50.*count+(42. if size_now.x<410. else 0.),size_now.y-22.)
	var columns:=2 if kind=="car" and size_now.y<560. and size_now.x>=535. else 1
	if choices.columns!=columns:
		choices.columns=columns
		if count>0: redraw_rows()
	if ui.touch_control.enabled:
		var compact:=size_now.y<480.
		shortcuts.visible=not compact
		subtitle.visible=size_now.y>=366. or kind!="car"
		choices.add_theme_constant_override("v_separation",5 if compact else 7)
		stack.add_theme_constant_override("separation",5 if compact else 7)
		heading.add_theme_font_size_override("font_size",23 if compact else 27)
		if compact and kind=="car":
			h=minf(h,370. if subtitle.visible else 322.)
		for row in rows: row.custom_minimum_size.y=41. if compact else 46.
	card.position=(size_now-Vector2(w,h))*.5
	card.size=Vector2(w,h)
