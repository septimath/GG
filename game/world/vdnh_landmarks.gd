extends RefCounted
## Architectural landmarks, anchored to the source footprints, not the tile centroid.
const Models=preload("res://art/models.gd")
const District=preload("res://world/district.gd")
const CELLS=[Vector2i(-3,21),Vector2i(-2,21),Vector2i(4,18),Vector2i(4,19),Vector2i(3,17),Vector2i(2,17)]
const TOWER=Vector2(-521.1,5592.4)
const GATE=Vector2(1097.85,4864.6)
const PAVILION=Vector2(852.75,4591.85)
const FOUNTAIN=Vector2(737.2,4466.4)
const ORIENTATION=.742
const STONE=Color("e8dbbe")
const BAND=Color("ddd2b7")
const SHADOW=Color("b8ad94")
const GOLD=Color("d2a34e")
const BRONZE=Color("8a623c")
const COAL=Color("434048")
const GLASS=Color("465766")
const ROUTES={
	"#vdnh":[Vector2(1142,4914),GATE,.24],
	"#vdnh-center":[Vector2(897,4642),PAVILION,.42],
	"#vdnh-fountain":[Vector2(691,4421),FOUNTAIN,.07],
	"#ostankino":[Vector2(-900,5503),TOWER,.485],
}

static func kind_of(id:Vector2i,poly)->String:
	var xy:Array=poly[4]
	if xy.is_empty(): return ""
	var h:float=poly[0]
	var first:=Vector2(xy[0],xy[1])
	if id==Vector2i(-3,21) or id==Vector2i(-2,21):
		if h<19 and (id!=Vector2i(-3,21) or not h in [2.,5.,6.,9.,10.,13.,14.,17.]): return ""
		if first.distance_to(TOWER)>33.: return ""
		# Same center as the raw 540 m aggregate and its mapped legs/decks.
		for j in range(0,xy.size(),2):
			if Vector2(xy[j],xy[j+1]).distance_to(TOWER)>33.: return ""
		return "tower"
	if id==Vector2i(4,18) or id==Vector2i(4,19):
		if h>=20. and h<=32. and first.distance_to(GATE)<31.5 and poly[2] in ["","ffffff"]:
			for j in range(0,xy.size(),2):
				if Vector2(xy[j],xy[j+1]).distance_to(GATE)>31.5: return ""
			return "gate"
	if id==Vector2i(3,17) and (first in [Vector2(816.8,4599.1),Vector2(871,4592),Vector2(854.3,4599.4)] or (h>40. and first.distance_to(PAVILION)<13.)):
		return "pavilion"
	if id==Vector2i(2,17) and h==0. and first.distance_to(Vector2(713.6,4500.2))<.3:
		return "fountain"
	return ""

static func own(id:Vector2i,b,entry,region,distant:bool)->void:
	match id:
		Vector2i(-3,21): tower(b,entry,region,distant)
		Vector2i(4,19): gate(b,entry,region,distant)
		Vector2i(3,17): pavilion(b,entry,region,distant)
		Vector2i(2,17): fountain(b,entry,region,distant)

static func point(o:Vector3,x:float,y:float,z:float)->Vector3:
	return o+Vector3(x,y,z).rotated(Vector3.UP,ORIENTATION)

static func rub(b,o:Vector3,x:float,y:float,z:float,w:float,h:float,d:float,col:Color)->void:
	b.box(point(o,x,y,z),Vector3(w,h,d),col,ORIENTATION)

static func drum(b,base:Vector3,r0:float,r1:float,y0:float,y1:float,col:Color,n:int,kind:=4,cap:=false)->void:
	b.kind=Vector2(kind,0)
	b.tint=col
	var a:=base+Vector3.UP*y0
	var q:=base+Vector3.UP*y1
	for i in n:
		var t:float=TAU*i/n
		var u:float=TAU*(i+1)/n
		var s:=Vector3(cos(t),0,sin(t))
		var d:=Vector3(cos(u),0,sin(u))
		var normal:Vector3=(s+d+Vector3.UP*((r0-r1)/maxf(.01,y1-y0))*2.).normalized()
		b.quad(a+s*r0,a+d*r0,q+d*r1,q+s*r1,normal)
		if cap: b.tri(q,q+s*r1,q+d*r1)

