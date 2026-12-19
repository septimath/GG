extends RefCounted
## Three independently surveyed street elevations. Side and rear elevations keep
## their earlier models. The survey is a visual interpretation, not a floor plan.
const F = preload("res://world/street_frame.gd")
const OSM = {27506018:1, 27505445:3, 27505444:7}
# Unit outward normal in world X/Z, measured on the original OSM frontage.
const NORMAL = {1:Vector2(.799,.601), 3:Vector2(.644,.765), 7:Vector2(.44,.898)}
const SILVER = Color("c7c9c5")
const CREAM = Color("bba97b")
const WINE = Color("915255")
const FRAME = Color("a9afaf")
const SLATE = Color("536069")
const SHADOW = Color("5c5447")

static func street_face(osm:int, normal:Vector3, w:float) -> int:
	var number:int=OSM.get(osm,0)
	if number==0 or w<30. or w>40.: return 0
	var outward:Vector2=NORMAL[number]
	return number if Vector2(normal.x,normal.z).dot(outward)>.975 else 0

static func fascia(number:int,col:int,paint:Color,custom:bool) -> Color:
	if custom: return paint
	if number==1 and col==2: return WINE
	if number==1 and (col==1 or col==3): return CREAM
	return SILVER if number!=3 else Color("d0d1cc")

# A horizontal strip turned inside the balcony. Do not register these visual
# ledges as support: a person on the roof must still see the original footprint.
static func reveal(f:F,x:float,y:float,width:float,depth:float,top:bool,col:Color) -> void:
	var half:=width*.5
	var a:=f.at(x-half,y,.06)
	var b:=f.at(x+half,y,.06)
	var c:=f.at(x+half,y,-depth)
	var d:=f.at(x-half,y,-depth)
	f.b.kind=Vector2(4,0)
	f.b.tint=col
	if top: f.b.quad(a,b,c,d,Vector3.DOWN)
	else: f.b.quad(d,c,b,a,Vector3.UP)

static func side(f:F,x:float,y:float,h:float,depth:float,left:bool,col:Color) -> void:
	var a:=f.at(x,y,-depth)
	var b:=f.at(x,y,.06)
	var up:=Vector3.UP*h
	f.b.kind=Vector2(4,0)
	f.b.tint=col
	if left: f.b.quad(a,b,b+up,a+up,f.right)
	else: f.b.quad(b,a,a+up,b+up,-f.right)

# Keep window reflections and night occupancy keyed to the bay and storey,
# not the corner of each quad. This is also the coordinate system at far LOD.
static func glazing(f:F,x:float,y:float,w:float,h:float,col:int,first:int,rows:int,panes:int,color:Color) -> void:
	var p:=f.at(x,y,0)
	var u:=f.right*w*.5
	var v:=Vector3.UP*h*.5
	f.b.kind=Vector2(27,0)
	f.b.tint=color
	f.b.quad(p+u-v,p-u-v,p-u+v,p+u+v,f.normal,Vector2(col*6,first),Vector2(col*6+panes,first+rows))

