extends RefCounted
## Original road vehicles for EarthWalk. Coordinates are metres; forward is -Z,
## origin is the centre of the ground footprint. Each silhouette, axle location
## and cabin is authored separately. Mount only on spawn or a paint/model change.
const Batch=preload("res://world/batch.gd")
const Coach=preload("res://art/coachwork.gd")
const Windscreen=preload("res://art/windscreen.gdshader")
const Finish=preload("res://art/vehicle_finish.gdshader")
const Special=preload("res://art/special_vehicles.gd")
const FORMULA=4
const TRUCK=5
const RALLY=6
const NAMES=["Седан","Внедорожник","Спорткар","Пикап","Болид","Самосвал 6×4","Ралли-хэтчбек"]
const EYES=[Vector3(-.382,1.22,-.16),Vector3(-.382,1.50,-.16),Vector3(-.382,1.06,-.16),
	Vector3(-.382,1.47,-.16),Vector3(0.,.862,-.022),Vector3(-.592,2.536,-2.683),Vector3(-.384,1.24,-.16)]
const DRIVER_SCALE=[.929,1.029,.821,1.026,.804,1.012,.933]
const TRACK_HALF=[.819,.884,.861,.879,.838,1.022,.844]
const DISC=[.636,.566,.742,.574,.695,.591,.677]
const HALF_WIDTH=[.94,1.005,.982,1.,1.03,1.253,.979]
const HALF_LENGTH=[2.33,2.40,2.21,2.57,2.654,3.816,1.975]
const RADIUS=[.333,.388,.34,.387,.357,.532,.342]
const AXLES=[[-1.40,1.38],[-1.42,1.43],[-1.33,1.34],[-1.58,1.57],[-1.65,1.742],[-2.397,1.367,2.763],[-1.254,1.266]]
# Windshield foot, front roof, rear roof, tail glass foot, belt and roof.
const CABINS=[[-1.24,-.427,.716,1.603,.949,1.464],
	[-1.23,-.598,1.56,2.134,1.087,1.789],
	[-1.268,-.284,.487,1.655,.858,1.229],
	[-1.198,-.65,.651,.883,1.103,1.752],
	[-.488,-.275,.501,.672,.571,1.117],
	[-3.654,-3.36,-1.597,-1.584,2.071,3.038],
	[-1.18,-.536,1.085,1.748,.953,1.438]]
const TYRE=Color("181d24")
const GRILLE=Color("121923")
const TRIM=Color("323b44")
const BRIGHT=Color("c7d0d6")
const SATIN=Color("82929e")
const GLASS=Color("183043")
const WHITE=Color("e9f8ff")
const RED=Color("e21827")
const UP=Vector3.UP
const SIDE=Vector3.RIGHT
const BACK=Vector3.BACK
var kind:int
var paint:Color
var w:float
var zmax:float
var radius:float
var detail:bool
var axles:Array
var cab:Array
var shell=Batch.new()
var panes=Batch.new()
var wheel=Batch.new()
var profile:Array

static func mount(car:MeshInstance3D, color:Color, model:int):
	var vehicle=new()
	vehicle.make(color,model,true)
	vehicle.install(car)
	car.set_meta(&"paint",color)

static func traffic(color:Color,model:int) -> ArrayMesh:
	var vehicle=new()
	vehicle.make(color,model,false)
	if model in [FORMULA,TRUCK]: return Special.traffic_lods(vehicle)
	return Coach.traffic_lods(vehicle)

static func navigate(car,region,pos:Vector2,yaw:float):
	if not car.has_meta(&"road_pack"): return
	var kit=car.get_meta(&"road_pack")
	if not kit.has("nav"):
		kit.mat.set_shader_parameter(&"atlas",region.atlas)
		kit.mat.set_shader_parameter(&"map_half",region.HALF)
		kit.nav=true
	kit.mat.set_shader_parameter(&"nav",Vector4(pos.x,pos.y,cos(yaw),sin(yaw)))

static func seat(person:MeshInstance3D,model:int):
	var stature:float=DRIVER_SCALE[model]
	person.scale=Vector3.ONE*stature
	person.position=EYES[model]+Vector3(0.,-1.251*stature,.174)
	var actor=preload("res://art/person.gd")
	actor.drive(person,0.,0.)
	person.material_override.set_shader_parameter(&"sitting",1.)
	person.material_override.set_shader_parameter(&"piloting",1.)

