extends RefCounted
const Frame = preload("res://world/street_frame.gd")
const Road = preload("res://art/road_furniture.gd")
const Batch = preload("res://world/batch.gd")
const STEEL = Color("3c474f")
const CANOPY = Color("203444")
const BLUE = Color("096eb0")
const SILVER = Color("a8b7c3")

static func draw(b):
	var f = Frame.new(b)
	for i in range(-2,3):
		f.box(i,1.397,-.71,.062,2.794,.071,STEEL)
		f.box(i,.082,-.71,.131,.16,.134,STEEL)
	for j in [-1.,1.]:
		f.box(j*2.,1.362,.493,.063,2.724,.063,STEEL)
		f.box(j*2.,.092,.493,.128,.207,.128,CANOPY)
		f.box(j*2.,.225,-.1,.063,.075,1.21,STEEL)
		f.box(j*2.,2.577,-.1,.065,.062,1.23,STEEL)
	# Shallow roof tray. The existing stop name runs along Z = .992.
	f.box(0,2.75,0.,4.73,.226,1.95,CANOPY)
	f.box(0,2.867,0.,4.755,.036,1.975,STEEL)
	f.box(0,2.886,-.039,4.51,.022,1.761,SILVER)
	for k in range(-2,3):
		f.box(k*.825,2.904,-.039,.033,.022,1.761,STEEL)
		f.box(k*.825,2.615,-.11,.048,.055,1.56,STEEL)
	f.box(0,2.607,.662,4.449,.073,.177,STEEL)
	f.box(0,2.568,.662,4.27,.021,.113,Color("ffefd8"),true)
	f.box(0,2.632,.966,4.73,.021,.041,SILVER)
	f.box(0,1.374,-.646,4.02,.037,.054,SILVER)
	f.box(0,.228,-.709,4.02,.076,.061,STEEL)
	# Split pin clamps bear on the rear glass, visible from both sides.
	for i in range(-2,3):
		for y in [.45,2.265]:
			f.box(i,y,-.704,.128,.064,.107,SILVER)
	# Full-height illuminated art panel, timetable and a small route diagram.
	f.box(-2.03,1.369,-.123,.182,2.474,1.239,STEEL)
	for s in [-1.,1.]:
		var side = Frame.new(b,f.at(-2.03+s*.101,1.366,-.12),s*PI*.5)
		side.panel(0,0,0,1.115,2.35,Color("5996c8"),5)
		side.disc(-.148,.607,.017,.284,Color("ffd381"))
		for j in 6:
			var h := .44 + sin(j*2.1)*.174
			side.panel(-.459+j*.18,-.612+h*.5,.021,.162,h,Color("145985"))
		side.panel(.0,-.832,.019,1.091,.488,Color("196369"))
		for j in 3: side.panel(0.,-.737-j*.084,.027,.67-j*.086,.042,Color.WHITE)
	f.box(-.563,1.484,-.583,.786,1.391,.115,STEEL)
	f.panel(-.563,1.484,-.519,.722,1.327,Color("efece2"),5)
	f.panel(-.563,2.,-.508,.702,.245,BLUE)
	for k in 7:
		var y := 1.744-k*.127
		f.panel(-.792,y,-.499,.19,.059,Color("216696") if k%3 else Color("e88427"))
		f.panel(-.46,y,-.499,.352,.022,STEEL)
		f.panel(-.473,y-.042,-.499,.329,.016,SILVER)
	b.seat_line(Vector3(.9,.5405,-.254),PI,3,.601)
	# Perforated seat on two dark legs. Keep the open curb unobstructed.
	for sign_ in [-1,1]:
		var x:float = .9+sign_*.743
		f.box(x,.257,-.365,.091,.514,.123,STEEL)
		f.box(x,.039,-.365,.138,.081,.382,CANOPY)
		f.box(x,.446,-.29,.077,.071,.47,STEEL)
		f.box(x,.674,-.609,.066,.519,.065,STEEL)
	for k in 5:
		f.box(.9,.509,-.114-k*.095,1.911,.063,.077,SILVER)
	for k in 3:
		f.box(.9,.66+k*.103,-.557,1.911,.081,.066,SILVER)
	for x in [-1.99,-1.59]:
		f.box(x,2.934,.685,.052,.116,.137,STEEL)
	Road.bus_sign(f,-1.79,3.377,.682)
	# A perpendicular repeat faces the approaching bus.
	var flag = Frame.new(b,f.at(-2.061,3.377,.29),PI*.5)
	flag.box(0,-.465,0,.45,.056,.133,STEEL)
	Road.bus_sign(flag,0.,0.,0.)

static func glazing():
	var b = Batch.new()
	var f = Frame.new(b)
	f.panel(0.,1.425,-.727,4.,2.435,Color.WHITE,4,0.,Vector2(4.,2.435))
	var end = Frame.new(b,f.at(2,1.424,-.104),PI*.5)
	end.panel(0.,0.,0.,1.2,2.323,Color.WHITE,4,0.,Vector2(1.2,2.323))
	var material:=ShaderMaterial.new()
	material.shader=preload("res://art/windscreen.gdshader")
	material.set_shader_parameter(&"shelter",true)
	return b.mesh(material)
