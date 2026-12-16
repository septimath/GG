extends RefCounted
## Musorgskogo 1B. A two-tier blue retail shell, the lime entry and the
## separate cyan canopy observed in Yandex street panoramas dated 2025.
const F=preload("res://world/street_frame.gd")
const CELL=Vector2i(0,3)
const HEAD=[.9,869.3,20.,834.4,5.3,826.,-14.2,860.9]
const VIEW_LON=37.620651
const VIEW_LAT=55.862423
const MAIN_WIDTH=26.85
const LOW_W=12.93
const HIGH=8.12
const LOWER=5.68
const BLUE=Color("538ab0")
const CYAN=Color("41aac7")
const EDGE=Color("29669a")
const RAIL=Color("325f9c")
const WHITE=Color("d6d9d5")
const DARK=Color("44434a")
const ROOF=Color("73808a")
const GLASS=Color("718a93")
const METAL=Color("aeb6b6")
const LIME=Color("6aaf49")
const APRON=Color("858176")
const FIX=Color("548a35")

static func matches(p)->bool:
	return p[0]==8 and p[1]==0 and p[3].size()==1 and p[3][0]==4 and p[4]==HEAD

static func apply(b,entry:Dictionary,polys:Array,region,edits:Dictionary,distant:bool,letters)->Array:
	for p in polys:
		if not matches(p): continue
		var ring:=PackedVector2Array()
		for i in range(0,p[4].size(),2): ring.append(Vector2(p[4][i],p[4][i+1]))
		var paint:=Color(edits.get("0.9,869.3",WHITE))
		entry.walls.append([[ring],"0.9,869.3",paint,p[0]])
		var mid:Vector2=(ring[0]+ring[1])*.5
		var n:=Vector2(ring[0].y-ring[1].y,ring[1].x-ring[0].x).normalized()
		var ground:float=region.altitude(mid)
		var pose=F.new(b,Vector3(mid.x,ground,mid.y),atan2(n.x,n.y),letters)
		draw(pose,region,ring[1].distance_to(ring[0]),ring[2].distance_to(ring[1]),paint,distant)
		return polys.filter(func(other): return not matches(other))
	return polys

