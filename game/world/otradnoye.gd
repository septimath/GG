extends RefCounted
# Otradnoye between Sannikova and Khachaturyana. Not the Otrada river walk.
# Coordinates are metres in the game's OSM frame. See docs/otradnoye-park.md.
const Corner=preload("res://world/park_corner.gd")
const Sport=preload("res://world/park_sport.gd")
const Playground=preload("res://world/park_play.gd")
const Batch=preload("res://world/batch.gd")
const Models=preload("res://art/models.gd")
const PLAZA=Vector2(-1342,1152.45)
const YAW=-.522
const WALK=Vector2(.4986,-.8667)
const RIGHT=Vector2(.8667,.4986)
const BANDSTAND=PLAZA+WALK*358+RIGHT
const PALE=Color("eee7d7")
const SILVER=Color("b9b9b7")
const IRON=Color("33383c")
const SAND=Color("d8c7ae")
const STONE=Color("aaa8a3")
const GOLD=Color("d69e47")
const TEAL=Color("087c78")
const ROSE=Color("c98173")

var d
var b
var groups
var entry

func _init(district,batch,instances,cell):
	d=district
	b=batch
	groups=instances
	entry=cell

static func replaces_fixture(key,point):
	return key=="table_tennis" and point.distance_squared_to(Sport.TABLE)<9.

func populate(id):
	if id.x==-5: Sport.new().populate(self,id)
	if not await d.spending.checkpoint(): return
	if id.y==3: Playground.new().populate(self,id)
	if not await d.spending.checkpoint(): return
	if d.owns(id,PLAZA): memorial()
	if not await d.spending.checkpoint(): return
	if d.owns(id,BANDSTAND): bandstand()
	if not await d.spending.checkpoint(): return
	if d.owns(id,d.STAGE): festival()
	if not await d.spending.checkpoint(): return
	avenue(id)
	if not await d.spending.checkpoint(): return
	if id==Corner.CELL: Corner.new(self).populate()

static func clear(q,stage):
	if Corner.clear(q) or Sport.clear(q) or Playground.clear(q): return true
	var left=(q-PLAZA).rotated(YAW)
	if left.length_squared()<19.*19.: return true
	if absf(left.x-1)<9.1 and left.y<0 and left.y> -366: return true
	if (q-BANDSTAND+WALK*12).length_squared()<19.*19.: return true
	var dance=(q-stage).rotated(-.515)
	return absf(dance.x)<17 and absf(dance.y-13)<17

# Infill behind the plaza, set back from the radiating OSM footpaths.
static func grove(district,id,rows):
	if id==Corner.CELL: Corner.grove(rows)
	if id.y==3:
		Playground.grove(district,id,rows)
		Sport.grove(district,id,rows)
		return
	for row in [[-32,17,15],[-26,17,12],[-21,12,13],[-21,22,16],[-16,17,11],[-15,23,14],[-17,42,16],[-28,36,14],[15,22,12],[19,12,13],[21,27,16],[25,17,14],[29,9,12],[32,20,16],[34,28,12],[39,15,17]]:
		var q=PLAZA+RIGHT*row[0]+WALK*row[1]
		if district.owns(id,q):
			rows.append([q.x,q.y,row[2]])
			rows.append([q.x+.82,q.y-1.2,2.67])

func pt(q,h=0.):
	return d.region.point(q,h)

func instance(key,q,yaw=0.,height=0.):
	d.add(groups,key,pt(q,height),yaw)

func strip(center,angle,width,depth,col,height=.11):
	d.paving(b,center,angle,Vector2(width,depth),col,height)

# Concentric paving follows the same DEM as the walking surface.
func ring(center,inner,outer,color,h,kind=10):
	b.tint=color
	b.kind=Vector2(kind,0)
	for i in 64:
		var a=Vector2.RIGHT.rotated(TAU*i/64)
		var c=Vector2.RIGHT.rotated(TAU*(i+1)/64)
		b.quad(pt(center+a*inner,h),pt(center+a*outer,h),pt(center+c*outer,h),pt(center+c*inner,h),Vector3.UP)

func blocker(points,key,col,height):
	entry.walls.append([[PackedVector2Array(points)],key,col,height])

