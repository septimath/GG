extends Node3D
## School 962. The three real facade bays set the length of the classroom.
## +Z points through the windows. Students face -X, windows on their left.
const Batch=preload("res://world/batch.gd")
const CREAM=Color("eeeade")
const LIME=Color("ded79f")
const IVORY=Color("f3f1e7")
const ENAMEL=Color("821f27")
const STEEL=Color("929694")
const SILVER=Color("c8c9bf")
const COAL=Color("29282c")
const BEECH=Color("de9d65")
const EDGING=Color("b57947")
const WALL=-6.75
const HEIGHT=3.65
const DESK_Z=-1.59
const ROW_STEP=1.94

var boxes:Array[AABB]=[]
var b:=Batch.new()
var half:float
var finish:=ShaderMaterial.new()

func build(span:float):
	half=span*1.5
	finish.shader=preload("res://art/geography.gdshader")
	finish.set_shader_parameter("atlas",preload("res://art/geography.webp"))
	finish.set_shader_parameter("half_width",half)
	_shell()
	_corridor()
	_windows(span)
	_front()
	_teacher()
	_shelves()
	_lights()
	_pupils()
	var mesh:=b.attach(self,finish) as MeshInstance3D
	mesh.name="Geography"
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b=null

func _solid(p:Vector3,size:Vector3):
	boxes.append(AABB(p-size*.5,size))

func _box(x:float,y:float,z:float,w:float,h:float,d:float,c:Color,solid:=false,lit:=false):
	var p:=Vector3(x,y,z)
	var size:=Vector3(w,h,d)
	b.box(p,size,c,0.,lit)
	if solid: _solid(p,size)

func _face(p:Vector3,right:Vector3,up:Vector3,col:Color,kind:=4):
	b.kind=Vector2(kind,0)
	b.tint=col
	var u:=right*.5
	var v:=up*.5
	b.quad(p-u+v,p+u+v,p+u-v,p-u-v,u.cross(v).normalized())

func _wood(p:Vector3,size:Vector3,col:Color):
	b.box(p,size,col.darkened(.08))
	_face(p+Vector3.UP*(size.y*.5+.001),Vector3.RIGHT*size.x,Vector3.FORWARD*size.z,col,3)

# One atlas for the wall charts, desk accessories, screens and globes.
func _uv(tile:int,u:=0.,v:=0.)->Vector2:
	return Vector2(fposmod(tile,2.)*.5+.002+u*.496,floorf(tile*.5)*.25+.002+v*.246)

func _print(tile:int,p:Vector3,right:Vector3,up:Vector3,mode:=0):
	b.kind=Vector2(2,mode)
	b.tint=Color.WHITE
	var u:=right*.5
	var v:=up*.5
	b.quad(p-u+v,p+u+v,p+u-v,p-u-v,u.cross(v).normalized(),_uv(tile),_uv(tile,1.,1.))

# Hollow tube detail, with a low segment count for thin fittings and cables.
func _rod(a:Vector3,d:Vector3,r:float,col:Color,sides:=5):
	var axis:=a.direction_to(d)
	var x:=axis.cross(Vector3.RIGHT if absf(axis.x)<.92 else Vector3.UP).normalized()
	var y:=axis.cross(x)
	b.tint=col
	b.kind=Vector2(6,0)
	var last:=x*r
	for i in range(1,sides+1):
		var t:=TAU*i/sides
		var next:=(x*cos(t)+y*sin(t))*r
		b.quad(a+last,a+next,d+next,d+last,(last+next).normalized())
		last=next

func _ball(p:Vector3,r:float,col:Color,segments:=8,globe:=false,phase:=0.):
	var rings:=segments>>1
	b.tint=col
	b.kind=Vector2(7 if globe else 6,0)
	var last:=PackedVector3Array()
	for i in rings+1:
		var theta:=PI*i/rings
		var row:=PackedVector3Array()
		for j in segments+1:
			var a:=TAU*j/segments+phase
			var u:=Vector3(cos(a)*sin(theta),cos(theta),-sin(a)*sin(theta))
			if globe: u=u.rotated(Vector3.RIGHT,.38)
			row.push_back(p+u*r)
			if i and j:
				var normal:=(last[j-1]+last[j]+row[j-1]+row[j]-4.*p).normalized()
				b.quad(last[j-1],last[j],row[j],row[j-1],normal,
					_uv(4,float(j-1)/segments,float(i-1)/rings),_uv(4,float(j)/segments,float(i)/rings))
		last=row

