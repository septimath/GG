extends RefCounted
const Frame = preload("res://world/street_frame.gd")
const Road = preload("res://art/road_furniture.gd")
const Batch = preload("res://world/batch.gd")
const STEEL = Color("3c474f")
const PARCHMENT = Color("ecdfbc")
const BLUE = Color("096eb0")
const SILVER = Color("a8b7c3")

static func draw(b):
	var f = Frame.new(b)
	for i in range(-2,3):
		f.box(i,1.397,-.71,.062,2.794,.071,STEEL)
		f.box(i,.082,-.71,.131,.16,.134,STEEL)
	for j in [-1.,1.]:
		f.box(j*2.,1.362,.493,.063,2.724,.063,STEEL)
		f.box(j*2.,.225,-.1,.063,.075,1.21,STEEL)
		f.box(j*2.,2.577,-.1,.065,.062,1.23,STEEL)
	f.box(0,2.739,0.,4.71,.19,1.95,STEEL)
	f.box(0,2.858,0.,4.755,.064,1.993,PARCHMENT)
	f.box(0,2.892,-.127,4.51,.031,1.642,SILVER)
	f.box(0,2.628,.642,4.15,.043,.15,Color("ffefd8"),true)
	f.box(0,1.374,-.68,4.02,.05,.045,SILVER)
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
	# Perforated seat on two dark legs. Keep the open curb unobstructed.
	for sign_ in [-1,1]:
		f.box(.9+sign_*.743,.257,-.365,.103,.514,.424,STEEL)
	for k in 5:
		f.box(.9,.509,-.114-k*.095,1.911,.063,.077,SILVER)
	for k in 3:
		f.box(.9,.66+k*.103,-.557,1.911,.081,.066,SILVER)
	Road.bus_sign(f,-1.79,3.377,.682)

static func glazing():
	var b = Batch.new()
	var f = Frame.new(b)
	f.panel(0.,1.425,-.727,4.,2.435,Color.WHITE)
	var end = Frame.new(b,f.at(2,1.424,-.104),PI*.5)
	end.panel(0.,0.,0.,1.2,2.323,Color.WHITE)
	var material := StandardMaterial3D.new()
	material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode=BaseMaterial3D.CULL_DISABLED
	material.albedo_color=Color(.25,.53,.61,.32)
	material.roughness=.11
	material.metallic=.34
	return b.mesh(material)