func memorial():
	ring(PLAZA,0.,3.68,Color.WHITE,.174,0)
	ring(PLAZA,3.68,3.79,Color("c1b9ac"),.168,4)
	ring(PLAZA,3.79,4.18,PALE,.148)
	for radii in [[4.18,6.6],[6.6,9.4],[9.4,12.8],[12.8,15.2],[15.2,17.9]]:
		ring(PLAZA,radii[0],radii[1],STONE if radii[0]<12 else SAND,.134)
	ring(PLAZA,17.9,18.17,PALE,.134)
	var base=pt(PLAZA,.17)
	var edge=[]
	for i in 24: edge.append(PLAZA+Vector2.RIGHT.rotated(i*TAU/24)*1.03)
	blocker(edge,"otradnoye-cranes",SILVER,5.15)
	Models.limb(b,base-Vector3.UP*.06,base+Vector3.UP*.19,1.08,.89,SILVER)
	# Two metal straps cross in elevation but pass in front of one another.
	twist(base,1.,3.65)
	twist(base,-1.,3.16)
	for row in [[-.27,3.55,.44,-.60,-.46],[.42,3.89,.13,1.17,.51],[-.38,4.08,-.36,-1.88,-.26],[.26,4.39,-.11,2.75,1.01]]:
		var center=d.at(base,YAW,row[0],row[1],row[2])
		var mount=d.at(base,YAW,-.61,3.69,-.24) if row[1]>4. else d.at(base,YAW,.62,3.22,.24)
		Models.limb(b,mount,center,.032,.024,SILVER)
		crane(center,YAW+row[3],row[4])
	# A small circle of planted flowers and recessed luminaires, not point lights.
	for i in 18:
		var a=i*TAU/18
		var tip=base+Vector3(sin(a)*1.04,.17+.055*sin(9.9*a),cos(a)*1.04)
		var foot=base+Vector3(sin(a+.28)*1.29,.015,cos(a+.28)*1.29)
		b.kind=Vector2(4,0)
		b.tint=Color("466939")
		b.tri(foot,tip,tip+Vector3(.052,0,.035))
		b.box(tip,Vector3(.11,.085,.094),Color("c12836") if i%3 else PALE,a)
	for i in 4:
		var a=PI*.25+i*PI*.5
		var f=pt(PLAZA+Vector2(sin(a),cos(a))*3.18,.22)
		b.box(f,Vector3(.31,.15,.21),IRON,a)
		b.box(f+Vector3.UP*.081,Vector3(.26,.018,.16),PALE,a,true)
	for i in [1,3,5,7,9,11,13,15]:
		var a=i*TAU/16
		var q=PLAZA+Vector2(sin(a),cos(a))*17.5
		instance("bench",q,a+PI,.13)
		instance("light",q+Vector2(cos(a),-sin(a))*1.7,a,.13)

func twist(base,side,height):
	var prev=[]
	for i in 23:
		var t=i/22.
		var x=side*(.31*(1.-t)+.72*sin(t*PI*1.39))-.18*sin(t*TAU)
		var z=side*.24*cos(PI*t)
		var radius=.28-.077*t+.085*sin(t*TAU)
		var section=[]
		for corner in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
			var off=(corner*Vector2(radius,.145)).rotated(side*t*1.55)
			section.append(d.at(base,YAW,x+off.x,.115+t*height,z+off.y))
		if i:
			b.kind=Vector2(4,0)
			for j in 4:
				var k=(j+1)%4
				b.tint=SILVER if j%2==0 else Color("83888b")
				b.quad(prev[j],prev[k],section[k],section[j],(section[j]-prev[j]).cross(prev[k]-prev[j]).normalized())
		prev=section
	b.quad(prev[0],prev[1],prev[2],prev[3],Vector3.UP)

