extends RefCounted
# Two different workout areas and the three mapped pitches. Positions in
# the local OSM frame, see docs/park-sport.md. No imported panorama textures.
const Batch=preload("res://world/batch.gd")
const BARS=Vector2(-1257.6,964.5)
const TABLE=Vector2(-1189.5,955.)
const GYM=Vector2(-1186.9,950.5)
# Separate east-side courts, fitted between the existing OSM walking paths.
# Layout only: surfacing and line geometry are provisional, not photo matches.
const COURTS=[
	[Vector2(-1169.58,1021.17),22.4,11.8],
	[Vector2(-1179.29,1037.44),22.6,13.3],
	[Vector2(-1189.72,1059.18),20.9,12.7]
]
const BAR_ANGLE=-.305
const ANGLE=-.522
const DARK=Color("222630")
const RED=Color("bd282d")
const WOOD=Color("956443")
const METAL=Color("677477")
const SILVER=Color("b3bac0")
const PALE=Color("eee8db")
const ROOF=Color("a1a8a6")
const GRASS=Color("377464")
var park
var b
var base
var yaw

# Infill trees and low shrubs are illustrative. Keep the centre, equipment,
# approaches and the running lane visible on all three quality settings.
const TREES=[
	Vector2(-1268,953),Vector2(-1266,962),Vector2(-1272,957),Vector2(-1275,949),
	Vector2(-1268,971),Vector2(-1276,965),Vector2(-1273,979),Vector2(-1281,972),
	Vector2(-1257,948),Vector2(-1267,943),Vector2(-1245,950),Vector2(-1250,943),
	Vector2(-1256,938),Vector2(-1274,987),Vector2(-1284,984),Vector2(-1279,996),
	Vector2(-1285,951),Vector2(-1291,955),Vector2(-1290,968),Vector2(-1285,963),
	Vector2(-1207,949),Vector2(-1199,952),Vector2(-1202,961),Vector2(-1194,964),
	Vector2(-1187,969),Vector2(-1212,955),Vector2(-1166,948),Vector2(-1169,938),
	Vector2(-1174,931),Vector2(-1181,929),Vector2(-1195,931),Vector2(-1202,931),
	Vector2(-1199,925),Vector2(-1174,921),Vector2(-1179,967),Vector2(-1167,958)
]

static func grove(district,id,rows):
	for i in TREES.size():
		var p=TREES[i]
		if district.owns(id,p):
			rows.append([p.x,p.y,9.+(i*23%62)*.1])
			if i%3==1: rows.append([p.x-1.1,p.y+.91,2.46])

static func clear(p):
	if p.x< -1279 or p.x> -1150 or p.y<932 or p.y>1078: return false
	if p.y>995:
		for field in COURTS:
			var q=(p-field[0]).rotated(ANGLE).abs()
			if q.x<field[1]*.5+1.38 and q.y<field[2]*.5+1.38: return true
		return false
	var local=(p-BARS).rotated(BAR_ANGLE).abs()
	if local.x<8.1 and local.y<13.: return true
	local=(p-GYM).rotated(ANGLE).abs()
	return local.x<10.2 and local.y<12.6

func populate(owner,id):
	park=owner
	b=Batch.new()
	if park.d.owns(id,BARS): bars()
	if park.d.owns(id,GYM): gym()
	for i in COURTS.size():
		if park.d.owns(id,COURTS[i][0]): court(i)
	if b.count:
		var node=b.attach(park.entry.node,park.d.mat)
		node.visibility_range_end=224
		node.visibility_range_end_margin=20

func select(q,angle):
	base=q
	yaw=angle

func pos(x,z):
	return base+Vector2(x,z).rotated(-yaw)

# Every item follows the terrain rather than floating at one shared height.
func at(x,h,z):
	return park.pt(pos(x,z),h+.105)

func box(x,y,z,w,h,l,col):
	b.box(at(x,y,z),Vector3(w,h,l),col,yaw)

func floor_patch(x,z,w,l,col,h=.105):
	park.d.paving(park.b,pos(x,z),yaw,Vector2(w,l),col,h,4)

func solid(x,z,w,l,key,height=1.):
	park.blocker([pos(x-w*.5,z-l*.5),pos(x+w*.5,z-l*.5),pos(x+w*.5,z+l*.5),pos(x-w*.5,z+l*.5)],key,DARK,height)

