extends RefCounted
## Eight-level garage at 9А; 9Ас2 is a different, small mapped building.
const F=preload("res://world/street_frame.gd")
const CELL=Vector2i(-4,1)
const RING=[-782.1,357.6,-777.8,358.0,-773.7,353.6,-771.7,353.6,-767.7,347.9,-766.7,337.9,-833.,304.7,-851.8,339.2,-787.5,370.]
const HIGH=30.
const FLOORS=8
const SHELL=Color("a8aead")
const SILVER=Color("bec3be")
const CONCRETE=Color("939e9c")
const FRAME=Color("b0b6ae")
const GLASS=Color("6c8790")
const SHADE=Color("4e6468")
const DARK=Color("4b5655")
const ROOF=Color("5b6160")
const SKY=Color("6faaa3")
const TEAL=Color("498d8c")
const WATER=Color("558e9d")
const DEEP=Color("385f71")
const IVORY=Color("dac8a0")
const OCHRE=Color("c4a267")
const GOLD=Color("d8b277")
const SAND=Color("c7b397")
const SALMON=Color("c0826d")
const RED=Color("a95755")
const CHALK=Color("e8d9b5")

static func matches(p)->bool:
	if p[0]!=HIGH or p[1]!=0 or p[3].size()!=1 or p[3][0]!=9 or p[4].size()!=RING.size():return false
	for i in RING.size():
		if not is_equal_approx(p[4][i],RING[i]):return false
	return true

static func apply(b,entry:Dictionary,polys:Array,region,edits:Dictionary,distant:bool)->Array:
	for p in polys:
		if not matches(p):continue
		var ring:=PackedVector2Array()
		var center:=Vector2.ZERO
		for i in range(0,RING.size(),2):
			var v:=Vector2(RING[i],RING[i+1])
			ring.append(v)
			center+=v
		center/=ring.size()
		var ground:float=region.altitude(center)
		var paint:=Color(edits.get("-782.1,357.6",SHELL))
		entry.walls.append([[ring],"-782.1,357.6",paint,HIGH])
		for i in ring.size():
			var a:=ring[i]
			var d:=ring[(i+1)%ring.size()]
			var m:=(a+d)*.5
			var n:=Vector2(a.y-d.y,d.x-a.x).normalized()
			var f=F.new(b,Vector3(m.x,ground,m.y),atan2(n.x,n.y))
			var w:=a.distance_to(d)
			f.panel(0.,14.41,.003,w,HIGH+1.18,paint)
			f.box(0.,HIGH-.081,.041,w+.04,.176,.113,ROOF)
			match i:
				5: art_wall(f,w,distant)
				6: deck_wall(f,w,distant,true)
				7: deck_wall(f,w,distant,false)
				_: stair_head(f,w,i,distant)
		b.kind=Vector2(4,0)
		b.tint=ROOF
		for i in range(0,p[5].size(),3):
			var a:=ring[p[5][i]]
			var d:=ring[p[5][i+1]]
			var e:=ring[p[5][i+2]]
			b.tri(Vector3(a.x,ground+HIGH,a.y),Vector3(d.x,ground+HIGH,d.y),Vector3(e.x,ground+HIGH,e.y))
		return polys.filter(func(other):return not matches(other))
	return polys

static func stair_head(f,w:float,i:int,distant:bool):
	var edge:=.16
	var s:=w-edge
	f.panel(0.,14.39,.012,s,26.65,SHADE)
	# The arc is the exact nine-corner map outline, with horizontal
	# cladding wrapping the connected southeast stair-tower facets.
	f.panel(0.,1.57,.030,s,3.03,GLASS.darkened(.18),6)
	f.panel(0.,4.39,.031,s,2.27,SILVER)
	f.panel(0.,13.20,.036,s,15.25,GLASS,6,0.,Vector2(maxf(1.,w*.6),7.))
	f.panel(0.,21.67,.037,s,1.74,SILVER)
	f.panel(0.,23.45,.041,s,1.84,SHADE,6)
	f.panel(0.,27.30,.045,s,5.86,SILVER)
	f.box(0.,20.77,.044,w+.025,.269,.145,FRAME)
	f.box(0.,24.45,.055,w+.028,.186,.149,FRAME)
	f.box(0.,5.50,.052,w+.025,.169,.155,FRAME)
	for j in 8:
		var y:=5.58+float(j)*2.16
		f.panel(0.,y,.050,s,.095,FRAME)
		if distant:continue
		f.panel(0.,y+1.09,.048,s,.037,FRAME.darkened(.13))
	var count:=maxi(2,roundi(w/1.23))
	for k in range(1,count):
		var x:=w*(float(k)/count-.5)
		f.panel(x,13.21,.056,.071,15.25,FRAME)
		f.panel(x,1.559,.051,.076,2.99,FRAME)
		if not distant:
			for j in 7:
				var y:=6.20+float(j)*2.16
				var glass:=GLASS.lightened(float((k*13+j*7+i*9)%6)*.039-.09)
				f.panel(x-w/(count*2.),y,.044,(w/count)*.63,1.36,glass,6)
			f.panel(x,27.25,.052,.028,5.66,CONCRETE)
	# End seams repeat over the polygon facets and give the apparent radius.
	f.box(w*.498,14.72,.027,.123,29.0,.073,CONCRETE)
	if i==4 or i==8:
		f.box(w*(.42 if i==4 else -.411),14.78,.021,.70,29.52,.130,SILVER)

