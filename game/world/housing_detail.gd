extends RefCounted
## Otradnoye apartment elevations. Contour, roof datum and collisions belong to
## City. Only the visible wall modules are generated here, inside the tile batches.
const F = preload("res://world/street_frame.gd")
enum { NONE, SLAB, PAIR, AM, P30, TOWER, BRICK, BAY, HIGH }
const NAMES = ["none","slab","pair","am","p30","tower","brick","bay","high"]
const STYLE = [0,0,2,1,9,0,3,3,6]
# Addresses are exact matches, never prefix matches on numbers. The remaining
# stock gets a morphology-based approximation, not an inferred series tag.
const ADDRESSES = {
	"северный бульвар":{"1":TOWER,"3":TOWER,"4":AM,"7":TOWER,"12":SLAB,"17":SLAB},
	"улица мусоргского":{"11":SLAB},
	"улица бестужевых":{"4":P30,"6":PAIR,"12":P30,"27":SLAB},
	"улица пестеля":{"8а":PAIR},
	"улица декабристов":{"1":P30,"21":AM,"29":AM,"32":P30},
	"каргопольская улица":{"18":P30},
	"олонецкая улица":{"17а":TOWER},
	"отрадная улица":{"1":P30,"9":P30,"11":SLAB,"13":TOWER,"18в":PAIR},
	"отрадный проезд":{"8":BRICK},
	"юрловский проезд":{"14к1":BAY,"14к4":BAY},
	"улица римского-корсакова":{"8":BRICK,"10":BRICK,"12":BRICK,"14":BRICK,"16":BRICK,"18":BRICK}
}
const MILK = Color("dfdeda")
const GRAY = Color("7e8587")
const STEEL = Color("55606a")

static func address(id:Dictionary) -> int:
	var street:=str(id.get("street","")).to_lower()
	var number:=str(id.get("number","")).to_lower().replace(" ","")
	return ADDRESSES.get(street,{}).get(number,NONE)

static func choose(id:Dictionary,material:String,levels:int,pitch:float) -> int:
	# Fragments and podiums can inherit the level count of a much taller wing.
	if levels<5 or levels>27 or pitch<2.53 or pitch>4.05: return NONE
	var named:=address(id)
	if named!=NONE: return named
	if material=="brick": return BRICK
	if levels<=10: return SLAB
	if levels<=14: return P30
	if levels==16: return TOWER
	return HIGH

# Model a return as a single outward-facing plane. The near mesh has real
# depth and a soffit, the distant one retains just the projected window grid.
static func return_wall(f:F,x:float,y:float,height:float,z:float,side:float,
		bevel:float,color:Color) -> void:
	var a:=f.at(x-side*bevel,y,z)
	var d:=f.at(x,y,0.)
	var up:=Vector3.UP*height
	var normal:Vector3=(f.right*side*z+f.normal*bevel).normalized()
	f.b.kind=Vector2(4,0)
	f.b.tint=color
	if side>0.: f.b.quad(d,a,a+up,d+up,normal)
	else: f.b.quad(a,d,d+up,a+up,normal)

static func cap(f:F,x:float,y:float,w:float,z:float,bevel:float,top:bool,color:Color) -> void:
	var r:=w*.5
	var a:=f.at(x-r,y,0.)
	var b:=f.at(x+r,y,0.)
	var c:=f.at(x+r-bevel,y,z)
	var d:=f.at(x-r+bevel,y,z)
	f.b.kind=Vector2(4,0)
	f.b.tint=color
	if top: f.b.quad(a,b,c,d,Vector3.UP)
	else: f.b.quad(d,c,b,a,Vector3.DOWN)

# Open projecting cages on older slabs. Unlike enclosed loggias, the gaps
# expose the actual apartment wall. Slabs are deliberately outside walk support.
static func open_stack(f:F,x:float,w:float,depth:float,pitch:float,
		levels:int,tint:Color) -> void:
	for j in range(1,levels):
		var y:=j*pitch
		cap(f,x,y,w,depth,0.,false,GRAY)
		f.panel(x,y+.072,depth,w,.144,tint.darkened(.21))
		f.panel(x,y+.618,depth-.067,w-.075,.82,tint)
		for side in [-1.,1.]:
			return_wall(f,x+side*(w*.5-.038),y+.21,.82,depth-.067,side,0.,tint.darkened(.16))
		f.panel(x,y+1.063,depth-.054,w,.078,STEEL)
		cap(f,x,y+.145,w,depth,0.,true,tint.darkened(.22))

