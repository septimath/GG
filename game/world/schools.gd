extends RefCounted
## Северный бульвар, 7к1. OSM provides the eight corners; the 2025 street view
## gives the front bay rhythm, tiled frieze, little clerestory and gate design.
const General=preload("res://world/school_1411.gd")
const P5=preload("res://world/school_pestelya5.gd")
const P9=preload("res://world/school_pestelya9.gd")
const D26=preload("res://world/school_dekabristov26.gd")
const ADDRESSES=[P5,P9,D26]
const Models=preload("res://art/models.gd")
const District=preload("res://world/district.gd")
const CORNER=Vector2(-905.4,345.2)
const ALONG=Vector2(-43.6,21.5)
const PEARL=Color("d9dfe2")
const INK=Color("1e3148")
const YELLOW=Color("ffbb1f")
const CYAN=Color("52b8d0")
const COBALT=Color("3865ac")
const PORTAL=Color("3a598d")
const STEEL=Color("a8afb0")
const FRAME=Color("eaeae5")
const PLINTH=Color("454952")
const IRON=Color("233f3a")
const LIME=Color("a4d045")
var b
var region
var parent
var origin:Vector3
var yaw:float
var tint:Color
var side:Vector3
var out:Vector3

# Keep the birches flanking the entrance in the same foliage LOD and
# MultiMesh groups as the other trees. No new material, mesh or scene nodes.
static func scene_trees(id:Vector2i,poses,source,solids):
	if id==Vector2i(-4,1): greens(poses,source,solids)
	elif id==Vector2i(-2,2): P5.greens(poses,source,solids)
	elif id==Vector2i(-2,1): P9.greens(poses,source,solids)
	elif id==Vector2i(-3,4): D26.greens(poses,source,solids)

# Distant terrain retains the mapped parts, never the duplicate umbrella mesh.
static func omit_far_outline(pts:PackedVector2Array,poly)->bool:
	return D26.part(pts,poly)==D26.OUTLINE

# The bespoke 26A plaque is already part of the scene. The floating map
# label sits just behind it and renders through the lower entrance wing.
static func replaces_label(id:Vector2i,p:Vector2,words:String)->bool:
	return id==Vector2i(-3,4) and p.distance_squared_to(Vector2(-701.4,1044.5))<1. and words.begins_with("Школа")

static func greens(poses,source,solids):
	var u=ALONG.normalized()
	var n=Vector2(-u.y,u.x)
	for row in [[-2.35,12.6,11.,1],[.8,18.9,10.2,1],[23.5,10.4,13.,1],
			[25.,13.4,12.2,1],[31.,16.,11.1,2],[37.,17.,9.8,1],[44.,9.,10.4,0]]:
		var p=CORNER+u*row[0]+n*row[1]
		var xf=Transform3D(Basis(Vector3.UP,row[0]).scaled(Vector3.ONE*row[2]),source.point(p))
		poses[row[3]][0].append(xf)
		preload("res://world/street_solids.gd").put(solids,p,.34)

static func clearance(p:Vector2)->bool:
	# One generated tree stands in the staircase of 11. Keep mapped trees.
	return p.distance_squared_to(Vector2(-697,157))<.5

static func matches(pts:PackedVector2Array,poly)->bool:
	if pts.size()!=8 or poly[3].size()!=1 or poly[1]!=0. or poly[0]!=11.: return false
	if pts[0].distance_squared_to(CORNER)>54.*54.: return false
	# Reject a neighbouring shell even if the labels or tile order change.
	for anchor in [CORNER,CORNER+ALONG,Vector2(-877.6,379.4),Vector2(-910.8,362.3)]:
		var hit=false
		for p in pts:
			if p.distance_squared_to(anchor)<1.44:
				hit=true
				break
		if not hit: return false
	return true