# Four-sided profiles are enough for narrow rods and netting. Broad structural
# members use a hexagon; shared geometry is batched and culled per park cell.
func beam(a,c,r,col,n=4):
	var axis=a.direction_to(c)
	var cross=axis.cross(Vector3.RIGHT if absf(axis.y)>.93 else Vector3.UP).normalized()*r
	var last=cross
	b.kind=Vector2(4,0)
	b.tint=col
	for i in range(1,n+1):
		var side=cross.rotated(axis,TAU*i/n)
		b.quad(a+last,c+last,c+side,a+side,(last+side).normalized())
		last=side

func post(x,z,h):
	beam(at(x,-.03,z),at(x,h+.16,z),.066,DARK,6)
	for level in [.045,h]: beam(at(x,level-.037,z),at(x,level+.037,z),.078,RED,6)
	box(x,h+.16,z,.111,.04,.111,METAL)
	solid(x,z,.21,.21,"park-bar",h+.16)

func ladder(x,z):
	for side in [-1,1]:
		post(x+.66*side,z,2.48)
		box(x+.46*side,1.4,z,.037,2.19,.037,DARK)
	for j in 8:
		box(x,.315+.307*j,z,1.32 if j in [0,7] else .93,.041,.041,DARK)

func bars():
	select(BARS,BAR_ANGLE)
	floor_patch(0,0,11.7,20.4,Color("878173"),.079)
	floor_patch(0,0,11.36,20.07,Color("32363e"))
	# Swept colour wedges at both ends, rather than a single red square.
	for s in [-1,1]:
		var col=Color("855d36") if s==1 else Color("69363b")
		for j in 6:
			var x=-5.68+j*11.36/6.
			var u=x+11.36/6.
			park.b.kind=Vector2(4,0)
			park.b.tint=col
			park.b.quad(at(x,.013,10.*s),at(u,.013,10.*s),at(u,.013,5.1*s-u*.27),at(x,.013,5.1*s-x*.27),Vector3.UP)
	ladder(.1,7.35)
	ladder(3.35,-7.4)
	for side in [-1,1]:
		var x=side*1.31
		for j in 4:
			post(x,1.8-j*1.86,2.45-j*.23)
			if j<3:
				box(x,2.22-j*.23,.87-j*1.86,.048,.048,1.87,DARK)

		for z in [1.8,-3.78]:
			box(x,1.36,z,.154,.07,.154,RED)
	box(0,2.45,1.8,2.66,.052,.052,DARK)
	# A low set of rails, full-height parallel bars, slatted exercise benches.
	for x in [3.13,3.79]:
		for z in [3.74,5.18]:
			for s in [-1,1]: box(x,.22,z+s*.34,.059,.44,.059,DARK)
			box(x,.44,z,.073,.068,.88,DARK)
	for x in [-4.12,-3.48]:
		for z in [-6.6,-4.4]: post(x,z,1.26)
		box(x,1.26,-5.5,.065,.063,2.52,DARK)
	for z in [3.18,-1.35]:
		for s in [-1,1]:
			for x in [-4.25,-3.78]: box(x,.229,z+s*.75,.086,.466,.086,DARK)
			box(-4.015,.43,z+s*.75,.612,.064,.071,RED)
		for i in 4: box(-4.22+i*.14,.472,z,.129,.044,1.92,WOOD)
		b.seat_line(at(-4.015,.494,z),yaw-PI*.5,3,.603)
		solid(-4.015,z,.58,1.92,"park-fitness-bench",.5)
	var sign=pos(-2.4,10.54)
	park.instance("light",pos(-4.7,10.44))
	box(-2.4,.96,10.49,.062,1.96,.062,METAL)
	box(-2.4,1.48,10.54,.75,1.08,.045,PALE)
	for j in 11: box(-2.4,1.87-.06*j,10.569,.53-.05*(j%3),.018,.01,DARK)
	park.d.sign_text(park.entry.node,park.pt(sign,2.045)+Vector3.BACK.rotated(Vector3.UP,yaw)*.036,yaw,"ВНИМАНИЕ",.058,RED,14)
	rack()
	# Short approach from the crosswalk; keep the full-width walking route free.
	park.strip(pos(3.9,11.12),yaw,4.,2.17,Color("bcb4a8"),.089)
	link(pos(6.,12.2),pos(.5,14.5),2.64)
	link(pos(.5,14.5),pos(-1.,17.85),2.59)
	link(pos(-1.,17.85),Vector2(-1255.,991.5),2.68)
	link(pos(6.,12.2),Vector2(-1251.5,985.),2.38)
	link(pos(-.4,-11.1),Vector2(-1240.,953.4),2.17)