static func draw(f,region,w:float,d:float,paint:Color,distant:bool):
	var low:=w-MAIN_WIDTH
	var high_x:=-low*.5
	var low_x:=MAIN_WIDTH*.5
	var seam:=high_x+MAIN_WIDTH*.5
	var back:=-d
	# Panel blankets on the three sides avoid casting a hidden double-wall
	# shadow under the low annex. Four existing footprint vertices still own
	# title, paint and movement bounds.
	f.box(high_x,3.64,back*.5,MAIN_WIDTH,8.96,d,paint)
	f.box(low_x,2.43,back*.5,low,6.5,d,paint)
	for strip in [[-w*.5,MAIN_WIDTH,HIGH,high_x],[seam,low,LOWER,low_x]]:
		var h:float=strip[2]
		var x:float=strip[3]
		var ww:float=strip[1]
		f.box(x,h-.063,back*.5,ww+.13,.147,d+.17,ROOF)
		f.box(x,h-.38,.026,ww+.16,.19,.21,EDGE)
		f.panel(x,5.12 if h>7. else 5.05,.060,ww,1.17 if h>7. else 1.17,BLUE)
		f.box(x,4.52,.074,ww+.11,.174,.19,EDGE)
		f.box(x,.28,.056,ww+.12,.56,.123,DARK)
		if not distant:
			for j in roundi(ww/.69):
				var xx:=x-ww*.5+(j+.5)*.69
				if xx>strip[0]+.04 and xx<strip[0]+ww-.04:
					f.panel(xx,5.08,.066,.012,1.02,BLUE.darkened(.10))
	f.panel(high_x,7.08,.025,MAIN_WIDTH,1.96,BLUE)
	f.box(high_x,7.49,.062,MAIN_WIDTH+.11,.18,.21,EDGE)
	f.box(high_x,6.23,.066,MAIN_WIDTH+.13,.157,.22,EDGE)
	upper(f,high_x,5.97,MAIN_WIDTH-.39,19,distant)
	# The north and south faces show the same metal panels and ribbon glazing
	# on the taller part, but their small utility doors do not imply shop use.
	for side in [-1,1]:
		var x:float=side*w*.5
		var h:=HIGH if side<0 else LOWER
		var side_origin:Vector3=f.at(x,0.,back*.5)
		var g=F.new(f.b,side_origin,f.yaw+float(side)*PI*.5)
		g.panel(0.,h-.87,.042,d,1.69,BLUE)
		g.box(0.,h-.17,.06,d+.11,.166,.214,EDGE)
		g.box(0.,.28,.04,d,.56,.13,DARK)
		if side<0: upper(g,0.,5.98,d-.27,11,distant)
		else: shutter(g,0.,1.68,3.56,2.44,distant)
		if not distant:
			for j in range(1,7):
				g.panel(0.,1.0+float(j)*.47,.019,d,.013,paint.darkened(.10))
	var far=F.new(f.b,f.at(0.,0.,back),f.yaw+PI)
	far.panel(-high_x,7.13,.030,MAIN_WIDTH,1.55,BLUE.darkened(.10))
	far.box(-high_x,7.91,.06,MAIN_WIDTH,.15,.17,EDGE)
	upper(far,-high_x,6.22,MAIN_WIDTH-.4,16,distant)
	far.panel(-low_x,4.96,.03,low,1.13,BLUE)
	far.box(-low_x,5.61,.09,low,.17,.18,EDGE)
	far.box(0.,.28,.041,w,.56,.10,DARK)
	var door_x:float=-w*.5+2.28
	entry(f,region,door_x,distant)
	store_glass(f,high_x+4.40,2.34,13.37,3.63,10,distant)
	f.box(seam-.58,.36,.23,1.16,.45,.54,DARK.lightened(.10))
	f.panel(seam-.55,1.78,.09,.86,2.38,WHITE.darkened(.13))
	store_glass(f,low_x-.92,2.14,low*.53,2.77,6,distant)
	shutter(f,seam+low*.755,1.97,low*.30,2.90,distant)
	long_canopy(f,region,low_x-.10,low-.17,distant)
	ducts(f,seam,d,distant)
	forecourt(f,region,w,distant)
	if distant: return
	caption(f,door_x-1.05,5.12,2.45,"LOUNGE",Color("486383"),Color.WHITE)
	caption(f,door_x+1.62,5.12,2.58,"ПИВНАЯ",Color("eeede0"),DARK)
	var x:=door_x+5.13
	caption(f,x,5.12,4.15,"Пятёрочка",FIX,Color.WHITE)
	f.disc(x-1.52,5.13,.101,.237,Color("cf4245"),22)
	f.word(x-1.52,5.131,.109,"5",.325,.285,Color.WHITE)
	caption(f,door_x+9.3,5.12,3.60,"ЗООМАГАЗИН",Color("ebe6dc"),Color("b84750"))
	caption(f,door_x+14.33,5.12,4.52,"ПАРИКМАХЕРСКАЯ",Color("bc5056"),Color.WHITE)
	f.word(door_x+20.1,5.14,.102,"АвтоМотоШкола",.34,4.68,Color("ffd869"))
	caption(f,low_x-1.45,5.12,4.31,"ХОЗЯЙСТВЕННЫЙ",Color("c44c56"),Color.WHITE)
	f.word(low_x-1.45,4.91,.104,"МАГАЗИН",.142,2.68,Color.WHITE)
	caption(f,low_x+3.06,5.17,3.98,"FIX price",FIX,Color.WHITE,.51)
	f.plate(door_x-1.15,3.59,.095,"1Б")

static func caption(f,x:float,y:float,w:float,caption_text:String,bg:Color,ink:Color,fs:=.269):
	f.panel(x,y,.088,w,.72,bg)
	# Enough relief for the borders without a second rectangular sign mesh.
	f.panel(x,y+.375,.092,w,.035,bg.lightened(.18))
	f.word(x+.15,y+.047,.10,caption_text,fs,w-.45,ink)