static func build(batch,entry,pts,poly,key,source,edits)->bool:
	var custom=null
	for address in ADDRESSES:
		if address.identify(pts,poly):
			custom=address
			break
	var campus=General.identify(pts,poly) if custom==null else -1
	if custom==null and campus<0 and not matches(pts,poly): return false
	var m=new()
	m.b=batch
	m.region=source
	m.parent=entry.node
	if custom!=null:
		custom.build(m,entry,pts,poly,key,edits)
		return true
	if campus>=0:
		General.build(m,entry,pts,key,edits,campus)
		return true
	m.tint=Color(edits[key]) if edits.has(key) else PEARL
	m.yaw=-ALONG.angle()
	m.origin=source.point(CORNER)
	m.side=Vector3.RIGHT.rotated(Vector3.UP,m.yaw)
	m.out=Vector3.BACK.rotated(Vector3.UP,m.yaw)
	m.origin.y=m.ground(10.9,7.5)
	m.shell(pts,poly[5])
	m.street()
	m.porch()
	m.court()
	entry.walls.append([[pts],key,m.tint,poly[0]])
	return true

func at(x,y,z)->Vector3:
	return origin+side*x+Vector3.UP*y+out*z

func ground(x,z)->float:
	var p=at(x,0.,z)
	return region.altitude(Vector2(p.x,p.z))

func box(x,y,z,sx,sy,sz,color,lit=false):
	b.box(at(x,y,z),Vector3(sx,sy,sz),color,yaw,lit)

func strip(a:Vector3,d:Vector3,h:float,w:float,c:Color):
	b.box((a+d)*.5,Vector3(a.distance_to(d),h,w),c,atan2(a.z-d.z,d.x-a.x))

# UV2 8 uses repeated seams. Scale it to the roughly 60 cm square cladding
# modules rather than using the 3 m housing grid on a civic building.
func panel(a:Vector3,d:Vector3,h:float,c:Color,n:Vector3):
	var up=Vector3.UP*h
	b.kind=Vector2(8,0)
	b.tint=c
	b.quad(a,d,d+up,a+up,n,Vector2.ZERO,Vector2(round(a.distance_to(d)/.60)*3.25,round(h/.60)*3.05))

func patch(x,y,w,h,c):
	panel(at(x,y,.045),at(x+w,y,.045),h,c,out)

func shell(pts,ids):
	var cap=15.6
	var ring=[]
	for p in pts: ring.append(Vector3(p.x,origin.y,p.y))
	for i in pts.size():
		var a=ring[i-1]
		var d=ring[i]
		var center=(pts[i-1]+pts[i])*.5
		var delta:Vector2=pts[i]-pts[i-1]
		var n=Vector2(delta.y,-delta.x).normalized()
		if Geometry2D.is_point_in_polygon(center+n*.18,pts): n=-n
		var face=Vector3(n.x,0,n.y)
		var len_=delta.length()
		var low=minf(region.altitude(pts[i]),region.altitude(pts[i-1]))-origin.y-1.05
		strip(a+Vector3.UP*(low+.45)*.5,d+Vector3.UP*(low+.45)*.5,.45-low,.25,PLINTH)
		panel(a,d,cap,tint,face)
		strip(a+Vector3.UP*cap,d+Vector3.UP*cap,.14,.31,STEEL)
		if center.distance_squared_to(Vector2(-927.2,355.95))<1.: continue
		# The return wing and concert hall share the actual L-shaped boundary.
		# The rear, hidden from the street, uses a restrained inferred layout.
		var hall=center.x> -900. and center.y>369.
		var slots=maxi(1,roundi(len_/3.8))
		for j in slots:
			var p=a.lerp(d,(j+.5)/slots)
			if hall:
				if j%2: continue
				glass(p+Vector3.UP*7.2,face,1.48,5.35,2,false)
			else:
				for k in 3: glass(p+Vector3.UP*(3.65+3.6*k),face,2.05,1.95,2,false)
		if hall:
			strip(a+Vector3.UP*12.52,d+Vector3.UP*12.52,.36,.27,COBALT)
	# Geometry under the cap follows the existing triangulation, not a rectangle.
	b.tint=Color("747e86")
	b.kind=Vector2(17,3)
	for j in range(0,ids.size(),3):
		var y=Vector3.UP*(cap-.19)
		b.tri(ring[int(ids[j])]+y,ring[int(ids[j+1])]+y,ring[int(ids[j+2])]+y)
	for x in [5.,26.,38.]:
		box(x,15.84,-7.,3.5,.88,2.3,STEEL)
		box(x,16.34,-7.,3.76,.15,2.52,PLINTH)
		for k in 4: box(x,15.65+k*.14,-5.83,2.88,.066,.11,INK)