static func draw(f:F,fine:F,number:int,w:float,h:float,bottom:float,grade:float,
		levels:int,paint:Color,custom:bool,far:bool) -> void:
	var support=f.b.support
	f.b.support=null
	var rim:=fascia(number,0,paint,custom)
	# The mapped outline is the outer face of the parapets; recesses go inward.
	# The original floor/roof height, collisions, walk planes and tile paint key
	# are never replaced by this decorative skin.
	var cap_h:=clampf(h*.031,1.2,1.8)
	var base_y:=.43
	var step:=(h-cap_h-base_y)/levels
	var width:=(w-.46)/5.
	var metal:=Color("6c7376")
	f.panel(0,(base_y+bottom)*.5,0,w,base_y-bottom,Color("666362"))
	for col in 5:
		var x:float=width*(col-2)
		var color:=fascia(number,col,paint,custom)
		# The centre porch displaces only its own ground-floor bay. At distance
		# five runs of opaque window material preserve the five colour axes.
		var skip:=1 if col==2 else 0
		if far:
			var run:=levels-skip
			glazing(f,x,base_y+step*(skip+run*.5),width,step*run,col,skip,run,4,color)
		else:
			for floor_ in range(skip,levels):
				var y:=base_y+floor_*step
				# Mix open, retrofitted, and old framed loggias deterministically.
				# Broad pattern is documented; individual tenants' panes are not.
				var mixid:=(floor_*7+col*11+number*3)%19
				if mixid<3:
					var depth:=.89
					var front_h:=step*.365
					f.panel(x,y+step*.5,-depth,width,step,SHADOW,26,0.,Vector2(2,1))
					var reveal_col:=Color("b39c71") if number==3 else color.darkened(.17)
					side(f,x-width*.5,y,step,depth,true,reveal_col)
					side(f,x+width*.5,y,step,depth,false,reveal_col)
					reveal(f,x,y+step,width,depth,true,color.darkened(.23))
					reveal(f,x,y+front_h-.05,width,depth,false,SLATE)
					f.panel(x,y+front_h*.5,.06,width,front_h,color,8,3.,Vector2(width,front_h))
					f.panel(x,y+front_h-.025,.075,width,.065,metal)
				else:
					glazing(f,x,y+step*.5,width,step,col,floor_,1,4 if mixid<11 else 3,color)
					var front_h:=step*.298
					f.panel(x,y+front_h*.5,.061,width-.025,front_h,color,8,3.,Vector2(width,front_h))
					f.panel(x,y+front_h,.069,width,.047,metal)
				# Narrow gaps between adjacent screens catch sky/shade even at
				# oblique pedestrian eye level, without adding a draw call.
				f.panel(x-width*.5+.048,y+step*.52,.066,.088,step*.96,rim)
		var cap_y:=h-cap_h
		var back:=Color("ad9462") if number==3 else Color("7e7a70")
		f.panel(x,cap_y+cap_h*.5,-.015 if far else -.9,width,cap_h,back)
		f.panel(x-width*.5+.07,cap_y+cap_h*.5,.04,.14,cap_h,rim)
		if not far:
			side(f,x-width*.5+.14,cap_y,cap_h,.9,true,rim.darkened(.16))
			side(f,x+width*.5,cap_y,cap_h,.9,false,rim.darkened(.16))
			reveal(f,x,cap_y+cap_h-.05,width,.9,true,back.darkened(.25))
	for s in [-1.,1.]: f.panel(s*(w*.5-.118),h*.5,.082,.236,h,rim)
	f.panel(0,h-.085,.08,w,.17,metal)
	# Three different street porches; silhouettes below a window line remain
	# at both LODs. Do not add a new collision or move existing mapped paths.
	var reveal_color:Color={1:Color("8a7669"),3:Color("bc9e69"),7:Color("489791")}[number]
	var door_y:=grade+1.22
	f.panel(0,(step+base_y+bottom)*.5,.015,width,step+base_y-bottom,reveal_color)
	f.panel(0,door_y,.06,width*.39,2.43,Color("495055"))
	f.panel(0,door_y+.37,.08,width*.31,1.48,Color("57686b"),6)
	var canopy_y:=grade+2.73
	f.panel(0,canopy_y,.11,width+.38,.22,metal)
	if not far:
		fine.box(0,canopy_y,.925,width+.38,.22,1.85,metal)
		fine.panel(0,canopy_y+.027,1.86,width+.38,.08,FRAME)
		for s in [-1.,1.]:
			fine.box(s*(width*.5-.12),grade+1.32,1.69,.137,2.64,.137,reveal_color.darkened(.16))
		fine.panel(.04,door_y+.28,.093,.072,2.04,SLATE)
		fine.panel(.28,door_y-.17,.105,.046,.38,FRAME)
	f.b.support=support
