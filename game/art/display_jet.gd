extends RefCounted
## Original display-only aircraft. No stores or combat gear. These curves are
## for the in-game silhouette and have no relation to real technical drawings.
const Batch=preload("res://world/batch.gd")
const CLOUD=Color("adbac1")
const ICE=Color("426b93")
const BLUE=Color("2a486e")
const STEEL=Color("40546a")
const LIGHT=Color("f0ecdf")
const RED=Color("b62c32")
const DARK=Color("202936")
const TITANIUM=Color("81766e")
const SILVER=Color("a1a8a8")
const GLASS=Color("497386")
var b

func point(row:Array,a:float) -> Vector3:
	var xx:=sin(a)
	var yy:=cos(a)
	var shape:float=row[5] if row.size()>5 else 1.
	return Vector3(row[1]+signf(xx)*pow(absf(xx),shape)*row[3],row[2]+signf(yy)*pow(absf(yy),shape)*row[4],row[0])

func vert(p:Vector3,n:Vector3) -> void:
	b.st.set_normal(n)
	b.st.add_vertex(p)

func skin(p:Array,n:Array,col:Color,mode:=0) -> void:
	var norm:Vector3=n[0]+n[1]+n[2]+n[3]
	var o:=[0,1,2,3]
	if (p[2]-p[0]).cross(p[1]-p[0]).dot(norm)<0.: o=[0,3,2,1]
	b.st.set_color(col)
	b.st.set_uv2(Vector2(mode,0))
	for i in o: vert(p[i],n[i])
	for i in [0,1,2,0,2,3]: b.st.add_index(b.count+i)
	b.count+=4

func face(a:Vector3,c:Vector3,d:Vector3,e:Vector3,n:Vector3,col:Color,mode:=0) -> void:
	var u:=n.normalized()
	skin([a,c,d,e],[u,u,u,u],col,mode)

func normal(rows:Array,i:int,a:float) -> Vector3:
	var tangent:=point(rows[i],a+.003)-point(rows[i],a-.003)
	var path:=point(rows[mini(i+1,rows.size()-1)],a)-point(rows[maxi(0,i-1)],a)
	return path.cross(tangent).normalized()

func loft(rows:Array,colors:Array,sides:int,mode:=0,pattern:=0,flip:=false) -> void:
	for i in range(rows.size()-1):
		for j in sides:
			var a:float=TAU*j/sides
			var c:float=TAU*(j+1)/sides
			var paint:int=mini(int(float(j)*colors.size()/sides),colors.size()-1)
			var col:Color=colors[paint]
			if pattern==1:
				var edge:int=mini(j,sides-1-j)
				if i<4: col=DARK.lerp(STEEL,.12+float(i)*.12)
				elif edge==5 or edge==6:
					col=LIGHT if edge==5 else RED
				else:
					col=BLUE.lerp(ICE,.45) if edge<5 else CLOUD.lerp(ICE,.19)
			elif pattern==2 and i>=rows.size()-5:
				col=[TITANIUM,SILVER,TITANIUM.darkened(.27),DARK][i-(rows.size()-5)]
			var u:=point(rows[i],a)
			var v:=point(rows[i+1],a)
			var w:=point(rows[i+1],c)
			var q:=point(rows[i],c)
			var sign_normal:=-1. if flip else 1.
			skin([u,v,w,q],[normal(rows,i,a)*sign_normal,normal(rows,i+1,a)*sign_normal,normal(rows,i+1,c)*sign_normal,normal(rows,i,c)*sign_normal],col,mode if pattern!=2 or i<rows.size()-5 else 2)

func cap(a:Vector3,c:Vector3,d:Vector3,n:Vector3,col:Color,mode:int) -> void:
	b.st.set_color(col)
	b.st.set_uv2(Vector2(mode,0))
	vert(a,n)
	vert(c,n)
	vert(d,n)
	var order:=[0,1,2] if (d-a).cross(c-a).dot(n)>0. else [0,2,1]
	for i in order: b.st.add_index(b.count+i)
	b.count+=3