static func upper(f,x:float,y:float,w:float,count:int,distant:bool):
	f.panel(x,y,.086,w,.52,METAL)
	f.panel(x,y,.098,w-.063,.407,GLASS,6,0.,Vector2(6.,1.))
	for j in range(1,count):
		if distant and j%2==0: continue
		f.panel(x-w*.5+j*w/count,y,.112,.046,.452,METAL)
	f.box(x,y-.29,.092,w,.068,.178,EDGE)

static func store_glass(f,x:float,y:float,w:float,h:float,count:int,distant:bool):
	f.panel(x,y,.069,w+.16,h+.15,METAL)
	f.panel(x,y,.084,w,h,GLASS.darkened(.085),6,0.,Vector2(5.,1.))
	for j in range(1,count):
		if distant and j%2==0: continue
		f.panel(x-w*.5+float(j)*w/count,y,.099,.058,h,METAL)
	f.panel(x,y+h*.29,.103,w,.074,METAL)
	if not distant:
		var colors:=[Color("d69b64"),Color("e5d5a9"),Color("dce3d4")]
		for j in 3:
			var u:=x+(j-1.)*w*.285
			f.panel(u,y-.16,.095,.55,.63,colors[j])

static func shutter(f,x:float,y:float,w:float,h:float,distant:bool):
	f.panel(x,y,.092,w+.095,h+.112,RAIL.darkened(.12))
	f.panel(x,y,.104,w,h,Color("6c9aab"))
	if not distant:
		for j in roundi(h/.115):
			var v:=y-h*.5+.077+j*.115
			if v<y+h*.5: f.panel(x,v,.111,w,.015,Color("568798"))

static func entry(f,region,x:float,distant:bool):
	var base:float=height(f,region,x,2.48)
	var deck:=.54
	f.panel(x,1.61,.109,2.42,2.69,DARK)
	f.panel(x-.61,1.63,.128,1.02,2.40,GLASS,6)
	f.panel(x+.59,1.61,.128,1.02,2.40,GLASS.darkened(.32),6)
	f.box(x,1.67,.177,2.48,.076,.101,LIME.darkened(.41))
	f.box(x,2.97,.52,2.76,.40,1.11,LIME)
	f.box(x,3.10,.56,2.83,.162,1.20,LIME.lightened(.13))
	for side in [-1.,1.]:
		f.box(x+side*1.16,1.61,.13,.12,2.74,.17,LIME)
	f.box(x,.28,.53,2.66,.56,1.07,WHITE.darkened(.26))
	for j in 5:
		var y:=lerpf(deck,base+.15,float(j+1)/5.)
		f.box(x,y-.17,1.13+float(j)*.30,2.69+j*.11,.34,.318,WHITE.darkened(.24))
	if distant: return
	slope(f,region,x+1.28,x+9.54,1.21,2.22,deck)
	for side in [-1.,1.]:
		for j in 4:
			var t:=j/3.
			f.box(x+side*1.435,lerpf(deck,base+.15,t)+.441,lerpf(1.10,2.46,t),.038,.88,.035,METAL)
		f.tube(Vector3(x+side*1.435,deck+.89,1.10),Vector3(x+side*1.435,base+1.04,2.46),.026,METAL)

static func height(f,region,x:float,z:float)->float:
	var p:Vector3=f.at(x,0.,z)
	return region.altitude(Vector2(p.x,p.z))-f.origin.y

static func slope(f,region,start:float,end:float,z1:float,z2:float,deck:float):
	var h:=height(f,region,end,z1)+.13
	var b=f.b
	b.kind=Vector2(4,0)
	b.tint=WHITE.darkened(.26)
	b.quad(f.at(start,deck,z1),f.at(start,deck,z2),f.at(end,h,z2),f.at(end,h,z1),Vector3.UP)
	for z in [z1,z2]:
		for j in 7:
			var t:=j/6.
			f.box(lerpf(start,end,t),lerpf(deck,h,t)+.45,z,.036,.90,.036,METAL)
		f.tube(Vector3(start,deck+.91,z),Vector3(end,h+.91,z),.023,METAL)