# The four poses share a tapered profile, not a billboard. Each wing has a
# bent elbow, a lighter leading edge and five separately silhouetted primaries.
func crane(center,angle,bank):
	var basis=Basis(Vector3.UP,angle)*Basis(Vector3.RIGHT,-.225)*Basis(Vector3.BACK,bank)
	var front=basis.z
	var up=basis.y
	var col=Color("41474a")
	var highlight=Color("727679")
	var body=center+front*.12
	Models.limb(b,center-front*.46,body,.044,.121,col)
	Models.limb(b,body,center+front*.34,.121,.039,highlight)
	Models.limb(b,center+front*.32,center+front*.91+up*.052,.046,.029,col)
	Models.limb(b,center+front*.87+up*.049,center+front*1.02+up*.065,.035,.057,highlight)
	Models.limb(b,center+front*1.02+up*.065,center+front*1.30+up*.06,.054,.004,col)
	for side in [-1,1]:
		var ray=basis.x*side
		Models.limb(b,center-front*.31,center-front*.86+ray*.058,.019,.012,col)
		b.kind=Vector2(4,0)
		var prev=[]
		for profile in [[.02,.03,.2,-.32],[.42,.16,.26,-.24],[.74,.36,.19,-.18],[1.01,.41,.12,-.21]]:
			var p=center+ray*profile[0]+up*profile[1]
			var row=[p+front*profile[2],p+up*.038,p+front*profile[3]]
			if prev:
				for j in 2:
					b.tint=highlight if j==0 else col
					var normal=(row[j]-prev[j]).cross(prev[j+1]-prev[j]).normalized()
					b.quad(prev[j],prev[j+1],row[j+1],row[j],normal)
			prev=row
		b.tint=Color("373f43")
		for j in 5:
			var root=prev[0].lerp(prev[2],j*.2)
			var end=root+ray*(.32-.016*(j-2)*(j-2))+up*.115+front*(.035-.05*j)
			b.tri(root,prev[0].lerp(prev[2],(j+1)*.2),end)


# A modular planting strip. One shared mesh for all beds in the district,
# culled at the same range as the other park furnishings.
func planting_mesh():
	var patch=Batch.new()
	var rng=RandomNumberGenerator.new()
	rng.seed=87121
	for i in 23:
		var p=Vector3(rng.randf_range(-1.46,1.46),0.,rng.randf_range(-.87,.87))
		var top=p+Vector3.UP*rng.randf_range(.16,.49)
		patch.kind=Vector2(4,0)
		for j in 4:
			var arm=Vector3.RIGHT.rotated(Vector3.UP,PI*.5*j+i)
			patch.tint=Color("48682e").lightened(rng.randf()*.17)
			patch.tri(p-arm*.117,p+arm*.117,top+arm.cross(Vector3.UP)*.17)
		patch.tint=[Color("96509e"),Color("efe2ce"),Color("b74564")][i%3]
		var a=Vector3(.077,0,.034)
		var c=Vector3(0,.098,0)
		patch.quad(top-a,top+c,top+a,top-c,Vector3.UP)
	return patch.mesh(d.mat)

func avenue(id):
	if not d.props.has("otradnoye_flowers"): d.props["otradnoye_flowers"]=planting_mesh()
	# The OSM paths start ~10.6 m apart and converge slightly north of the
	# crossing. A continuous strip used to cover the lawn between them.
	for i in 19:
		var depth=16.4
		var dist=14.+(i+.5)*depth
		var mid=PLAZA+RIGHT+WALK*dist
		if not d.owns(id,mid): continue
		for side in [-1,1]:
			var face=YAW-PI*.5*side
			var line=mid+RIGHT*side*(5.34-.002*dist)
			strip(line,YAW,4.5,depth+.01,SAND)
			for edge in [-1,1]: strip(line+RIGHT*edge*2.32,YAW,.146,depth,STONE)
			var curb=line+RIGHT*side*2.96
			instance("light",curb,face)
			if i%2==0:
				instance("bench",curb+WALK*2.58,face)
				instance("bin",curb+WALK*4.19,face)
			if i%4==0: information(curb-WALK*3.6,face,i/4+int(side>0)*5)
	for link in [[33.,4.],[81.,4.],[137.7,15.7],[189.,4.],[250.,4.],[313.,4.]]:
		var q=PLAZA+RIGHT+WALK*link[0]
		if d.owns(id,q): strip(q,YAW,15.,link[1],SAND,.122)
	# Separate beds leave pedestrian cross-links open.
	for span in [[21,29],[39,74],[89,125],[151,184],[195,245],[256,307]]:
		var q=PLAZA+RIGHT+WALK*((span[0]+span[1])*.5)
		if not d.owns(id,q): continue
		d.paving(b,q,YAW,Vector2(3.3,span[1]-span[0]),Color("4d5533"),.043,4)
		for j in range(span[0]+1,span[1],2):
			instance("otradnoye_flowers",PLAZA+RIGHT+WALK*j,YAW+PI*int(j%4>1),.053)