static func stack(f:F,fine:F,x:float,w:float,pitch:float,levels:int,
		family:int,tint:Color,ordinal:int,distant:bool) -> float:
	var z:float=[0.,.87,1.02,.92,1.21,1.31,.94,.91,1.08][family]
	var bevel:=.56 if family==BAY else 0.
	var wide:bool=w>4.6
	var bottom:=pitch
	var height:=pitch*(levels-1)-.146
	var cream:=tint.lerp(MILK,.48)
	var panel:=cream
	match family:
		SLAB: panel=tint.lerp(Color("a4adaf"),.42)
		PAIR: panel=tint.lerp(Color("aea69d"),.37)
		AM: panel=tint.lerp(Color("a9babc"),.46)
		P30: panel=tint.lerp(Color("b2a797"),.27)
		TOWER: panel=tint.lerp(Color("97958d"),.33)
		BRICK: panel=tint.lerp(Color("aa7156"),.57)
		BAY: panel=cream
		HIGH: panel=tint.lerp(Color("839eaf"),.45)
	if not distant and levels<=10 and family in [SLAB,BRICK] and ordinal%3==1:
		# Keep narrow handrails and sills out of the collision triangulation.
		var support=f.b.support
		f.b.support=null
		open_stack(f,x,w,z,pitch,levels,panel)
		f.b.support=support
		return z
	var panes:=maxi(2,roundi((w-2.*bevel)/(1.38 if family==TOWER else 1.12)))
	f.panel(x,bottom+height*.5,.14 if distant else z,w-2.*bevel,height,panel,27,
			9. if family==P30 else 0.,Vector2(panes,levels-1))
	if distant: return z
	for side in [-1.,1.]:
		var edge:float=x+side*w*.5
		return_wall(f,edge,bottom,height,z,side,bevel,panel.darkened(.19))
		var width:=.168 if family in [P30,TOWER] else .098
		f.panel(edge-side*(bevel+width*.5),bottom+height*.5,z+.021,width,height,cream)
	cap(f,x,bottom,w,z,bevel,false,GRAY)
	cap(f,x,bottom+height,w,z,bevel,true,GRAY)
	f.panel(x,bottom+.088,z+.034,w-2.*bevel,.178,cream)
	f.panel(x,bottom+height-.065,z+.03,w-2.*bevel,.138,GRAY)
	if wide: f.panel(x,bottom+height*.5,z+.038,.14,height,cream)
	# Near-only floor edges, coping and steel flashings in the existing
	# visibility-limited mesh. Keep a tile budget even in very dense blocks.
	if fine.b.count<18000:
		for level in range(1,mini(8,levels)):
			var y:=pitch*level
			var front:=w-2.*bevel-.055
			fine.panel(x,y+pitch*.29,z+.054,front,.079,STEEL)
			if level>1:
				fine.panel(x,y+.035,z+.043,front,.127,cream)
				fine.panel(x,y-.062,z+.041,front,.065,GRAY)
	return z

# Positions follow the same metric bay grid as the glazing. Entrance locations
# come from the mapped edge and its local direction; never invent extra doors.
static func draw(f:F,fine:F,family:int,w:float,bays:int,pitch:float,levels:int,
		tint:Color,doors:Array,edge:int,direction:float,distant:bool) -> float:
	var step:=w/bays
	var unit:=pitch*(levels-1)
	var stairs:={}
	var portals:=PackedFloat32Array()
	for door in doors:
		if int(door[0])!=edge: continue
		var along:float=(float(door[1])-w*.5)*direction+w*.5
		portals.append(along-w*.5)
		var j:=clampi(floori(along/step),0,bays-1)
		if stairs.has(j): continue
		stairs[j]=true
		var x:float=(j+.5)*step-w*.5
		var paint:=tint.lerp(Color("819195"),.39 if family!=P30 else .17)
		f.panel(x,pitch+unit*.5,.14,step-.042,unit,paint,26,5.,Vector2(1,levels-1))
		if not distant:
			for sign_ in [-1.,1.]:
				f.panel(x+sign_*(step*.5-.122),pitch+unit*.5,.18,.151,unit,tint.lightened(.11))
				return_wall(f,x+sign_*(step*.5-.022),pitch,unit,.14,sign_,0.,paint)
	var rhythm:int=[0,5,6,6,5,4,5,5,4][family]
	var span:=2 if family in [PAIR,AM,BRICK] and levels>=8 else 1
	# II-68-inspired screen on a broad, entrance-free elevation. Keep end
	# walls and staircase elevations legible and avoid wrapping the corners.
	var screen:bool=family==TOWER and stairs.is_empty() and w>=23. and w<44.
	var start:=1
	if screen:
		span=2
		rhythm=2
		start=0
	elif family==AM or family==P30:
		start=2
	var ac:float=.095
	var ordinal:=0
	for j in range(start,bays-span+1,rhythm):
		if not screen and j+span==bays: continue
		if stairs.has(j) or (span==2 and stairs.has(j+1)): continue
		var center:float=(j+.5*span)*step-w*.5
		var width:float=step*span-(.16 if screen else .24)
		if pitch<3.33:
			var blocked:=false
			for x in portals:
				if absf(center-x)<width*.5+1.86:
					blocked=true
					break
			if blocked: continue
		var depth:=stack(f,fine,center,width,pitch,levels,family,tint,ordinal,distant)
		if absf(step*(.946-bays*.5)-center)<width*.5+.48: ac=depth+.053
		ordinal+=1
	# Keep a flat horizontal shadow at the slab-to-wall joint. The service
	# belt above vents is aligned with the original painted plinth.
	if not distant:
		f.panel(0,.715,.076,w,.087,tint.darkened(.26))
		if fine.b.count<18000:
			for j in range(1,bays-1,3):
				if stairs.has(j): continue
				var x:float=(j+.5)*step-w*.5
				fine.panel(x,.391,.063,.83,.316,STEEL)
				for k in 3: fine.panel(x,.298+.093*k,.084,.808,.027,GRAY)
	return ac