func tube(a:Vector3,c:Vector3,r:float,r2:float,col:Color,sides:=8,mode:=2) -> void:
	var axis:=a.direction_to(c)
	var u:=axis.cross(Vector3.RIGHT if absf(axis.x)<.96 else Vector3.UP).normalized()
	for i in sides:
		var n:=u.rotated(axis,TAU*i/sides)
		var m:=u.rotated(axis,TAU*(i+1)/sides)
		skin([a+n*r,c+n*r2,c+m*r2,a+m*r],[n,n,m,m],col,mode)
		cap(a+m*r,a+n*r,a,-axis,col,mode)
		cap(c+n*r2,c+m*r2,c,axis,col,mode)

func ribbon(a:Vector3,c:Vector3,r:float,up:Vector3,col:Color,mode:=3) -> void:
	var lateral:=a.direction_to(c).cross(up).normalized()*r
	face(a+lateral,c+lateral,c-lateral,a-lateral,up,col,mode)

func fuselage() -> void:
	loft([[-8.16,0,.01,.011,.016],[-7.82,0,-.064,.119,.095],[-7.33,0,-.053,.270,.176],
		[-6.74,0,-.009,.451,.291],[-5.87,0,.039,.628,.423],[-4.94,0,.143,.756,.548],
		[-4.11,0,.176,.851,.599],[-3.32,0,.174,.941,.596],[-2.41,0,.139,1.069,.54],
		[-1.27,0,.125,1.279,.47],[.03,0,.078,1.49,.41],[1.62,0,.028,1.59,.36],
		[2.95,0,-.006,1.52,.305],[4.03,0,-.015,1.37,.228],[5.02,0,-.033,.886,.225],
		[5.97,0,-.025,.439,.192],[6.74,0,-.024,.298,.136],[7.25,0,-.047,.164,.074],
		[7.44,0,-.045,.018,.027]], [CLOUD,ICE,BLUE,CLOUD,CLOUD,BLUE,ICE,CLOUD],28,0,1)
	# Compound canopy with a distinct raised windscreen and long tapered glazing.
	var hood:=[[-5.47,0,.448,.082,.044],[-5.21,0,.507,.222,.111],
		[-4.91,0,.607,.35,.218],[-4.62,0,.735,.430,.345],
		[-4.28,0,.845,.478,.409],[-3.92,0,.847,.492,.447],
		[-3.47,0,.804,.474,.397],[-3.02,0,.736,.407,.306],
		[-2.61,0,.663,.355,.246],[-2.15,0,.632,.27,.173],[-1.79,0,.583,.12,.066]]
	loft(hood,[GLASS,GLASS,GLASS,DARK,DARK,GLASS,GLASS,GLASS],24,1)
	for side in [-1,1]:
		var s:=float(side)
		for i in range(hood.size()-1):
			ribbon(point(hood[i],s*1.067)+Vector3.RIGHT*s*.007,point(hood[i+1],s*1.067)+Vector3.RIGHT*s*.007,.018,Vector3(s,.72,0),DARK)
		for i in 9:
			var a:=s*float(i)*.146
			var c:=s*float(i+1)*.146
			ribbon(point(hood[3],a)+Vector3.UP*.007,point(hood[3],c)+Vector3.UP*.007,.025,Vector3(s*sin(a),cos(a),0),STEEL)
		# The lower glazing gasket and windscreen bow follow the canopy, rather
		# than floating across the curved nose. Fine details share the skin batch.
		for station in [8]:
			for i in 9:
				var a:=s*float(i)*.146
				var c:=s*float(i+1)*.146
				ribbon(point(hood[station],a)+Vector3.UP*.008,point(hood[station],c)+Vector3.UP*.008,.012,Vector3(sin(a),cos(a),0),DARK)
		for i in 5:
			var vz:float=-4.86+i*.12
			var vx:float=(.741+i*.014)*s
			ribbon(Vector3(vx,-.059,vz),Vector3(vx+.035*s,.061,vz+.04),.011,Vector3(s,0,0),STEEL)
	# Flush nose-ring and highlight; no spike or added equipment.
	loft([[-6.76,0,-.011,.446,.288],[-6.73,0,-.009,.456,.295],[-6.71,0,-.007,.463,.302]],[STEEL],28,2)