static func animate(car:MeshInstance3D,dt:float,speed:float,steer:float,braking:bool,headlights:bool,nitro:bool,dive:=0.,roll:=0.):
	if not car.has_meta(&"road_pack"): return
	var kit=car.get_meta(&"road_pack")
	kit.spin=fposmod(kit.spin-speed*dt/kit.radius,TAU)
	var heading=clampf(steer,-1.39,1.39)*.48
	kit.mat.set_shader_parameter(&"dash",Vector2(heading*3.,clampf(absf(speed)*.1,0.,4.48)))
	for part in kit.parts:
		part.layers=car.layers
		if part.has_meta(&"axle"):
			var axle=part.get_meta(&"axle")
			# Keep the contact patches on the road while the sprung body pitches.
			part.position.y=kit.radius+part.position.z*sin(dive)-part.position.x*sin(roll)
			part.basis=Basis(UP,heading if axle==0 else 0.)*Basis(SIDE,kit.spin)*Basis.from_scale(Vector3(part.get_meta(&"tread"),1.,1.))
	var lights=Vector4(float(headlights),float(braking),float(speed< -.42),float(nitro))
	if kit.lights!=lights:
		kit.mat.set_shader_parameter(&"lamps",lights)
		kit.lights=lights

# Input direction is local XZ from the car toward the point of contact.
# Creases accumulate on the correct end of this car only, without modifying
# shared traffic meshes, and clear with a new mount (R / new vehicle).
static func dent(car:MeshInstance3D,severity:float,direction:Vector2):
	if not car.has_meta(&"road_pack") or severity<=0.: return
	var kit=car.get_meta(&"road_pack")
	var v=Vector2.UP if direction.is_zero_approx() else direction.normalized()
	var hit=Vector4(maxf(0.,-v.y),maxf(0.,v.y),maxf(0.,-v.x),maxf(0.,v.x))
	var centers=Vector4(clampf(v.x*1.92,-.9,.9),clampf(v.x*1.92,-.9,.9),clampf(v.y,-.84,.84),clampf(v.y,-.84,.84))
	for i in 4:
		if hit[i]<.08: continue
		kit.crease[i]=lerpf(kit.crease[i],centers[i],severity/(severity+kit.damage[i]*.62))
	kit.mat.set_shader_parameter(&"crease",kit.crease)
	kit.damage=(kit.damage+hit*clampf(severity,0.,1.)).clamp(Vector4.ZERO,Vector4.ONE)
	kit.mat.set_shader_parameter(&"damage",kit.damage)

func steering_center():
	if kind==TRUCK: return Vector3(-.592,2.274,-3.052)
	if kind==FORMULA: return Vector3(0.,.656,-.324)
	return Vector3(-.382,cab[4]-.016,cab[0]+.537)

func material():
	var mat=ShaderMaterial.new()
	mat.shader=Finish
	mat.set_shader_parameter(&"size_xz",Vector2(w,zmax))
	mat.set_shader_parameter(&"hub",steering_center())
	mat.set_shader_parameter(&"belt",maxf(cab[4],.71))
	mat.set_shader_parameter(&"gear",Vector4(axles[0],axles[1],radius,radius*DISC[kind]))
	return mat

func install(car):
	if car.has_meta(&"road_pack"):
		for child in car.get_meta(&"road_pack").parts:
			car.remove_child(child)
			child.queue_free()
	var mat=material()
	mat.set_shader_parameter(&"damage",Vector4.ZERO)
	car.mesh=shell.mesh(mat)
	var parts=[]
	if panes.count>0:
		var glazing=ShaderMaterial.new()
		glazing.shader=Windscreen
		var glass=MeshInstance3D.new()
		glass.mesh=panes.mesh(glazing)
		glass.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		car.add_child(glass)
		parts.append(glass)
	var rims=wheel.mesh(material())
	for i in axles.size():
		for side in [-1,1]:
			var tire=MeshInstance3D.new()
			tire.mesh=rims
			tire.position=axle_point(side,i)
			tire.set_meta(&"axle",i)
			var width=1.
			if kind==TRUCK: width=1.29 if i==0 else 1.74
			if kind==FORMULA: width=1.245 if i==0 else 1.49
			tire.set_meta(&"tread",width)
			tire.scale.x=width
			car.add_child(tire)
			parts.append(tire)
	for child in parts: child.layers=car.layers
	car.set_meta(&"road_pack",{"model":kind,"crease":Vector4.ZERO,"parts":parts,"mat":mat,"spin":0.,"damage":Vector4.ZERO,"radius":radius,"lights":Vector4.ZERO})