static func ring2(c:Vector2,r:float,n:=12)->PackedVector2Array:
	var a:=PackedVector2Array()
	for i in n: a.append(c+Vector2.from_angle(TAU*i/n)*r)
	return a

static func wall_box(entry,o:Vector3,x:float,z:float,w:float,d:float,h:float,key:String)->void:
	var ring:=PackedVector2Array()
	for xy in [Vector2(-w,-d),Vector2(w,-d),Vector2(w,d),Vector2(-w,d)]:
		var p:=point(o,x+xy.x*.5,0,z+xy.y*.5)
		ring.append(Vector2(p.x,p.z))
	entry.walls.append([[ring],key,STONE,h])

static func tower(b,entry,region,distant:bool)->void:
	var o:Vector3=region.point(TOWER)
	var stone:=Color("c7c4b9")
	var collar:=Color("d7d3c6")
	var steel:=Color("a3aab1")
	var red:=Color("bd544b")
	var n:=16 if distant else 36
	drum(b,o,13.3,13.3,-1,1.1,SHADOW,n,4,true)
	drum(b,o,13.3,13.1,1.1,10.6,GLASS,n)
	for row in [[1.9,2.55],[5.15,5.65],[8.6,10.9]]:
		drum(b,o,13.55,13.55,row[0],row[1],collar,n,4,true)
	drum(b,o,13.65,11.85,10.9,15.7,stone,n)
	drum(b,o,11.85,11.4,15.7,40.,stone,n)
	drum(b,o,12.8,9.,40.,63.,stone,n)
	# Ten splayed concrete feet, with open bays between them.
	for i in 10:
		var t:float=TAU*i/10+.115
		var side:=Vector3(cos(t),0,sin(t))
		var p:=o+side*27.5
		p.y=region.altitude(Vector2(p.x,p.z))+.1
		Models.limb(b,p,o+side*10.+Vector3.UP*56.,4.05,2.5,stone)
		drum(b,p,4.25,4.1,-1,1.1,SHADOW,9,4,true)
		entry.walls.append([[ring2(Vector2(p.x,p.z),3.8,8)],"ostankino-leg%d"%i,stone,45.])
	for j in [[63.,110.,9.,8.25],[110.,180.,8.25,7.2],[180.,248.,7.2,6.13],[248.,311.,6.13,4.1],[311.,385.5,4.1,4.1]]:
		drum(b,o,j[2],j[3],j[0],j[1],stone,n)
	for h in ([86.,130.,149.,204.,244.,267.,288.,305.] if not distant else [86.,149.,244.,305.]):
		var rr:float=9.-(h-63.)*.0158
		drum(b,o,rr,rr+1.6,h-.76,h-.17,collar,n)
		drum(b,o,rr+1.6,rr+1.58,h-.17,h+.44,SHADOW,n,4,true)
	# The restaurant and observation rings surround the 337 m platform.
	for row in [[321.,324.,4.1,8.2],[324.,325.,8.2,9.4],[325.,337.,9.4,10.8],[337.,341.2,11.8,11.8],[341.2,345.,11.8,9.8],[345.,352.,9.8,9.8],[352.,358.,9.8,7.65],[358.,363.,7.65,4.4]]:
		drum(b,o,row[2],row[3],row[0],row[1],stone,n)
	for j in [[325.6,328.8,9.75,10.0],[329.6,332.6,10.22,10.5],[333.2,336.5,10.65,10.99],[337.6,340.7,11.88,11.88],[345.7,347.9,9.88,9.88],[349.,350.45,9.88,9.88]]:
		drum(b,o,j[2],j[3],j[0],j[1],GLASS,n)
	for k in [325.,329.,333.,337.,341.,345.,348.3,352.,358.]:
		var rr:float=11.95 if k in [337.,341.] else 10.15 if k>=345. else 9.55+(k-325.)*.1
		drum(b,o,rr,rr,k,k+.29,collar,n)
	if not distant:
		for i in 42:
			var t:float=TAU*i/42
			var v:=Vector3(cos(t),0,sin(t))
			b.box(o+v*11.87+Vector3.UP*339.1,Vector3(.18,3.25,.18),collar)
		for h in [57.,140.,242.,309.,362.]:
			var rr:float=8.7-maxf(0.,h-63.)*.015
			for i in 4:
				var t:float=TAU*i/4
				var v:=Vector3(cos(t),0,sin(t))
				b.box(o+v*(rr+.25)+Vector3.UP*h,Vector3(.35,.8,.35),Color("e14b3a"),t,true)
	drum(b,o,4.16,6.35,384.6,385.6,collar,n)
	drum(b,o,6.35,6.35,385.6,387.5,steel,n,4,true)
	# The steel upper stages taper more quickly than the concrete.
	for j in [[387.5,397.,2.08,2.08],[397.,421.,2.08,1.89],[421.,434.,1.58,1.58],[434.,455.,1.58,1.44],[455.,479.,1.32,1.32],[479.,503.,1.11,.95],[503.,523.,.84,.66],[523.,537.,.56,.31],[537.,540.,.21,.14]]:
		drum(b,o,j[2],j[3],j[0],j[1],red if int(j[0])%2 else steel,10,4,true)
	for h in [409.,421.,435.,455.,466.,479.,491.,504.,524.]:
		var rr:float=4.3-(h-409.)*.025
		drum(b,o,rr,rr,h,h+.66,steel,12,4,true)
		if distant: continue
		for i in 4:
			var t:float=TAU*i/4
			var v:=Vector3(cos(t),0,sin(t))
			b.box(o+v*(rr-.24)+Vector3.UP*(h+1.92),Vector3(.29,4,.23),collar,t)
	entry.walls.append([[ring2(TOWER,8.9,16)],"ostankino-stem",stone,540.])
	entry.walls.append([[ring2(TOWER,13.1,14)],"ostankino-foyer",stone,16.])