func nacelle(s:float) -> void:
	# Squared scoop transitions gradually to a round, nested rear bell.
	var shell:=[[-3.06,.92*s,-.47,.423,.269,.43],[-2.92,.944*s,-.482,.46,.298,.44],
		[-2.59,.956*s,-.473,.538,.378,.47],[-2.10,.973*s,-.482,.607,.464,.59],
		[-1.12,1.01*s,-.441,.697,.571,.74],[.13,1.045*s,-.350,.746,.621,.89],
		[1.66,1.04*s,-.275,.721,.598,.97],[2.98,1.019*s,-.244,.666,.503,1.],
		[4.19,1.01*s,-.215,.596,.440,1.],[5.11,1.01*s,-.192,.553,.412,1.],
		[5.38,1.01*s,-.182,.549,.408,1.],[5.87,1.01*s,-.166,.517,.39,1.],
		[6.18,1.01*s,-.15,.488,.36,1.],[6.28,1.01*s,-.15,.445,.336,1.]]
	loft(shell,[STEEL,ICE,CLOUD,CLOUD,CLOUD,CLOUD,ICE,STEEL],24,0,2)
	loft([[-3.062,.92*s,-.47,.423,.269,.43],[-3.062,.92*s,-.47,.344,.199,.48],
		[-2.94,.93*s,-.47,.32,.175,.53]],[STEEL,DARK],24,2,0,true)
	loft([[-2.94,.93*s,-.47,.32,.175,.53],[-2.59,.956*s,-.493,.216,.114,.70],
		[-2.48,.956*s,-.493,.018,.018,.97]],[DARK],24,3,0,true)
	loft([[5.81,1.01*s,-.156,.245,.180],[6.15,1.01*s,-.15,.343,.254],
		[6.28,1.01*s,-.15,.445,.336]],[DARK,TITANIUM.darkened(.30)],28,2,0,true)
	# A dark backing keeps the cosmetic model opaque through each recess.
	var back_center:=Vector3(1.01*s,-.156,5.807)
	var back_ring:=[5.807,1.01*s,-.156,.247,.182]
	for j in 28:
		cap(back_center,point(back_ring,TAU*j/28),point(back_ring,TAU*(j+1)/28),
			Vector3.BACK,DARK.darkened(.47),3)

	for j in 16:
		var a:=TAU*j/16
		var col:=SILVER.darkened(.20 if j%2==0 else .28)
		var up:=Vector3(sin(a),cos(a),0)
		ribbon(point(shell[10],a)+up*.012,point(shell[13],a)+up*.012,.025,up,col,2)
	for j in 8:
		var z:=1.63+j*.155
		var p:=Vector3((1.739-.01*j)*s,-.225+j*.008,z)
		ribbon(p,p+Vector3(-.009*s,.105,.071),.017,Vector3(s,.25,0),STEEL)

# Span sections [X, Y, leading Z, trailing Z, thickness]. Wing surface is
# continuous and cambered across the inner gloves and swept outer panels.
func wing_point(row:Array,v:float,side:float,upper:bool) -> Vector3:
	var section:=sin(PI*pow(v,.63))
	var y:float=row[1]+row[4]*(section if upper else -section*.73)+.016*sin(PI*v)
	return Vector3(row[0]*side,y,lerpf(row[2],row[3],v))