func make(color:Color,model:int,near:bool):
	kind=clampi(model,0,NAMES.size()-1)
	paint=color
	detail=near
	w=HALF_WIDTH[kind]
	zmax=HALF_LENGTH[kind]
	radius=RADIUS[kind]
	axles=AXLES[kind]
	cab=CABINS[kind]
	if kind in [FORMULA,TRUCK]:
		if detail:
			if kind==FORMULA: Special.formula(self)
			else: Special.truck(self)
			Coach.wheel(self)
		else: Special.traffic(self)
		return
	# Longitudinal stations: distance, fractional beam, shoulder height.
	profile=[
		[[-2.33,.84,.708],[-2.18,.952,.814],[-1.65,1.,.921],[-1.16,.997,.96],[.58,.99,.986],[1.5,1.,1.012],[2.16,.968,.968],[2.33,.875,.862]],
		[[-2.40,.905,.942],[-2.25,.978,1.036],[-1.65,1.,1.103],[-1.03,1.,1.09],[1.31,1.,1.11],[2.15,.995,1.115],[2.40,.91,1.035]],
		[[-2.21,.822,.568],[-2.04,.968,.678],[-1.45,1.,.849],[-1.08,.988,.856],[.15,.948,.843],[1.28,1.,.931],[1.98,.988,.871],[2.21,.88,.768]],
		[[-2.57,.895,.954],[-2.4,.983,1.037],[-1.8,1.,1.134],[-1.11,.992,1.118],[.7,.986,1.139],[1.1,1.,1.122],[2.4,.99,1.123],[2.57,.922,1.071]],
		[],[],
		[[-1.975,.811,.667],[-1.841,.924,.771],[-1.393,.987,.875],[-1.131,.962,.953],
			[.188,.946,.94],[.926,.978,.993],[1.372,1.,1.037],[1.775,.955,1.019],[1.975,.912,.944]]
	][kind]
	if detail: contour()
	body()
	cabin()
	ends()
	if detail:
		if kind==RALLY: Special.rally(self)
		else: signature()
		Coach.wheel(self)
	else:
		for side in [-1,1]:
			for i in 2: rim(shell,axle_point(side,i))

func face(b,a,c,d,e,col,tag=4,normal=Vector3.ZERO):
	b.tint=col
	b.kind=Vector2(tag,0)
	var n=(d-a).cross(c-a).normalized() if normal==Vector3.ZERO else normal
	if n.is_zero_approx(): n=(e-a).cross(d-a).normalized()
	# Keep vertex normals and clockwise triangle winding in agreement.
	if (d-a).cross(c-a).dot(n)<0.: b.quad(e,d,c,a,n)
	else: b.quad(a,c,d,e,n)

func box(p,x,y,z,col,angle=0.):
	shell.box(p,Vector3(x,y,z),col,angle)

func stroke(p:Vector3,q:Vector3,thick:float,col,tag=4,b=null):
	if b==null: b=shell
	var along=p.direction_to(q)
	var u=along.cross(SIDE if absf(along.y)>.94 else UP).normalized()*(thick*.5)
	var v=along.cross(u)
	var section=[u+v,v-u,-u-v,u-v]
	for i in 4:
		var a=section[i-1]
		var c=section[i]
		face(b,p+a,p+c,q+c,q+a,col,tag,(a+c).normalized())

# Centripetal highlight lines on the fenders. Keep the original anchors for
# low-poly traffic and add three rounded transitions at each full-size end.
func contour():
	for end in [-1.,1.]:
		var i=0 if end<0. else profile.size()-1
		var row=profile[i]
		var next=profile[1 if end<0. else -2]
		var dz=absf(next[0]-row[0])
		var factor=.024 if kind in [1,3] else .044
		row[1]-=factor
		for w in [.13,.37,.73]:
			var u=sqrt(w)
			var point=[row[0]-end*dz*w,lerpf(row[1],next[1],u),lerpf(row[2],next[2],u)]
			if end<0.: i+=1
			profile.insert(i,point)
	# A rising belt and a softer tumblehome over both wheel shoulders.
	var out=[]
	for k in profile.size()-1:
		var a=profile[k]
		var b=profile[k+1]
		out.append(a)
		if b[0]-a[0]<.255: continue
		var start=profile[maxi(0,k-1)]
		var finish=profile[mini(profile.size()-1,k+2)]
		var splits=2 if kind==3 and b[0]-a[0]<1.8 else 4
		for j in range(1,splits):
			var t=float(j)/splits
			var pt=[lerpf(a[0],b[0],t)]
			for h in [1,2]:
				var da=(b[h]-start[h])/(b[0]-start[0])*(b[0]-a[0])
				var db=(finish[h]-a[h])/(finish[0]-a[0])*(b[0]-a[0])
				var s=t*t*(3.-2.*t)
				pt.append(clampf(lerpf(a[h],b[h],s)+t*(1.-t)*((1.-t)*da-t*db),minf(a[h],b[h])-.008,maxf(a[h],b[h])+.008))
			out.append(pt)
	out.append(profile[-1])
	profile=out

func shape(z:float) -> Vector2:
	for i in range(1,profile.size()):
		var a=profile[i-1]
		var c=profile[i]
		if z<=c[0]+.001:
			var t=clampf((z-a[0])/(c[0]-a[0]),0.,1.)
			return Vector2(w*lerpf(a[1],c[1],t),lerpf(a[2],c[2],t))
	return Vector2(w*profile[-1][1],profile[-1][2])