func information(q,face,index):
	var streets=["САННИКОВА","ДЕКАБРИСТОВ","ХАЧАТУРЯНА","ПЕСТЕЛЯ","ОТРАДНАЯ","СЕВЕРНЫЙ Б-Р","КАРГОПОЛЬСКАЯ","БЕСТУЖЕВЫХ","ЮРЛОВСКИЙ ПР.","ОЛОНЕЦКАЯ"]
	var p=pt(q)
	for s in [-1,1]:
		b.box(d.at(p,face,s*.64,1.18,0),Vector3(.046,2.42,.046),IRON,face)
	b.box(d.at(p,face,0,1.54,0),Vector3(1.33,1.35,.067),IRON,face)
	b.box(d.at(p,face,0,1.54,.039),Vector3(1.21,1.22,.024),PALE,face)
	b.box(d.at(p,face,0,1.82,.061),Vector3(1.15,.27,.022),TEAL,face)
	for j in 5:
		b.box(d.at(p,face,-.08,1.47-.074*j,.057),Vector3(.86-.09*(j%3),.016,.014),IRON,face)
	d.sign_text(entry.node,d.at(p,face,0,1.82,.079),face,streets[index],.077,PALE,25)

func dome(p,r):
	b.kind=Vector2(4,0)
	for i in 20:
		var a=Vector3.BACK.rotated(Vector3.UP,TAU*i/20)
		var c=Vector3.BACK.rotated(Vector3.UP,TAU*(i+1)/20)
		b.tint=PALE if i%2 else Color("e1dace")
		var profile=[[1.,0.],[.98,.27],[.86,.53],[.67,.74],[.43,.88],[.08,1.]]
		for j in range(1,profile.size()):
			var x=profile[j-1]
			var y=profile[j]
			var lo=p+Vector3.UP*x[1]*r
			var hi=p+Vector3.UP*y[1]*r
			b.quad(lo+a*x[0]*r,lo+c*x[0]*r,hi+c*y[0]*r,hi+a*y[0]*r,((a+c).normalized()+Vector3.UP*j*.35).normalized())
	Models.limb(b,p+Vector3.UP*r*.96,p+Vector3.UP*r*1.32,.14*r,.017*r,GOLD)

func arch(p,angle,w,h):
	var profile=[Vector2(0,1),Vector2(.13,.76),Vector2(.28,.61),Vector2(.57,.47),Vector2(.74,.37),Vector2(.89,.22),Vector2(1,0)]
	var normal=Vector3.BACK.rotated(Vector3.UP,angle)
	for side in [-1,1]:
		var last=[]
		for j in profile.size():
			var x=w*side*profile[j].x
			var y=h*profile[j].y
			var row=[d.at(p,angle,x,y-.31,.12),d.at(p,angle,x,y-.071,.12),d.at(p,angle,x,y,.12),d.at(p,angle,x,h+.19,.12)]
			if last:
				for k in 3:
					b.tint=[TEAL,GOLD,ROSE][k]
					b.kind=Vector2(4,0)
					b.quad(last[k],row[k],row[k+1],last[k+1],normal)
				b.tint=TEAL
				b.quad(last[0],row[0],row[0]-normal*.87,last[0]-normal*.87,Vector3.DOWN)
			last=row

