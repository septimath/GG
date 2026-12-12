extends RefCounted
## Dormition Church at the Bend of Beryozovaya Alley, based on the 2025 street view.
## Distant and nearby meshes share the same building batch and mapped collider.
const CELL = Vector2i(0,9)
const CENTER = Vector2(52.15,2451.85)
const VIEW = Vector2(112.,2405.)
const YAW = .139
const WALL = Color("e7e6da")
const LIMESTONE = Color("f3eee0")
const RECESS = Color("b7bac1")
const PLINTH = Color("9b9188")
const LEAD = Color("4a505e")
const GLASS = Color("303947")
const MULLION = Color("8d7965")
const GOLD = Color("ffbe29")
const IRON = Color("292e33")
const BRICK = Color("b7a083")
const Models = preload("res://art/models.gd")
const Solids = preload("res://world/street_solids.gd")

static func mapped(poly) -> bool:
	var xy:Array=poly[4]
	if xy.size()!=8 or poly[1]!=0: return false
	var center:=Vector2.ZERO
	for i in range(0,8,2):
		center+=Vector2(xy[i],xy[i+1])*.25
	return center.distance_to(CENTER)<1.6 and poly[0]<=9.

static func pt(o:Vector3,p:Vector3)->Vector3:
	return o+p.rotated(Vector3.UP,YAW)

static func box(b,o:Vector3,p:Vector3,s:Vector3,c:Color)->void:
	b.box(pt(o,p),s,c,YAW)

static func quad(b,c:Color,a:Vector3,d:Vector3,e:Vector3,f:Vector3,k:=4)->void:
	var n:=(e-a).cross(d-a).normalized()
	b.tint=c
	b.kind=Vector2(k,0)
	b.quad(a,d,e,f,n)

static func radial(p:Vector3,r:float,t:float)->Vector3:
	return p+Vector3(cos(t)*r,0.,sin(t)*r)

static func drum(b,p:Vector3,profile:Array,n:int,c:Color,k:=4,facets:=false)->void:
	for j in range(profile.size()-1):
		var a:Vector2=profile[j]
		var d:Vector2=profile[j+1]
		for i in n:
			var t:=float(i)*TAU/n+YAW
			var u:=float(i+1)*TAU/n+YAW
			var col:=c
			if facets:
				var pattern:float=float((i*19+(j%2)*7)%13)/12.
				col=c.lerp(Color("926427"),pattern*.31).lightened(.04*float(j%2))
			quad(b,col,radial(p+Vector3.UP*a.x,a.y,t),radial(p+Vector3.UP*a.x,a.y,u),
				radial(p+Vector3.UP*d.x,d.y,u),radial(p+Vector3.UP*d.x,d.y,t),k)

# A moulded, semicircular opening. Signed outward is independent of tangent.
static func window(b,p:Vector3,tangent:Vector3,n:Vector3,w:float,h:float,far:bool,blind:=false)->void:
	var r:=w*.5
	var neck:=h-r
	var hole:=p+n*.035
	var top:=hole+Vector3.UP*neck
	if tangent.cross(Vector3.UP).dot(n)>0.: tangent=-tangent
	var fill:=RECESS if blind else GLASS
	quad(b,fill,hole-tangent*r,hole+tangent*r,top+tangent*r,top-tangent*r)
	var steps:=5 if far else 8
	for i in steps:
		var a:=PI*i/steps
		var d:=PI*(i+1)/steps
		var va:=tangent*cos(a)+Vector3.UP*sin(a)
		var vd:=tangent*cos(d)+Vector3.UP*sin(d)
		b.tint=fill
		b.kind=Vector2(4,0)
		b.tri(top,top+va*r,top+vd*r)
		if not far:
			quad(b,LIMESTONE,top+va*r+n*.06,top+va*(r+.13)+n*.06,
				top+vd*(r+.13)+n*.06,top+vd*r+n*.06)
	if far: return
	# Trim and glazing bars are much smaller than a pixel at regular street distance.
	for side in [-1.,1.]:
		var post:Vector3=hole+tangent*(r+.064)*side+n*.07
		trim(b,post,post+Vector3.UP*neck,tangent,.065,LIMESTONE)
	var sill:=hole+n*.11
	trim(b,sill-tangent*(r+.21),sill+tangent*(r+.21),Vector3.UP,.08,LIMESTONE)
	if not blind:
		var post:=hole+n*.055
		trim(b,post,post+Vector3.UP*neck,tangent,.033,MULLION)
		for j in [.27,.54,.80]:
			var rail:Vector3=post+Vector3.UP*(neck*j)
			trim(b,rail-tangent*r,rail+tangent*r,Vector3.UP,.042,MULLION)