func glass(center:Vector3,n:Vector3,w:float,h:float,panes:int,trim:bool):
	var angle=atan2(n.x,n.z)
	var u=Vector3.RIGHT.rotated(Vector3.UP,angle)
	var y=Vector3.UP*h*.5
	var a=center-u*w*.5+n*.135
	var d=center+u*w*.5+n*.135
	b.box(center+n*.065,Vector3(w+.28,h+.29,.133),INK,angle)
	b.kind=Vector2(16,5)
	b.tint=INK
	b.quad(a-y,d-y,d+y,a+y,n,Vector2.ZERO,Vector2(panes,1))
	if trim:
		for k in panes+1:
			b.box(a.lerp(d,k/float(panes))+n*.047,Vector3(.079,h+.07,.09),FRAME,angle)
		for sign_ in [-1,1]:
			b.box(center+n*.19+sign_*y,Vector3(w+.22,.10,.20),FRAME,angle)
		b.box(center+n*.17+y*.56,Vector3(w,.061,.11),FRAME,angle)
		b.box(center+n*.23-y-Vector3.UP*.085,Vector3(w+.4,.098,.43),STEEL,angle)

func street():
	# Interlocking coloured angles sit behind the reveals, not on the glass.
	for j in [0,3,6,9]:
		var x=1.8+3.6*j
		for k in 2:
			var y=6.6+k*3.6
			var tone=YELLOW if j!=6 or k==0 else CYAN
			patch(x,y+1.8,3.6,1.2,tone)
			patch(x+2.4,y,1.2,1.8,tone)
			patch(x+3.6,y-.6,1.8,.6,tone)
		patch(x+7.2,11.4,1.8,1.2,CYAN if j!=3 else COBALT)
		patch(x+7.2,9.6,1.8,.60,CYAN)
	patch(1.8,4.8,1.8,1.2,COBALT)
	for j in [4,8,11]:
		patch(1.8+3.6*j,4.8,3.6,1.2,YELLOW)
		patch(4.2+3.6*j,3.,1.2,1.8,YELLOW)
	for j in 13:
		var x=2.87+3.6*j
		for k in 3:
			if k==0 and j in [1,2,3]: continue
			glass(at(x,3.83+3.6*k,0),out,2.02,1.95,3,true)
	# Narrow horizontal attic strip with smaller vertical mullions.
	glass(at(24.3,13.63,0),out,45.56,.64,29,false)
	for i in 30: box(1.52+i*45.56/29.,13.63,.19,.11,.70,.15,STEEL)
	box(24.3,14.,.18,45.95,.112,.26,FRAME)
	box(24.3,13.25,.18,45.95,.10,.28,STEEL)
	box(.82,5.72,.17,1.55,.45,.10,PORTAL)
	District.sign_text(parent,at(.82,5.72,.25),yaw,"7 к.1",.25,FRAME,47)

