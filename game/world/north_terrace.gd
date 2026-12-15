extends RefCounted
## Landscape near the west entrance of the Northern Boulevard promenade.
## Original geometry based on the autumn 2025 municipal photographs.
const Models=preload("res://art/models.gd")
const StreetSolids=preload("res://world/street_solids.gd")
const CENTER=Vector2(-890.5,522.)
const ANGLE=.466
const CONCRETE=Color("c9c9bc")
const EDGE=Color("e0dacb")
const WOOD=Color("a98455")
const DARK=Color("3f4949")
const LEAF=Color("697340")
const TREES=[
	Vector3(-15.,-8.,8.8),Vector3(-10.,-9.,7.3),Vector3(-4.,-7.4,7.9),
	Vector3(4.,-6.9,6.7),Vector3(9.,-4.8,7.6),Vector3(14.5,.5,7.8),
	Vector3(11.,10.7,6.4),Vector3(3.3,11.2,7.3),Vector3(-5.8,10.8,7.1),
]
const BEDS=[Vector2(-10.2,-4.9),Vector2(6.6,-4.3),Vector2(12.2,10.1),Vector2(-3.9,9.9)]

static func q(x:float,z:float)->Vector2:
	return CENTER+Vector2(x,z).rotated(ANGLE)

static func greens(id,rows):
	for tree in TREES:
		var p=q(tree.x,tree.y)
		if Vector2i((p/256.).floor())==id: rows.append([p.x,p.y,tree.z])
	for n in BEDS.size():
		for i in 4:
			var p=q(BEDS[n].x-2.4+i*1.45,BEDS[n].y+.35*sin(i*2.))
			if Vector2i((p/256.).floor())==id: rows.append([p.x,p.y,.86+float((n+i)%3)*.19])

static func clears(p:Vector2)->bool:
	var v=(p-CENTER).rotated(-ANGLE)
	return absf(v.x)<16.8 and absf(v.y)<6.3

static func v(region,p:Vector2,y:float)->Vector3:
	return region.point(p,y)

static func ring_point(phase:float,extent:Vector2)->Vector2:
	return Vector2(cos(phase)*extent.x,sin(phase)*extent.y)

static func bed(b,region,bins,center:Vector2,extent:Vector2,rise:float,seed_:int):
	for i in 20:
		var a=TAU*i/20.
		var z=TAU*(i+1)/20.
		var u=ring_point(a,extent)
		var w=ring_point(z,extent)
		var pa=q(center.x+u.x,center.y+u.y)
		var pb=q(center.x+w.x,center.y+w.y)
		var ui=u*.91+Vector2(0.,.024)
		var wi=w*.91+Vector2(0.,.024)
		var pc=q(center.x+ui.x,center.y+ui.y)
		var pd=q(center.x+wi.x,center.y+wi.y)
		var top_a=.27+(.5+.5*cos(a))*rise
		var top_b=.27+(.5+.5*cos(z))*rise
		var normal=Vector3(u.x,0,u.y).rotated(Vector3.UP,-ANGLE).normalized()
		b.kind=Vector2(3,0)
		b.tint=CONCRETE
		b.quad(v(region,pa,-.025),v(region,pa,top_a),v(region,pb,top_b),v(region,pb,-.025),normal)
		b.tint=EDGE
		b.quad(v(region,pa,top_a),v(region,pc,top_a-.022),v(region,pd,top_b-.022),v(region,pb,top_b),Vector3.UP)
		b.kind=Vector2(1,0)
		b.tint=LEAF
		b.tri(v(region,q(center.x,center.y),.23+rise*.5),v(region,pc,top_a-.065),v(region,pd,top_b-.065))
	for i in range(-2,3):
		StreetSolids.put(bins,q(center.x+i*extent.x*.34,center.y),extent.y*.63)
	# Small individually coloured perennial tufts, not a copied photograph.
	for i in 38:
		var angle=2.39996*i
		var r=sqrt((i+.5)/38.)*.82
		var p=ring_point(angle,extent)*r
		var wp=q(center.x+p.x,center.y+p.y)
		var y=.245+rise*(.5+p.x/extent.x*.46)
		var col=[Color("c6ad52"),Color("9f7895"),Color("c8c796"),Color("8c9556")][(i+seed_)%4]
		b.box(v(region,wp,y+.12),Vector3(.095,.21,.095),Color("5f714d"),angle)
		b.box(v(region,wp,y+.217),Vector3(.14,.063,.13),col,angle)

static func seat(b,region,bins,center:Vector2,r:float):
	# The wooden slats sit on a continuous concrete plinth in open arcs.
	for i in 15:
		var t=-1.15+float(i)*.234
		var p=Vector2(cos(t),sin(t))
		var c=center+p*r
		var wp=q(c.x,c.y)
		b.box(v(region,wp,.212),Vector3(.49,.38,.62),CONCRETE,-ANGLE-t)
		b.box(v(region,wp,.421),Vector3(.615,.062,.18),WOOD,-ANGLE-t)
		b.box(v(region,wp,.421)+Vector3(.208,0,0).rotated(Vector3.UP,-ANGLE-t),Vector3(.12,.06,.185),WOOD.lightened(.09),-ANGLE-t)
		if i%3==1: b.seat_line(v(region,wp,.452),-ANGLE-t-PI*.5)
		if i%2==0: StreetSolids.put(bins,wp,.34)

static func lamp(b,region,bins,local:Vector2):
	var p=q(local.x,local.y)
	var base=v(region,p,.022)
	Models.limb(b,base,base+Vector3.UP*3.47,.077,.054,DARK)
	var head=base+Vector3.UP*3.41
	for i in [-1.,1.]:
		var top=head+Vector3(i*.52,.37,0).rotated(Vector3.UP,-ANGLE)
		Models.limb(b,head,top,.045,.033,DARK)
		b.box(top,Vector3(.28,.075,.14),Color("e4dfc9"),-ANGLE,true)
	StreetSolids.put(bins,p,.29)

static func populate(district,b,bins):
	var r=district.region
	district.paving(b,CENTER,-ANGLE,Vector2(35.4,8.),Color("bfb9ae"),.102,10)
	# Low concrete seating and planted slopes frame the open, walkable centre.
	for i in BEDS.size():
		bed(b,r,bins,BEDS[i],Vector2(3.6 if i<2 else 2.65,1.35),.61 if i%2==0 else .36,i)
	for p in [Vector2(-10.9,-.2),Vector2(-.9,-3.2),Vector2(8.6,.3)]:
		seat(b,r,bins,p,1.36)
	for p in [Vector2(-15.6,-2.),Vector2(-6.7,-3.7),Vector2(4.2,-1.7),Vector2(14.6,-2.8)]:
		lamp(b,r,bins,p)
	# Timber tiers on the low open stage side. They are seating, not stairs.
	for i in 3:
		var local=Vector2(-2.5+i*.12,-7.25-i*.74)
		var wp=q(local.x,local.y)
		var ht=.28+.24*i
		b.seat_line(v(r,wp,ht+.058),PI-ANGLE,8,.72)
		b.box(v(r,wp,ht*.5),Vector3(6.,ht,.69),CONCRETE,-ANGLE)
		for slat in 3:
			var pp=q(local.x,local.y+(slat-1)*.188)
			b.box(v(r,pp,ht+.028),Vector3(5.94,.06,.174),WOOD,-ANGLE)
		for j in range(-3,4): StreetSolids.put(bins,q(local.x+j*.85,local.y),.44)