static func arch(b,o:Vector3,cx:float,spring:float,r:float,col:Color,n:int)->void:
	# Two visible voussoir courses with a stone vault behind them.
	for i in n:
		var a:float=PI*i/n
		var d:float=PI*(i+1)/n
		var v:=Vector2.from_angle(a)
		var w:=Vector2.from_angle(d)
		var t:float=.87 if i%3==1 else .77
		for z in [-6.75,6.75]:
			var p:=point(o,cx+v.x*r,spring+v.y*r,z)
			var q:=point(o,cx+w.x*r,spring+w.y*r,z)
			var s:=point(o,cx+w.x*(r+t),spring+w.y*(r+t),z)
			var u:=point(o,cx+v.x*(r+t),spring+v.y*(r+t),z)
			b.tint=col.darkened(float(i%4)*.013)
			b.kind=Vector2(4,0)
			var normal:=Vector3(0.,0.,signf(z)).rotated(Vector3.UP,ORIENTATION)
			if z>0.: b.quad(p,q,s,u,normal)
			else: b.quad(u,s,q,p,normal)
		var p:=point(o,cx+v.x*r,spring+v.y*r,-6.75)
		var q:=point(o,cx+w.x*r,spring+w.y*r,-6.75)
		var s:=point(o,cx+w.x*r,spring+w.y*r,6.75)
		var u:=point(o,cx+v.x*r,spring+v.y*r,6.75)
		b.tint=col.darkened(.2)
		b.quad(p,q,s,u,Vector3(-(v.x+w.x),-(v.y+w.y),0).normalized().rotated(Vector3.UP,ORIENTATION))
		var m:float=(v.x+w.x)*.5
		var next:float=spring+maxf(v.y,w.y)*(r+t)
		var fill:float=18.85-next
		if fill>.035:
			var width:float=absf(v.x-w.x)*(r+t)+.016
			rub(b,o,cx+m*(r+t),next+fill*.5,0.,width,fill,13.25,BAND)