func festival():
	# The eastern OSM shell is independent of the historic white bandstand.
	var origin=d.STAGE
	var p=pt(origin)
	var angle=-.515
	var floor_col=Color("b27051")
	var backdrop=Color("495259")
	b.box(d.at(p,angle,0,3.08,.42),Vector3(19.84,6.24,1.06),ROSE,angle)
	b.box(d.at(p,angle,0,3.,1.01),Vector3(13.,5.2,.19),backdrop,angle)
	for i in 6:
		b.box(d.at(p,angle,0,.05+i*.084,5.22-i*.325),Vector3(11.6,.147+i*.166,.42),Color("b68265"),angle)
	b.box(d.at(p,angle,0,.47,2.02),Vector3(18.9,1.0,3.29),floor_col,angle)
	for j in 4:
		b.box(d.at(p,angle,0,1.+j*.135,1.18),Vector3(12.1,.032,.14),GOLD,angle)
	arch(d.at(p,angle,0,4.32,3.42),angle,6.08,2.41)
	for x in [-8.05,8.05]:
		b.box(d.at(p,angle,x,2.81,2.17),Vector3(3.93,5.52,3.15),ROSE,angle)
		b.box(d.at(p,angle,x,2.85,3.78),Vector3(2.45,3.87,.1),backdrop,angle)
		arch(d.at(p,angle,x,4.17,3.96),angle,1.23,1.01)
		for y in [.61,4.17,5.61]:
			b.box(d.at(p,angle,x,y,2.55),Vector3(4.16,.26,3.78),TEAL,angle)
			b.box(d.at(p,angle,x,y+.152,2.55),Vector3(4.26,.079,3.88),GOLD,angle)
		dome(d.at(p,angle,x,5.83,2.41),1.8)
		for side in [-1,1]:
			var col=d.at(p,angle,x+side*1.52,0,4.12)
			Models.limb(b,col,col+Vector3.UP*4.39,.181,.13,PALE)
			for y in [.24,.77,3.91,4.17]:
				b.box(col+Vector3.UP*y,Vector3(.45,.145,.45),GOLD,angle)
		for j in 4:
			for k in 4:
				var center=d.at(p,angle,x+.43*(j-1.5),1.52+.56*k,3.84)
				var arm=Vector3.RIGHT.rotated(Vector3.UP,angle)*.211
				var top=Vector3.UP*.28
				b.tint=TEAL if (j+k)%2 else GOLD
				b.kind=Vector2(4,0)
				b.quad(center-top,center-arm,center+top,center+arm,Vector3.BACK.rotated(Vector3.UP,angle))
	b.box(d.at(p,angle,0,6.07,-.67),Vector3(12.28,.23,8.53),TEAL,angle)
	b.box(d.at(p,angle,0,6.98,3.52),Vector3(12.68,.21,.43),PALE,angle)
	for j in range(-8,9):
		var pos=d.at(p,angle,j*.69,6.62-.89*absf(sin(j*.21)),3.59)
		if abs(j)>1: b.box(pos,Vector3(.086,.11,.064),PALE,angle)
	# Six-petal paved square in the photographic survey. Radial inlays
	# follow terrain, and the old player position stays in the open.
	var center=origin-WALK*17.
	ring(center,0.,3.1,Color("886a5d"),.105)
	for j in 6:
		var a=j*TAU/6-angle
		var ray=Vector2.RIGHT.rotated(a)
		for i in 12:
			var x=Vector2.RIGHT.rotated(a+PI*(i-6)/36.)
			var y=Vector2.RIGHT.rotated(a+PI*(i-5)/36.)
			var r=10.8+1.99*sin(PI*i/12)
			var s=10.8+1.99*sin(PI*(i+1)/12)
			b.kind=Vector2(10,0)
			for row in [[.22,.48,Color("a4867b")],[.48,.88,PALE],[.88,.92,Color("ae8379")],[.92,1.,Color("d3ad93")]]:
				b.tint=STONE if i==0 else row[2]
				b.quad(pt(center+x*r*row[0],.127),pt(center+x*r*row[1],.127),pt(center+y*s*row[1],.127),pt(center+y*s*row[0],.127),Vector3.UP)
		var seat=center+ray*13.62
		if j%3!=2:
			instance("bench",seat,atan2(-ray.x,-ray.y))
			instance("planter",seat+Vector2(-ray.y,ray.x)*2.9,atan2(-ray.x,-ray.y))
	for side in [-1,1]:
		for j in 4:
			var q=origin-WALK*(7+j*6.25)+RIGHT*side*14.7
			var lamp=pt(q)
			Models.limb(b,lamp,lamp+Vector3.UP*3.52,.104,.072,Color("a99477"))
			b.box(lamp+Vector3.UP*3.8,Vector3(.41,.66,.41),PALE,angle,true)
			for y in [3.46,4.17]: b.box(lamp+Vector3.UP*y,Vector3(.54,.08,.54),GOLD,angle)
			dome(lamp+Vector3.UP*4.22,.24)