func _shell():
	var width:=2.*half
	_face(Vector3(0.,0.,WALL*.5),Vector3.RIGHT*width,Vector3.FORWARD*(-WALL),Color("c78957"),0)
	_face(Vector3(0.,HEIGHT,-4.825),Vector3.RIGHT*width,Vector3.BACK*9.65,CREAM)
	for side in [-1.,1.]:
		var x:float=(half+.045)*side
		_box(x,1.22,WALL*.5,.09,2.44,-WALL,LIME)
		_box(x,3.045,WALL*.5,.09,HEIGHT-2.44,-WALL,CREAM)
		_solid(Vector3(x,HEIGHT*.5,WALL*.5),Vector3(.09,HEIGHT,-WALL))
		_box(x-side*.058,.041,WALL*.5,.026,.082,-WALL,Color("c9b383"))
		_box(x-side*.068,3.55,WALL*.5,.046,.076,-WALL,IVORY)
	# The fixed partition's one collision volume also spans the open doorway.
	_solid(Vector3(0.,HEIGHT*.5,WALL-.064),Vector3(width,HEIGHT,.128))
	var door:=-half+1.15
	for ab in [Vector2(-half,door-.53),Vector2(door+.53,half)]:
		var x:float=(ab.x+ab.y)*.5
		var w:float=ab.y-ab.x
		_box(x,1.22,WALL-.064,w,2.44,.128,Color("c8d9b5"))
		_box(x,.041,WALL+.015,w,.082,.03,Color("ac9e7c"))
	_box(door,2.32,WALL-.064,1.06,.24,.128,Color("c8d9b5"))
	_box(0.,3.045,WALL-.064,width,HEIGHT-2.44,.128,CREAM)
	for side in [-1.,1.]:
		_box(door+side*.53,1.11,WALL-.05,.078,2.22,.195,IVORY)
		_box(door+side*.511,1.11,WALL+.04,.018,2.22,.045,Color("c8bc9b"))
	_box(door,2.22,WALL-.049,1.14,.081,.20,IVORY)
	_box(door,.009,WALL-.048,1.01,.018,.21,Color("afa68d"))
	# Real open leaf with edge, hinge knuckles and handle on the corridor side.
	var hinge:=door+.472
	_box(hinge,1.084,WALL-.61,.047,2.16,.98,Color("ddc59e"))
	_box(hinge-.026,1.10,WALL-.62,.009,1.96,.81,Color("e7d0b0"))
	for h in [.25,1.86]:
		_box(hinge,h,WALL-.12,.053,.109,.037,STEEL)
	_box(hinge-.036,1.,WALL-1.,.015,.18,.047,Color("948675"))
	_box(hinge-.075,1.04,WALL-1.,.09,.027,.025,SILVER)
	_box(hinge-.119,1.04,WALL-.94,.025,.027,.135,SILVER)
	# Physical world map on the pale green side wall.
	_print(3,Vector3(-.68,1.95,WALL+.014),Vector3.RIGHT*2.36,Vector3.UP*1.58)
	for y in [1.14,2.76]:
		_box(-.68,y,WALL+.015,2.46,.032,.038,Color("786955"))