static func bronze_person(b,p:Vector3,heading:float,h:float,col:Color,variant:int)->void:
	var stance:=Vector3(cos(heading),0.,sin(heading))
	var forward:=Vector3(-stance.z,0.,stance.x)
	var hip:=p+Vector3.UP*h*.52
	var neck:=p+Vector3.UP*h*.81
	var head:=p+Vector3.UP*h*.925
	Models.limb(b,hip,neck,h*.14 if variant!=0 else h*.105,h*.116,col)
	Models.limb(b,neck,head,h*.068,h*.081,col.lightened(.08))
	Models.limb(b,head,p+Vector3.UP*h,h*.09,h*.035,col.lightened(.1))
	if variant==0:
		for side in [-1.,1.]:
			var bottom:Vector3=p+stance*(side*h*.075)+forward*(side*h*.044)
			Models.limb(b,bottom,hip+stance*(side*h*.068),h*.048,h*.065,col.darkened(.1))
			b.box(bottom+forward*h*.02,Vector3(h*.11,h*.04,h*.14),col)
	else:
		Models.limb(b,p+Vector3.UP*.06,hip,h*.17,h*.105,col)
		for i in 6:
			var fold:=Vector3(cos(i*TAU/6.),0.,sin(i*TAU/6.))
			Models.limb(b,p+fold*h*.144+Vector3.UP*h*.06,hip+fold*h*.101,h*.023,h*.009,col.lightened(.12))
	for side in [-1.,1.]:
		var start:Vector3=neck+stance*(side*h*.101)-Vector3.UP*h*.045
		var outward:Vector3=stance*side
		var hand:Vector3=p+Vector3.UP*h*(.91 if variant==0 or side<0 else .48)+outward*h*.22+forward*h*.075
		var elbow:Vector3=start.lerp(hand,.51)+outward*h*.034
		Models.limb(b,start,elbow,h*.049,h*.039,col)
		Models.limb(b,elbow,hand,h*.041,h*.028,col.lightened(.08))

static func grade(o:Vector3,region,x:float,z:float,h:float)->Vector3:
	var p:=point(o,x,0.,z)
	return region.point(Vector2(p.x,p.z),h)

static func apron(b,o:Vector3,region,x0:float,x1:float,z0:float,z1:float,col:Color,offset:float)->void:
	var w:=maxi(1,ceili((x1-x0)/8.))
	var d:=maxi(1,ceili((z1-z0)/8.))
	b.kind=Vector2(10,0)
	b.tint=col
	for x in w:
		for z in d:
			var x0_:=lerpf(x0,x1,float(x)/w)
			var x1_:=lerpf(x0,x1,float(x+1)/w)
			var z0_:=lerpf(z0,z1,float(z)/d)
			var z1_:=lerpf(z0,z1,float(z+1)/d)
			b.quad(grade(o,region,x0_,z0_,offset),grade(o,region,x1_,z0_,offset),
				grade(o,region,x1_,z1_,offset),grade(o,region,x0_,z1_,offset),Vector3.UP)

static func entry_square(b,entry,o:Vector3,region,distant:bool)->void:
	# Broad paved pedestrian approach, kept clear on the main exhibition axis.
	apron(b,o,region,-34.,34.,-16.,67.,Color("b8b4b1"),.17)
	apron(b,o,region,-16.5,16.5,-41.,-16.,Color("b8b4b1"),.15)
	for side in [-1.,1.]:
		var offset:float=side*16.5
		apron(b,o,region,offset-.42,offset+.42,-41.,67.,Color("aba4a0"),.187)
		if distant: continue
		for station in [16.,35.,52.]:
			var p:=grade(o,region,side*32.4,station,.19)
			drum(b,p,.4,.32,0.,.34,COAL,8,4,true)
			Models.limb(b,p+Vector3.UP*.32,p+Vector3.UP*4.55,.102,.056,COAL)
			for end in [-1.,1.]:
				var arm:Vector3=Vector3.RIGHT.rotated(Vector3.UP,ORIENTATION)*end*.49
				Models.limb(b,p+Vector3.UP*4.1,p+arm+Vector3.UP*4.55,.078,.042,COAL)
				b.box(p+arm+Vector3.UP*4.52,Vector3(.25,.35,.25),Color("e8dfbd"),ORIENTATION,true)
				b.box(p+arm+Vector3.UP*4.75,Vector3(.35,.12,.35),COAL,ORIENTATION)
			var q:=Vector2(p.x,p.z)
			entry.walls.append([[ring2(q,.29,8)],"vdnh-apron-light",COAL,4.8])