func porch():
	const X=10.7
	# Terraced granite stairs, blue doors, deep coffered canopy. The photograph
	# shows an overhang almost two window bays either side of the entrance.
	box(X,.66,1.96,9.26,1.88,4.12,PLINTH)
	for k in 10:
		var y=1.59-k*.157
		var z=4.13+k*.327
		box(X,y*.5-.045,z,9.32,y+.09,.354,PLINTH)
		box(X,y+.012,z+.13,9.35,.047,.095,STEEL)
		if k in [0,5,9]:
			for x in [X-4.47,X,X+4.47]: box(x,y+.5,z,.066,1.,.066,STEEL)
	for x in [X-4.47,X,X+4.47]:
		Models.limb(b,at(x,2.59,4.13),at(x,1.177,7.073),.046,.046,STEEL)
		Models.limb(b,at(x,2.15,4.13),at(x,.737,7.073),.027,.027,STEEL)
	box(X,3.16,.29,8.83,3.29,.65,INK)
	for j in 6:
		var x=X-3.37+j*1.35
		box(x,3.08,.681,1.32,2.88,.16,PORTAL)
		glass(at(x,3.54,.738),out,1.14,1.51,1,false)
		box(x+.43,2.71,.955,.055,.67,.08,FRAME)
		if j in [1,4]: box(x,3.14,.95,.21,.21,.067,YELLOW)
	for s in [-1,1]:
		box(X+s*4.03,3.23,3.45,.7,3.5,.7,PLINTH)
		box(X+s*3.61,3.23,3.46,.19,3.49,.72,STEEL)
	box(X,5.99,2.33,11.55,2.14,4.7,PORTAL)
	panel(at(X-5.78,4.85,4.70),at(X+5.78,4.85,4.70),2.31,PORTAL,out)
	box(X,7.18,2.40,11.72,.11,4.87,STEEL)
	for j in range(-5,6): box(X+j,4.86,2.45,.045,.09,4.5,STEEL)
	for j in range(-2,3): box(X+j*1.87,4.83,2.15,.38,.07,.26,Color("fff6cd"),true)
	box(X,6.04,4.74,9.58,.51,.08,INK)
	District.sign_text(parent,at(X,6.045,4.824),yaw,"МОСКОВСКАЯ ШКОЛА ИСКУССТВ",.365,LIME,104)
	box(X-4.03,3.24,3.84,.74,1.03,.09,PORTAL)
	District.sign_text(parent,at(X-4.03,3.24,3.90),yaw,"ДМШ\nимени А. Т.\nГречанинова",.081,FRAME,25)

func court():
	# Red paving falls with the local terrain; clear aperture at the two leaves.
	for z in range(5,26,2):
		for x in range(0,22,2):
			var v=[]
			for delta in [Vector2(0,0),Vector2(2,0),Vector2(2,2),Vector2(0,2)]:
				var a=at(x+delta.x,0,z+delta.y)
				v.append(region.point(Vector2(a.x,a.z),.055))
			b.kind=Vector2(10,0)
			b.tint=Color("ae8174")
			b.quad(v[0],v[1],v[2],v[3],Vector3.UP)
	for x in [3.,18.,21.]:
		var y=ground(x,6.5)-origin.y
		box(x,y+.28,6.5,2.44,.62,.90,STEEL)
		for j in 7:
			box(x-.99+j*.32,y+.66,6.5,.4,.27,.78,Color("538148"))
			box(x-.99+j*.32,y+.83,6.46,.24,.13,.27,YELLOW if j%2 else Color("ad4034"))
	for x in [3.3,18.6]:
		var y=ground(x,18.)-origin.y
		for s in [-1,1]: box(x+.87*s,y+.44,18.,.09,.94,.12,IRON)
		for j in 4:
			box(x,y+.45,18.+j*.108,2.2,.063,.098,IRON)
			box(x,y+.54+j*.123,17.97,2.2,.109,.08,IRON)
	for i in range(-3,12):
		if i==0: continue
		var x=9.25+i*3.
		var z=24.68
		var y=ground(x+1.5,z)-origin.y
		box(x,y+1.01,z,.091,2.16,.091,IRON)
		for h in [.13,1.96]: box(x+1.5,y+h,z,3.05,.059,.063,IRON)
		for k in range(1,12):
			box(x+k*.25,y+1.05,z,.034,1.86,.038,IRON)
		if i in [-2,2,5,8]:
			# A paired note on the rail, built from stems, heads and a beam.
			for q in [x+1.,x+1.77]:
				box(q,y+1.16,z+.058,.079,.79,.079,IRON)
				box(q-.13,y+.79,z+.058,.3,.185,.086,IRON)
			box(x+1.395,y+1.52,z+.058,.84,.12,.078,IRON)
	var plate_y=ground(8.,24.68)-origin.y+1.34
	box(8.,plate_y,24.77,1.63,.77,.10,PORTAL)
	District.sign_text(parent,at(8.,plate_y,24.84),yaw,"ДМШ имени\nА. Т. Гречанинова",.132,FRAME,30)