func axle_point(side,i):
	return Vector3(side*(TRACK_HALF[kind]+(.036 if kind==TRUCK and i==0 else 0.)),radius,axles[i])

func body():
	var sill=[.195,.299,.156,.284,0.,0.,.184][kind]
	var stations=[]
	for row in profile: stations.append(row[0])
	if detail: stations.append_array([cab[0]+.025,cab[3]-.119])
	var arc=radius+.048
	var steps=26 if detail else 5
	for z in axles:
		for k in range(steps+1): stations.append(z+arc*cos(PI*k/steps))
		stations.append(z-arc-.024)
		stations.append(z+arc+.024)
	stations.sort()
	var prev=[]
	var gradient=Vector2.ZERO
	var last=-100.
	for z in stations:
		if absf(z-last)<.00001: continue
		var a=shape(z)
		var slope=(shape(z+.109)-shape(z-.109))/.218
		var x=a.x
		var y=a.y
		var delta=minf(absf(z-axles[0]),absf(z-axles[1]))
		var arch=delta<=arc+.00001
		var base=radius+sqrt(maxf(0.,arc*arc-delta*delta)) if arch else sill
		var row=[]
		for side in [-1,1]:
			var s=side*x
			var edge=side*(x-.024 if arch else x-.077)
			var col=[Vector3(edge,base,z),Vector3(s*.989,lerpf(base,y,.206),z),Vector3(s*1.002,lerpf(base,y,.734),z),
				Vector3(s,y-.065,z),Vector3(s*.959,y,z),Vector3(s*.733,y+.029,z),Vector3(0,y+.045,z)]
			if detail:
				var flare=1.-smoothstep(arc-.04,arc+.294,delta)
				col[1].x=s*(.977+.018*flare)
				col[2].x=s*(1.003+.026*flare)
				col[3].x=s*(.989+.021*flare)
				col.insert(2,Vector3(s*(.987+.023*flare),lerpf(base,y,.533),z))
				col.insert(5,Vector3(s*.991,y-.025,z))
				col.insert(7,Vector3(s*.873,y+.022,z))
				col.insert(9,Vector3(s*.614,y+.043,z))
				col.insert(10,Vector3(s*.31,y+.048,z))
			if kind==3 and z>.855:
				for k in range(7 if detail else 5,col.size()): col[k].y=y-.014
			row.append(col)
			var j=0 if side<0 else 1
			if prev.is_empty(): continue
			for i in range(1,col.size()):
				if detail and i>=8 and last>=cab[0]+.0249 and z<=cab[3]-.1189: continue
				var color=paint
				if i==1: color=paint.darkened(.152) if kind in [0,2] else TRIM
				if i==2: color=paint.darkened(.041)
				if kind==3 and z>1. and i>=(7 if detail else 5): color=TYRE
				Coach.panel(self,col,prev[j],i,side,color,4 if color==TYRE or color==TRIM else 0,gradient,slope)
			var inner=Vector3(side*.616,base,z)
			face(shell,prev[j][0],col[0],inner,Vector3(side*.616,prev[j][0].y,last),TYRE)
			if detail and not arch and delta>arc+.03:
				stroke(col[0],prev[j][0],.033,TRIM)
		# Use the actual section to seal the ends. A flat rectangle left
		# triangular holes where the bumper tapers into the sills.
		if absf(absf(z)-zmax)<.001:
			for j in range(1,row[0].size()):
				face(shell,row[0][j-1],row[1][j-1],row[1][j],row[0][j],paint,0,BACK*signf(z))
		last=z
		gradient=slope
		prev=row
	box(Vector3(0,sill+.042,0),1.25,.082,zmax*1.88,TYRE)
	for side in [-1,1]:
		for z in axles:
			var pt=Vector3(side*w,radius,z)
			var lip=.065 if kind in [1,3] else .03
			var start=UP.rotated(SIDE,-PI*.5)
			for k in range(1,steps+1):
				var end=UP.rotated(SIDE,PI*(k*1./steps-.5))
				face(shell,pt+start*arc,pt+end*arc,pt+end*(arc+lip),pt+start*(arc+lip),TRIM if kind in [1,3] else paint,0,SIDE*side)
				start=end
			if detail:
				Coach.liner(self,side,z,arc,sill)
				for sign_z in [-1,1]:
					stroke(pt+BACK*sign_z*(arc+lip*.48),pt+BACK*sign_z*(arc+lip*.48)-UP*(radius-sill),lip,TRIM if kind in [1,3] else paint)
		if kind in [1,3]:
			box(Vector3(side*(w-.025),sill+.015,0),.132,.067,1.78,TRIM)
			if detail: box(Vector3(side*(w+.04),sill+.044,0),.024,.019,1.62,BRIGHT)

