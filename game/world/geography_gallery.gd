extends RefCounted
## Third-floor gallery. The two surveyed elevations have slightly different
## bearings. Keep the PVC assemblies in the courtyard frame, and the floor,
## classroom partition and door in the classroom frame.
const Batch=preload("res://world/batch.gd")
const PEACH=Color("e58d62")
const PALE=Color("f4ddc6")
const RAD=Color("c45b34")
const WHITE=Color("f8f6ee")
const RUBBER=Color("615d59")
const WOOD=Color("ac6439")
const EDGE=Color("7d422b")
const CEILING=3.146
const WALL=-6.878
const LOW=.774
const HIGH=2.746
const BAR=2.253
const BRASS=Color("d7b379")
const STONE=Color("c8b4a1")

var r # The classroom owns the shared opaque batch, atlas and collision list.

func build(room,facade:Transform3D,count:int,span:float,windows)->AABB:
	r=room
	var frame:=facade.rotated_local(Vector3.UP,PI)
	var length:=span*count
	var center:=frame.origin.x
	var left:=center-length*.5
	var right:=center+length*.5
	var far_z:=frame.origin.z-absf(frame.basis.x.z)*length*.5
	var middle:=(WALL+far_z)*.5
	var depth:=WALL-far_z
	r.finish.set_shader_parameter("court",Vector4(center,frame.origin.z,span,frame.basis.x.z))
	r.finish.set_shader_parameter("hall_half",length*.5)
	r._face(Vector3(center,0.,middle),Vector3.RIGHT*length,Vector3.FORWARD*depth,STONE,1)
	r._face(Vector3(center,CEILING,middle),Vector3.RIGHT*length,Vector3.BACK*depth,PALE,8)
	r._solid(Vector3(center,-.09,middle),Vector3(length,.18,depth))
	r._solid(Vector3(center,CEILING+.09,middle),Vector3(length,.18,depth))
	# The plaster partition is continuous outside the classroom.
	for interval in [Vector2(left,-r.half),Vector2(r.half,right)]:
		var x:float=(interval.x+interval.y)*.5
		var w:float=interval.y-interval.x
		r._box(x,CEILING*.5,WALL+.064,w,CEILING,.128,PEACH,true)
	var door:float=-r.half+1.15
	for interval in [Vector2(left,door-.556),Vector2(door+.556,right)]:
		var x:float=(interval.x+interval.y)*.5
		var w:float=interval.y-interval.x
		r._box(x,1.17,WALL-.006,w,2.34,.012,PEACH)
		r._box(x,.041,WALL-.019,w,.082,.025,Color("774738"))
		r._box(x,2.338,WALL-.016,w,.024,.021,Color("d68b66"))
	r._box(door,2.291,WALL-.006,1.112,.102,.012,PEACH)
	r._box(center,(CEILING+2.34)*.5,WALL-.007,length,CEILING-2.34,.014,PALE)
	r._box(center,CEILING-.041,WALL-.039,length,.079,.061,WHITE)
	r._box(door,.008,WALL+.042,1.03,.016,.174,Color("978168"))
	# The measured window pitch does not divide the outer facade pitch.
	# Keep the courtyard's own alignment across the full run.
	var positions:=PackedVector3Array()
	for i in count:
		var p:=frame*Vector3((i+.5-count*.5)*span,0.,0.)
		positions.append(p)
		windows.courtyard(p+Vector3.UP*((HIGH+LOW)*.5)-frame.basis.z*.042,
				frame.basis.x*(span*.5-.324),Vector3.UP*((HIGH-LOW)*.5-.048))
		r._solid(p+Vector3(0.,CEILING*.5,.055),Vector3(span+.012,CEILING,.178))
		r._solid(p+Vector3(0.,LOW-.023,.201),Vector3(span-.45,.057,.386))
		r._solid(p+Vector3(0.,.225,.237),Vector3(span,.328,.166))
	var room_batch:Batch=r.b
	r.b=Batch.new()
	_bay(span)
	r._instances("CourtyardWindows",positions,frame.basis.get_euler().y)
	r.b=room_batch
	_lights(center,middle,length)
	_end(left,middle,depth,1.)
	_end(right,middle,depth,-1.)
	# Furnish the interior wall, away from the clear route along the glass.
	_notice(door-1.113,"ГЕОГРАФИЯ")
	_display(.12,1)
	_display(left+2.49,2)
	_display(right-2.46,3)
	_bench(left+2.49)
	_bench(right-2.46)
	for x in [left+5.61,right-6.13,right-11.82]: _door(x)
	# Narrow yellow strips across the polished tile are visible in the photo.
	for x in [left+1.43,door-1.13,right-1.43]:
		r._face(Vector3(x,.0018,middle),Vector3.RIGHT*.048,Vector3.FORWARD*(depth-.68),Color("ce9c39"))
	return AABB(Vector3(left,0.,far_z),Vector3(length,CEILING,depth))