static func deck_wall(f,w:float,distant:bool,end:bool):
	f.panel(0.,1.37,.018,w,3.89,CONCRETE.darkened(.15))
	var margin:=w*(.105 if end else .043)
	var span:=w-2.*margin
	var n:=maxi(4,roundi(span/4.6))
	for level in FLOORS:
		var y:=2.52+float(level)*3.55
		f.panel(0.,y+.51,.032,span,1.49,DARK)
		f.box(0.,y-.43,.047,span+.05,.415,.180,SILVER)
		var cols:=maxi(4,roundi(span/(2.32 if distant else 1.3)))
		for j in range(1,cols):
			var x:=span*(float(j)/cols-.5)
			f.panel(x,y+.47,.048,.028 if distant else .044,1.52,FRAME)
		if not distant:
			for r in [0.,.32,.64,.96]:
				f.panel(0.,y+r,.055,span,.042,SHADE.lightened(.14))
		for j in range(1,n):
			var x:=span*(float(j)/n-.5)
			f.box(x,y+.51,.077,.192,1.61,.127,SILVER)
	for x in [-w*.462,w*.462]:
		f.box(x,14.98,.039,.461,29.78,.125,CONCRETE)
	if not distant:
		for j in range(1,n):
			var x:=span*(float(j)/n-.5)
			f.panel(x,14.82,.022,.031,29.14,CONCRETE.darkened(.128))

static func patch(f,points:Array,z:float,color:Color):
	var poly:=PackedVector2Array(points)
	var tris:=Geometry2D.triangulate_polygon(poly)
	f.b.kind=Vector2(4,0)
	f.b.tint=color
	for j in range(0,tris.size(),3):
		var a:=poly[tris[j]]
		var b:=poly[tris[j+1]]
		var c:=poly[tris[j+2]]
		if (b-a).cross(c-a)>0.:
			f.b.tri(f.at(a.x,a.y,z),f.at(c.x,c.y,z),f.at(b.x,b.y,z))
		else:
			f.b.tri(f.at(a.x,a.y,z),f.at(b.x,b.y,z),f.at(c.x,c.y,z))