static func gate(b,entry,region,distant:bool)->void:
	var o:Vector3=region.point(GATE)
	entry_square(b,entry,o,region,distant)
	# Six pairs aligned along the promenade; never block the openings.
	for x in [-24.,-14.5,-7.1,7.1,14.5,24.]:
		for z in [-5.7,5.7]:
			rub(b,o,x,.34,z,2.8,.95,2.95,SHADOW)
			rub(b,o,x,7.95,z,2.27,14.85,2.43,STONE)
			rub(b,o,x,15.7,z,2.58,.66,2.74,BAND)
			rub(b,o,x,16.35,z,2.90,.65,2.99,STONE)
			rub(b,o,x,17.6,z,2.35,1.87,2.5,STONE)
			wall_box(entry,o,x,z,2.75,2.9,19.,"vdnh-gate-pier")
			if not distant:
				for side in [-1.,1.]:
					for j in [-.63,-.21,.21,.63]:
						rub(b,o,x+j,8.05,z+side*1.23,.105,13.65,.08,BAND)
	for j in [[0.,10.9,5.95],[-19.25,10.65,3.48],[19.25,10.65,3.48]]:
		arch(b,o,j[0],j[1],j[2],STONE,11 if distant else 22)
	# Main block plus smaller side passages. Molded cornices and attic.
	for j in [[19.73,51.4,1.85,14.7],[20.9,52.3,.49,15.1],[21.63,51.95,.88,14.6],
		[22.29,52.65,.44,15.25],[23.18,50.35,1.35,13.5],[24.07,50.65,.43,13.75],
		[24.32,16.3,.65,10.6],[24.68,12.1,.55,9.15],[25.1,9.5,.43,8.15]]:
		rub(b,o,0.,j[0],0.,j[1],j[2],j[3],STONE if j[1]>13 else BAND)
	if not distant:
		for i in range(-26,27):
			for z in [-7.44,7.44]: rub(b,o,i*.94,21.10,z,.43,.25,.22,SHADOW)
		for x in [-23.5,-13.2,-8.6,8.6,13.2,23.5]:
			for z in [-5.98,5.98]:
				var p:=point(o,x,23.65,z)
				drum(b,p,.57,.74,0.,.4,SHADOW,9,4,true)
				drum(b,p,.63,.12,.35,1.82,STONE,9,4,true)
	for i in [-1.,1.]:
		bronze_person(b,point(o,i*1.9,25.18,0),ORIENTATION+PI*.5,6.18,GOLD,0 if i>0. else 1)
	var root:=point(o,0.,29.1,0.)
	for i in 11:
		var a:float=(i-5)*.19
		Models.limb(b,root+Vector3.UP*.1,root+Vector3(a,2.62-absf(a)*.3,.24*cos(i)),.115,.06,GOLD.lightened(.13))