func _corridor():
	_face(Vector3(0.,0.,-8.20),Vector3.RIGHT*half*2.,Vector3.FORWARD*2.9,Color("c0b5a1"),1)
	var orange:=Color("e89264")
	for s in [-1.,1.]:
		_box((half+.045)*s,1.825,-8.2,.09,HEIGHT,2.9,orange)
	_box(0.,.405,-9.48,half*2.,.81,.20,orange)
	_box(0.,3.3,-9.48,half*2.,.7,.2,orange)
	_box(0.,.795,-9.347,half*2.,.068,.33,IVORY)
	# Sunlit courtyard elevation behind the PVC frame and peach vertical blinds.
	_box(0.,1.89,-9.632,half*2.,2.20,.022,Color("c9e0ee"),false,true)
	for floor in 2:
		var y:=1.01+.696*floor
		_box(0.,y,-9.599,half*2.,.7,.018,Color("c6ced0"),false,true)
		for i in 13:
			var x:=(i-6)*half*.152
			_box(x,y,-9.569,.515,.433,.018,Color("8fa7b0"),false,true)
			_box(x,y,-9.551,.028,.433,.017,IVORY)
			_box(x,y+.117,-9.548,.515,.026,.017,IVORY)
	_box(0.,1.99,-9.542,half*2.,.135,.018,Color("d8d1a9"),false,true)
	for i in 7:
		var x:=half*(i/3.-1.)
		_box(x,1.884,-9.438,.094,2.16,.076,IVORY)
		_box(x+.032,1.75,-9.377,.027,.135,.056,IVORY)
	for h in [.864,2.46,2.917]:
		_box(0.,h,-9.438,half*2.,.068,.075,IVORY)
	for i in 72:
		var x:=half*((i+.5)/36.-1.)
		var h:=.45+.081*cos(i*.21)
		b.box(Vector3(x,2.997-h*.5,-9.332),Vector3(half/34.,h,.008),Color("deb19b") if i%2 else Color("f0c9b3"),.32)
		_box(x,2.999-h,-9.328,half/35.,.023,.015,Color("bf917f"))
	_box(0.,.228,-9.296,half*2.,.286,.121,Color("a85434"))
	for i in 118:
		_box(half*((i+.5)/59.-1.),.23,-9.237,.024,.291,.094,Color("d27849"))
	_box(0.,3.51,-8.09,half*2.,.10,.18,IVORY,false,true)

func _windows(span:float):
	_box(0.,3.148,-.232,half*2.,.044,.054,SILVER)
	for i in 3:
		var x:=(i-1.)*span
		_box(x,2.879,-.158,span-.50,.066,.069,IVORY)
		_box(x,2.737,-.159,span-.52,.218,.013,Color("dddcd2"))
		_box(x,2.629,-.161,span-.52,.024,.025,SILVER)
		_box(x,.34,-.177,span-.70,.403,.098,Color("d1ccae"))
		_solid(Vector3(x,.34,-.186),Vector3(span-.70,.429,.11))
		for j in 25:
			_box(x+(j-12)*(span-.73)/25.,.34,-.206,.042,.426,.067,Color("f2e9cf"))
	# Gathered mint fabric at the reveals; keep the open leaf and sill free.
	for i in 4:
		var end:=i==0 or i==3
		var x:=(i-1.5)*span+(.15 if i==0 else (-.14 if i==3 else 0.))
		var w:=.263 if end else .48
		for j in 12:
			var xx:=x+(j-5.5)*w/12.
			var drop:=.873+.028*sin(j*.89)
			var color:=Color("92bca6") if j%2 else Color("c3e2cc")
			b.box(Vector3(xx,(3.124+drop)*.5,-.281),Vector3(w/8.6,3.124-drop,.013),color,-.55 if j%2 else .55)
			_box(xx,drop,-.29,w/12.,.021,.034,color.darkened(.085))

func _front():
	var x:=-half
	var center:=-3.317
	for q in [[-1.114,1,0],[-5.538,2,3]]:
		var z:float=q[0]
		for h in 2:
			var height:=2.458 if h==0 else 1.291
			_print(q[h+1],Vector3(x+.024,height,z),Vector3.FORWARD*1.91,Vector3.UP*1.146)
			for side in [-1.,1.]:
				_box(x+.028,height+side*.578,z,.024,.03,1.985,Color("a2865c") if h==0 else Color("afa87d"))
			_box(x+.042,height+.57,z,.022,.053,.08,COAL)
	_box(x+.082,1.54,center,.147,1.426,2.428,COAL,true)
	_box(x+.159,1.54,center,.012,1.361,2.368,Color("181c23"))
	_print(6,Vector3(x+.17,1.55,center),Vector3.FORWARD*2.317,Vector3.UP*1.304,1)
	_box(x+.167,.824,center,.024,.034,2.41,Color("10111a"))
	_box(x+.189,.808,center+.19,.077,.022,.57,STEEL)
	for j in 4:
		_box(x+.184,.862,center+.786+j*.044,.016,.012,.023,SILVER)
	_box(x+.186,.863,center+1.,.009,.009,.013,Color("8beabc"),false,true)
	for t in range(2):
		var cable:=Vector3(x+.103,.827,center+.95-.049*t)
		var elbow:=cable+Vector3(-.052,-.31,.037-.058*t)
		_rod(cable,elbow,.007,COAL)
		_rod(elbow,Vector3(x+.035,.23,-1.833),.007,COAL)
	_box(x+.031,.23,-1.829,.064,.10,.148,IVORY)
	_box(x+.110,1.258,center+1.304,.104,.136,.132,COAL)
	_pens(Vector3(x+.114,1.324,center+1.304))
	# The small flag over the display is separate from the large shelf cloth.
	_rod(Vector3(x+.09,2.245,-2.651),Vector3(x+.10,2.716,-2.782),.008,Color("906a42"))
	_print(5,Vector3(x+.102,2.59,-2.908),Vector3(0.,-.092,-.31),Vector3(0.,.19,-.054))

