extends Control
## Flight instruments for the two fixed-wing models, in simulation units.
const FONT=preload("res://ui/golos/GolosText.ttf")
const WHITE=Color("f7fbfa")
const DIM=Color("aec7cd")
const MINT=Color("8ce0c3")
const AMBER=Color("ffbf62")
const ORIGIN=Vector2(60,59)
const START=PI*.86
const SWEEP=PI*1.28
const PANEL_SIZE=Vector2(306,118)
var panel:=StyleBoxFlat.new()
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
	panel.bg_color=Color("0c202bef")
	panel.border_color=Color("94b8c48f")
	panel.set_border_width_all(1)
	panel.set_corner_radius_all(17)
	panel.shadow_color=Color("00000044")
	panel.shadow_size=5
	hide()

func fit(w:float,h:float,touch:bool):
	var factor:=clampf(minf((w-16.)/PANEL_SIZE.x,h/650.),.7,1.)
	scale=Vector2.ONE*factor
	var box:=PANEL_SIZE*factor
	position=Vector2((w-box.x)*.5,h-box.y-15.).round()
	if touch and position.x<202.:
		if w>box.x+210.: position.x=w-box.x-10.
		else:
			scale=Vector2.ONE*minf(.70,(w-16.)/PANEL_SIZE.x)
			position=Vector2((w-PANEL_SIZE.x*scale.x)*.5,h-PANEL_SIZE.y*scale.y-5.).round()

func sample(plane,height:float,yaw:float):
	limit=1200 if plane.selected==1 else 240
	kmh=roundi(plane.travel_speed()*3.6)
	altitude=roundi(maxf(0.,height))
	climb=snappedf(plane.vertical_speed,.1)
	course=posmod(roundi(-rad_to_deg(yaw)),360)
	power=roundi(plane.throttle*100.)
	status="ФОРСАЖ" if plane.boost>.12 else "ТЯГА"
	if plane.road_phase: status=["","ЗАХОД","СНИЖЕНИЕ","ПРОБЕГ"][plane.road_phase]
	queue_redraw()

func caption(x:float,y:float,value:String,fs:int,tint:Color,heavy:=false,centered:=false):
	var face:Font=bold if heavy else FONT
	if centered: x-=face.get_string_size(value,0,-1,fs).x*.5
	draw_string(face,Vector2(x,y).round(),value,0,-1,fs,tint)

func _draw():
	draw_style_box(panel,Rect2(Vector2.ZERO,PANEL_SIZE))
	draw_circle(ORIGIN,54,Color("061721"),true,-1,true)
	draw_arc(ORIGIN,51,0,TAU,96,Color("42606e"),1.3,true)
	draw_arc(ORIGIN,48,START,START+SWEEP,80,Color("456370"),3,true)
	var angle:=START+SWEEP*clampf(float(kmh)/limit,0.,1.)
	if kmh>0: draw_arc(ORIGIN,48,START,angle,64,MINT,3,true)
	for i in 31:
		var dir:=Vector2.from_angle(START+SWEEP*i/30.)
		var major:=i%5==0
		draw_line(ORIGIN+dir*(39 if major else 43),ORIGIN+dir*47,WHITE if major else DIM,1.7 if major else 1.,true)
		if major:
			var pt:=ORIGIN+dir*31
			caption(pt.x,pt.y+3,str(roundi(limit*i/30.)),9,DIM,false,true)
	var needle:=Vector2.from_angle(angle)
	draw_line(ORIGIN-needle*5,ORIGIN+needle*43,AMBER,2.5,true)
	draw_circle(ORIGIN,4.3,AMBER,true,-1,true)
	draw_circle(ORIGIN,2.1,Color("102633"),true,-1,true)
	caption(60,93,str(kmh),19,WHITE,true,true)
	caption(60,105,"км/ч",10,MINT,true,true)
	draw_line(Vector2(121,14),Vector2(121,104),Color("42606e"),1.)
	caption(134,22,"ВЫСОТА",10,DIM,true)
	caption(219,22,"ВЕРТ. СКОР.",10,DIM,true)
	caption(134,43,"%d м"%altitude,17,WHITE,true)
	var rate:="%+.1f"%climb if absf(climb)<100. else "%+d"%roundi(climb)
	caption(219,43,rate,16,MINT if climb>=0. else AMBER,true)
	caption(269,43,"м/с",11,DIM)
	draw_line(Vector2(134,53),Vector2(291,53),Color("42606e"),1.)
	caption(134,74,"КУРС",11,DIM,true)
	caption(248,75,"%03d°"%course,17,WHITE,true)
	caption(134,96,status,11,AMBER if status=="ФОРСАЖ" else DIM,true)
	caption(251,96,"%3d%%"%power,13,WHITE,true)
	draw_rect(Rect2(134,102,156,4),Color("42606e"))
	draw_rect(Rect2(134,102,1.56*power,4),AMBER if status=="ФОРСАЖ" else MINT)
