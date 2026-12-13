extends RefCounted

const INK=Color("191c20")
const MUTED=Color("42484d")
const ACCENT=Color("333e43")
const LIGHT=Color("ffffff85")

static func surface(fill:Color,radius:int,pad:int,shadow:=0)->StyleBoxFlat:
	var s:=StyleBoxFlat.new()
	s.bg_color=fill
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
	s.set_border_width_all(1)
	s.border_color=Color("ffffff93") if fill.get_luminance()>.4 else Color("ffffff54")
	if shadow:
		s.shadow_color=Color("15222e24")
		s.shadow_size=shadow
		s.shadow_offset=Vector2(0,shadow*.57)
	return s

static func material(radius:float,tint:Color,frost:=3.8)->ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://ui/glass.gdshader")
	mat.set_shader_parameter("radius",radius)
	mat.set_shader_parameter("tint",tint)
	mat.set_shader_parameter("frost",frost)
	mat.set_shader_parameter("hover",0.0)
	return mat

static func pane(parent:Control,radius:float,tint:Color,frost:=3.8)->ColorRect:
	var body:=ColorRect.new()
	body.mouse_filter=Control.MOUSE_FILTER_IGNORE
	body.material=material(radius,tint,frost)
	parent.add_child(body)
	body.resized.connect(sync_extent.bind(body))
	return body

static func sync_extent(body:ColorRect):
	body.material.set_shader_parameter("extent",body.size)

# Keep glass outside ScrollContainer clipping and below its interactive content.
static func behind(target:Control,radius:=24.,tint:=Color("ffffffa1")):
	var parent:Control=target.get_parent()
	var backing:=pane(parent,radius,tint,4.1)
	parent.move_child(backing,target.get_index())
	var sync:=func():
		backing.position=target.position
		backing.size=target.size
		backing.visible=target.visible
	sync.call()
	target.item_rect_changed.connect(sync)
	target.visibility_changed.connect(sync)

# Small live surfaces share the same scene sample, including the airspeed dial.
static func instrument(parent:Control,radius:=20.,semicircle:=false)->ColorRect:
	var glass:=ColorRect.new()
	glass.mouse_filter=Control.MOUSE_FILTER_IGNORE
	glass.show_behind_parent=true
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://ui/hud_glass.gdshader")
	mat.set_shader_parameter("radius",radius)
	mat.set_shader_parameter("semicircle",semicircle)
	glass.material=mat
	parent.add_child(glass)
	glass.resized.connect(sync_extent.bind(glass))
	glass.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sync_extent(glass)
	return glass

static func edit(field:LineEdit,pad:=10):
	field.add_theme_stylebox_override("normal",surface(Color("ffffff8a"),14,pad))
	field.add_theme_stylebox_override("read_only",surface(Color("ffffff78"),14,pad))
	var focus:=surface(Color.TRANSPARENT,14,pad)
	focus.draw_center=false
	focus.set_border_width_all(2)
	focus.border_color=Color("333b42bf")
	field.add_theme_stylebox_override("focus",focus)
	field.add_theme_color_override("font_color",INK)
	field.add_theme_color_override("font_uneditable_color",INK)
	field.add_theme_color_override("font_placeholder_color",Color("535b62"))
	field.add_theme_color_override("caret_color",INK)
	field.add_theme_color_override("selection_color",Color("b3c1c993"))