func _pens(p:Vector3):
	for i in 9:
		var direction:=Vector3(cos(i*2.39),0.,sin(i*2.39))
		var ink:Color=[Color("295bae"),Color("d64435"),Color("278475"),COAL,Color("efac42")][i%5]
		_rod(p+direction*.022-Vector3.UP*.055,p+direction*(.042+i*.003)+Vector3.UP*(.063+i*.009),.0058,ink)

func _teacher():
	var x:=-half+1.276
	var z:=-1.453
	var walnut:=Color("a36242")
	_solid(Vector3(x,.38,z),Vector3(.781,.76,2.035))
	_wood(Vector3(x,.743,z),Vector3(.781,.034,2.035),Color("c68a69"))
	_box(x+.30,.47,z,.031,.478,1.91,walnut)
	_box(x,.37,z+.947,.667,.73,.039,walnut)
	_box(x,.364,z-.717,.692,.71,.494,walnut.darkened(.16))
	# Narrow trays, fronts and U-shaped drawer pulls.
	for i in 3:
		var y:=.14+i*.183
		_box(x-.352,y,z-.719,.019,.173,.455,walnut)
		for s in [-1.,1.]:
			_box(x-.376,y+.026,z-.719+s*.066,.037,.011,.012,SILVER)
		_box(x-.396,y+.026,z-.719,.012,.012,.138,SILVER)
	_box(x-.354,.648,z-.72,.026,.127,.464,Color("483831"))
	_box(x-.365,.626,z-.75,.019,.044,.34,Color("e4d3b1"))
	# Laptop with a recessed keyboard, screen bezel, document view and cable.
	var pc:=Vector3(x-.073,.77,z+.582)
	b.box(pc,Vector3(.305,.02,.39),COAL)
	var screen:=pc+Vector3(.148,.129,0.)
	b.box(screen,Vector3(.018,.247,.392),COAL)
	_print(7,screen+Vector3.LEFT*.01,Vector3.BACK*.369,Vector3.UP*.218,1)
	_ball(screen+Vector3(.012,0.,0.),.016,SILVER)
	_solid(screen,Vector3(.018,.247,.392))
	_box(pc.x-.08,.782,pc.z,.072,.005,.126,STEEL)
	for i in 6:
		_box(pc.x+.007+i*.021,.782,pc.z,.016,.005,.35,Color("54545a"))
	# Discrete keys on external keyboard and two-button mouse.
	var key:=Vector3(x-.274,.77,z-.698)
	b.box(key,Vector3(.156,.018,.427),COAL)
	for i in 6:
		for j in 18:
			if i==0 and j>=3 and j<=9: continue
			_box(key.x+(i-2.5)*.023,.782,key.z+(j-8.5)*.022,.020,.009,.018,Color("545254"))
	_box(key.x-.057,.782,key.z-.055,.02,.009,.149,Color("545254"))
	_box(x-.26,.773,z-.391,.107,.026,.065,COAL)
	_box(x-.227,.789,z-.391,.036,.008,.007,STEEL)
	_rod(Vector3(pc.x+.1,.778,pc.z-.19),Vector3(x+.28,.767,z-.45),.004,COAL)
	# Stacks of atlases, open workbook, skew loose sheets and a pen.
	for i in 6:
		var q:=Vector3(x+.208,.773+i*.022,z-.725+i*.009)
		b.box(q,Vector3(.274,.020,.401),Color("e0d4bc"),i*.041)
		b.box(q+Vector3.UP*.011,Vector3(.283,.004,.414),Color("598575") if i%2 else Color("60758b"),i*.041)
	var book:=Vector3(x+.076,.767,z-.19)
	b.box(book,Vector3(.336,.014,.471),Color("6f8975"))
	_print(0,book+Vector3.UP*.008,Vector3.BACK*.452,Vector3.RIGHT*.328)
	for i in 5:
		var q:=Vector3(x-.164+.077*sin(3.2*i),.777+i*.003,z+.041+.099*cos(i*2.71))
		var angle:=sin(i*2.36)*.39
		b.box(q,Vector3(.285,.002,.217),IVORY,angle)
		for j in 12:
			var offset:=Vector3(.104-j*.016,.0014,-.009).rotated(Vector3.UP,angle)
			b.box(q+offset,Vector3(.003,.0005,.161+.015*sin(j*1.8)),Color("aaa79c"),angle)
	_rod(Vector3(x-.243,.799,z+.087),Vector3(x-.114,.799,z+.162),.006,Color("325dba"))
	for q in [Vector3(x+.215,.812,z+.246),Vector3(x+.205,.812,z+.388)]:
		b.box(q,Vector3(.104,.104,.103),Color("695345"))
		_pens(q+Vector3.UP*.052)
	# Small blue flower in a ceramic pot by the window.
	_box(x+.192,.817,z+.821,.156,.115,.142,Color("c87550"))
	for i in 3:
		var stem:=Vector3(x+.183,.879,z+.82)
		var tip:=stem+Vector3(.079*cos(i*2.09),.233+.045*i,.068*sin(i*2.09))
		_rod(stem,tip,.003,Color("407154"))
		for j in 5:
			_ball(tip+Vector3(.022*cos(j*1.257),.008,.023*sin(j*1.257)),.016,Color("7ab5db"),6)
		_ball(tip,.013,Color("fab745"),6)
	# Five-spoke caster base, adjustable column, burgundy task chair and arms.
	var base:=Vector3(x-.763,0.,z)
	_solid(base+Vector3.UP*.51,Vector3(.477,1.02,.529))
	for i in 5:
		var toe:=base+Vector3.RIGHT.rotated(Vector3.UP,TAU*i/5.)*.30
		_rod(base+Vector3.UP*.141,toe+Vector3.UP*.076,.021,COAL)
		_ball(toe+Vector3.UP*.04,.04,COAL)
	_rod(base+Vector3.UP*.105,base+Vector3.UP*.47,.038,STEEL)
	b.box(base+Vector3.UP*.446,Vector3(.46,.076,.486),Color("72343c"))
	b.box(base+Vector3(-.213,.766,0.),Vector3(.072,.565,.467),Color("72343c"))
	for s in [-1.,1.]:
		_box(base.x,.55,z+s*.256,.034,.24,.032,COAL)
		_box(base.x-.026,.666,z+s*.256,.298,.036,.046,COAL)