func rack():
	var last
	for j in 8:
		var z=10.39+j*.229
		for i in 9:
			var a=PI*i/8
			var q=at(4.75+cos(a)*.32,.04+sin(a)*.41,z)
			if i: beam(last,q,.022,DARK)
			last=q
	for x in [4.43,5.07]:
		box(x,.044,11.19,.044,.05,1.81,DARK)
		for i in 11:
			var a=PI*i/10
			var q=at(x,.062+sin(a)*.85,11.19+cos(a)*.925)
			if i: beam(last,q,.024,DARK)
			last=q
	solid(4.75,11.19,.7,1.83,"park-bicycle-rack",.88)

func gym():
	select(GYM,ANGLE)
	floor_patch(0,0,16.8,21.7,Color("838681"),.079)
	floor_patch(0,0,16.6,21.49,GRASS)
	floor_patch(0,0,16.58,.144,Color("243837"),.117)
	for s in [-1,1]:
		shelter(s*5.2)
		park.instance("bench",pos(-6.54,8.72*s),yaw-PI*.5)
		park.instance("light",pos(-8.64,9.59*s))
	for dz in [-2.17,2.17]: table(0,5.2+dz)
	for j in 6:
		machine(-3.57+3.52*(j%3),-7.25+4.01*int(j/3),j)
	link(pos(-8.25,0),pos(-27.6,2.45),2.49)

func link(start,end,width):
	var v=end-start
	park.strip((start+end)*.5,atan2(v.x,v.y),width,v.length()+.18,Color("b9aea0"),.088)
	for tip in [start,end]:
		park.b.kind=Vector2(10,0)
		park.b.tint=Color("b9aea0")
		for i in 14:
			var side=Vector2.RIGHT*(width*.505)
			park.b.tri(park.pt(tip,.092),park.pt(tip+side.rotated(TAU*i/14),.092),park.pt(tip+side.rotated(TAU*(i+1)/14),.092))

func shelter(z):
	# Lens-shaped trusses, roof sheets and splayed columns mounted in paired
	# concrete shoes. Both pavilions are open along their full length.
	for x in [-4.46,4.46]:
		for s in [-1,1]:
			beam(at(x,.22,z+s*.68),at(x,3.46,z+s*2.81),.097,METAL,6)
		box(x,.229,z,.625,.41,1.96,SILVER)
		box(x,.424,z,.683,.093,2.054,METAL)
		solid(x,z,.62,2.05,"park-shelter-shoe",.52)
	var prev=[]
	for i in 17:
		var d=-1.+i*.125
		var rise=(1.-d*d)*.75
		var a=z+d*4.43
		var row=[]
		for s in [-1,1]:
			var top=at(s*5.54,4.02+rise,a)
			var bottom=at(s*5.54,4.02-rise,a)
			if i not in [0,16]: beam(bottom,top,.026,METAL)
			row.append([top,bottom])
		beam(row[0][0],row[1][0],.048,METAL)
		if i%2==0: beam(row[0][1],row[1][1],.042,METAL)
		if prev:
			for j in 2:
				for edge in 2: beam(prev[j][edge],row[j][edge],.071,METAL,6)
			b.tint=ROOF if i%2 else SILVER
			b.kind=Vector2(4,0)
			var up=Vector3.UP*.049
			b.quad(prev[0][0]+up,prev[1][0]+up,row[1][0]+up,row[0][0]+up,Vector3(0,1,d*.33).rotated(Vector3.UP,yaw).normalized())
		prev=row