# The existing roof lip remains the top support. The fascia, louvres and
# hopper sit below it so they cannot obstruct rooftop movement or flight pads.
static func cornice(f:F,fine:F,family:int,w:float,bays:int,h:float,tint:Color) -> void:
	var masonry:=family in [BRICK,BAY]
	var belt:Color=tint.darkened(.16 if masonry else .08)
	if family in [TOWER,HIGH]: belt=tint.lerp(Color("687681"),.55)
	f.panel(0,h-.315,.117,w,.299,belt)
	f.panel(0,h-.181,.171,w,.055,STEEL)
	f.panel(0,h-.469,.124,w,.051,tint.darkened(.39))
	if fine.b.count>=18000: return
	var step:=w/bays
	for j in range(1,bays-1,3 if family in [P30,TOWER] else 5):
		var x:float=(j+.5)*step-w*.5
		fine.panel(x,h-.323,.131,1.026,.18,STEEL)
		for k in 2:
			fine.panel(x,h-.36+k*.076,.151,.988,.021,GRAY)
	if w<=17.: return
	# Connect to the vertical downpipe at x=0.296 m from the left reveal.
	var left:=-w*.5+.296
	fine.box(left,h-.345,.165,.322,.31,.265,GRAY)
	fine.panel(left,h-.247,.308,.316,.051,STEEL)
	fine.panel(left,.497,.231,.137,.177,GRAY)
	fine.box(left,.342,.208,.146,.125,.203,STEEL)

# These fittings sit on the common instanced porch and share its footprint.
# Model separate finishes without creating a new mesh or label per entrance.
static func doorway(f:F,family:int,x:float,y:float,tint:Color) -> void:
	if f.b.count>=18000: return
	var frame:=F.new(f.b,f.at(x,y,0.),f.yaw)
	var dark:=Color("39454b")
	var edge:=tint.lerp(MILK,.5)
	frame.panel(-.333,.376,.496,1.184,.151,GRAY)
	frame.panel(-.333,2.406,.495,1.177,.054,dark)
	frame.panel(.737,1.531,.536,.039,1.769,STEEL)
	frame.panel(.737,.744,.535,.562,.049,GRAY)
	frame.panel(.737,2.398,.535,.562,.048,GRAY)
	if family in [BRICK,BAY]:
		for side in [-1.,1.]:
			frame.box(side*1.54,1.405,.349,.197,2.44,.251,Color("885c4a"))
			frame.panel(side*1.54,1.405,.481,.19,2.439,Color("ba8670"),14)
			frame.panel(side*1.54,.336,.505,.2,.336,GRAY)
		frame.panel(0,2.537,.413,3.244,.108,edge)
	elif family in [SLAB,PAIR,AM]:
		for side in [-1.,1.]:
			frame.panel(side*1.4,2.503,.441,.49,.151,edge)
			frame.box(side*1.39,2.574,1.038,.096,.089,1.638,STEEL)
			frame.panel(side*1.39,2.513,1.859,.11,.043,GRAY)
	else:
		for side in [-1.,1.]:
			frame.panel(side*1.323,1.46,.31,.48,2.272,tint.darkened(.16),14)
			frame.panel(side*1.599,1.46,.32,.07,2.272,edge)
			frame.panel(side*1.306,.575,.331,.487,.411,STEEL)
		frame.box(0,2.536,.513,2.2,.112,.184,edge)