static func art_wall(f,w:float,distant:bool):
	# Original city-and-river stencil. Deliberately not a traced copy of
	# the real mural, nor a crop or texture from the panorama.
	var half:=w*.5-.48
	f.panel(0.,15.55,.012,half*2.,27.88,SKY)
	f.disc(half*.39,23.80,.020,3.06,IVORY,36 if not distant else 20)
	patch(f,[Vector2(-half,29.49),Vector2(-half*.34,29.49),Vector2(half,22.44),Vector2(half,20.32)],.021,TEAL)
	patch(f,[Vector2(-half,24.79),Vector2(-half*.45,27.26),Vector2(half*.095,24.13),Vector2(half,26.02),Vector2(half,24.15),Vector2(half*.101,22.29),Vector2(-half*.45,25.14),Vector2(-half,22.11)],.024,SAND)
	patch(f,[Vector2(-half,20.12),Vector2(-half*.36,23.12),Vector2(half*.17,21.55),Vector2(half,21.68),Vector2(half,20.46),Vector2(half*.17,20.2),Vector2(-half*.36,21.77),Vector2(-half,18.83)],.026,GOLD)
	var heights:=[9.4,11.3,15.7,12.8,14.1,10.7,12.2,16.65,15.4,11.8,14.2,9.8,12.1,14.3,10.2]
	var colors:=[DEEP,SALMON,OCHRE,TEAL,SAND]
	for i in heights.size():
		var x:=half*2.*((i+.5)/heights.size()-.5)
		var h:float=heights[i]
		var s:=half*(.112 if i%3==0 else .085)
		var base:=4.28+float((i*7)%4)*.39
		var col:Color=colors[(i*7)%colors.size()]
		if i%4==1:
			patch(f,[Vector2(x-s*.5,base),Vector2(x+s*.5,base),Vector2(x+s*.5,h-1.12),Vector2(x,h),Vector2(x-s*.5,h-1.12)],.031,col)
		else:
			f.panel(x,(h+base)*.5,.031,s,h-base,col)
		f.panel(x-s*.20,(h+base)*.5-.09,.033,s*.301,h-base-.59,col.lightened(.16))
		if distant:continue
		for j in ceili((h-base)/1.92):
			var y:=base+1.28+float(j)*1.67
			if y>=h-.68:break
			for dx in [-s*.291,s*.12]:
				f.panel(x+dx,y,.037,s*.185,.67,IVORY.darkened((j+i)%3*.082))
	patch(f,[Vector2(-half,2.44),Vector2(half,2.44),Vector2(half,7.5),Vector2(half*.34,6.57),Vector2(-half*.10,8.9),Vector2(-half*.65,5.48),Vector2(-half,6.73)],.040,WATER)
	patch(f,[Vector2(-half,3.80),Vector2(-half*.63,4.87),Vector2(-half*.10,4.38),Vector2(half*.34,5.38),Vector2(half,4.43),Vector2(half,3.56),Vector2(half*.35,4.52),Vector2(-half*.10,3.56),Vector2(-half*.63,4.04),Vector2(-half,3.12)],.045,CHALK)
	patch(f,[Vector2(-half,9.8),Vector2(-half*.42,9.0),Vector2(half*.18,12.05),Vector2(half,11.59),Vector2(half,10.49),Vector2(half*.18,10.80),Vector2(-half*.42,7.97),Vector2(-half,8.64)],.047,DEEP)
	# Geographic wording, independently drawn not sourced from artwork.
	for j in range(6):
		var x:=half*.268*(float(j)-2.5)
		glyph(f,j,x,14.17,4.48,.072,RED)
	if not distant:
		for j in range(1,roundi(w/2.95)):
			var x:=w*(float(j)/roundi(w/2.95)-.5)
			f.panel(x,27.19,.065,.020,4.10,TEAL.darkened(.125))
	f.panel(0.,1.11,.022,w,2.59,CONCRETE)
	for x in [-w*.493,w*.493]:
		f.box(x,14.9,.081,.74,29.67,.156,SILVER)

static func stroke(f,x:float,y:float,z:float,a:Vector2,d:Vector2,h:float,width:float,color:Color):
	var n:=(d-a).orthogonal().normalized()*(width*.5/h)
	var o:=Vector2(x,y)
	patch(f,[o+(a+n)*h,o+(d+n)*h,o+(d-n)*h,o+(a-n)*h],z,color)

static func glyph(f,id:int,x:float,y:float,h:float,z:float,color:Color):
	var outlines:Array
	match id:
		0:outlines=[[Vector2(-.405,-.45),Vector2(-.405,.45),Vector2(0.,.02),Vector2(.405,.45),Vector2(.405,-.45)]]
		1:outlines=[[Vector2(-.34,-.35),Vector2(-.42,-.18),Vector2(-.42,.18),Vector2(-.34,.35),Vector2(-.18,.45),Vector2(.18,.45),Vector2(.34,.35),Vector2(.42,.18),Vector2(.42,-.18),Vector2(.34,-.35),Vector2(.18,-.45),Vector2(-.18,-.45),Vector2(-.34,-.35)]]
		2:outlines=[[Vector2(.34,.31),Vector2(.18,.45),Vector2(-.19,.45),Vector2(-.40,.27),Vector2(-.40,-.25),Vector2(-.19,-.45),Vector2(.19,-.45),Vector2(.35,-.31)]]
		3:outlines=[[Vector2(-.37,-.45),Vector2(-.37,.45)],[Vector2(.40,.45),Vector2(-.35,-.06),Vector2(.42,-.45)]]
		4:outlines=[[Vector2(-.38,-.45),Vector2(-.38,.45),Vector2(.15,.45),Vector2(.36,.29),Vector2(.34,.13),Vector2(.11,.02),Vector2(-.38,.02)],[Vector2(.14,.02),Vector2(.38,-.112),Vector2(.38,-.292),Vector2(.18,-.45),Vector2(-.38,-.45)]]
		_:outlines=[[Vector2(-.42,-.45),Vector2(-.015,.45),Vector2(.42,-.45)],[Vector2(-.245,-.091),Vector2(.245,-.091)]]
	for points in outlines:
		for j in range(1,points.size()):
			stroke(f,x+.077,y-.087,z,points[j-1],points[j],h,.75,DEEP)
			stroke(f,x,y,z+.013,points[j-1],points[j],h,.64,color)
		for p in points:
			f.disc(x+float(p.x)*h,y+float(p.y)*h,z+.017,.32,color,8)