func cabin():
	var front=cab[0]
	var top=cab[1]
	var back=cab[2]
	var boot=cab[3]
	var sill=cab[4]
	var roof=cab[5]
	var base_w=w*[.94,.952,.927,.94,0.,0.,.914][kind]
	var top_w=w*[.758,.862,.734,.857,0.,0.,.798][kind]
	var window=panes if detail else shell
	for side in [-1,1]:
		var s=float(side)
		var a=Vector3(s*base_w,sill,front)
		var b=Vector3(s*top_w,roof-.062,top)
		var c=Vector3(s*top_w,roof-.062,back)
		var d=Vector3(s*base_w,sill+.022,boot)
		# A-, B- and C-pillars bound individually tapered side windows.
		var e=Vector3(0,sill+.019,front-.043)
		var f=Vector3(0,roof-.017,top-.084)
		var g=Vector3(0,roof-.017,back+.061)
		var h=Vector3(0,sill+.041,boot+.031)
		var nf=Vector3(0,top-front,-(roof-sill)).normalized()
		var nr=Vector3(0,boot-back,roof-sill).normalized()
		var ns=Vector3(s,.25,0).normalized()
		if detail:
			Coach.pane(self,a,e,f,b,nf,.011)
			Coach.pane(self,d,c,g,h,nr,.014)
			Coach.pane(self,a,b,c,d,ns,.013)
		else:
			face(window,a,e,f,b,GLASS,1,nf)
			face(window,d,c,g,h,GLASS,1,nr)
			face(window,a,b,c,d,GLASS,1,ns)
		# Painted upper body shell closes the gap to the curved shoulder.
		for k in 6:
			var u=a.lerp(d,k/6.)
			var v=a.lerp(d,(k+1)/6.)
			var left=shape(u.z)
			var right=shape(v.z)
			face(shell,u,v,Vector3(right.x*s*.961,right.y-.012,v.z),Vector3(left.x*s*.961,left.y-.012,u.z),paint,0,SIDE*s)
		for pair in [[a,b],[c,d]]:
			stroke(pair[0],pair[1],.077,paint,0)
		stroke(a,d,.049,TRIM)
		if not detail: stroke(b,c,.084,paint,0)
		stroke(e,f.lerp(e,.92),.024,TRIM)
		stroke(a,e,.061,TRIM)
		stroke(d,h,.055,TRIM)
		stroke(b,f,.047 if detail else .076,paint,0)
		stroke(c,g,.051 if detail else .078,paint,0)
		if detail:
			for edge in [[a,b],[c,d],[b,c]]:
				stroke(edge[0]-SIDE*s*.016,edge[1]-SIDE*s*.016,.053,GRILLE)
			stroke(a.lerp(b,.053)+SIDE*s*.037,b.lerp(a,.055)+SIDE*s*.037,.012,TRIM)
			stroke(a+UP*.023,d+UP*.023,.027,TRIM)
		var rear_pillar=.159 if kind==0 else (.175 if kind==2 else .11)
		face(shell,d+SIDE*s*.006,c+SIDE*s*.006,c.lerp(b,rear_pillar)+SIDE*s*.006,d.lerp(a,rear_pillar)+SIDE*s*.006,paint,0,SIDE*s)
		if kind!=2:
			var divider=[.125,.054,.03,.127,0.,0.,.164][kind]
			stroke(a.lerp(d,(divider-front)/(boot-front)),b.lerp(c,(divider-top)/(back-top)),.102,GRILLE)
			if kind==1: stroke(a.lerp(d,.718),b.lerp(c,.779),.087,GRILLE)
		else:
			stroke(a.lerp(d,.61),b.lerp(c,.92),.075,TRIM)
		if detail: Coach.roof(self,b,f,g,c,s)
		else:
			# Slightly crowned roof with a longitudinal crease and a separate inset.
			var roof_side=b.lerp(f,.13)+UP*.05
			var roof_end=c.lerp(g,.13)+UP*.05
			face(shell,b,roof_side,roof_end,c,paint,0,Vector3(s*.6,.8,0))
			face(shell,roof_side,f+UP*.039,g+UP*.039,roof_end,paint,0,UP)
			face(shell,b,f,f+UP*.039,roof_side,paint,0)
			face(shell,c,g,g+UP*.039,roof_end,paint,0)
		if not detail:
			var tip=a+Vector3(s*.148,.137,.212)
			box(tip,.211,.109,.124,paint,s*.17)
			for z in ([.1] if kind==2 else [.1,.862]):
				var mid=Vector3(s*(shape(z).x+.004),sill-.109,z-.13)
				face(shell,mid+UP*.014-BACK*.076,mid+UP*.014+BACK*.076,mid-UP*.014+BACK*.076,mid-UP*.014-BACK*.076,SATIN,2,SIDE*s)
			continue
		Coach.trim(self,s)
		var door_ends=[.12,.962] if kind in [0,1] else ([.63] if kind==2 else ([.326] if kind==RALLY else [.1,.58]))
		for z in door_ends:
			var pos=Vector3(s*shape(z-.14).x,sill-.119,z-.14)
			Coach.handle(self,pos,s)
		stroke(a+UP*.019,d+UP*.019,.017,BRIGHT,2)
		var mirror=a.lerp(d,.098)+UP*.093
		stroke(mirror,mirror+Vector3(s*.142,.041,.046),.045,TRIM)
		var outer=mirror+Vector3(s*.207,.047,.061)
		Coach.mirror(self,outer,s)
		for i in 2:
			var foot=e.lerp(a,.15+.43*i)
			stroke(foot+UP*.034,foot+UP*.041+Vector3(.34*s,0,.012),.019,GRILLE)
		if kind in [1,3]:
			# Roof bars on the SUV; tie-down rails on the pickup.
			var z1=top+.046 if kind==1 else boot+.059
			var z2=back-.043 if kind==1 else zmax-.08
			var x=s*(top_w*.794 if kind==1 else w*.886)
			var y=roof+.093 if kind==1 else sill+.134
			box(Vector3(x,y,(z1+z2)*.5),.05,.05,z2-z1,BRIGHT)
			for z in [z1,z2]: box(Vector3(x,y-.05,z),.055,.129,.107,TRIM)
		# Upholstery and headrests sit below the glass. Interior is in the
		# driven mesh only; distant traffic uses a single opaque window surface.
		var seat=Vector3(s*.388,sill-.165,.208)
		box(seat,.46,.54,.146,TRIM)
		box(seat+Vector3(0,.307,.022),.255,.136,.112,GRILLE)
		if kind in [0,1]:
			box(seat+BACK*.797,.618,.516,.13,TRIM)
			box(seat+Vector3(0,.29,.8),.252,.111,.094,GRILLE)
	if detail:
		box(Vector3(0,sill-.054,front+.18),1.52,.157,.42,GRILLE)
		Coach.cockpit(self)
		if kind==3:
			for i in range(-5,6):
				box(Vector3(i*.131,1.138,1.677),.029,.026,1.421,TRIM)
			box(Vector3(0,1.12,2.4),1.85,.084,.173,paint)
		if kind==2:
			for s in [-1,1]:
				box(Vector3(s*.72,.953,1.94),.045,.159,.087,GRILLE)
			box(Vector3(0,1.037,1.989),1.913,.049,.147,GRILLE)
			box(Vector3(0,1.062,2.054),1.898,.023,.021,paint)
		if kind==1:
			# A roof spoiler follows the top of the backlight.
			for i in [-1.,1.]:
				var top_edge=Vector3(i*.85,roof-.043,back+.025)
				var foot=Vector3(0.,roof+.02,back+.074)
				face(shell,foot,top_edge,top_edge+BACK*.244+UP*.019,foot+BACK*.199+UP*.02,paint,0,UP)
				stroke(foot+BACK*.199,top_edge+BACK*.244,.036,TRIM)
				stroke(top_edge,top_edge+BACK*.244,.036,paint,0)

