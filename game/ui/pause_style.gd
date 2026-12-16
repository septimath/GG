extends RefCounted
## Stable dark tokens for every control on the pause scrim. This surface does
## not participate in Glass's sky-driven light/dark transition.
const INK=Color("f6f7f3")
const QUIET=Color("c3cbc8")
const ACCENT=Color("afe4d4")
const DISABLED=Color("a7b2af")
const RULE=Color("d7eee52d")
const TYPEFACE=preload("res://ui/golos/GolosText.ttf")
const CHEVRON=preload("res://ui/pause_chevron.svg")

static func pad(left:float=0.,right:float=0.,top:float=0.,bottom:float=0.)->StyleBoxEmpty:
	var box:=StyleBoxEmpty.new()
	box.content_margin_left=left
	box.content_margin_right=right
	box.content_margin_top=top
	box.content_margin_bottom=bottom
	return box

static func surface(line:=Color.TRANSPARENT,fill:=Color.TRANSPARENT,side:="bottom",left:=0.,right:=0.,top:=0.,bottom:=0.)->StyleBoxFlat:
	var box:=StyleBoxFlat.new()
	box.bg_color=fill
	box.border_color=line
	box.set("border_width_"+side,2 if line==ACCENT else int(line.a>0.))
	box.content_margin_left=left
	box.content_margin_right=right
	box.content_margin_top=top
	box.content_margin_bottom=bottom
	return box

static func ink(l:Label,color:Color=INK):
	l.add_theme_color_override("font_color",color)
	l.add_theme_color_override("font_shadow_color",Color("091419e0"))
	l.add_theme_constant_override("shadow_offset_x",0)
	l.add_theme_constant_override("shadow_offset_y",1)

static func rule(parent:Control):
	var line:=ColorRect.new()
	line.color=RULE
	line.custom_minimum_size.y=1.
	line.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(line)

static func base(item:Button):
	item.focus_mode=Control.FOCUS_ALL
	item.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	for property in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color","font_focus_color","font_disabled_color"]:
		var color:Color=INK if property=="font_color" else (DISABLED if property=="font_disabled_color" else ACCENT)
		item.add_theme_color_override(property,color)

static func action(item:Button,tab:=false):
	base(item)
	item.alignment=HORIZONTAL_ALIGNMENT_LEFT
	var side:="bottom" if tab else "left"
	var left:=2. if tab else 9.
	var right:=8.
	item.add_theme_stylebox_override("normal",pad(left,right))
	item.add_theme_stylebox_override("hover",surface(RULE,Color("ffffff08"),side,left,right))
	for state in ["pressed","hover_pressed"]:
		item.add_theme_stylebox_override(state,surface(ACCENT,Color.TRANSPARENT,side,left,right))
	var focus:=surface(ACCENT,Color.TRANSPARENT,side,left,right)
	focus.draw_center=false
	item.add_theme_stylebox_override("focus",focus)
	item.add_theme_stylebox_override("disabled",pad(left,right))

static func field(item:Button,dropdown:=true):
	base(item)
	item.alignment=HORIZONTAL_ALIGNMENT_RIGHT if dropdown else HORIZONTAL_ALIGNMENT_LEFT
	item.custom_minimum_size.y=40.
	var bg:=Color("121f2368")
	var hover:=Color("203034c9")
	item.add_theme_stylebox_override("normal",surface(Color("d7eee51c"),bg,"bottom",10.,9.,3.,3.))
	item.add_theme_stylebox_override("hover",surface(ACCENT,hover,"bottom",10.,9.,3.,3.))
	item.add_theme_stylebox_override("pressed",surface(ACCENT,hover,"bottom",10.,9.,3.,3.))
	item.add_theme_stylebox_override("hover_pressed",surface(ACCENT,hover,"bottom",10.,9.,3.,3.))
	item.add_theme_stylebox_override("disabled",surface(Color("d7eee51c"),Color("121f2366"),"bottom",10.,9.,3.,3.))
	var focus:=surface(ACCENT,Color.TRANSPARENT,"left",10.,9.,3.,3.)
	focus.draw_center=false
	item.add_theme_stylebox_override("focus",focus)
	if dropdown:
		item.add_theme_icon_override("arrow",CHEVRON)
		item.add_theme_constant_override("modulate_arrow",1)
		item.add_theme_constant_override("arrow_margin",9)
		var opts:=item as OptionButton
		if opts: popup(opts.get_popup())

static func popup(p:PopupMenu):
	var panel:=surface(Color("d7eee568"),Color("152126"),"bottom",0.,0.,4.,4.)
	panel.set_border_width_all(1)
	panel.shadow_color=Color("00000066")
	panel.shadow_size=8
	p.add_theme_stylebox_override("panel",panel)
	p.add_theme_font_override("font",TYPEFACE)
	p.add_theme_stylebox_override("hover",surface(ACCENT,Color("28403c"),"left",5.,5.,3.,3.))
	p.add_theme_color_override("font_color",INK)
	p.add_theme_color_override("font_hover_color",ACCENT)
	p.add_theme_color_override("font_disabled_color",DISABLED)
	p.add_theme_constant_override("v_separation",9)

static func color_dialog(p:PopupPanel):
	var panel:=surface(RULE,Color("152126"),"bottom",9.,9.,9.,9.)
	panel.set_border_width_all(1)
	p.add_theme_stylebox_override("panel",panel)


static func slim_scroll(scroll:ScrollContainer):
	var bar:=scroll.get_v_scroll_bar()
	# A small visual thumb, with the full 10 px rail still responding to
	# pointer drag. Touch also scrolls the entire main scroll area directly.
	bar.custom_minimum_size.x=10.
	bar.add_theme_stylebox_override("scroll",pad(4.,4.))
	for key in ["grabber","grabber_highlight","grabber_pressed"]:
		var thumb:=surface(Color.TRANSPARENT,Color("d4e9df46" if key=="grabber" else "afe4d48a"),"bottom",4.,4.,12.,12.)
		if key=="grabber":
			thumb.expand_margin_left=-2.
			thumb.expand_margin_right=-3.
		else:
			thumb.expand_margin_left=-1.
			thumb.expand_margin_right=-2.
		bar.add_theme_stylebox_override(key,thumb)