func wing(rows:Array,side:float,tail:bool) -> void:
	var steps:=[0.,.042,.11,.25,.39,.50,.62,.72,.75,.77,.88,.965,1.]
	for i in range(rows.size()-1):
		for j in range(steps.size()-1):
			var t:float=steps[j]
			var u:float=steps[j+1]
			for upper in [true,false]:
				var p0:=wing_point(rows[i],t,side,upper)
				var p1:=wing_point(rows[i+1],t,side,upper)
				var p2:=wing_point(rows[i+1],u,side,upper)
				var p3:=wing_point(rows[i],u,side,upper)
				var col:=LIGHT if upper else CLOUD
				var mode:=5 if upper else 0
				if j in [0,1]:
					col=TITANIUM.lerp(SILVER,.69)
					mode=2
				if j==8 and i>=2: col=STEEL
				if (not tail and i>=rows.size()-3) or (tail and i==rows.size()-2):
					col=RED if i==rows.size()-2 else LIGHT
					mode=3
				skin([p0,p1,p2,p3],[
					wing_normal(rows,i,t,side,upper),wing_normal(rows,i+1,t,side,upper),
					wing_normal(rows,i+1,u,side,upper),wing_normal(rows,i,u,side,upper)],col,mode)
	var end:Array=rows.back()
	for j in range(steps.size()-1):
		face(wing_point(end,steps[j],side,true),wing_point(end,steps[j+1],side,true),
			wing_point(end,steps[j+1],side,false),wing_point(end,steps[j],side,false),
			Vector3.RIGHT*side,RED if not tail else BLUE)

func wing_normal(rows:Array,i:int,t:float,side:float,upper:bool) -> Vector3:
	var row:Array=rows[i]
	var span:=wing_point(rows[mini(i+1,rows.size()-1)],t,side,upper)-wing_point(rows[maxi(0,i-1)],t,side,upper)
	var chord:=wing_point(row,minf(t+.002,1.),side,upper)-wing_point(row,maxf(t-.002,0.),side,upper)
	return chord.cross(span).normalized()*(side if upper else -side)

func fin(s:float) -> void:
	# Taller canted tail with sculpted root fairing and distinct rudder gap.
	var rows:=[[1.26,.13,3.48,6.04,.177],[1.39,.51,3.34,6.11,.153],
		[1.44,.92,3.72,6.04,.114],[1.54,1.58,4.08,5.96,.088],
		[1.67,2.19,4.49,5.87,.063],[1.72,2.51,4.68,5.82,.037],
		[1.75,2.73,4.845,5.77,.018],[1.753,2.77,4.978,5.68,.011]]
	var cuts:=[0.,.12,.32,.53,.69,.728,.76,.83,1.]
	for side in [-1,1]:
		for i in range(rows.size()-1):
			for j in range(cuts.size()-1):
				var color:=BLUE.lerp(ICE,.26) if j<5 else ICE
				if j==5: color=color.darkened(.46)
				if (i==2 and j==1) or (i==3 and j==2) or (i==4 and j==3) or (i==5 and j==4): color=LIGHT
				if i>=5 and j<=3: color=RED
				face(fin_point(rows[i],cuts[j],s,side),
					fin_point(rows[i+1],cuts[j],s,side),fin_point(rows[i+1],cuts[j+1],s,side),
					fin_point(rows[i],cuts[j+1],s,side),Vector3(s*side,-.13*side,.025),color)
	for row in rows.slice(0,rows.size()-1):
		var next:Array=rows[rows.find(row)+1]
		for v in [0.,1.]:
			face(fin_point(row,v,s,1),fin_point(next,v,s,1),fin_point(next,v,s,-1),fin_point(row,v,s,-1),
				Vector3(0,0,2.*v-1.),BLUE)
	var top:Array=rows.back()
	face(fin_point(top,0.,s,1),fin_point(top,1.,s,1),fin_point(top,1.,s,-1),fin_point(top,0.,s,-1),Vector3.UP,RED)

func fin_point(row:Array,v:float,s:float,side:float) -> Vector3:
	return Vector3(s*(row[0]+side*row[4]*(.12+sin(PI*sqrt(v))*.88)),row[1],lerpf(row[2],row[3],v))