func _shelves():
	var x:=half-.206
	var cabinet:=Color("b87650")
	var width:=.993
	var colors:=[Color("4e7488"),Color("cb8262"),Color("6faebe"),Color("21686a"),Color("c9b169"),Color("d6c4a4"),Color("905866")]
	_solid(Vector3(x,1.114,-3.505),Vector3(.402,2.228,6.*width))
	for i in 6:
		var z:=-3.505+(i-2.5)*width
		_box(x,.503,z,.399,.984,width-.012,cabinet.darkened(.24))
		_box(x+.185,1.611,z,.023,1.222,width-.028,Color("785036"))
		for side in [-1.,1.]:
			_box(x,1.615,z+side*.484,.394,1.22,.021,cabinet)
			_face(Vector3(x-.202,.5,z+side*.245),Vector3.BACK*.478,Vector3.UP*.958,cabinet,3)
			_box(x-.218,.838,z+side*.05,.021,.105,.016,Color("ceaf6a"))
		for j in 4:
			_box(x,1.+j*.4,z,.408,.029,width,cabinet)
		# Numbered sets of atlases, contrasting cloth spines, labels, paper stacks.
		for j in 3:
			if j==1 and i%2==0:
				for k in 7:
					_box(x-.085,1.432+k*.034,z+.043*sin(k),.228,.03,.54,colors[(i+k)%7])
				continue
			for k in 14:
				var height:=.278+.079*sin(.29*k+i+.65*j)
				var spine:Color=colors[(i*3+j+floori(k*.27))%7]
				var zz:=z+(k-6.5)*.065
				_box(x-.062,1.017+j*.4+height*.5,zz,.264,height,.059,spine)
				_face(Vector3(x-.196,1.07+j*.4,zz),Vector3.BACK*.041,Vector3.UP*.023,IVORY)
	# Folded tricolour hangs in front of the middle-left shelves.
	var flag_z:=-4.404
	for i in 28:
		var u:=i/28.
		var v:=(i+1.)/28.
		var start:=Vector3(x-.241-.019*sin(u*36.),2.201-.041*sin(u*PI),flag_z+(u-.5)*1.943)
		var end:=Vector3(x-.241-.019*sin(v*36.),2.201-.041*sin(v*PI),flag_z+(v-.5)*1.943)
		b.kind=Vector2(2,2)
		b.tint=Color.WHITE
		b.quad(start,end,end-Vector3.UP*1.145,start-Vector3.UP*1.145,Vector3.LEFT,_uv(5,u,0.),_uv(5,v,1.))
	_box(x-.065,2.559,-3.15,.05,.694,1.035,Color("a87246"))
	_print(1,Vector3(x-.093,2.559,-3.15),Vector3.BACK*.953,Vector3.UP*.61)
	for i in 12:
		var z:=-6.193+i*.344 if i<8 else -2.269+(i-8.)*.432
		var r:=.136 if i<8 else (.184 if i==8 else .154)
		var center:=Vector3(x-.031,2.302+r,z)
		_box(x-.031,2.24,z,.201,.044,r*1.52,COAL)
		_rod(Vector3(x-.031,2.241,z),center,.017,COAL)
		_ball(center,r,Color.WHITE if i!=1 else Color("736144"),16,true,i*.97)
		var rim:=r+.017
		for j in 11:
			var a:=-1.951+j*PI/11.
			var c:=a+PI/11.
			_rod(center+Vector3(0.,sin(a),cos(a))*rim,center+Vector3(0.,sin(c),cos(c))*rim,.007,COAL,4)