func bandstand():
	var p=pt(BANDSTAND)
	# White fan canopy and lattice backdrop against FORT's rear wall.
	for s in [-1,1]:
		for x in [4.75,8.6]:
			b.box(d.at(p,YAW,s*x,2.48,1.89),Vector3(.21,5.,.21),IRON,YAW)
		for j in 4:
			b.box(d.at(p,YAW,s*6.72,.11+j*.092,3.48-j*.34),Vector3(3.45,.20+j*.181,.37),STONE,YAW)
	b.box(d.at(p,YAW,0,.32,-.2),Vector3(17.5,.9,4.9),Color("665e5a"),YAW)
	var edge=[]
	for q in [Vector2(-8.75,-2.65),Vector2(8.75,-2.65),Vector2(8.75,2.25),Vector2(-8.75,2.25)]:
		edge.append(BANDSTAND+q.rotated(-YAW))
	blocker(edge,"otradnoye-bandstand",PALE,6.38)
	for j in range(-3,4):
		var col=d.at(p,YAW,j*2.44,2.66,-2.5)
		b.box(col,Vector3(2.44,3.82,.18),PALE,YAW)
		b.box(d.at(col,YAW,-1.19,0,.12),Vector3(.101,3.81,.108),IRON,YAW)
		for y in [-1.,0.,1.]:
			for s in [-1,1]:
				Models.limb(b,d.at(col,YAW,-1.1,y-.81*s,.12),d.at(col,YAW,1.1,y+.81*s,.12),.027,.027,Color("c8bdb0"))
	var last=[]
	for i in 19:
		var x=i-9
		var curve=cos(PI*x/18.)
		var height=4.98+1.42*curve
		var depth=2.56+3.28*maxf(0.,1.-x*x*.036)
		var row=[d.at(p,YAW,x,4.67+.5*curve,-2.79),d.at(p,YAW,x,height,2.12),d.at(p,YAW,x,height+.38,depth)]
		if i:
			b.tint=Color("edece6") if i%2 else Color("d5e1de")
			b.kind=Vector2(4,0)
			for j in 2: b.quad(last[j],row[j],row[j+1],last[j+1],Vector3.UP)
			Models.limb(b,last[2],row[2],.067,.067,PALE)
			Models.limb(b,last[1],row[1],.062,.062,PALE)
			Models.limb(b,last[1]-Vector3.UP*.62,row[1]-Vector3.UP*.62,.064,.064,PALE)
			Models.limb(b,last[1]-Vector3.UP*(.62*(i%2)),row[1]-Vector3.UP*(.62*((i+1)%2)),.04,.04,PALE)
		if i%2==0:
			for j in 2: Models.limb(b,row[j],row[j+1],.049,.049,PALE)
		last=row
	var center=BANDSTAND-WALK*16.5
	ring(center,0.,4.,STONE,.135)
	ring(center,4.,8.,SAND,.135)
	ring(center,8.,10.6,STONE,.135)
	ring(center,10.6,13.,PALE,.135)
	# Seven white notes and five accidentals per octave on the circular floor.
	for i in 70:
		var a=Vector2.RIGHT.rotated(TAU*i/70)
		var c=Vector2.RIGHT.rotated(TAU*(i+.045)/70.)
		var e=Vector2.RIGHT.rotated(TAU*(i+.51)/70.)
		b.tint=IRON
		b.kind=Vector2(4,0)
		b.quad(pt(center+a*10.6,.15),pt(center+a*13.,.15),pt(center+c*13.,.15),pt(center+c*10.6,.15),Vector3.UP)
		if i%7 not in [0,3]:
			b.quad(pt(center+a*11.67,.15),pt(center+a*13.,.15),pt(center+e*13.,.15),pt(center+e*11.67,.15),Vector3.UP)
	for side in [-1,1]:
		for j in 4:
			var q=center+RIGHT*side*13.45+WALK*(j-1.5)*3.7
			instance("bench",q,YAW-PI*.5*side)
			if j%2: instance("light",q+WALK*1.67)
