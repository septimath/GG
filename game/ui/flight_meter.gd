extends Control
## Flight instruments for the two fixed-wing models, in simulation units.
const FONT=preload("res://ui/golos/GolosText.ttf")
const WHITE=Color("f7fbfa")
const DIM=Color("aec7cd")
const MINT=Color("a5ffd6")
const AMBER=Color("ffbf62")
const ORIGIN=Vector2(90,91)
const PANEL_SIZE=Vector2(340,92)
const BACKDROP=Color("0c2e3daf")
var panel:=StyleBoxFlat.new()
var bold:=FontVariation.new()
var kmh:=0
var limit:=240
var altitude:=0
var climb:=0.
var course:=0
var power:=0
var status:=""
var dial:=PackedVector2Array()

func _ready():
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	size=PANEL_SIZE
	bold.base_font=FONT
	bold.variation_opentype={TextServerManager.get_primary_interface().name_to_tag("weight"):700.}
	panel.bg_color=BACKDROP
	panel.set_corner_radius_all(14)
	panel.set_border_width_all(1)
	panel.border_color=Color("ffffff54")
	for i in 97: dial.append(ORIGIN+Vector2.from_angle(PI+PI*i/96.)*89.)
	hide()

func fit(w:float,h:float,touch:bool):
	var factor:=clampf(minf((w-16.)/PANEL_SIZE.x,h/630.),.7,1.)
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
	status="Форсаж" if plane.boost>.12 else "Тяга"
	queue_redraw()

func caption(x:float,y:float,value:String,fs:int,tint:Color,heavy:=false,centered:=false):
	var face:Font=bold if heavy else FONT
	if centered: x-=face.get_string_size(value,0,-1,fs).x*.5
	draw_string(face,Vector2(x,y).round(),value,0,-1,fs,tint)

func readout(y:float,label:String,value:String,tint:=WHITE):
	caption(198,y,label,13,DIM)
	caption(327-bold.get_string_size(value,0,-1,14).x,y,value,14,tint,true)

func _draw():
	draw_colored_polygon(dial,BACKDROP)
	draw_arc(ORIGIN,88.5,PI,TAU,90,Color("ffffff70"),1.,true)
	draw_arc(ORIGIN,85,PI,TAU,84,Color("c5d9de80"),2.,true)
	var angle:=PI+PI*clampf(float(kmh)/limit,0.,1.)
	if kmh>0: draw_arc(ORIGIN,85,PI,angle,64,MINT,3.,true)
	for i in 31:
		var dir:=Vector2.from_angle(PI+PI*i/30.)
		var major:=i%5==0
		draw_line(ORIGIN+dir*(70 if major else 77),ORIGIN+dir*82,WHITE if major else DIM,1.8 if major else 1.,true)
		if major:
			var pt:=ORIGIN+dir*56
			caption(pt.x,minf(pt.y+4,86),str(roundi(limit*i/30.)),10,WHITE,true,true)
	var needle:=Vector2.from_angle(angle)
	var tip:=ORIGIN+needle*83
	var tail:=ORIGIN+needle*36
	var edge:=needle.orthogonal()*2.4
	draw_colored_polygon(PackedVector2Array([tail-edge,tail+edge,tip]),AMBER)
	draw_line(tail,tip,AMBER,1.6,true)
	caption(90,73,str(kmh),24,WHITE,true,true)
	caption(90,87,"км/ч",12,MINT,true,true)

	draw_style_box(panel,Rect2(187,3,153,88))
	var rate:="%+.1f м/с"%climb if absf(climb)<100. else "%+d м/с"%roundi(climb)
	readout(22,"Высота","%d м"%altitude)
	readout(42,"Верт. ск.",rate,MINT if climb>=0. else AMBER)
	readout(62,"Курс","%03d°"%course)
	readout(82,status,"%d%%"%power,AMBER if status=="Форсаж" else WHITE)