static func trim(b,a:Vector3,d:Vector3,right:Vector3,width:float,col:Color)->void:
	var offset:=right*width
	quad(b,col,a-offset,a+offset,d+offset,d-offset)
	quad(b,col,a+offset,a-offset,d-offset,d+offset)

static func iron(b,a:Vector3,d:Vector3,w:float)->void:
	var axis:=a.direction_to(d)
	var edge:=axis.cross(Vector3.RIGHT if absf(axis.x)<.85 else Vector3.UP).normalized()
	trim(b,a,d,edge,w,IRON)
	trim(b,a,d,axis.cross(edge),w,IRON)

static func windows(b,o:Vector3,y:float,loc:Vector2,normal:Vector2,count:int,w:float,h:float,gap:float,far:bool,blind:=false)->void:
	var n:=Vector3(normal.x,0,normal.y).rotated(Vector3.UP,YAW)
	var t:=Vector3(normal.y,0,-normal.x).rotated(Vector3.UP,YAW)
	var p:=pt(o,Vector3(loc.x,y,loc.y))
	for i in count:
		window(b,p+t*gap*(i-(count-1)*.5),t,n,w,h,far,blind)

# Rounded zakomara wall and dark roof, separated by two contrasting stone profiles.
static func gable(b,o:Vector3,p:Vector3,t:Vector3,out:Vector3,r:float,h:float,depth:float,far:bool)->void:
	var normal:=out.rotated(Vector3.UP,YAW)
	var tangent:=t.rotated(Vector3.UP,YAW)
	if tangent.cross(Vector3.UP).dot(normal)>0.: tangent=-tangent
	var front:=pt(o,p)
	var steps:=8 if far else 16
	for i in steps:
		var a:=PI*i/steps
		var d:=PI*(i+1)/steps
		var u:=tangent*(r*cos(a))
		var v:=tangent*(r*cos(d))
		var top_a:=front+u+Vector3.UP*(h*pow(sin(a),.81))
		var top_b:=front+v+Vector3.UP*(h*pow(sin(d),.81))
		quad(b,WALL,front+v,front+u,top_a,top_b)
		quad(b,LEAD,top_b+Vector3.UP*.25,top_a+Vector3.UP*.25,
			top_a+Vector3.UP*.25-normal*depth,top_b+Vector3.UP*.25-normal*depth)
		quad(b,LIMESTONE,top_b-Vector3.UP*.3+normal*.08,top_a-Vector3.UP*.3+normal*.08,
			top_a+Vector3.UP*.26+normal*.08,top_b+Vector3.UP*.26+normal*.08)
		if not far:
			quad(b,RECESS,top_b-Vector3.UP*.54+normal*.045,top_a-Vector3.UP*.54+normal*.045,
				top_a-Vector3.UP*.36+normal*.045,top_b-Vector3.UP*.36+normal*.045)

static func corner_bay(b,o:Vector3,x:float,z:float,base:float,r:float,h:float,far:bool)->void:
	var p:=pt(o,Vector3(x,base,z))
	var n:=16 if far else 28
	drum(b,p,[Vector2(0.,r*.96),Vector2(.38,r),Vector2(.76,r*.94),Vector2(h,r*.94),
		Vector2(h+.23,r)],n,WALL)
	var start:float=r*.94+.014
	for i in (5 if far else 8):
		var t:=float(i)*TAU/(5 if far else 8)+YAW+PI*.0625
		var f:=Vector3(cos(t),0,sin(t))
		window(b,p+f*start+Vector3.UP*1.7,Vector3(-f.z,0,f.x),f,.32*r,h-2.75,far)
	drum(b,p,[Vector2(h+.23,r*1.04),Vector2(h+.5,r*1.08),
		Vector2(h+.75,r*1.08)],n,LIMESTONE)
	var profile:Array=[]
	# The onion cupola carries its shoulders above the base and closes at a long neck.
	for part in [[0.,1.],[.09,1.045],[.21,1.074],[.34,1.065],[.48,.986],
		[.62,.833],[.75,.64],[.85,.455],[.93,.284],[.978,.127],[1.,.031]]:
		profile.append(Vector2(h+.75+float(part[0])*r*1.32,float(part[1])*r))
	drum(b,p,profile,n,GOLD,6,true)
	var finial:float=h+.75+r*1.40
	drum(b,p,[Vector2(finial-.32,.19),Vector2(finial,.3),Vector2(finial+.28,.14)],8,GOLD,6)
	var cross:=2.8 if r<4. else 3.24
	box(b,o,Vector3(x,base+finial+.24+cross*.5,z),Vector3(.21,cross,.21),GOLD)
	for j in [0.37,0.72,0.92]:
		var width:float=cross*(.60 if j==.72 else .35)
		box(b,o,Vector3(x,base+finial+.24+cross*j,z),Vector3(width,.13,.16),GOLD)
	if not far:
		var c:=pt(o,Vector3(x,base+finial+.24+cross*.37,z))
		# Sloped footbar and the small spear below the gilded cross.
		Models.limb(b,c+Vector3(-.44,.14,0).rotated(Vector3.UP,YAW),
			c+Vector3(.44,-.14,0).rotated(Vector3.UP,YAW),.078,.078,GOLD)

