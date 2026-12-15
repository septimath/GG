extends RefCounted
## Original vehicles. Local +X right, −Z forward. Strips, swept sections and
## hardware all end up on the existing body, glazing and shared wheel surfaces.
const C=preload("res://art/coachwork.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const DARK=Color("171e27")
const RUBBER=Color("10141b")
const STEEL=Color("697682")
const CHROME=Color("bdc9d1")
const MILK=Color("eff3e9")
const GOLD=Color("ffc443")
const RED=Color("e92332")
const GLASS=Color("243c4c")
const LAMP=Color("e7f8ff")

static func power(x:float,p:float)->float:
	return signf(x)*pow(absf(x),p)

# Sweep rounded sections. Rows are station, half-width, lower and upper
# contour, optional lateral centre. Normals follow both changes in section.
static func loft(v,rows:Array,tint:Color,tag:=0,steps:=16,roundness:=.56):
	var rings=[]
	for row in rows:
		var ring=[]
		var half=(row[3]-row[2])*.5
		var center=Vector3(row[4] if row.size()>4 else 0.,row[2]+half,row[0])
		for i in steps:
			var a=TAU*i/steps
			ring.append(center+X*power(cos(a),roundness)*row[1]+Y*power(sin(a),roundness)*half)
		rings.append(ring)
	var prev=[]
	for i in rings.size():
		var normals=[]
		var ring=rings[i]
		var back=rings[mini(i+1,rings.size()-1)]
		var front=rings[maxi(i-1,0)]
		for j in steps:
			var tangent=ring[(j+1)%steps]-ring[j-1]
			normals.append(tangent.cross(back[j]-front[j]).normalized())
		for j in steps:
			if i==0 or i==rings.size()-1:
				v.shell.tint=tint
				v.shell.kind=Vector2(tag,0.)
				var center=(ring[0]+ring[int(steps/2)])*.5
				v.shell.tri(center,ring[j-1] if i==0 else ring[j],ring[j] if i==0 else ring[j-1])
			if i>0:
				C.ruled(v.shell,[front[j-1],front[j],ring[j],ring[j-1]],
					[prev[j-1],prev[j],normals[j],normals[j-1]],tint,tag)
		prev=normals

static func tube(v,a:Vector3,b:Vector3,r:float,tint:Color,tag:=4,steps:=8):
	var dir=a.direction_to(b)
	var seed=dir.cross(Y if absf(dir.y)<.91 else X).normalized()
	for i in steps:
		var u=seed.rotated(dir,TAU*i/steps)
		var d=seed.rotated(dir,TAU*(i+1)/steps)
		C.ruled(v.shell,[a+u*r,a+d*r,b+d*r,b+u*r],[u,d,d,u],tint,tag)

static func helm(v,center:Vector3,r:float,ratio:float):
	for i in 28:
		var a=TAU*i/28.
		var b=TAU*(i+1)/28.
		var u=Vector3(sin(a),cos(a)*ratio,0.)
		var d=Vector3(sin(b),cos(b)*ratio,0.)
		tube(v,center+r*u,center+r*d,.016,MILK if i in [0,27] else DARK,11,6)
	for dir in [X,-X,-Y]: v.stroke(center,center+dir*r*.93,.029,STEEL,11)
	C.pod(v,v.shell,center,X*.084,Y*.059,Z,.035,RUBBER,11,DARK)
	for s in [-1.,1.]:
		for j in 3:
			C.pod(v,v.shell,center+Vector3(.076*s,.027*(j-1),.028),X*.012,Y*.012,Z,.01,[RED,GOLD,MILK][j],11,STEEL,6,1.)
	for i in 9: v.lens(center.x+(i-4)*.013,center.y+.041,center.z+.038,.01,.006,GOLD if i<6 else RED,3,1.)

static func formula(v):
	# Open-wheel single seater, exposed pushrods, narrow spine and a stepped floor.
	loft(v,[[-2.53,.083,.164,.24],[-2.42,.135,.158,.289],[-2.04,.157,.168,.367],
		[-1.6,.205,.201,.47],[-1.079,.27,.161,.59],[-.705,.321,.119,.655],[-.389,.343,.124,.619]],v.paint,0,20,.74)
	loft(v,[[-1.097,.339,.074,.116],[-.873,.736,.069,.129],[.725,.779,.07,.135],
		[1.294,.492,.081,.157],[1.89,.347,.12,.266],[2.167,.455,.154,.351]],RUBBER,4)
	loft(v,[[.312,.32,.112,.61],[.545,.367,.095,.84],[.811,.35,.116,.8],[1.348,.28,.145,.58],
		[1.97,.185,.193,.416],[2.19,.154,.214,.343]],v.paint)
	loft(v,[[.309,.111,.677,1.008],[.432,.151,.653,1.114],[.625,.136,.66,1.071],
		[1.097,.07,.555,.865],[1.873,.037,.354,.485]],v.paint,0,16,.69)
	C.pod(v,v.shell,Vector3(0,.937,.302),X*.104,Y*.078,-Z,.028,RUBBER,4,STEEL,20,.77)
	C.pod(v,v.shell,Vector3(0,.378,2.085),X*.078,Y*.072,Z,.11,STEEL,2,STEEL)
	C.pod(v,v.shell,Vector3(0,.378,2.19),X*.058,Y*.056,Z,.019,RUBBER,8,DARK)
	# Wing planes have separate cambers, return lips and painted endplates.
	for j in 3:
		var y=.083+.065*j
		var z=-2.64+.161*j
		loft(v,[[z,.925,y,y+.024],[z+.046,1.009,y-.007,y+.039],
			[z+.154,.986,y+.033,y+.056],[z+.208,.948,y+.055,y+.068]],v.paint if j==1 else DARK,0 if j==1 else 4,12,.31)
	for j in 2:
		var y=.734+.182*j
		var z=2.092+.209*j
		loft(v,[[z,.684,y,y+.027],[z+.105,.715,y+.021,y+.067],[z+.31,.723,y+.11,y+.142]],v.paint if j else DARK,0 if j else 4,12,.34)
	v.stroke(Vector3(-.69,1.046,2.613),Vector3(.69,1.046,2.613),.019,GOLD,3)
	for s in [-1.,1.]:
		# Large side intakes narrow into the gearbox. The cockpit is physically
		# open, with the driver between the painted coaming halves.
		loft(v,[[-.775,.091,.171,.429,s*.515],[-.702,.208,.133,.51,s*.486],
			[-.425,.227,.112,.597,s*.5],[.138,.218,.115,.592,s*.496],
			[.591,.196,.115,.536,s*.463],[1.117,.114,.129,.349,s*.393],[1.495,.051,.161,.256,s*.294]],v.paint)
		C.pod(v,v.shell,Vector3(.493*s,.325,-.752),X*.17,Y*.12,-Z,.046,RUBBER,4,DARK,18,.67)
		loft(v,[[-.62,.049,.145,.592,s*.296],[-.407,.066,.136,.603,s*.316],
			[.188,.068,.141,.589,s*.34],[.391,.068,.19,.716,s*.293]],v.paint)
		# Ink follows the sidepod section through its widest band.
		for j in 2:
			var p=[Vector3(.729*s,.227,-.425),Vector3(.717*s,.227,.138),Vector3(.662*s,.222,.591)]
			var a=p[j]
			var b=p[j+1]
			v.face(v.shell,a,b,b+Y*.042,a+Y*.042,GOLD,4,X*s)
			v.face(v.shell,a+Y*.056,b+Y*.056,b+Y*.077,a+Y*.077,MILK,4,X*s)
		for j in 3:
			var a=Vector3((.73-.001*j)*s,.353,-.367+j*.102)
			v.face(v.shell,a,a+Z*.065,a+Z*.169+Y*.124,a+Z*.104+Y*.124,MILK,4,X*s)
		for j in 5:
			var p=Vector3(s*(.48-.018*j),.593-.019*j,.213+.093*j)
			v.stroke(p-X*.084,p+X*.084,.024,DARK)
		for i in 2:
			var z=v.axles[i]
			var hub=Vector3(.743*s,.347,z)
			for level in [.23,.46]:
				for k in [-1.,1.]:
					var inner=Vector3(s*.17,level,z+k*.347)
					tube(v,inner,hub+Y*(level-.347),.019,DARK)
			tube(v,hub-Y*.113,Vector3(s*.15,.519,z+.183),.027,STEEL,2)
			C.pod(v,v.shell,hub,X.cross(Y)*.098,Y*.098,-s*X,.074,STEEL,2,RUBBER,12,1.)
		loft(v,[[-2.632,.012,.073,.237,.994*s],[-2.461,.019,.072,.326,1.01*s],[-2.063,.015,.119,.365,.999*s]],v.paint,0,8,.42)
		loft(v,[[2.018,.012,.552,.864,.711*s],[2.199,.023,.446,.999,.721*s],
			[2.585,.014,.635,1.084,.732*s]],v.paint,0,8,.4)
		v.stroke(Vector3(.342*s,.351,1.81),Vector3(.494*s,.816,2.379),.054,DARK)
		v.stroke(Vector3(.215*s,.329,1.957),Vector3(.374*s,.764,2.22),.051,STEEL,2)
		v.stroke(Vector3(.341*s,.128,1.567),Vector3(.43*s,.182,2.41),.036,DARK)
		C.pod(v,v.shell,Vector3(s*.874,.22,-2.533),X*.084,Y*.029,-Z,.062,LAMP,3,DARK,12)
		# Outboard wing slats and a thin side marker follow the endplates.
		for j in 4:
			var a=Vector3(.738*s,.708+j*.057,2.161+j*.016)
			v.stroke(a,a+Vector3(.002*s,.039,.24),.016,DARK)
		v.stroke(Vector3(.742*s,.94,2.221),Vector3(.748*s,.994,2.54),.031,MILK)
		C.pod(v,v.shell,Vector3(.659*s,.789,2.46),X*.05,Y*.104,Z,.036,DARK,4,RUBBER,14)
		v.lens(.657*s,.797,2.497,.059,.119,RED,5,1.)
		tube(v,Vector3(s*.274,.551,-.385),Vector3(s*.502,.69,-.426),.018,DARK)
		C.mirror(v,Vector3(s*.536,.709,-.445),s)
		tube(v,Vector3(s*.307,.542,.324),Vector3(s*.267,1.059,.312),.03,DARK)
		tube(v,Vector3(s*.267,1.059,.312),Vector3(s*.21,1.043,-.196),.027,DARK)
		tube(v,Vector3(s*.21,1.043,-.196),Vector3(0.,1.037,-.367),.026,DARK)
		C.pane(v,Vector3(0,.576,-.511),Vector3(.289*s,.535,-.403),
			Vector3(.278*s,.693,-.364),Vector3(0,.756,-.458),Vector3(s*.43,.22,-1.).normalized(),.018)
	tube(v,Vector3(0.,.567,-.48),Vector3(0.,1.037,-.367),.025,DARK)
	v.box(Vector3(0.,.181,-.009),.508,.124,.731,RUBBER)
	C.pod(v,v.shell,Vector3(0.,.472,.317),X*.263,Y*.289,-Z,.106,RUBBER,4,DARK)
	helm(v,v.steering_center(),.147,.72)
	C.pod(v,v.shell,Vector3(0.,.27,2.261),X*.066,Y*.057,Z,.042,RED,5,DARK)
	# Centre stripe follows the swept nose.
	var last=Vector3.ZERO
	for p in [Vector3(0.,.241,-2.528),Vector3(0.,.292,-2.42),Vector3(0.,.372,-2.04),
		Vector3(0.,.475,-1.6),Vector3(0.,.598,-1.079),Vector3(0.,.66,-.704)]:
		if last!=Vector3.ZERO:
			v.face(v.shell,last-X*.036,last+X*.036,p+X*.036,p-X*.036,MILK,4,Y)
		last=p

static func truck(v):
	# Ladder chassis, independently modelled axles and double rear bogie.
	for s in [-1.,1.]:
		v.box(Vector3(s*.464,.823,.013),.17,.336,6.969,DARK)
		for z in v.axles:
			tube(v,Vector3(0.,.535,z),Vector3(s*1.071,.535,z),.113,RUBBER,4,12)
			for j in 3:
				v.box(Vector3(s*.613,.641+.036*j,z),.178,.044,.925+.181*j,STEEL)
			tube(v,Vector3(s*.684,.48,z),Vector3(s*.566,1.092,z+.28),.051,STEEL,2)
		for j in 4:
			v.box(Vector3(s*.324,1.107,-1.018+j*1.451),.137,.166,.247,DARK)
	tube(v,Vector3(0.,.615,-2.706),Vector3(0.,.612,2.76),.066,STEEL)
	# Rounded cab-over pressing with a deep front mask, wraparound screen,
	# separate A-pillars and an inset roof above the driver's eye.
	loft(v,[[-3.693,.988,.831,1.988],[-3.631,1.126,.799,2.061],
		[-3.447,1.201,.875,2.075],[-3.311,1.215,1.03,2.079],
		[-3.183,1.21,1.122,1.629],[-1.731,1.207,1.135,1.618],[-1.53,1.127,1.173,1.574]],v.paint,0,24,.31)
	loft(v,[[-3.49,1.013,2.866,2.977],[-3.317,1.147,2.857,3.059],[-2.883,1.19,2.878,3.097],
		[-1.719,1.196,2.889,3.101],[-1.484,1.119,2.868,3.002]],v.paint,0,20,.34)
	loft(v,[[-3.804,1.021,.38,.789],[-3.768,1.174,.352,.791],[-3.654,1.229,.341,.811],[-3.332,1.226,.39,.804]],DARK,4,16,.31)
	loft(v,[[-3.79,.669,.382,.473],[-3.661,.757,.357,.525],[-3.517,.749,.396,.521]],STEEL,2,12,.35)
	v.box(Vector3(0.,2.264,-1.59),2.228,1.363,.172,v.paint)
	v.box(Vector3(0.,1.519,-2.52),2.286,.203,1.803,DARK)
	v.box(Vector3(0.,1.995,-3.329),2.19,.166,.579,DARK)
	v.box(Vector3(0.,2.051,-3.227),1.94,.096,.219,STEEL)
	v.box(Vector3(-.573,2.144,-3.264),.849,.339,.167,DARK)
	v.box(Vector3(.097,1.977,-3.196),.517,.552,.351,DARK)
	v.box(Vector3(0.,2.239,-3.101),.321,.219,.131,RUBBER)
	v.box(Vector3(.682,1.925,-3.184),.581,.166,.147,STEEL)
	C.pod(v,v.shell,Vector3(0,1.348,-3.686),X*.926,Y*.46,-Z,.053,STEEL,2,RUBBER,26,.23)
	C.pod(v,v.shell,Vector3(0,1.356,-3.736),X*.851,Y*.417,-Z,.015,RUBBER,4,DARK,24,.19)
	for i in 11:
		var y=1.01+i*.068
		v.stroke(Vector3(-.738,y,-3.762),Vector3(.738,y,-3.762),.029,STEEL,2)
	for i in [-1.,0.,1.]:
		v.stroke(Vector3(.553*i,.977,-3.781),Vector3(.553*i,1.748,-3.781),.047,DARK)
	v.box(Vector3(0.,1.753,-3.768),.433,.187,.055,DARK)
	for s in [-1.,1.]:
		v.stroke(Vector3(0.,1.701,-3.799),Vector3(.156*s,1.783,-3.8),.043,CHROME,2)
	v.plate(.641,-3.819,-1.)
	# Weather seals, sky visor, three amber running lamps and grab rails.
	for j in [-1.,0.,1.]:
		C.pod(v,v.shell,Vector3(j*.279,3.044,-3.325),X*.082,Y*.052,-Z,.085,GOLD,6,DARK,10)
	v.box(Vector3(0.,2.902,-3.551),2.172,.072,.341,DARK)
	v.stroke(Vector3(0.,2.044,-3.679),Vector3(0,2.907,-3.476),.048,DARK)
	for s in [-1.,1.]:
		var a=Vector3(1.101*s,2.057,-3.582)
		var b=Vector3(1.043*s,2.885,-3.416)
		var c=Vector3(0.,2.898,-3.452)
		var d=Vector3(0.,2.052,-3.661)
		C.pane(v,a,b,c,d,Vector3(.11*s,.237,-1.).normalized(),.031)
		for pair in [[a,d],[d,c],[b,c]]: v.stroke(pair[0],pair[1],.051,DARK)
		v.stroke(a,b,.123,v.paint,0)
		v.box(Vector3(1.138*s,1.741,-2.434),.163,.613,1.74,v.paint)
		v.box(Vector3(1.051*s,1.799,-2.514),.044,.469,1.569,DARK)
		v.box(Vector3(1.006*s,1.898,-2.464),.115,.059,.671,STEEL)
		var l=Vector3(1.173*s,2.037,-1.826)
		var u=Vector3(1.139*s,2.892,-1.792)
		C.pane(v,a,l,u,b,X*s,.023)
		for pair in [[l,u],[b,u],[l,a]]: v.stroke(pair[0],pair[1],.063,DARK)
		v.stroke(a.lerp(l,.21),b.lerp(u,.187),.037,DARK)
		v.face(v.shell,l,u,u+Z*.274,l+Z*.274,v.paint,0,X*s)
		var wiper=Vector3(s*.243,2.086,-3.693)
		v.stroke(wiper,wiper+Vector3(.641*s,.084,.054),.021,RUBBER)
		v.stroke(wiper+Vector3(.276*s,.038,.021),wiper+Vector3(.941*s,.112,.076),.031,DARK)
		for x in [-3.179,-1.825]:
			v.stroke(Vector3(1.218*s,1.219,x),Vector3(1.218*s,2.043,x),.013,RUBBER)
		C.handle(v,Vector3(1.218*s,1.913,-2.031),s)
		v.stroke(Vector3(1.218*s,1.597,-3.41),Vector3(1.218*s,1.597,-1.677),.05,MILK,4)
		for y in [2.111,2.76]:
			tube(v,Vector3(1.099*s,y,-3.322),Vector3(1.415*s,y,-3.258),.028,DARK)
		tube(v,Vector3(1.406*s,2.108,-3.258),Vector3(1.406*s,2.757,-3.258),.028,DARK)
		for i in 2:
			var p=Vector3(1.415*s,2.334+.292*i,-3.241)
			var size=Y*(.162 if i==0 else .102)
			C.pod(v,v.shell,p,X*.122,size,Z,.094,DARK,4,RUBBER)
			C.pod(v,v.shell,p+Z*.094,X*.102,size*.882,Z,.012,GLASS,1,RUBBER)
		C.pod(v,v.shell,Vector3(.895*s,.6,-3.792),X*.219,Y*.121,-Z,.035,CHROME,2,STEEL)
		for k in 2:
			C.pod(v,v.shell,Vector3(s*(.817+.154*k),.607,-3.827),X*.066,Y*.067,-Z,.017,LAMP,3,DARK,14,1.)
		v.lens(1.081*s,.608,-3.834,.052,.174,GOLD,6,-1.)
		v.lens(s*.867,.428,-3.83,.282,.04,LAMP,3,-1.)
		v.box(Vector3(s*1.137,.891,-3.572),.113,.076,.243,GOLD)
		# Front arches clear the animated wheel. Three anti-slip steps climb
		# between bumper and forward axle into the cab.
		var center=Vector3(1.233*s,.537,-2.397)
		for j in 22:
			var p=Y.rotated(X,(j/22.-.5)*PI)
			var q=Y.rotated(X,((j+1)/22.-.5)*PI)
			var p1=center+p*.602
			var p2=center+q*.602
			v.face(v.shell,p1,p2,center+q*.698,center+p*.698,DARK,4,X*s)
			v.face(v.shell,p1,p2,p2-X*.433*s,p1-X*.433*s,RUBBER,4,-p)
		for j in 3:
			v.box(Vector3(1.099*s,.521+j*.244,-3.297),.327,.073,.488,STEEL)
			for k in 3:
				v.box(Vector3(s*(1.022+.09*k),.563+j*.244,-3.297),.032,.018,.441,RUBBER)
		# Deep suspension, long rear mudguards and reflective flaps.
		v.box(Vector3(1.024*s,1.168,2.068),.457,.083,2.712,DARK)
		v.box(Vector3(1.015*s,.706,3.418),.451,1.031,.055,RUBBER)
		v.box(Vector3(1.015*s,.308,3.456),.433,.068,.017,MILK)
		tube(v,Vector3(.936*s,.785,-1.385),Vector3(.936*s,.785,.591),.278,STEEL,2,18)
		for end in [-1.389,.589]:
			C.pod(v,v.shell,Vector3(.936*s,.785,end),X*.268,Y*.268,Z*signf(end),.04,DARK,4,STEEL,16,1.)
		for k in [-1.104,.331]:
			tube(v,Vector3(.936*s,.785,k-.036),Vector3(.936*s,.785,k+.036),.288,DARK,4,18)
		# Bucket seats, backs and armrests.
		var seat=Vector3(.592*s,1.804,-2.503)
		v.box(seat,.6,.174,.531,DARK)
		C.pod(v,v.shell,seat+Vector3(0,.389,.223),X*.279,Y*.391,-Z,.085,DARK,4,STEEL)
		C.pod(v,v.shell,seat+Vector3(0,.827,.201),X*.16,Y*.1,-Z,.062,STEEL,4,RUBBER)
		tube(v,Vector3(s*1.089,1.774,-1.559),Vector3(s*1.089,2.91,-1.559),.068,DARK)
		v.box(Vector3(s*1.087,2.88,-1.597),.236,.166,.186,DARK)
	var wheel=v.steering_center()
	tube(v,wheel-Y*.273-Z*.194,wheel,.045,DARK)
	helm(v,wheel,.204,.849)
	for j in 4:
		var dial=Vector3(-.869+j*.174,2.186,-3.171)
		C.pod(v,v.shell,dial,X*.071,Y*.065,Z,.024,RUBBER,2,STEEL,16,1.)
		for k in 13:
			var dir=Y.rotated(Z,k*.348-2.088)
			v.stroke(dial+dir*.043+Z*.026,dial+dir*.054+Z*.026,.005,RED if k<2 else MILK,3)
		v.stroke(dial+Z*.032,dial+Y.rotated(Z,.5+.6*j)*.045+Z*.032,.006,RED,10 if j in [1,2] else 3)
	v.lens(0.,2.239,-3.031,.295,.19,GLASS,12,1.)
	dump_bed(v)

static func dump_bed(v):
	var enamel=v.paint.darkened(.09)
	var bed=v.paint.darkened(.38)
	v.box(Vector3(0.,1.255,1.184),2.297,.19,4.89,DARK)
	v.box(Vector3(0.,1.396,1.198),2.237,.127,4.87,bed)
	for s in [-1.,1.]:
		var a=Vector3(1.045*s,1.448,-1.171)
		var b=Vector3(1.195*s,2.721,-1.344)
		var c=Vector3(1.195*s,2.721,3.697)
		var d=Vector3(1.045*s,1.448,3.623)
		v.face(v.shell,a,b,c,d,enamel,0,X*s)
		v.face(v.shell,a-X*s*.067,b-X*s*.067,c-X*s*.067,d-X*s*.067,bed,4,-X*s)
		for j in 9:
			var p=a.lerp(d,j/8.)
			var q=b.lerp(c,j/8.)
			v.stroke(p,q,.114,v.paint,0)
			v.stroke(p+X*s*.061,q+X*s*.061,.038,enamel,0)
			v.box(Vector3(1.182*s,1.357,p.z),.086,.046,.123,GOLD)
		for y in [.0,.19,.93,1.]: v.stroke(a.lerp(b,y),d.lerp(c,y),.127,v.paint,0)
		v.stroke(a+X*s*.119,d+X*s*.119,.033,MILK)
		v.stroke(b-X*s*.014,c-X*s*.014,.064,STEEL,2)
		v.stroke(b+Y*.126,c+Y*.126,.122,DARK)
		v.box(Vector3(.872*s,.883,3.602),.618,.279,.164,DARK)
		for j in 3:
			v.lens(s*(.684+.19*j),.92,3.691,.151,.111,[MILK,RED,GOLD][j],[7,5,6][j],1.)
			v.lens(s*(.684+.19*j),.817,3.691,.147,.039,RED,5,1.)
		for j in 3:
			v.box(Vector3(s*.995,1.536+j*.448,3.703),.126,.084,.097,STEEL)
		v.box(Vector3(s*.68,.604,3.574),.124,.502,.184,DARK)
		v.box(Vector3(s*.995,2.601,3.742),.102,.116,.104,RED)
	for sign_ in [-1.,1.]:
		var z=-1.24 if sign_<0 else 3.654
		v.box(Vector3(0.,2.071,z),2.247,1.279,.128,enamel)
		for i in range(-3,4): v.box(Vector3(i*.337,2.059,z+.088*sign_),.094,1.247,.12,v.paint)
		for y in [1.481,2.673]: v.box(Vector3(0,y,z+.067*sign_),2.341,.114,.139,v.paint)
	# Rolled tarp, hydraulic guard, tailboard latch and underrun bar.
	tube(v,Vector3(-1.204,2.848,-1.27),Vector3(1.204,2.848,-1.27),.135,Color("364347"),4,16)
	v.box(Vector3(0.,.469,3.701),2.312,.187,.19,STEEL)
	for s in [-1.,1.]:
		for j in 5: v.lens(s*(.426+j*.155),.477,3.801,.123,.089,MILK if j%2 else RED,5,1.)
	v.plate(.854,3.719,1.)

static func rally(v):
	# Short overhangs, swept two-plane tail spoiler, flared arches and roll cage.
	loft(v,[[-.32,.163,1.465,1.543],[-.215,.217,1.451,1.567],[.014,.209,1.447,1.523],
		[.243,.181,1.445,1.468]],v.paint,0,12,.48)
	C.pod(v,v.shell,Vector3(0.,1.511,-.325),X*.143,Y*.027,-Z,.018,RUBBER,4,DARK,12)
	loft(v,[[1.121,.748,1.458,1.491],[1.213,.833,1.462,1.516],
		[1.468,.852,1.516,1.543]],DARK,4,12,.42)
	v.stroke(Vector3(-.791,1.534,1.474),Vector3(.791,1.534,1.474),.022,MILK)
	v.lens(0.,1.421,1.263,.462,.049,RED,5,1.)
	v.box(Vector3(0.,.178,-1.873),1.721,.044,.327,RUBBER)
	v.box(Vector3(0.,.269,1.916),1.432,.164,.193,DARK)
	for k in range(-2,3): v.box(Vector3(k*.208,.211,1.94),.032,.14,.255,RUBBER)
	for s in [-1.,1.]:
		v.stroke(Vector3(s*.696,1.337,1.154),Vector3(s*.733,1.483,1.318),.074,DARK)
		v.stroke(Vector3(s*.832,1.386,1.175),Vector3(s*.84,1.564,1.47),.061,v.paint,0)
		v.stroke(Vector3(.631*s,.617,-.185),Vector3(.587*s,1.342,.219),.045,MILK)
		v.stroke(Vector3(.587*s,1.342,.219),Vector3(-.621*s,.874,1.245),.045,MILK)
		v.stroke(Vector3(.587*s,1.342,.219),Vector3(.635*s,1.307,1.012),.049,MILK)
		v.stroke(Vector3(.635*s,1.307,1.012),Vector3(.647*s,.695,1.275),.047,MILK)
		for z in v.axles:
			var center=Vector3(s*.971,.342,z)
			var r=.391
			for j in 16:
				var a=Y.rotated(X,(j/16.-.5)*PI)
				var b=Y.rotated(X,((j+1)/16.-.5)*PI)
				var outer=center+X*s*.031
				v.face(v.shell,outer+r*a,outer+r*b,outer+(r+.061)*b,outer+(r+.061)*a,DARK,4,X*s)
				var l=outer+(r+.063)*a
				var q=outer+(r+.063)*b
				v.face(v.shell,l,q,q-X*s*.136+b*.052,l-X*s*.136+a*.052,v.paint,0,(X*s*.48+a+b).normalized())
				if j%4==1:
					var screw=outer+X*s*.002+a*.422
					v.face(v.shell,screw+Y*.009,screw+Z*.009,screw-Y*.009,screw-Z*.009,STEEL,2,X*s)
			v.box(Vector3(.867*s,.217,z+.419),.251,.321,.042,RED)
		var t=Vector3(s*.965,.567,-.102)
		# Layer the race panel and numeral on the inset doors. Tag 4 leaves the
		# graphic matte and tag 0 picks up a narrow clear-coat stripe.
		v.face(v.shell,t-Z*.327-Y*.25,t-Z*.186+Y*.266,t+Z*.347+Y*.266,t+Z*.206-Y*.25,MILK,4,X*s)
		var h=t+X*s*.014
		for j in [-.091,.089]:
			v.stroke(h+Z*(j-.068)+Y*.149,h+Z*(j+.068)+Y*.149,.032,DARK)
			v.stroke(h+Z*(j-s*.061)+Y*.142,h+Z*(j+s*.036)-Y*.148,.035,DARK)
		v.face(v.shell,t+Vector3(0.,-.25,.253),t+Vector3(0.,.266,.39),t+Vector3(.014*s,.267,.503),
			t+Vector3(.006*s,-.25,.37),GOLD,4,X*s)
		v.stroke(Vector3(.951*s,.227,-.829),Vector3(.966*s,.232,.857),.068,DARK)
		v.stroke(Vector3(.997*s,.219,-.79),Vector3(.999*s,.213,.832),.03,MILK)
		# Auxiliary spot lamps on the bumper, rear vent and two exhaust tips.
		for j in 2:
			var q=Vector3(s*(.121+.218*j),.699-.053*j,-1.969)
			C.pod(v,v.shell,q,X*.108,Y*.108,-Z,.093,DARK,4,RUBBER,12,1.)
			C.pod(v,v.shell,q-Z*.093,X*.087,Y*.087,-Z,.009,LAMP,3,CHROME,12,1.)
		C.pod(v,v.shell,Vector3(.565*s,.295,1.991),X*.074,Y*.065,Z,.085,STEEL,2,CHROME,12,1.)
		C.pod(v,v.shell,Vector3(.565*s,.295,2.075),X*.063,Y*.053,Z,.006,RUBBER,4,DARK,12,1.)
		v.lens(.664*s,.731,2.017,.077,.233,RED,5,1.)
		v.lens(.512*s,.818,2.023,.223,.056,RED,5,1.)
		v.stroke(Vector3(.622*s,.887,-1.432),Vector3(.77*s,.794,-1.794),.031,MILK)
	v.stroke(Vector3(-.577,1.346,.204),Vector3(.577,1.346,.204),.052,MILK)

# Retain the wheelbase, separate nose/wing or cab/box silhouettes even for
# traffic at the far end of the street. All indices share one GPU surface.
static func traffic(v):
	if v.kind==4:
		loft(v,[[-2.49,.101,.173,.282],[-1.51,.213,.17,.474],[-.468,.333,.137,.622],
			[.452,.341,.126,.581],[1.97,.179,.171,.39]],v.paint,0,10)
		for s in [-1.,1.]:
			loft(v,[[-.709,.141,.157,.484,.496*s],[-.083,.247,.121,.589,.461*s],
				[1.225,.082,.171,.294,.308*s]],v.paint,0,8)
			v.stroke(Vector3(.295*s,.329,1.915),Vector3(.566*s,.919,2.392),.069,DARK)
			v.box(Vector3(.991*s,.226,-2.369),.037,.24,.483,v.paint)
			v.box(Vector3(.692*s,.813,2.343),.041,.443,.479,v.paint)
		v.box(Vector3(0,.158,-2.38),2.023,.096,.411,DARK)
		v.box(Vector3(0,.953,2.407),1.446,.086,.398,v.paint)
		v.box(Vector3(0,.768,.026),.48,.347,.621,GLASS)
		loft(v,[[.382,.171,.531,1.109],[1.574,.057,.361,.645]],v.paint,0,8)
	else:
		loft(v,[[-3.717,1.102,.822,1.982],[-3.402,1.209,.893,2.097],[-1.526,1.143,1.121,2.113]],v.paint,0,12)
		loft(v,[[-3.57,1.074,2.,2.687],[-3.237,1.194,2.,2.96],[-1.617,1.166,2.,3.009]],GLASS,1,8,.25)
		v.box(Vector3(0.,2.979,-2.461),2.353,.139,1.771,v.paint)
		v.box(Vector3(0.,.873,0.),1.407,.524,6.882,DARK)
		v.box(Vector3(0.,.587,-3.576),2.431,.421,.396,DARK)
		v.box(Vector3(0.,1.357,-3.711),1.812,.846,.083,DARK)
		v.box(Vector3(0.,1.357,1.184),2.284,.238,4.852,STEEL)
		for s in [-1.,1.]:
			v.box(Vector3(1.117*s,2.,1.171),.16,1.445,4.975,v.paint)
			v.box(Vector3(0.,2.,1.171+2.391*s),2.271,1.446,.131,v.paint)
			for j in 6: v.box(Vector3(s*1.212,2.041,-1.121+j*.912),.11,1.381,.105,STEEL)
			v.lens(.864*s,.581,-3.781,.372,.144,LAMP,3,-1.)
			v.lens(.864*s,.849,3.646,.372,.181,RED,5,1.)
	for s in [-1.,1.]:
		for i in v.axles.size(): v.rim(v.shell,v.axle_point(s,i))

static func traffic_lods(v)->ArrayMesh:
	var b=v.shell
	var full=b.st.commit_to_arrays()[Mesh.ARRAY_INDEX].size()
	if v.kind==4:
		v.box(Vector3(0.,.338,-.097),.433,.342,4.617,v.paint)
		v.box(Vector3(0.,.281,-.026),1.441,.361,1.458,v.paint)
		v.box(Vector3(0.,.721,.283),.566,.494,.812,DARK)
		v.box(Vector3(0.,.149,-2.346),1.986,.121,.491,v.paint)
		v.box(Vector3(0.,.854,2.271),1.447,.181,.465,v.paint)
		v.box(Vector3(0.,.513,2.074),.245,.59,.251,DARK)
	else:
		v.box(Vector3(0.,.819,0.),1.704,.684,7.411,DARK)
		v.box(Vector3(0.,1.454,-2.633),2.412,1.312,2.252,v.paint)
		v.box(Vector3(0.,2.46,-2.623),2.326,.801,1.976,GLASS)
		v.box(Vector3(0.,2.947,-2.551),2.38,.188,2.016,v.paint)
		v.box(Vector3(0.,1.984,1.202),2.424,1.464,4.941,v.paint)
	for s in [-1.,1.]:
		for i in v.axles.size():
			var p=v.axle_point(s,i)+X*s*.148
			for j in 6:
				var a=Y.rotated(X,j*TAU/6.)*v.radius
				var d=Y.rotated(X,(j+1)*TAU/6.)*v.radius
				b.tint=RUBBER
				b.kind=Vector2(4,0)
				b.tri(p,p+a,p+d)
				v.face(b,p+a,p+d,p+d-X*s*.312,p+a-X*s*.312,RUBBER,4,(a+d).normalized())
	var arrays=b.st.commit_to_arrays()
	var low=arrays[Mesh.ARRAY_INDEX].slice(full)
	arrays[Mesh.ARRAY_INDEX]=arrays[Mesh.ARRAY_INDEX].slice(0,full)
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{.063:low})
	mesh.surface_set_material(0,v.material())
	mesh.set_meta(&"distant_faces",low.size()/3)
	return mesh
