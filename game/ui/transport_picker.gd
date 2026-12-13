extends ColorRect
## Temporary selection only: the world changes on confirmation.
const CARS=["Седан", "Внедорожник", "Спорткар", "Пикап"]
const CAR_NOTES=["Городской", "Для неровных улиц", "Нитро на Shift", "С открытым кузовом"]
const AIR=["Кукурузник", "Су-27 · игровой", "Вертолёт"]
const AIR_NOTES=["Лёгкий биплан", "Форсаж на Shift", "Зависание · 150 км/ч"]

var ui
var card:=ScrollContainer.new()
var stack:VBoxContainer
var heading:Label
var subtitle:Label
var shortcuts:Label
var rows:Array[Button]=[]
var choose_button:Button
var size_now:=Vector2.ZERO
var kind:=""
var selection:=0
var count:=0

func setup(interface_ui) -> void:
	ui=interface_ui
	color=Color("0f304259")
	mouse_filter=Control.MOUSE_FILTER_STOP
	add_child(card)
	stack=ui.column(card)
	stack.add_theme_constant_override("separation",7)
	ui.label(stack,"EARTHWALK   /   ТРАНСПОРТ",12,ui.MINT)
	heading=ui.label(stack,"",27,ui.PAPER)
	subtitle=ui.label(stack,"",14,ui.MUTED)
	subtitle.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	for i in 4:
		var row:Button=ui.button(stack,"",pick.bind(i))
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
	count=2 if kind=="choose" else (3 if kind=="air" else 4)
	selection=clampi(selected,0,count-1)
	heading.text="Выберите авиацию" if kind=="air" else "Выберите автомобиль"
	subtitle.text="После подтверждения вы окажетесь на ближайшей площадке для этой техники." if kind=="air" else "После подтверждения автомобиль появится на ближайшей свободной дороге."
	choose_button.text="На площадку" if kind=="air" else "Сесть за руль"
	if kind=="choose":
		heading.text="Транспорт"
		subtitle.text="Выберите вид транспорта. Нажмите E рядом с припаркованной техникой, чтобы вернуться в неё."
		choose_button.text="Выбрать"
	shortcuts.text="Стрелки / 1–%d выбор   ·   E или Enter подтвердить   ·   Esc закрыть"%count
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
	for i in rows.size():
		var row:Button=rows[i]
		row.visible=i<names.size()
		if not row.visible: continue
		row.text="%02d   %s   /   %s"%[i+1,names[i],notes[i]]
		row.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		var chosen:=i==selection
		var bg:Color=Color("076d61e5") if chosen else ui.CARD
		for state in ["normal","hover","pressed","focus"]:
			row.add_theme_stylebox_override(state,ui.style(bg if state=="normal" else bg.lightened(.12),0,7))
			row.add_theme_color_override("font_color" if state=="normal" else "font_"+state+"_color",ui.BG if chosen else ui.PAPER)

func pick(i:int) -> void:
	if i<0 or i>=count: return
	selection=i
	redraw_rows()

func key(k:Key) -> bool:
	if k==KEY_ESCAPE or k==KEY_F2 or k==KEY_G or k==KEY_B:
		dismiss()
	elif k in [KEY_E,KEY_ENTER,KEY_KP_ENTER]:
		submit()
	elif k in [KEY_UP,KEY_LEFT,KEY_DOWN,KEY_RIGHT]:
		var step:=-1 if k in [KEY_UP,KEY_LEFT] else 1
		pick(posmod(selection+step,count))
	elif k>=KEY_1 and k<=KEY_4:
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
	card.position=(size_now-Vector2(w,h))*.5
	card.size=Vector2(w,h)