static func apse(b,o:Vector3,z:float,r:float,far:bool)->void:
	var seg:=8 if far else 14
	var p:=pt(o,Vector3(12.15,0.,z))
	for i in seg:
		var a:=-PI*.5+PI*i/seg-YAW
		var d:=-PI*.5+PI*(i+1)/seg-YAW
		var x:=radial(p,r,a)
		var q:=radial(p,r,d)
		quad(b,WALL,x,q,q+Vector3.UP*24.,x+Vector3.UP*24.)
		for h in [1.1,8.15,8.78,16.9,22.9,23.65]:
			var pa:=radial(p+Vector3.UP*h,r+.12,a)
			var pd:=radial(p+Vector3.UP*h,r+.12,d)
			quad(b,LIMESTONE,pa,pd,pd+Vector3.UP*.23,pa+Vector3.UP*.23)
		quad(b,LEAD,x+Vector3.UP*24.,q+Vector3.UP*24.,
			p+(q-p)*.68+Vector3.UP*26.6,p+(x-p)*.68+Vector3.UP*26.6)
		quad(b,LEAD,p+(x-p)*.68+Vector3.UP*26.6,p+(q-p)*.68+Vector3.UP*26.6,
			p+(q-p)*.01+Vector3.UP*27.45,p+(x-p)*.01+Vector3.UP*27.45)
		if not far and i%2==1:
			var n:=Vector3(cos((a+d)*.5),0,sin((a+d)*.5))
			var t:=Vector3(-n.z,0,n.x)
			window(b,p+n*(r-.025)+Vector3.UP*9.05,t,n,r*.162,4.0,false,true)
	for i in [-1.,0.,1.]:
		var t:float=i*.73-YAW
		var n:=Vector3(cos(t),0,sin(t))
		for y in [2.45,17.6]:
			window(b,p+n*(r-.015)+Vector3.UP*y,Vector3(-n.z,0.,n.x),n,.92,4.82,far)

static func apron(b,region)->void:
	if b.paving==null: return
	b.kind=Vector2(10,0)
	b.tint=Color("b2aaa2")
	for i in 8:
		for j in 6:
			var v:=CENTER+Vector2((i-4)*5.1,(j-3)*5.1).rotated(-YAW)
			var dx:=Vector2(5.1,0).rotated(-YAW)
			var dz:=Vector2(0,5.1).rotated(-YAW)
			b.quad(region.point(v,.10),region.point(v+dx,.10),region.point(v+dx+dz,.10),region.point(v+dz,.10),Vector3.UP)

static func fence(b,entry,region)->void:
	var a:=Vector2(34.5,2399.0)
	var d:=Vector2(90.,2431.3)
	var delta:=d-a
	var angle:=-delta.angle()
	for span in 9:
		var c:=a+delta*span/9.
		var q:=a+delta*(span+1)/9.
		var p:Vector3=region.point(c)
		var e:Vector3=region.point(q)
		b.box(p+Vector3.UP*1.10,Vector3(.46,2.23,.47),BRICK,angle)
		b.box(p+Vector3.UP*2.27,Vector3(.55,.14,.55),LEAD,angle)
		Solids.put(entry.solids,c,.31)
		if span==1: continue # gate opening at the public approach
		for y in [.40,1.06,1.58]:
			iron(b,p+Vector3.UP*y,e+Vector3.UP*y,.043)
		for j in 11:
			var mid:=p.lerp(e,(j+.5)/11.)
			iron(b,mid+Vector3.UP*.38,mid+Vector3.UP*1.82,.031)
			if j%2==0:
				for sign_ in [-1.,1.]:
					var v:Vector3=(e-p).normalized()*.18*sign_
					iron(b,mid+Vector3.UP*1.15,mid+v+Vector3.UP*1.36,.029)
					iron(b,mid+v+Vector3.UP*1.36,mid+Vector3.UP*1.54,.029)
		for j in 7:
			Solids.put(entry.solids,c.lerp(q,(j+.5)/7.),.52)