func plate(y,z,s):
	box(Vector3(0,y,z),.553,.139,.028,GRILLE)
	box(Vector3(0,y,z+s*.017),.51,.111,.016,Color("d8dfe0"))
	if detail: Coach.registration(self,y,z,s)

# A planar luminous strip placed on the bumper, facing outwards.
func lens(x,y,z,dx,dy,col,tag,sgn):
	var p=Vector3(x,y,z)
	var a=SIDE*dx*.5
	var b=UP*dy*.5
	face(shell,p-a-b,p-a+b,p+a+b,p+a-b,col,tag,BACK*sgn)

func ends():
	var floor_y=[.202,.296,.162,.291,0.,0.,.185][kind]
	for side in [-1,1]:
		var end=side*zmax
		var section=shape(end)
		var x=section.x
		var y=section.y
		if detail: Coach.valance(self,side,floor_y,x)
		else: box(Vector3(0,floor_y+.041,end),x*1.954,.117,.075,TYRE)
		if side<0:
			var grille_height=[.214,.398,.158,.365,0.,0.,.238][kind]
			var gy=y-.148-grille_height*.48
			var grille_w=[.865,1.045,.927,1.104,0.,0.,1.009][kind]
			if detail:
				Coach.grille(self,grille_height,grille_w,gy,end)
			else:
				box(Vector3(0,gy,end-.018),grille_w+.041,grille_height+.038,.028,SATIN)
				box(Vector3(0,gy,end-.039),grille_w,grille_height,.022,GRILLE)
			plate(floor_y+(.166 if kind in [1,3] else .116),end-.093,-1.)
		else:
			plate(y-.243,end+.039,1.)
			if kind==3:
				box(Vector3(0,y-.125,end+.032),.396,.061,.071,TYRE)
			if detail:
				box(Vector3(0,floor_y+.112,end+.019),x*1.707,.039,.043,SATIN)
				for k in [-1,1]:
					box(Vector3(k*.506,floor_y+.053,end+.041),.225,.112,.053,SATIN)
					lens(k*.506,floor_y+.053,end+.069,.183,.081,GRILLE,8,1.)
					if kind==2:
						box(Vector3(k*.729,floor_y+.045,end+.02),.023,.124,.164,TYRE)
			lens(0,y-.12,end+.023,1.283,.021,RED,5,1.)
		for s in [-1,1]:
			var pos=Vector3(s*x*.746,y-.075,end+side*.035)
			var head_w=[.394,.398,.415,.315,0.,0.,.304][kind]
			var head_h=[.113,.169,.086,.165,0.,0.,.15][kind]
			if detail: Coach.optics(self,pos,head_w,head_h,s,side)
			else: box(pos,head_w,head_h,.051,GRILLE)
			var front=side<0
			var tint=WHITE if front else RED
			var tag=3 if front else 5
			if not detail:
				lens(pos.x,pos.y+head_h*.224,end+side*.066,head_w*.925,head_h*.222,tint,tag,side)
				lens(pos.x+s*head_w*.379,pos.y,end+side*.066,.037,head_h*.76,tint,tag,side)
			if detail:
				if kind in [1,3]:
					lens(s*x*.874,y-.226,end+side*.062,.086,.118,Color("ee8e2c") if front else RED,6 if front else 5,side)
				if front and kind in [1,3]:
					var fog=Vector3(s*x*.784,floor_y+.136,end-.073)
					box(fog,.219,.094,.035,TYRE)
					lens(fog.x,fog.y,end-.102,.141,.029,WHITE,3,-1.)
		if detail:
			# Paired body-colour chevrons, not an actual manufacturer's badge.
			for s in [-1,1]:
				stroke(Vector3(0,y-.108,end+side*.073),Vector3(s*.063,y-.054,end+side*.073),.017,BRIGHT,2)

