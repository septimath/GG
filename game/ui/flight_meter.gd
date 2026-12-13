extends Control
## Flight instruments for the two fixed-wing models, in simulation units.
const FONT=preload("res://ui/golos/GolosText.ttf")
const Glass=preload("res://ui/glass.gd")
var ink:=Glass.INK
var dim:=Color("454545")
var lit_track:=Color("ffffffcc")
var muted_track:=Color("22222246")
var needle_outline:=Color("ffffffcf")
var glass_parts:Array[ColorRect]=[]
var last_sample:=-100

const ORIGIN=Vector2(90,91)
const PANEL_SIZE=Vector2(344,92)
var bold:=FontVariation.new()
var kmh:=0
var limit:=240
var altitude:=0
var climb:=0.
var course:=0
var power:=0
var status:=""

func _ready():
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	size=PANEL_SIZE
	bold.base_font=FONT
	bold.variation_opentype={TextServerManager.get_primary_interface().name_to_tag("weight"):700.}
	var dial:=Glass.instrument(self,0.,true)
	dial.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	dial.size=Vector2(180,92)
	var data:=Glass.instrument(self,18.)
	data.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	data.position=Vector2(188,2)
	data.size=Vector2(156,89)
	glass_parts.assign([dial,data])
	visibility_changed.connect(func(): last_sample=-100)
	hide()

func fit(w:float,h:float,touch:bool):
	var factor:=clampf(minf((w-16.)/PANEL_SIZE.x,h/630.),.7,1.)
	scale=Vector2.ONE*factor
	var box:=PANEL_SIZE*factor
	position=Vector2((w-box.x)*.5,h-box.y-15.).round()
	if touch:
		var unit:=clampf(minf(w/375.,h/350.),.71,1.65)
		var room:=w-282.*unit
		var span:=minf(.86*unit,(w-14.)/PANEL_SIZE.x)
		if room>=182.:
			span=minf(span,room/PANEL_SIZE.x)
		scale=Vector2.ONE*span
		var y:=h-PANEL_SIZE.y*span-(8.*unit if room>=182. else 221.*unit)
		position=Vector2((w-PANEL_SIZE.x*span)*.5,maxf(113.*unit,y)).round()

func apply_light(night:float):
	for part in glass_parts: part.material.set_shader_parameter("night",night)
	var light_text:=smoothstep(.48,.58,night)
	ink=Glass.INK.lerp(Color("f5f5f5"),light_text)
	dim=Color("454545").lerp(Color("c1c1c1"),light_text)
	lit_track=Color("ffffffcc").lerp(Color("4a4a4aba"),night)
	muted_track=Color("22222246").lerp(Color("ffffff63"),night)
	needle_outline=Color("ffffffcf").lerp(Color("111111d9"),night)
	if is_visible_in_tree(): queue_redraw()

func sample(plane,height:float,yaw:float):
	var now:=Time.get_ticks_msec()
	if now-last_sample<45: return
	last_sample=now
	var next_limit:=1200 if plane.selected==1 else 240
	var next_speed:=roundi(plane.travel_speed()*3.6)
	var next_altitude:=roundi(maxf(0.,height))
	var next_climb:=snappedf(plane.vertical_speed,.1)
	var next_course:=posmod(roundi(-rad_to_deg(yaw)),360)
	var next_power:=roundi(plane.throttle*100.)
	var next_status:="Форсаж" if plane.boost>.12 else "Тяга"
	if next_limit==limit and next_speed==kmh and next_altitude==altitude and next_climb==climb and next_course==course and next_power==power and next_status==status: return
	limit=next_limit
	kmh=next_speed
	altitude=next_altitude
	climb=next_climb
	course=next_course
	power=next_power
	status=next_status
	queue_redraw()

func caption(x:float,y:float,value:String,fs:int,tint:Color,heavy:=false,centered:=false):
	var face:Font=bold if heavy else FONT
	if centered: x-=face.get_string_size(value,0,-1,fs).x*.5
	draw_string(face,Vector2(x,y).round(),value,0,-1,fs,tint)

func readout(y:float,label:String,value:String):
	caption(200,y,label,13,dim)
	caption(331-bold.get_string_size(value,0,-1,14).x,y,value,14,ink,true)

func _draw():
	draw_arc(ORIGIN,84,PI,TAU,90,lit_track,5.,true)
	draw_arc(ORIGIN,84,PI,TAU,90,muted_track,3.,true)
	var angle:=PI+PI*clampf(float(kmh)/limit,0.,1.)
	if kmh>0: draw_arc(ORIGIN,84,PI,angle,64,ink,4.,true)
	for i in 31:
		var dir:=Vector2.from_angle(PI+PI*i/30.)
		var major:=i%5==0
		draw_line(ORIGIN+dir*(69 if major else 74),ORIGIN+dir*79,ink if major else dim,1.8 if major else 1.,true)
		if major:
			var pt:=ORIGIN+dir*55
			caption(pt.x,minf(pt.y+4,86),str(roundi(limit*i/30.)),10,ink,true,true)
	var needle:=Vector2.from_angle(angle)
	var tip:=ORIGIN+needle*84
	var tail:=ORIGIN+needle*37
	var edge:=needle.orthogonal()*2.5
	draw_line(tail,tip,needle_outline,5.,true)
	draw_colored_polygon(PackedVector2Array([tail-edge,tail+edge,tip]),ink)
	draw_line(tail,tip,ink,1.6,true)
	draw_circle(tip,3.4,needle_outline,true,-1,true)
	draw_circle(tip,2.25,ink,true,-1,true)
	caption(90,72,str(kmh),25,ink,true,true)
	caption(90,86,"км/ч",12,ink,true,true)

	var rate:="%+.1f м/с"%climb if absf(climb)<100. else "%+d м/с"%roundi(climb)
	readout(22,"Высота","%d м"%altitude)
	readout(42,"Верт. ск.",rate)
	readout(62,"Курс","%03d°"%course)
	readout(82,status,"%d%%"%power)