static func draw(b,entry,poly,region,far:bool)->void:
	var o:Vector3=region.point(CENTER)
	# High lower church/plinth; four facade bays around the upper nave.
	box(b,o,Vector3(-1.,-.29,0.),Vector3(27.5,2.0,22.8),PLINTH)
	box(b,o,Vector3(-1.,10.9,0.),Vector3(26.7,23.0,21.7),WALL)
	for y in [1.25,7.82,8.23,16.9,17.32,22.35]:
		box(b,o,Vector3(-1.,y,0.),Vector3(27.1,.19,22.05),LIMESTONE)
	box(b,o,Vector3(-2.,25.02,0.),Vector3(24.4,5.5,19.6),WALL)
	for side in [-1.,1.]:
		for x in [-14.0,-8.1,-2.0,4.1,10.2,12.4]:
			box(b,o,Vector3(x,11.4,side*10.88),Vector3(.50,22.74,.56),LIMESTONE)
		for x in [-11.,-5.05,1.05,7.12]:
			gable(b,o,Vector3(x,22.38,side*10.94),Vector3.RIGHT,Vector3(0,0,side),3.03,3.75,5.2,far)
			windows(b,o,2.4,Vector2(x,side*10.87),Vector2(0,side),1,.86,4.3,1.,far)
			windows(b,o,10.14,Vector2(x,side*10.87),Vector2(0,side),2,.9,6.42,1.56,far)
			windows(b,o,23.17,Vector2(x,side*10.94),Vector2(0,side),1,.92,1.99,1.,far)
			if not far:
				windows(b,o,17.58,Vector2(x,side*10.87),Vector2(0,side),7,.34,1.31,.70,true,true)
		for x in [-8.,4.]:
			gable(b,o,Vector3(x,27.77,side*9.85),Vector3.RIGHT,Vector3(0,0,side),6.05,4.64,9.9,far)
	for z in [-7.0,0.,7.]:
		apse(b,o,z,3.7 if z==0. else 3.48,far)
	for side in [-1.,1.]:
		gable(b,o,Vector3(side*(12.28 if side>0. else 14.4),22.42,0),Vector3.BACK,
			Vector3(side,0,0),8.55,7.1,11.9,far)

	# Lower central and side entrances with matching slate barrel roofs.
	for porch in [[-14.95,0.,-1.,0.],[-2.0,-12.1,0.,-1.],[-2.,12.1,0.,1.]]:
		var n:=Vector3(porch[2],0.,porch[3])
		var t:=Vector3(n.z,0,-n.x)
		var loc:=Vector3(porch[0],0.,porch[1])
		box(b,o,loc+Vector3.UP*6.1,Vector3(4.35,12.35,9.65) if n.x!=0. else Vector3(9.65,12.35,4.38),WALL)
		var lip:=loc+n*2.18
		gable(b,o,lip+Vector3.UP*12.28,t,n,4.68,3.9,4.40,far)
		var wp:=Vector2(lip.x,lip.z)
		var pn:=Vector2(n.x,n.z)
		windows(b,o,.24,wp,pn,1,1.95,3.88,1.,far)
		windows(b,o,6.45,wp,pn,3,.76,3.28,1.65,far)
		for s in [-1.,1.]:
			var col:Vector3=lip+t*s*2.82
			box(b,o,col+Vector3.UP*6.4,Vector3(.33,12.2,.33),LIMESTONE)
		if not far:
			for y in [4.69,5.17,11.8]:
				var band:=Vector3(.21,.18,9.7) if n.x!=0. else Vector3(9.7,.18,.21)
				box(b,o,lip+Vector3.UP*y,band,LIMESTONE)
			for i in 3:
				box(b,o,lip+n*(.21+i*.28)+Vector3.UP*(.37-i*.12),
					Vector3(.55,.19,4.28) if n.x!=0. else Vector3(4.28,.19,.55),PLINTH)

	# The 12 m center dome, four corner domes and cruciform tips.
	corner_bay(b,o,-1.,0.,32.19,8.18,12.13,far)
	for x in [-9.28,7.38]:
		for z in [-6.87,6.87]:
			corner_bay(b,o,x,z,27.74,3.64,10.72,far)
	if not far:
		apron(b,region)
		fence(b,entry,region)
	var points:=PackedVector2Array()
	for i in range(0,poly[4].size(),2):
		points.append(Vector2(poly[4][i],poly[4][i+1]))
	entry.walls.append([[points], "%.1f,%.1f"%[points[0].x,points[0].y],WALL,60.])