func _bay(span:float):
	var width:=span-.558
	var mid:=(LOW+HIGH)*.5
	var divided:=-.059
	r._box(0.,LOW*.5,.07,span,LOW,.14,PEACH)
	r._box(0.,(HIGH+CEILING)*.5,.07,span,CEILING-HIGH,.14,PEACH)
	r._box(0.,.04,.151,span,.08,.022,Color("94664a"))
	for sign_ in [-1.,1.]:
		var x:float=(span*.5-.1395)*sign_
		r._box(x,mid,.07,.279,HIGH-LOW,.14,PEACH)
		var jamb:float=sign_*(width*.5-.034)
		r._box(jamb,mid,.025,.068,HIGH-LOW,.164,WHITE)
		r._box(jamb-.036*sign_,mid,.004,.012,HIGH-LOW-.108,.046,RUBBER)
		r._box(jamb+.049*sign_,mid,.068,.033,HIGH-LOW,.156,WHITE)
		r._box(divided+sign_*.043,mid,.007,.01,HIGH-LOW-.122,.065,RUBBER)
	r._box(divided,mid,.021,.082,HIGH-LOW,.17,WHITE)
	for y in [LOW+.034,BAR,HIGH-.034]:
		r._box(0.,y,.019,width-.122,.068,.157,WHITE)
		r._box(0.,y,.004,width-.121,.084,.047,RUBBER)
	r._box(0.,LOW-.016,.172,width+.111,.045,.437,WHITE)
	r._box(0.,LOW-.046,.374,width+.106,.019,.034,Color("d7ccba"))
	# Opening bead, locking lever and hinge barrels on the right-hand light.
	for x in [divided+.068,width*.5-.092]:
		r._box(x,1.53,.094,.057,1.401,.052,WHITE)
		r._box(x,1.53,.026,.069,1.401,.061,RUBBER)
	for y in [LOW+.087,BAR-.059]:
		r._box(width*.25-.044,y,.094,width*.5-.089,.044,.05,WHITE)
	for y in [1.02,2.054]:
		r._box(width*.5-.075,y,.131,.022,.086,.041,Color("c1bab2"))
	r._box(.007,1.562,.133,.032,.08,.044,Color("d3d2c8"))
	r._box(.007,1.58,.166,.028,.021,.071,WHITE)
	r._box(.007,1.518,.192,.026,.135,.021,WHITE)
	# Low painted convector with real folded sheet fins and open slots.
	for h in [.139,.293]:
		r._rod(Vector3(-span*.5,h,.201),Vector3(span*.5,h,.201),.031,RAD,8)
		r._box(0.,h,.215,span-.096,.082,.115,Color("7e3d25"))
	var step:=(span-.096)/89.
	var fin:=Vector3(-span*.5+.048,.355,.167)
	r.b.kind=Vector2(4,0)
	for i in 89:
		var p:=fin+Vector3.RIGHT*(i*step)
		var a:=p+Vector3(step*.33,0.,.141)
		var b:=a+Vector3.RIGHT*step*.34
		var drop:=Vector3.DOWN*.267
		r.b.tint=Color("a04c29")
		r.b.quad(p,a,a+drop,p+drop,Vector3.LEFT)
		r.b.tint=Color("ed8852")
		r.b.quad(a,b,b+drop,a+drop,Vector3.BACK)
		r.b.tint=RAD
		r.b.quad(b,p+Vector3.RIGHT*step,p+Vector3.RIGHT*step+drop,b+drop,Vector3.RIGHT)
	_blinds(span)

func _blinds(span:float):
	r._box(0.,CEILING-.049,.248,span,.056,.054,WHITE)
	const SLATS=27
	var pitch:=span/SLATS
	var link:=Vector3.ZERO
	for i in SLATS:
		var x:float=(i+.5-SLATS*.5)*pitch
		var hem:=2.488+.031*sin(i*.39)+.009*sin(i*1.97)
		var angle:=.492+.18*sin(i*.72)
		var half:=Vector3.RIGHT.rotated(Vector3.UP,angle)*pitch*.526
		var base:=Vector3(x,hem,.249)
		var drop:=Vector3.UP*(CEILING-.074-hem)
		r.b.kind=Vector2(9,0)
		var tint:=Color("de8369") if i<3 or i>=SLATS-3 else Color("ecc3ae")
		r.b.tint=tint
		r.b.quad(base-half+drop,base+half+drop,base+half,base-half,Vector3.BACK.rotated(Vector3.UP,angle))
		r.b.tint=tint.darkened(.15)
		r.b.quad(base-half+Vector3.UP*.052,base+half+Vector3.UP*.052,base+half,base-half,Vector3.BACK)
		var pin:=base+Vector3(0.,.043,.023)
		if i:
			var dip:=(pin+link)*.5-Vector3.UP*.014
			r._rod(link,dip,.0022,BRASS,3)
			r._rod(dip,pin,.0022,BRASS,3)
		link=pin
		r._box(pin.x,pin.y,pin.z,.008,.018,.009,BRASS)