static func pavilion(b,entry,region,distant:bool)->void:
	var o:Vector3=region.point(PAVILION)
	apron(b,o,region,-24.,24.,38.,71.,Color("b8b4b1"),.15)
	# Wings enclose the central block; the front loggia is recessed.
	rub(b,o,0.,.48,1.2,54.9,1.35,74.4,SHADOW)
	rub(b,o,0.,7.7,-3.5,53.8,14.2,64.1,STONE)
	rub(b,o,0.,7.75,25.5,38.6,14.75,16.8,BAND.darkened(.115))
	rub(b,o,-21.7,7.8,29.6,8.2,14.7,9.4,STONE)
	rub(b,o,21.7,7.8,29.6,8.2,14.7,9.4,STONE)
	rub(b,o,0.,14.65,1.4,56.2,1.45,75.,BAND)
	rub(b,o,0.,15.8,1.4,55.4,.77,74.2,STONE)
	wall_box(entry,o,0.,-3.5,53.8,64.,16.,"vdnh-pavilion")
	wall_box(entry,o,0.,25.5,38.6,16.8,16.,"vdnh-pavilion-front")
	for j in range(7):
		rub(b,o,0.,j*.225+.10,39.7-j*.45,40.05,.22,3.2,SHADOW.lightened(.15))
	for x in [-17.4,-11.58,-5.78,0.,5.78,11.58,17.4]:
		var p:=point(o,x,.15,36.8)
		drum(b,p,1.31,1.31,0.,.49,SHADOW,12,4,true)
		drum(b,p,1.04,.78,.46,12.58,STONE,16)
		drum(b,p,.82,1.17,12.58,13.36,BAND,12,4,true)
		rub(b,o,x,13.75,36.8,2.44,.56,2.44,STONE)
		wall_box(entry,o,x,36.8,2.5,2.5,14.6,"vdnh-pavilion-pillar")
	for x in [-14.5,-8.7,-2.9,2.9,8.7,14.5]:
		rub(b,o,x,4.18,34.01,3.9,6.9,.23,SHADOW)
		rub(b,o,x,4.16,34.15,3.17,6.49,.26,COAL)
		rub(b,o,x,4.15,34.31,.14,6.5,.10,GOLD)
		rub(b,o,x,8.37,34.13,3.1,.33,.31,BAND)
	for side in [-1.,1.]:
		for z in range(-28,25,6):
			var x:float=side*27.
			for h in [4.6,10.5]:
				rub(b,o,x,h,z,.53,3.68,2.35,SHADOW)
				rub(b,o,x+side*.25,h,z,.08,3.1,1.8,GLASS)
				rub(b,o,x+side*.31,h-.4,z,.10,.11,1.9,BAND)
	rub(b,o,0.,13.06,38.9,41.7,.24,.61,SHADOW)
	rub(b,o,0.,14.01,39.16,42.3,.31,.62,BAND)
	for x in [-14.5,-8.7,-2.9,2.9,8.7,14.5]:
		rub(b,o,x,10.18,34.27,2.01,1.14,.18,BAND)
		rub(b,o,x,10.18,34.38,1.02,.45,.13,SHADOW)
		if not distant:
			for z in [-1.,1.]:
				rub(b,o,x+z*.66,10.14,34.45,.16,.65,.14,GOLD)
	# Layered square colonnades and the restored gilded star, at 97 m.
	for j in [[18.,29.5,2.9,29.5],[20.,28.7,1.14,28.7],[25.,20.6,8.85,20.6],
		[30.15,27.9,1.68,27.9],[31.55,26.,1.0,26.],[34.7,20.5,5.25,20.5],[38.,21.7,1.2,21.7],
		[42.55,12.7,8.3,12.7],[47.4,15.,1.08,15.],[51.6,11.2,7.72,11.2],[56.2,12.15,1.44,12.15],[58.05,8.7,2.25,8.7]]:
		rub(b,o,0.,j[0],0.,j[1],j[2],j[3],BAND.darkened(.14) if j[0]==25. else STONE)
	for s in [-1.,1.]:
		for x in [-11.8,-8.,-4.,0.,4.,8.,11.8]:
			for o2 in [point(o,x,20.34,s*12.42),point(o,s*12.42,20.34,x)]:
				drum(b,o2,.51,.41,0.,8.91,STONE,12)
				drum(b,o2,.46,.69,8.91,9.28,GOLD,12,4,true)
		for x in [-4.9,0.,4.9]:
			rub(b,o,x,52.,s*5.67,2.65,5.7,.13,SHADOW)
			rub(b,o,x,52.,s*5.75,1.65,4.95,.17,COAL)
	for x in [-10.7,10.7]:
		for z in [-10.7,10.7]:
			if not distant: bronze_person(b,point(o,x,31.9,z),z*.083,4.15,Color("444e46"),1)
	drum(b,o,4.7,3.34,59.11,61.7,GOLD,12,4,true)
	drum(b,o,3.34,1.8,61.7,67.5,GOLD,12)
	drum(b,o,1.8,.34,67.5,93.6,GOLD,12)
	drum(b,o,.55,.32,93.6,95.15,GOLD.lightened(.17),12)
	var star:=point(o,0.,95.3,0.)
	b.kind=Vector2(4,0)
	b.tint=GOLD.lightened(.29)
	for yaw in [ORIENTATION,ORIENTATION+PI*.5]:
		for i in 10:
			var a:=Vector2.from_angle(TAU*i/10+PI*.5)*(1.7 if i%2==0 else .72)
			var q:=Vector2.from_angle(TAU*(i+1)/10+PI*.5)*(1.7 if i%2==1 else .72)
			var pa:=star+Vector3(a.x,a.y,0.).rotated(Vector3.UP,yaw)
			var pq:=star+Vector3(q.x,q.y,0.).rotated(Vector3.UP,yaw)
			b.tri(star+Vector3.BACK.rotated(Vector3.UP,yaw)*.20,pa,pq)
			b.tri(star-Vector3.BACK.rotated(Vector3.UP,yaw)*.20,pq,pa)
	if not distant:
		District.sign_text(entry.node,point(o,0.,13.30,39.25),ORIENTATION,"ЦЕНТРАЛЬНЫЙ",.87,GOLD,160.)