func _garland(a:Vector3,d:Vector3,drop:float,turn:int):
	var last:=a
	for j in range(1,43):
		var t:=j/42.
		var q:=a.lerp(d,t)-Vector3.UP*(drop*sin(PI*t))
		_rod(last,q,.0042,Color("e7dec5") if turn%2 else Color("306451"),3)
		if j%2:
			_box(q.x,q.y-.017,q.z,.026,.033,.024,Color("54f6a2") if (turn+j)%3 else Color("cafff2"),false,true)
		else:
			var v:=Vector3(.019*cos(j),.022,.015*sin(j))
			_rod(q-v,q+v,.006,Color("4d866c"),3)
		if j==13 or j==32:
			var center:=q-Vector3.UP*(.222+.123*absf(sin(turn+j)))
			_rod(q,center,.0028,IVORY,3)
			_box(center.x,center.y+.071,center.z,.036,.033,.035,Color("c4b27e"))
			_ball(center,.072,Color("d3a247") if (turn+j)%2 else Color("2a96ae"),12)
		last=q

func _lights():
	for i in 3:
		var z:=-1.34-i*2.
		_box(0.,3.606,z,half*2.,.039,.048,Color("c5bba3"))
		for j in 4:
			var x:=(j-1.5)*1.738
			_box(x,3.568,z,1.59,.091,.216,Color("bbb6a2"))
			for sign_ in [-1.,1.]:
				_box(x,3.507,z+sign_*.047,1.51,.054,.06,Color("fffde6"),false,true)
				_box(x+sign_*.762,3.518,z,.039,.078,.187,IVORY)
	for x in [-1.81,1.574]:
		_box(x,3.626,-3.4,.024,.037,6.66,IVORY)
		_box(x,3.578,-2.377,.125,.068,.125,IVORY)
		_box(x,3.538,-2.377,.065,.019,.065,SILVER)
	_garland(Vector3(-half,3.24,-.42),Vector3(.82,3.50,-.69),.424,1)
	_garland(Vector3(.82,3.50,-.69),Vector3(half,3.25,-1.74),.447,2)
	_garland(Vector3(-half,3.32,-5.543),Vector3(.82,3.50,-.69),.36,3)
	_garland(Vector3(-1.8,3.547,-.853),Vector3(half,3.19,-5.808),.371,4)
	_garland(Vector3(half,3.19,-5.808),Vector3(-half,3.32,-5.543),.319,5)
	_garland(Vector3(half,3.25,-1.74),Vector3(-.73,3.52,-6.72),.319,6)