func _lights(center:float,middle:float,length:float):
	# Two staggered rows of recessed 600 mm fluorescent fittings.
	for i in range(-7,7):
		var x:=center+(i+.5)*2.4
		if absf(x-center)>length*.5-.35: continue
		for side in [-1.,1.]:
			var dx:float=x+side*.30
			var z:float=middle+side*.60
			r._box(dx,CEILING-.014,z,.597,.026,.597,Color("9e958f"))
			r._box(dx,CEILING-.027,z,.564,.006,.564,Color("fff8e8"),false,true)
			for j in range(-1,2):
				r._box(dx,CEILING-.034,z+j*.136,.566,.018,.009,Color("e1d9c4"))
	for i in range(-2,3):
		r._box(center+i*7.2,CEILING-.023,middle,.115,.04,.115,WHITE)

func _end(x:float,z:float,depth:float,sign_:float):
	r._box(x-sign_*.057,CEILING*.5,z,.114,CEILING,depth,PEACH,true)
	r._box(x+sign_*.036,1.142,z,.083,2.284,2.04,EDGE,true)
	for side in [-1.,1.]:
		var dz:float=z+side*.476
		r._box(x+sign_*.08,1.102,dz,.049,2.18,.94,WOOD)
		r._box(x+sign_*.112,1.613,dz,.018,.877,.703,Color("573f31"))
		r._box(x+sign_*.127,1.613,dz,.016,.821,.652,Color("dbbf93"))
		for k in 8:
			r._box(x+sign_*.137,1.613,dz+(k-3.5)*.08,.013,.814,.015,Color("efcca5"))
		r._box(x+sign_*.128,1.021,z+side*.083,.062,.244,.029,BRASS)
	r._box(x+sign_*.083,2.553,z,.092,.191,.567,WHITE)
	r._box(x+sign_*.141,2.553,z,.034,.178,.536,Color("358458"),false,true)
	r.lettering.line(Vector3(x+sign_*.165,2.553,z),sign_*PI*.5,"ВЫХОД",.103,.475,WHITE)

func _notice(x:float,title:String):
	r._box(x,1.662,WALL-.037,.571,.169,.052,EDGE)
	r._box(x,1.662,WALL-.065,.54,.141,.011,WHITE)
	r.lettering.line(Vector3(x,1.663,WALL-.075),PI,title,.06,.478,Color("623c28"))

func _door(x:float):
	r._box(x,1.134,WALL-.044,1.111,2.268,.076,EDGE,true)
	r._box(x,1.098,WALL-.087,.977,2.185,.028,WOOD)
	r._face(Vector3(x,1.091,WALL-.106),Vector3.LEFT*.894,Vector3.UP*2.086,Color("c48950"),3)
	r._box(x+.401,1.023,WALL-.131,.047,.167,.042,BRASS)
	r._box(x+.348,1.057,WALL-.168,.139,.021,.027,BRASS)
	r._box(x,1.712,WALL-.123,.327,.205,.009,WHITE)
	for i in 7:
		r._box(x,1.763-.018*i,WALL-.129,.245 if i else .134,.004,.003,RUBBER)
	r._box(x-.739,1.082,WALL-.044,.086,.086,.045,WHITE)

func _display(x:float,tile:int):
	r._box(x,1.634,WALL-.042,2.147,1.069,.073,EDGE,true)
	r._box(x,1.634,WALL-.083,2.088,1.012,.023,Color("cf9b67"))
	r._print(tile,Vector3(x-.272,1.637,WALL-.097),Vector3.LEFT*1.453,Vector3.UP*.891)
	for i in 4:
		var dx:=x+.733+(i%2-.5)*.281
		var y:=1.65+(floorf(i*.5)-.5)*.442
		r._box(dx,y,WALL-.102,.246,.347,.006,WHITE)
		r._box(dx,y+.12,WALL-.108,.214,.045,.003,Color("55768a") if i%2 else Color("97865c"))
		for j in 9:
			r._box(dx,y+.073-j*.023,WALL-.108,.183-.021*sin(j+i),.005,.002,RUBBER)
		r._box(dx,y+.16,WALL-.112,.015,.015,.015,Color("af4b33"))

func _bench(x:float):
	r._solid(Vector3(x,.229,WALL-.259),Vector3(1.864,.458,.462))
	for i in 5:
		r._box(x,.439,WALL-.096-i*.081,1.862,.039,.073,Color("c38953"))
	for side in [-1.,1.]:
		var pos:float=x+.755*side
		r._box(pos,.404,WALL-.254,.043,.047,.423,RUBBER)
		for j in 2:
			r._box(pos,.204,WALL-.102-j*.307,.04,.408,.04,RUBBER)
