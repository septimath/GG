extends Control
## Shared dashboard for every vehicle. The static face is a separate cached
## canvas item; changing telemetry never invalidates the ring or its labels.
const FONT=preload("res://ui/golos/GolosText.ttf")
const FACE_SIZE=Vector2(228,114)
const ORIGIN=Vector2(114,114)
const RADIUS=107.
const SAMPLE_MS=40

var face:=Control.new()
var readout:=Control.new()
var bold:=FontVariation.new()
var medium:=FontVariation.new()
var ink:=Color("f3f7f3")
var dim:=Color("d8e3e1")
var accent:=Color("acd3c8")
var outline:=Color("101e25e8")
var track:=Color("c6d3d29e")
var night_mix:=0.
var altitude:=-1
var kmh:=0
var limit:=200
var digits:="0"
var height_text:=""
var last_sample:=-SAMPLE_MS

func _ready():
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	size=FACE_SIZE
	bold.base_font=FONT
	bold.variation_opentype={TextServerManager.get_primary_interface().name_to_tag("weight"):700.}
	medium.base_font=FONT
	medium.variation_opentype={TextServerManager.get_primary_interface().name_to_tag("weight"):550.}
	for part in [face,readout]:
		part.mouse_filter=Control.MOUSE_FILTER_IGNORE
		add_child(part)
	face.draw.connect(_draw_face)
	readout.draw.connect(_draw_readout)
	visibility_changed.connect(func(): last_sample=-SAMPLE_MS)
	hide()

## Input dimensions are in UI pixels, not framebuffer pixels on Web.
## The bottom center is clear between the mobile thumb zones; size to that
## opening rather than moving the dashboard up into the view of the vehicle.
func fit(w:float,h:float,touch:bool):
	var span:=minf(FACE_SIZE.x,minf(w-16.,h*.46*2.))
	var bottom:=h
	if touch:
		var unit:=clampf(minf(w/375.,h/350.),.71,1.65)
		span=minf(span,minf(minf(210.,208.*unit),maxf(64.,w-240.*unit)))
		bottom-=maxf(2.,4.*unit)
	scale=Vector2.ONE*maxf(.24,span/FACE_SIZE.x)
	position=Vector2((w-FACE_SIZE.x*scale.x)*.5,bottom-FACE_SIZE.y*scale.y)
	# Positions are intentionally not rounded: a fractional UI density must
	# not move the desktop dashboard off the exact screen centre or edge.

func apply_light(night:float):
	if is_equal_approx(night_mix,night): return
	night_mix=night
	ink=Color("f3f7f3").lerp(Color("c7d3d2"),night)
	dim=Color("d8e3e1").lerp(Color("9faeae"),night)
	accent=Color("b7dcd3").lerp(Color("88b4a8"),night)
	outline=Color("101e25e8").lerp(Color("10191ef8"),night)
	track=Color("c6d3d29e").lerp(Color("889c9a95"),night)
	face.queue_redraw()
	readout.queue_redraw()

## Speeds are in metres per second, and the aircraft clearance keeps the
## flight model's current support reference (terrain, runway or roof).
func sample(speed_mps:float,dial_max:int,clearance:float=-1.):
	var now:=Time.get_ticks_msec()
	var next_altitude:=-1 if clearance<0. else roundi(clearance)
	if now-last_sample<SAMPLE_MS and dial_max==limit and (altitude<0)==(next_altitude<0): return
	last_sample=now
	var next_speed:=maxi(0,roundi(absf(speed_mps)*3.6))
	if dial_max!=limit:
		limit=dial_max
		face.queue_redraw()
	elif next_speed==kmh and next_altitude==altitude: return
	kmh=next_speed
	altitude=next_altitude
	digits=str(kmh)
	height_text="%d м"%altitude if altitude>=0 else ""
	readout.queue_redraw()

func caption(layer:CanvasItem,font:Font,value:String,center:Vector2,fs:int,tint:Color):
	var at:=Vector2(center.x-font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x*.5,center.y)
	layer.draw_string_outline(font,at,value,HORIZONTAL_ALIGNMENT_LEFT,-1.,fs,2,outline)
	layer.draw_string(font,at,value,HORIZONTAL_ALIGNMENT_LEFT,-1.,fs,tint)

func _draw_face():
	face.draw_arc(ORIGIN,RADIUS,PI,TAU,56,outline,4.2,true)
	face.draw_arc(ORIGIN,RADIUS,PI,TAU,56,track,1.4,true)
	# Major divisions land on useful readings (e.g. 0, 50, 100, 150),
	# not rounded quarters like 38 and 113 on a 150 km/h scale.
	var divisions:=3 if limit in [150,300] else (5 if limit==250 else 4)
	var steps:=divisions*6
	for i in steps+1:
		var dir:=Vector2.from_angle(PI+PI*float(i)/steps)
		var major:=i%6==0
		var outer:=ORIGIN+dir*100.
		var inner:=ORIGIN+dir*(88. if major else (92. if i%2==0 else 95.))
		face.draw_line(inner,outer,outline,2.9 if major else 2.2,true)
		face.draw_line(inner,outer,ink if major else dim,1.45 if major else .85,true)
		if major:
			var point:=ORIGIN+dir*76.
			point.y=minf(109.,point.y+4.)
			caption(face,medium,str(roundi(float(limit)*i/steps)),point,11,dim)

func _draw_readout():
	var ratio:=clampf(float(kmh)/limit,0.,1.)
	if ratio>0.:
		var angle:=PI+PI*ratio
		var steps:=maxi(2,ceili(ratio*56.))
		readout.draw_arc(ORIGIN,RADIUS,PI,angle,steps,outline,5.6,true)
		readout.draw_arc(ORIGIN,RADIUS,PI,angle,steps,accent,2.8,true)
		var tip:=ORIGIN+Vector2.from_angle(angle)*RADIUS
		# Keep the travel mark inside the bottom edge at full scale.
		tip.y=minf(tip.y,FACE_SIZE.y-3.4)
		readout.draw_circle(tip,3.4,outline,true,-1.,true)
		readout.draw_circle(tip,2.1,ink,true,-1.,true)
	caption(readout,bold,digits,Vector2(114.,84. if altitude<0 else 75.),36,ink)
	caption(readout,medium,"км/ч",Vector2(114.,102. if altitude<0 else 91.),12,dim)
	if altitude>=0:
		caption(readout,medium,height_text,Vector2(114.,107.),13,accent)