func _instances(part:String,places:PackedVector3Array):
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.use_colors=true
	mm.mesh=b.mesh(finish)
	mm.instance_count=places.size()
	for i in places.size():
		mm.set_instance_color(i,Color.WHITE)
		mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,places[i]))
		var p:=places[i]
		mm.set_instance_custom_data(i,Color((p.x+5.)*.1,p.y,-p.z*.1,1.))
	var node:=MultiMeshInstance3D.new()
	node.name=part
	node.multimesh=mm
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

func _rounded(y:float,w:float,d:float,h:float,r:float,top:Color,edge:Color):
	var rim:=PackedVector3Array()
	for i in 4:
		var corner:=Vector3((w*.5-r)*(1. if i in [0,3] else -1.),y,(d*.5-r)*(1. if i<2 else -1.))
		for j in 4:
			var angle:=(i+j/3.)*PI*.5
			rim.push_back(corner+Vector3(cos(angle),0.,sin(angle))*r)
	for i in rim.size():
		var start:=rim[i-1]
		var end:=rim[i]
		var drop:=Vector3.DOWN*h
		b.kind=Vector2(6,0)
		b.tint=edge
		b.quad(start,end,end+drop,start+drop,(end-start).cross(Vector3.DOWN).normalized())
		b.tri(Vector3(0.,y-h,0.),end+drop,start+drop)
		b.kind=Vector2(3 if top==BEECH else 6,1 if top==BEECH else 0)
		b.tint=top
		b.tri(Vector3(0.,y,0.),start,end)

func _desk():
	_rounded(.756,.526,1.261,.031,.046,BEECH,EDGING)
	_box(-.147,.592,0.,.023,.224,1.075,Color("c78a57"))
	for s in [-1.,1.]:
		var z:float=.537*s
		_box(0.,.039,z,.491,.044,.04,ENAMEL)
		_box(0.,.202,z,.045,.328,.048,ENAMEL)
		_box(0.,.528,z,.051,.376,.054,STEEL)
		_box(0.,.701,z,.434,.041,.041,STEEL)
		for sign_ in [-1.,1.]:
			_box(.229*sign_,.027,z,.052,.054,.052,COAL)
			_box(.107*sign_,.758,z,.009,.004,.009,SILVER)
			_box(.028*sign_,.399,z,.009,.018,.018,SILVER)
	_box(0.,.104,0.,.032,.031,1.064,ENAMEL)

func _chair():
	var seat:=Color("9fa5a4")
	_rounded(.445,.379,.403,.038,.067,seat,Color("868e8d"))
	for side in [-1.,1.]:
		var z:float=side*.169
		_box(0.,.024,z,.405,.029,.028,ENAMEL)
		for end in [-1.,1.]:
			_box(.192*end,.021,z,.041,.042,.034,SILVER)
		_rod(Vector3(.134,.024,z),Vector3(.143,.275,z),.015,ENAMEL,6)
		_rod(Vector3(.142,.249,z),Vector3(.179,.74,z),.017,STEEL,6)
		_rod(Vector3(.161,.407,z),Vector3(-.148,.407,z),.015,STEEL,6)
		_box(.162,.341,z,.009,.019,.019,SILVER)
	_rod(Vector3(.132,.042,-.169),Vector3(.132,.042,.169),.015,ENAMEL,6)
	# Curved grey backrest with rounded corners and a contrasting edge.
	var prev_low:Vector3
	var prev_high:Vector3
	var lip:=Vector3.RIGHT*.025
	b.kind=Vector2(6,1)
	for i in 11:
		var u:=i*.2-1.
		var curve:=.171-.038*u*u
		var cut:=.042*pow(absf(u),9.)
		var low:=Vector3(curve,.594+cut,u*.202)
		var high:=Vector3(curve+.018,.825-cut,u*.202)
		if i:
			var normal:=Vector3(-1.,.078,-(u-.1)*.35).normalized()
			b.tint=seat
			b.quad(prev_low,low,high,prev_high,normal)
			b.quad(low+lip,prev_low+lip,prev_high+lip,high+lip,-normal)
			b.tint=Color("949b9a")
			b.quad(prev_high,high,high+lip,prev_high+lip,Vector3.UP)
			b.quad(low,prev_low,prev_low+lip,low+lip,Vector3.DOWN)
		if i==0 or i==10:
			b.quad(low,low+lip,high+lip,high,Vector3.BACK*u)
		prev_low=low
		prev_high=high