static func fountain(b,entry,region,distant:bool)->void:
	var o:Vector3=region.point(FOUNTAIN)
	var ring:=PackedVector2Array([Vector2(713.6,4500.2),Vector2(741.7,4498.9),Vector2(769.2,4474.8),
		Vector2(773.2,4446.6),Vector2(760.1,4432.5),Vector2(732.0,4433.5),Vector2(704.2,4458.7),Vector2(701.2,4486.1)])
	var granite:=Color("977368")
	var lip:=Color("d0bca5")
	for i in ring.size():
		var p:=ring[i]
		var q:=ring[(i+1)%ring.size()]
		b.kind=Vector2(3,0)
		b.tint=Color("537f80")
		b.tri(o+Vector3.UP*.53,Vector3(q.x,o.y+.53,q.y),Vector3(p.x,o.y+.53,p.y))
		var d:=p.direction_to(q)
		var midpoint:=(p+q)*.5
		var top:=Vector3(midpoint.x,o.y+.70,midpoint.y)
		b.box(top-Vector3.UP*.46,Vector3(p.distance_to(q)+1.25,1.1,1.83),granite,-d.angle())
		b.box(top,Vector3(p.distance_to(q)+1.17,.3,1.88),lip,-d.angle())
	entry.walls.append([[ring],"vdnh-fountain-basin",granite,0.])
	drum(b,o,15.05,14.65,.45,.96,granite,32,4,true)
	drum(b,o,14.65,13.78,.95,1.75,lip,32,4,true)
	drum(b,o,13.78,13.64,1.74,2.05,granite,32,4,true)
	drum(b,o,5.73,4.1,1.94,3.3,BRONZE,24)
	drum(b,o,4.1,3.73,3.3,5.4,GOLD.darkened(.16),24)
	drum(b,o,3.73,6.7,5.4,8.44,GOLD,24)
	for i in 16:
		var angle:float=TAU*i/16
		var radial:=Vector3(cos(angle),0.,sin(angle))
		var p:=o+radial*11.5
		drum(b,p,1.51,1.51,1.8,2.23,granite,9,4,true)
		drum(b,p,1.48,1.30,2.23,2.52,GOLD.darkened(.24),9,4,true)
		bronze_person(b,p+Vector3.UP*2.51,angle-PI*.5,3.95+float(i%3)*.11,GOLD.lightened(.25),1)
	for i in (24 if distant else 52):
		var a:float=TAU*i/(24 if distant else 52)
		var v:=Vector3(cos(a),0.,sin(a))
		var h:float=8.85+float(i%7)*.18
		Models.limb(b,o+v*3.55+Vector3.UP*4.4,o+v*(6.37+float(i%5)*.18)+Vector3.UP*h,.26,.12,GOLD.lightened(.05*(i%4)))
	if not distant:
		# Stone basin surround and the pale arcs of the smaller jets.
		for i in 32:
			var a:float=TAU*i/32
			var v:=Vector3(cos(a),0.,sin(a))
			var side:=v.cross(Vector3.UP)*.062
			for k in 7:
				var t:float=k/7.
				var u:float=(k+1)/7.
				var p:=o+v*(21.-t*5.8)+Vector3.UP*(.57+sin(PI*t)*2.63)
				var q:=o+v*(21.-u*5.8)+Vector3.UP*(.57+sin(PI*u)*2.63)
				b.tint=Color("c5e2e4")
				b.kind=Vector2(4,0)
				b.quad(p-side,p+side,q+side,q-side,v.cross(side).normalized())
				b.quad(q-side,q+side,p+side,p-side,-v.cross(side).normalized())