func wheel(p:Vector3,r:float,w:float) -> void:
	var rim:=r*.55
	var xx:=Vector3.RIGHT
	for k in [-1,1]:
		var s:=float(k)
		tube(p+xx*s*w*.12,p+xx*s*w*.62,r,r,RUBBER,20,3)
		tube(p+xx*s*w*.62,p+xx*s*w,r,r*.88,RUBBER,20,3)
		tube(p+xx*s*w,p+xx*s*(w+.021),rim,rim*.82,SILVER,16)
		tube(p+xx*s*(w+.021),p+xx*s*(w+.034),rim*.81,rim*.79,STEEL,16)
		tube(p+xx*s*(w+.034),p+xx*s*(w+.052),rim*.31,rim*.30,SILVER,12)
		for i in 7:
			var a:=TAU*i/7
			var edge:=Vector3(0,cos(a),sin(a))
			var hub:=p+xx*s*(w+.038)
			ribbon(hub+edge*rim*.28,hub+edge*rim*.76,.014,xx*s,SILVER,2)

const RUBBER=Color("24252a")

func gear() -> void:
	for k in [-1,1]:
		var s:=float(k)
		var p:=Vector3(1.48*s,-1.18,1.71)
		var base:=Vector3(1.13*s,-.48,1.29)
		tube(base,base.lerp(p,.62),.091,.091,STEEL,10)
		tube(base.lerp(p,.57),p,.064,.052,SILVER,10)
		tube(Vector3(1.08*s,-.55,2.08),p,.05,.043,STEEL,8)
		wheel(p,.38,.134)
		face(Vector3(1.85*s,-.26,1.19),Vector3(1.68*s,-.887,1.39),Vector3(1.66*s,-.872,1.91),Vector3(1.78*s,-.24,2.05),
			Vector3(s,-.25,0),CLOUD)
		face(Vector3(1.841*s,-.25,1.19),Vector3(1.67*s,-.872,1.39),Vector3(1.65*s,-.857,1.91),Vector3(1.77*s,-.23,2.05),
			Vector3(-s,.25,0),RED.darkened(.28))
	var f:=Vector3(0,-1.25,-4.82)
	tube(Vector3(0,-.31,-4.66),Vector3(0,-.88,-4.76),.076,.072,SILVER,10)
	tube(Vector3(0,-.82,-4.76),f,.051,.046,STEEL,9)
	tube(Vector3(0,-.47,-4.08),f,.049,.044,SILVER,8)
	for s in [-1,1]:
		wheel(f+Vector3(.115*s,0,0),.31,.085)
		tube(Vector3(.17*s,-.29,-4.64),Vector3(.22*s,-.48,-4.73),.07,.059,LIGHT,8,4)
		face(Vector3(.271*s,-.27,-4.22),Vector3(.298*s,-.70,-4.12),Vector3(.299*s,-.71,-3.66),
			Vector3(.277*s,-.262,-3.51),Vector3(s,0,0),CLOUD)

func airframe(parent:Node3D) -> MeshInstance3D:
	var material:=ShaderMaterial.new()
	material.shader=preload("res://art/display_jet.gdshader")
	b=Batch.new()
	fuselage()
	for k in [-1,1]:
		var s:=float(k)
		nacelle(s)
		wing([[.63,.21,-4.58,3.38,.168],[1.02,.23,-4.14,3.40,.188],
			[1.53,.25,-3.24,3.13,.174],[2.17,.226,-2.19,2.71,.151],[2.86,.20,-1.67,2.56,.124],
			[3.82,.164,-1.02,2.37,.094],[4.92,.147,-.13,2.14,.067],
			[5.63,.143,.45,2.04,.041],[5.91,.143,.725,1.89,.027],
			[6.01,.142,.846,1.73,.018],[6.065,.143,.973,1.59,.012]],s,false)
		fin(s)
		tube(Vector3(5.97*s,.16,1.05),Vector3(6.116*s,.166,1.40),.049,.037,RED if s<0. else Color("55c18e"),10,4)
	gear()
	b.attach(parent,material)
	b=Batch.new()
	for s in [-1.,1.]:
		wing([[.85,.11,-1.10,1.14,.083],[1.32,.112,-.79,1.26,.086],
			[2.11,.117,-.20,1.32,.066],[2.80,.127,.32,1.34,.05],
			[3.15,.128,.64,1.27,.027],[3.26,.127,.81,1.16,.014]],s,true)
	var controls:MeshInstance3D=b.attach(parent,material)
	controls.position=Vector3(0,.006,5.68)
	b=null
	return controls