func _pupils():
	var desks:=PackedVector3Array()
	var chairs:=PackedVector3Array()
	var first:=-half+2.561
	var step:=(half-1.486-first)*.25
	finish.set_shader_parameter("first_desk",first)
	finish.set_shader_parameter("pitch",step)
	for row in 3:
		for col in 5:
			var p:=Vector3(first+col*step,0.,DESK_Z-row*ROW_STEP)
			desks.append(p)
			_solid(p+Vector3.UP*.378,Vector3(.526,.756,1.261))
			# End-of-day arrangement in the reference: the rear chairs stand
			# upright on the desks. Their feet rest on the real top surface.
			for side in [-1.,1.]:
				var q:=p+Vector3(.451,0.,.313*side)
				if col>=3: q=p+Vector3(.013,.756,.313*side)
				chairs.append(q)
				_solid(q+Vector3.UP*.221,Vector3(.396,.442,.396))
				_solid(q+Vector3(.172,.635,0.),Vector3(.052,.382,.396))
	_student_supplies(desks[1],desks[11])
	var room:=b
	b=Batch.new()
	_desk()
	_instances("DoubleDesks",desks)
	b=Batch.new()
	_chair()
	_instances("SteelChairs",chairs)
	b=room


func _student_supplies(window_desk:Vector3,wall_desk:Vector3):
	# An open atlas by the windows, a loose worksheet and a blue ballpoint.
	var page:=window_desk+Vector3(.013,.764,.274)
	b.box(page,Vector3(.347,.016,.518),Color("7b9bac"))
	b.box(page+Vector3.UP*.007,Vector3(.338,.014,.507),IVORY)
	_print(0,page+Vector3.UP*.015,Vector3.FORWARD*.494,Vector3.LEFT*.332)
	b.box(page+Vector3.UP*.016,Vector3(.328,.001,.004),Color("b5ab91"))
	var sheet:=page+Vector3(.016,.018,-.121)
	b.box(sheet,Vector3(.243,.002,.162),IVORY,-.117)
	for j in 11:
		var offset:=Vector3(-.092+j*.017,.0014,-.006).rotated(Vector3.UP,-.117)
		b.box(sheet+offset,Vector3(.002,.0004,.117+.013*sin(j*1.7)),Color("929697"),-.117)
	var pen:=page+Vector3(.062,.022,.033)
	_rod(pen,pen+Vector3(-.082,0.,-.112),.005,Color("2c5fa8"))
	_rod(pen,pen+Vector3(.009,0.,.012),.003,SILVER)
	# A folding pencil case with a triangular profile and red piping.
	var center:=wall_desk+Vector3(-.084,.756,-.265)
	for side in [-1.,1.]:
		var a:=center+Vector3(.06*side,0.,0.)
		var c:=center+Vector3(0.,.116,0.)
		_face((a+c)*.5,Vector3.BACK*.226,c-a,Color("535056"))
		_rod(a-Vector3.BACK*.113,a+Vector3.BACK*.113,.006,Color("a73b47"))
		for end in [-1.,1.]:
			var dz:Vector3=Vector3.BACK*.113*end
			_rod(a+dz,c+dz,.006,Color("a73b47"))
	_rod(center+Vector3(0.,.116,-.119),center+Vector3(0.,.116,.119),.006,Color("a73b47"))
	_solid(center+Vector3.UP*.059,Vector3(.124,.118,.228))