func table(x,z):
	for s in [-1,1]:
		box(x+s*.76,.36,z,.24,.71,1.21,Color("808e89"))
		box(x+s*.76,.066,z,.5,.13,1.33,METAL)
		box(x+s*1.349,.789,z,.035,.009,1.51,PALE)
		box(x,.79,z+s*.739,2.69,.009,.026,PALE)
	box(x,.746,z,2.74,.081,1.525,Color("384b4b"))
	box(x,.79,z,2.695,.011,.019,PALE)
	box(x,.87,z,.034,.16,1.79,DARK)
	box(x,.955,z,.039,.018,1.79,PALE)
	for j in 16: box(x,.873,z+(j-7.5)*.104,.038,.073,.058,METAL)
	solid(x,z,2.74,1.53,"park-table-tennis",.95)

func machine(x,z,index):
	box(x,.087,z,.119,.12,1.78,RED)
	for s in [-1,1]:
		box(x,.071,z+s*.76,.96,.119,.104,RED)
		box(x+.386*s,.66,z-.64,.084,1.27,.084,DARK)
		beam(at(x+.386*s,.12,z+.45),at(x+.386*s,1.12,z-.64),.055,RED)
		box(x+.386*s,1.25,z-.64,.138,.194,.158,RED)
		box(x+.386*s,1.269,z-.64,.163,.071,.066,SILVER)
	if index==2 or index==5:
		for j in [-1,0,1]:
			beam(at(x+.145*j,.82,z-.59),at(x+.145*j,.35,z+.82),.077,WOOD)
		for s in [-1,1]:
			beam(at(x+s*.38,1.24,z-.64),at(x+s*.58,.92,z+.18),.048,DARK)
			box(x+.66*s,.92,z+.18,.23,.047,.053,DARK)
	else:
		box(x,.32,z+.2,.12,.6,.12,RED)
		for j in [-1,0,1]:
			box(x+.139*j,.635,z+.21,.131,.053,.465,WOOD)
			box(x+.139*j,.985,z-.074,.131,.71,.057,WOOD)
		for s in [-1,1]:
			var height=1.11+(.24 if index%2 else -.17)
			beam(at(x+.386*s,1.24,z-.64),at(x+.51*s,height,z+.2),.058,RED)
			box(x+.51*s,height,z+.35,.071,.061,.416,DARK)
			box(x+.247*s,.24,z+.674,.23,.062,.245,DARK)
	solid(x,z,1.02,1.61,"park-trainer",1.34)

# A restrained plan pass: standard court markings, no speculative perimeter
# fencing, grandstands, branding or freestanding structures along the paths.
func paint_arc(x,z,r,start,span):
	for i in 24:
		var a=start+span*i/24.
		var c=start+span*(i+1)/24.
		var strip=[]
		for a1 in [a,c]:
			for radius in [r-.044,r+.044]:
				strip.append(at(x+cos(a1)*radius,.024,z+sin(a1)*radius))
		park.b.kind=Vector2(4,0)
		park.b.tint=PALE
		park.b.quad(strip[0],strip[1],strip[3],strip[2],Vector3.UP)

func court(i):
	var row=COURTS[i]
	select(row[0],ANGLE)
	var w=row[1]
	var l=row[2]
	var x=w*.5-1.31
	var z=l*.5-1.41
	floor_patch(0,0,w+.21,l+.21,Color("83817b"),.078)
	floor_patch(0,0,w,l,[Color("527659"),Color("966151"),Color("4e746d")][i])
	if i==2:
		x=9.
		z=4.5
	for s in [-1,1]:
		floor_patch(0,s*z,2.*x+.076,.076,PALE,.126)
		floor_patch(s*x,0,.076,2.*z+.076,PALE,.126)
	floor_patch(0,0,.077,2.*z,PALE,.126)
	if i<2: paint_arc(0,0,1.68,0.,TAU)
	for s in [-1,1]:
		if i==0:
			paint_arc(x*s,0,3.04,s*PI*.5,PI)
		elif i==1:
			var y=s*(x-4.55)
			floor_patch((x-2.275)*s,0,4.55,3.6,Color("805040"),.113)
			for side in [-1,1]: floor_patch((x-2.275)*s,1.8*side,4.55,.083,PALE,.129)
			floor_patch(y,0,.077,3.6,PALE,.129)
			paint_arc(y,0,1.8,s*PI*.5,PI)
			paint_arc(s*(x-.97),0,4.46,s*PI*.5,PI)
		else:
			floor_patch(s*3.,0,.077,9.,PALE,.126)