func rim(b,p):
	var steps=8
	var disc=radius*DISC[kind]
	var width=.127
	var tread=radius*.946
	for j in steps:
		var u=UP.rotated(SIDE,j*TAU/steps)
		var v=UP.rotated(SIDE,(j+1)*TAU/steps)
		var l=p-SIDE*width*.827
		var r=p+SIDE*width*.827
		face(b,l+u*radius,r+u*radius,r+v*radius,l+v*radius,TYRE,4,(u+v).normalized())
		for s in [-1,1]:
			if s*p.x<0.: continue
			var n=SIDE*s
			var edge=p+n*width
			var inside=p+n*width*.827
			face(b,inside+u*radius,inside+v*radius,edge+v*tread,edge+u*tread,TYRE,4,(u+v+n*2).normalized())
			face(b,edge+u*tread,edge+v*tread,edge+v*disc,edge+u*disc,TYRE,4,n)
			var mid=edge+n*.002
			face(b,mid,mid+u*disc,mid+v*disc,mid,SATIN,13,n)

func signature():
	# Hood character lines run up the contour, not through the hood.
	var nose=-zmax
	var tail=zmax
	var rear_y=shape(tail).y
	for s in [-1,1]:
		var last=Vector3.ZERO
		for row in profile:
			var z=minf(cab[0],row[0])
			var point=Vector3(s*shape(z).x*(.68-.128*absf(z-nose)),shape(z).y+.044,z)
			if not last.is_zero_approx():
				stroke(last,point,.011,paint.darkened(.63),0)
			last=point
			if row[0]>=cab[0]: break
		# Wrap the headlamp and rear reflector around each bumper corner.
		for sign_z in [-1,1]:
			var p=sign_z*zmax
			var edge=shape(p)
			var q=p-sign_z*.114
			var q2=p-sign_z*.28
			var a=Vector3(s*(edge.x+.004),edge.y-.079,p)
			var c=Vector3(s*(shape(q2).x+.014),shape(q2).y-.071,q2)
			var color=WHITE if sign_z<0 else RED
			var tag=3 if sign_z<0 else 5
			var prev=a
			for fraction in [.18,.42,.72,1.]:
				var z1=lerpf(p,q,fraction)
				var corner=shape(z1)
				var edge_pt=Vector3(s*(corner.x*1.012),corner.y-.081,z1)
				face(shell,prev-UP*.042,prev+UP*.038,edge_pt+UP*.038,edge_pt-UP*.042,GRILLE,4,SIDE*s)
				stroke(prev+SIDE*s*.006,edge_pt+SIDE*s*.006,.021,color,tag)
				prev=edge_pt
			var beyond=q-sign_z*.136
			var cap=Vector3(s*shape(beyond).x*1.021,shape(beyond).y-.081,beyond)
			stroke(prev+SIDE*s*.006,cap,.018,color,tag)
			stroke(cap,c+SIDE*s*.012,.014,color,tag)
		# Recessed rocker panels. Three-dimensional splitters on the coupe;
		# textured bed steps and tail lamps on the pickup.
		if kind==2:
			var x=s*1.001
			var a=Vector3(x,.725,.813)
			var b=Vector3(x,.355,.704)
			var c=Vector3(x*.965,.403,.25)
			var d=Vector3(x*.965,.674,.197)
			face(shell,a,b,c,d,GRILLE,4,SIDE*s)
			face(shell,c,d,d-SIDE*s*.079,c-SIDE*s*.041,TRIM,4,-BACK)
			face(shell,a,d,d-SIDE*s*.079,a-SIDE*s*.062,paint,0,UP)
			face(shell,b,c,c-SIDE*s*.041,b-SIDE*s*.062,paint,0,-UP)
			stroke(a,b,.048,TRIM)
			stroke(c,d,.029,paint,0)
			for k in range(1,5):
				var t=k/5.
				var lift=SIDE*s*.014
				stroke(a.lerp(b,t)+lift,d.lerp(c,t)+lift,.014,TRIM)
			stroke(Vector3(x,.192,-.935),Vector3(x,.192,.923),.059,TYRE)
			# Narrow vent slats on either side of the bonnet.
			for j in 4:
				var z=nose+.355+j*.084
				var h=shape(z).y+.039
				stroke(Vector3(s*.299,h,z),Vector3(s*.529,h+.003,z+.028),.029,TRIM)
			var edge=Vector3(s*.778,.219,nose-.068)
			stroke(edge,edge+Vector3(s*.142,.025,.303),.045,GRILLE)
			stroke(Vector3(s*.316,.182,tail+.046),Vector3(s*.307,.348,tail+.055),.044,TYRE)
		elif kind==1:
			var pos=Vector3(s*.56,.84,tail+.035)
			box(pos,.133,.308,.052,GRILLE)
			for i in 3: lens(pos.x,.706+i*.064,tail+.074,.107,.041,RED,5,1.)
			for j in 3:
				var z=-.913+j*.071
				box(Vector3(s*shape(z).x,.855,z),.023,.085,.029,TRIM)
		elif kind==3:
			var x=s*.728
			box(Vector3(x,.884,tail+.048),.17,.339,.051,GRILLE)
			lens(x,.873,tail+.082,.128,.239,RED,5,1.)
			lens(x,.891,tail+.085,.125,.043,WHITE,7,1.)
			box(Vector3(x,.365,tail+.066),.364,.086,.165,TYRE)
			box(Vector3(x,.415,tail+.076),.308,.017,.127,SATIN)
			stroke(Vector3(s*w*.994,1.109,.826),Vector3(s*w*.988,.42,.835),.013,TRIM)
		else:
			stroke(Vector3(s*.917,.284,-.982),Vector3(s*.917,.284,.92),.029,SATIN,2)
			stroke(Vector3(s*.714,.646,tail+.02),Vector3(s*.638,.438,tail+.028),.015,TRIM)
		# Vary the location and proportions of the lower intakes by model.
		if kind in [0,2]:
			var yc=[.382,.0,.308,.0][kind]
			var vent=Vector3(s*.587,yc,nose-.056)
			box(vent,.253,.129,.124,GRILLE)
			for row in [-1,1]:
				box(vent+Vector3(0,row*.022,-.065),.214,.01,.015,TRIM)
			lens(vent.x,yc+.041,nose-.122,.201,.012,WHITE,3,-1.)
	if kind==2:
		box(Vector3(0,.177,nose-.065),1.649,.055,.137,TYRE)
		box(Vector3(0,.348,tail+.018),1.473,.177,.04,TRIM)
		for j in range(-2,3):
			box(Vector3(j*.122,.269,tail+.039),.024,.173,.146,TYRE)
	else:
		var high=cab[5]-.083
		var zz=cab[2]+.086
		box(Vector3(0,high,zz),.522,.046,.054,GRILLE)
		lens(0,high,zz+.031,.461,.026,RED,5,1.)
		if kind!=0:
			box(Vector3(0,.331,nose-.056),.944,.086,.087,SATIN)
			for i in range(-3,4):
				lens(i*.107,.331,nose-.101,.047,.046,TRIM,4,-1.)
			box(Vector3(0,rear_y-.396,tail+.016),1.416,.029,.035,TRIM)
		else:
			box(Vector3(0,.44,tail+.021),1.306,.024,.035,SATIN)