static func edge_y(u:float)->float:
	return 4.46-.24*u-1.05*u*u

static func long_canopy(f,region,cx:float,w:float,distant:bool):
	var b=f.b
	var panels:=7 if distant else 10
	for i in panels:
		var a:=float(i)/panels
		var d:=float(i+1)/panels
		var z0:=.06+a*2.65
		var z1:=.06+d*2.65
		var y0:=edge_y(a)
		var y1:=edge_y(d)
		var slope_normal:Vector3=(Vector3.UP+f.normal*(y0-y1)/(z1-z0)).normalized()
		b.kind=Vector2(6,0)
		b.tint=CYAN.lightened(.023*(i%3))
		b.quad(f.at(cx-w*.5,y0,z0),f.at(cx+w*.5,y0,z0),f.at(cx+w*.5,y1,z1),f.at(cx-w*.5,y1,z1),
			slope_normal,Vector2(0.,a),Vector2(5.,d))
	f.box(cx,edge_y(1.),2.71,w+.07,.075,.078,RAIL)
	for j in 5:
		var x:=cx-w*.5+j*w*.25
		var y:=height(f,region,x,2.54)
		f.box(x,(3.15+y)*.5,2.52,.10,3.15-y,.10,RAIL)
		f.box(x,y+.15,2.52,.31,.33,.32,DARK)
		if distant: continue
		for i in 8:
			var a:=float(i)/8.
			var d:=float(i+1)/8.
			f.tube(Vector3(x,edge_y(a)-.038,.06+a*2.65),Vector3(x,edge_y(d)-.038,.06+d*2.65),.024,RAIL)
	if distant: return
	for j in 4:
		var x:=cx-w*.5+(j+.5)*w*.25
		var floor_:float=height(f,region,x,2.49)
		f.box(x,floor_+.75,2.49,w*.253,.039,.048,RAIL)
		for k in [-1.,0.,1.]:
			f.box(x+k*w*.065,floor_+.39,2.49,.034,.76,.035,RAIL)

static func ducts(f,seam:float,d:float,distant:bool):
	var alloy:=Color("a6b2b8")
	for z in [-2.08,-4.25]:
		f.box(seam+1.21,6.28,z,2.25,.47,1.40,alloy)
		f.box(seam+2.41,6.52,z,1.07,.91,1.40,alloy.darkened(.08))
		f.box(seam+2.92,6.86,z,.72,.48,1.45,alloy)
		f.box(seam+.30,7.17,z,.59,1.58,1.39,alloy)
		f.box(seam+.16,7.78,z,.68,.31,1.44,alloy.lightened(.06))
		if not distant:
			for y in [6.62,7.26]: f.box(seam+.32,y,z,.61,.045,1.45,alloy.darkened(.22))
	f.box(seam-2.3,8.41,-d*.55,1.84,.53,1.03,ROOF)
	f.box(seam-6.1,8.32,-d*.57,1.08,.42,.84,ROOF)

static func forecourt(f,region,w:float,distant:bool):
	var b=f.b
	var masks=b.paving
	b.paving=null
	var steps:=5 if distant else 9
	for i in steps:
		var x0:=lerpf(-w*.51,w*.51,float(i)/steps)
		var x1:=lerpf(-w*.51,w*.51,float(i+1)/steps)
		for j in 2:
			var z0:=.1+float(j)*3.36
			var z1:=z0+3.37
			var corners:=[f.at(x0,0.,z0),f.at(x1,0.,z0),f.at(x1,0.,z1),f.at(x0,0.,z1)]
			var points:=PackedVector3Array()
			for v in corners: points.append(region.point(Vector2(v.x,v.z),.114))
			b.kind=Vector2(22 if not distant else 4,0)
			b.tint=APRON
			b.quad(points[0],points[1],points[2],points[3],Vector3.UP,Vector2(x0,z0),Vector2(x1,z1))
	if masks!=null:
		var center:Vector3=f.at(0.,0.,3.46)
		masks.append([Vector2(center.x,center.z),Vector2(w*.51,3.37),f.yaw])
	b.paving=masks
