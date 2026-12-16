extends RefCounted
## Post office 127566 is part of a long residential podium, not a separate building.
const F=preload("res://world/street_frame.gd")
const CELL=Vector2i(-6,-1)
const KEY="-1362.4,-252.5"
const EDGE=30
const P=Vector2(-1497.1,-166.1)
const Q=Vector2(-1450.9,-189.8)
const CENTER=Vector2(-1476.6796,-176.5754)
const BRICK=Color("b99377")
const PLINTH=Color("805a5f")
const STONE=Color("848680")
const METAL=Color("b1b7b3")
const WHITE=Color("d7ddd8")
const BLUE=Color("30456b")
const GLASS=Color("536b73")

static func matches(poly:Array)->bool:
	return poly[0]==5. and poly[1]==0. and poly[3].size()==1 and poly[3][0]==33 and poly[4].size()==66 and Vector2(poly[4][0],poly[4][1]).distance_to(Vector2(-1362.4,-252.5))<.03 and Vector2(poly[4][58],poly[4][59]).distance_to(P)<.03 and Vector2(poly[4][60],poly[4][61]).distance_to(Q)<.03

static func frame(b,base:float,letters):
	var d:=(Q-P).normalized()
	return F.new(b,Vector3(CENTER.x,base,CENTER.y),atan2(-d.y,d.x),letters)

static func facade(b,p:Vector2,q:Vector2,bottom:float,base:float,h:float,tint:Color,region,distant:bool,letters,custom:bool):
	var f=frame(b,base,null if distant else letters)
	var center_frac:=.442
	var width:=p.distance_to(q)
	var a:=-width*center_frac
	var d:=width*(1.-center_frac)
	var raw:float=bottom-base
	var wall:=tint if custom else BRICK
	# Only the exact postal shopfront is customized; ordinary frontage beyond it
	# retains its normal material and 5 m outline.
	b.kind=Vector2(2,5)
	b.tint=tint
	for section in [Vector2(a,-4.36),Vector2(4.36,d)]:
		b.quad(f.at(section.y,raw,0.),f.at(section.x,raw,0.),f.at(section.x,h,0.),f.at(section.y,h,0.),f.normal,Vector2.ZERO,Vector2(section.y-section.x,h-raw))
	f.panel(0.,(h+raw)*.5,0.,8.72,h-raw,wall,4 if distant else 8,0.,Vector2(8.72,h-raw))
	var start:=terrain(f,region,-8.12,1.03)+.035
	var foot:=terrain(f,region,0.,3.27)
	var landing:=maxf(terrain(f,region,0.,1.0)+.63,maxf(foot+.54,start+.49))
	f.panel(0.,(landing+raw)*.5,.014,8.72,landing-raw,PLINTH)
	for x in [-2.42,2.43]:
		f.panel(x,landing+1.42,.027,1.46,2.05,METAL)
		f.panel(x,landing+1.44,.044,1.32,1.93,GLASS,4 if distant else 6)
		if not distant: f.panel(x,landing+1.96,.056,1.44,.05,METAL)
	f.panel(0.,landing+1.30,.028,2.99,2.56,WHITE)
	f.panel(0.,landing+1.60,.047,2.80,1.77,GLASS.darkened(.18),4 if distant else 6)
	for x in [-1.34,-.04,1.36]:
		f.panel(x,landing+1.33,.061,.062,2.43,WHITE)
	f.panel(0.,landing+1.94,.065,2.87,.074,WHITE)
	f.panel(0.,landing+.24,.065,2.88,.061,BLUE)
	var canopy:=landing+2.84
	f.box(0.,canopy,.66,6.13,.127,1.29,METAL)
	f.panel(0.,canopy+.34,.045,5.57,.45,BLUE)
	if not distant:
		f.word(-.64,canopy+.34,.056,"ПОЧТА РОССИИ",.263,3.30,WHITE)
		f.word(1.87,canopy+.34,.056,"127566",.192,1.38,WHITE)
		f.box(3.12,landing+1.21,.169,.31,.48,.29,BLUE)
		f.panel(3.12,landing+1.29,.322,.22,.029,WHITE)
		for x in [-2.16,-.67,.82,2.22]:
			f.tube(Vector3(x,canopy-.33,.086),Vector3(x,canopy-.06,.92),.021,METAL)
		f.box(-3.30,landing+1.99,.17,.55,.44,.31,WHITE.darkened(.15))
	f.box(0.,landing-.12,1.08,3.72,.24,2.12,STONE)
	f.b.kind=Vector2(4.,0.)
	f.b.tint=Color("b5a77a")
	f.b.quad(f.at(-1.02,landing+.012,1.29),f.at(1.02,landing+.012,1.29),f.at(1.02,landing+.012,1.66),f.at(-1.02,landing+.012,1.66),Vector3.UP)
	for i in 4:
		var y:=lerpf(landing,foot,(i+1.)/5.)
		f.box(.16,y-.13,2.29+i*.275,3.29,.26,.281,STONE.darkened(.08))
	deck(f,start,landing)
	if not distant:
		for z in [.39,1.67]:
			for j in 6:
				var t:=float(j)/5.
				f.box(lerpf(-8.12,-1.84,t),lerpf(start,landing,t)+.43,z,.044,.86,.046,METAL)
			for h_ in [.49,.87]:
				var rail_h:=float(h_)
				f.tube(Vector3(-8.12,start+rail_h,z),Vector3(-1.84,landing+rail_h,z),.024,METAL)

static func terrain(f,region,x:float,z:float)->float:
	var point:Vector3=f.at(x,0.,z)
	return region.altitude(Vector2(point.x,point.z))-f.origin.y

static func deck(f,start:float,landing:float):
	f.b.kind=Vector2(4.,0.)
	f.b.tint=Color("657683")
	f.b.quad(f.at(-8.12,start,.39),f.at(-1.84,landing,.39),f.at(-1.84,landing,1.67),f.at(-8.12,start,1.67),Vector3.UP)
	f.b.tint=METAL
	f.b.quad(f.at(-1.84,landing-.12,1.67),f.at(-8.12,start-.12,1.67),f.at(-8.12,start,1.67),f.at(-1.84,landing,1.67),f.normal)
