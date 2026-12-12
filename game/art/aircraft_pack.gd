extends RefCounted
## Original arcade-only display aircraft. Unarmed, no external stores.
## Local -Z is the nose. Gear/skid contact is -1.56/-1.19 in local Y.
const Batch=preload("res://world/batch.gd")
const BLUE=Color("659abd")
const PALE=Color("a9cad5")
const INK=Color("213542")
const GLASS=Color("426c82")
const GLINT=Color("9bc2ce")
const METAL=Color("85949a")
const CREME=Color("eee9dc")
const RED=Color("b23e31")
const MUSTARD=Color("eab853")
const RUBBER=Color("252c32")

var b
var rotor:MeshInstance3D
var tail_rotor:MeshInstance3D
var control:MeshInstance3D
var rotor_rate:=0.0
var exhaust:MeshInstance3D

func build_exhaust(parent:Node3D) -> void:
	# Both nozzles share a low-overdraw, 12-triangle animated effect.
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in [-1.01,1.01]:
		for sector in 3:
			var side:=Vector3(cos(PI*sector/3.),sin(PI*sector/3.)*.77,0.)
			var base:=Vector3(x,-.15,6.26)
			var tail:=base+Vector3.BACK*6.6
			for corner in [0,1,2,0,2,3]:
				var uv:Vector2=[Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN][corner]
				surface.set_uv(uv)
				surface.add_vertex(base.lerp(tail,uv.y)+side*(2.*uv.x-1.)*lerpf(.39,.57,uv.y))
	exhaust=MeshInstance3D.new()
	exhaust.mesh=surface.commit()
	exhaust.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var effect:=ShaderMaterial.new()
	effect.shader=preload("res://art/jet_exhaust.gdshader")
	exhaust.material_override=effect
	exhaust.visible=false
	parent.add_child(exhaust)

func set_afterburner(strength:float) -> void:
	exhaust.visible=strength>.01
	if exhaust.visible: exhaust.material_override.set_shader_parameter("boost",strength)

func quad(a:Vector3,c:Vector3,d:Vector3,e:Vector3,n:Vector3,col:Color,kind:=4) -> void:
	b.kind=Vector2(kind,0)
	b.tint=col
	var normal:=n.normalized()
	if (d-a).cross(c-a).dot(normal)<0.0:
		b.quad(a,e,d,c,normal)
	else:
		b.quad(a,c,d,e,normal)

func line(a:Vector3,c:Vector3,r:float,col:Color,r2:=-1.0,sides:=8,kind:=4) -> void:
	var axis:=a.direction_to(c)
	var u:=axis.cross(Vector3.RIGHT if absf(axis.x)<.95 else Vector3.UP).normalized()
	var r_end:=r if r2<0.0 else r2
	for j in sides:
		var n:=u.rotated(axis,TAU*j/sides)
		var m:=u.rotated(axis,TAU*(j+1)/sides)
		quad(a+n*r,a+m*r,c+m*r_end,c+n*r_end,n+m,col,kind)
		b.tri(a,a+m*r,a+n*r)
		b.tri(c,c+n*r_end,c+m*r_end)

# Cross sections [Z, centre Y, half-width, half-height] form compound curves,
# while per-band colours follow the same mesh (no overlapping paint polygons).
func loft(rows:Array,x:float,colors:Array,sides:=20) -> void:
	for i in range(rows.size()-1):
		for j in sides:
			var a:float=TAU*j/sides
			var c:float=TAU*(j+1)/sides
			var mid:float=(a+c)*.5
			var paint:int=mini(int(float(j)*colors.size()/sides),colors.size()-1)
			var row:Array=rows[i]
			var col:Color=colors[paint]
			if row.size()>4:
				col=row[4][paint] if row[4] is Array else row[4]
			quad(section(row,x,a),section(rows[i+1],x,a),section(rows[i+1],x,c),section(row,x,c),Vector3(sin(mid),cos(mid),0),col)

func section(row:Array,x:float,v:float) -> Vector3:
	return Vector3(x+sin(v)*row[2],row[1]+cos(v)*row[3],row[0])

func prism(points:Array,normal:Vector3,h:float,top:Color,under:Color) -> void:
	var s:=normal.normalized()*h
	quad(points[0]+s,points[1]+s,points[2]+s,points[3]+s,normal,top)
	quad(points[0]-s,points[1]-s,points[2]-s,points[3]-s,-normal,under)
	var centre:Vector3=(points[0]+points[1]+points[2]+points[3])*.25
	for i in 4:
		var a:Vector3=points[i]
		var c:Vector3=points[(i+1)%4]
		quad(a-s,c-s,c+s,a+s,(a+c)*.5-centre,top.darkened(.18))

func wheel(p:Vector3,r:float,w:float) -> void:
	var ax:=Vector3.RIGHT
	line(p-ax*w,p+ax*w,r,RUBBER,r,16)
	for side in [-1,1]:
		var end:Vector3=p+ax*w*side
		line(end,end+ax*.035*side,r*.61,METAL,r*.49,12)
		line(end+ax*.03*side,end+ax*.045*side,r*.29,INK,r*.25,8)

func jet() -> void:
	loft([[-8,.04,.018,.022,INK],[-7.31,.01,.235,.19,INK],[-6.22,.09,.54,.37],
		[-4.77,.22,.75,.61],[-2.98,.26,1.05,.69],[-1.58,.22,1.38,.60],
		[.48,.13,1.55,.53],[2.82,.07,1.39,.39],[5.10,.02,.99,.225],[6.91,.02,.18,.105],
		[7.24,.01,.025,.025]],0,[PALE,BLUE,BLUE,INK,INK,BLUE,BLUE,PALE])
	# Smoked canopy with a painted seal, warm spine, and two reflections.
	loft([[-5.12,.63,.10,.018,INK],[-4.75,.71,.355,.27,GLASS],
		[-4.22,.805,.457,.412],[-3.58,.83,.482,.456],[-2.82,.81,.457,.39],
		[-2.36,.72,.34,.188,GLASS],[-2.13,.69,.062,.018,INK]],0,
		[GLINT,GLASS,INK,INK,INK,INK,GLASS,GLASS])
	for s in [-1,1]:
		var x:float=float(s)
		# Rendered inlet geometry, tapered shroud and nested ceramic-colour rings.
		loft([[-2.88,-.49,.49,.37,INK],[-2.65,-.55,.62,.43],[-1.77,-.54,.69,.48],
			[.12,-.42,.77,.57],[2.42,-.331,.75,.52],[4.61,-.259,.60,.44],
			[5.48,-.21,.55,.401,METAL],[6.14,-.165,.52,.377,INK],[6.28,-.15,.46,.34,METAL]],
			1.01*x,[PALE,BLUE,PALE,INK,INK,PALE,BLUE,PALE],20)
		line(Vector3(1.01*x,-.15,6.17),Vector3(1.01*x,-.15,6.29),.32,INK,.34,16)
		for j in 12:
			var phi:float=TAU*j/12
			var radial:=Vector3(sin(phi),.77*cos(phi),0)
			var p:=Vector3(1.01*x,-.16,5.48)+radial*.546
			line(p,p+Vector3(0,.01,.68)-radial*.032,.021,METAL,.011,4)
		# Separate upper and lower surfaces; angled edge and paint breaks read at chase distance.
		prism([Vector3(.82*x,.171,-3.17),Vector3(2.53*x,.13,-1.48),Vector3(2.87*x,.11,2.25),Vector3(.92*x,.16,3.38)],Vector3.UP,.102,BLUE,PALE)
		prism([Vector3(2.53*x,.13,-1.48),Vector3(5.93*x,.105,.87),Vector3(5.85*x,.09,1.72),Vector3(2.87*x,.11,2.25)],Vector3.UP,.075,BLUE,PALE)
		prism([Vector3(4.96*x,.106,.25),Vector3(5.93*x,.105,.87),Vector3(5.85*x,.09,1.72),Vector3(4.96*x,.10,1.87)],Vector3.UP,.079,CREME,PALE)
		prism([Vector3(5.61*x,.11,.674),Vector3(5.93*x,.105,.87),Vector3(5.85*x,.09,1.72),Vector3(5.61*x,.10,1.756)],Vector3.UP,.082,RED,RED)
		line(Vector3(2.86*x,.20,1.87),Vector3(4.89*x,.17,1.67),.012,INK,.012,4)
		line(Vector3(5.88*x,.118,1.18),Vector3(5.91*x,.118,1.37),.043,RED if s<0 else Color("58a880"),.039,8,5)
		# Canted fins, contrasting tip, and layered hinge break.
		var nr:=Vector3(x,-.17,0)
		prism([Vector3(1.30*x,.27,3.08),Vector3(1.72*x,2.81,4.67),
			Vector3(1.78*x,2.82,5.73),Vector3(1.37*x,.28,6.07)],nr,.062,BLUE,BLUE)
		prism([Vector3(1.65*x,2.38,4.40),Vector3(1.72*x,2.81,4.67),
			Vector3(1.78*x,2.82,5.73),Vector3(1.71*x,2.37,5.79)],nr,.069,RED,RED)
		line(Vector3(1.805*x,2.38,5.72),Vector3(1.404*x,.38,5.98),.014,INK,.014,4)
		# Open landing strut silhouettes with brake-hub layers.
		var p:=Vector3(1.47*x,-1.18,1.72)
		line(Vector3(1.05*x,-.43,1.63),p,.076,METAL,.062,8)
		line(Vector3(1.28*x,-.47,1.13),p,.04,INK,.036,7)
		wheel(p,.38,.131)
	line(Vector3(0,-.21,-4.86),Vector3(0,-1.25,-4.83),.087,METAL,.06,8)
	line(Vector3(0,-.39,-4.10),Vector3(0,-1.25,-4.83),.04,INK)
	for s in [-1,1]:
		wheel(Vector3(.105*s,-1.25,-4.83),.31,.085)

func heli() -> void:
	# Cabin profile: broad greenhouse, tapered tail, deep red belly stripe.
	loft([[-3.17,-.37,.05,.06,INK],[-2.91,-.32,.433,.271,RED],
		[-2.58,-.17,.665,.48,[GLASS,GLASS,RED,RED,RED,RED,GLASS,GLASS]],
		[-2.11,-.02,.792,.676,[GLASS,GLASS,RED,RED,RED,RED,GLASS,GLASS]],[-1.43,.07,.908,.815],[-.55,.073,.933,.828],
		[.44,.09,.918,.798],[1.18,.102,.755,.718],[1.62,.139,.547,.525],
		[2.03,.17,.367,.329],[2.26,.24,.237,.26]],0,
		[CREME,GLASS,RED,RED,RED,RED,GLASS,CREME],24)
	loft([[1.19,.20,.45,.375],[2.10,.24,.273,.255],[3.43,.29,.192,.195],
		[4.39,.39,.132,.137],[4.92,.62,.116,.121],[5.18,.879,.08,.082,RED],[5.31,.96,.025,.023,INK]],0,
		[CREME,CREME,RED,INK,INK,RED,CREME,CREME],16)
	loft([[-.99,.689,.22,.11,CREME],[-.61,.746,.424,.289],[-.04,.777,.493,.322],
		[.74,.794,.437,.275],[1.27,.75,.282,.147,METAL],[1.44,.773,.19,.102,INK]],0,[CREME,CREME,RED,INK,INK,RED,CREME,CREME],16)
	# Split windscreen dividers and door seams; all integrated into the static mesh.
	line(Vector3(0,.31,-2.567),Vector3(0,.64,-2.105),.023,INK,.023)
	line(Vector3(0,.64,-2.105),Vector3(0,.912,-1.395),.024,INK,.018)
	for s in [-1,1]:
		var side:=float(s)
		var upper:=[Vector3(.643*side,.532,-1.72),Vector3(.734*side,.579,-.73),Vector3(.743*side,.608,.51),Vector3(.591*side,.523,1.11)]
		var lower:=[Vector3(.788*side,-.04,-2.08),Vector3(.944*side,-.027,-.67),Vector3(.929*side,-.045,.53),Vector3(.767*side,-.09,1.14)]
		for i in 4:
			line(upper[i],lower[i],.026,INK,.024,6)
		for i in 3:
			line(upper[i],upper[i+1],.024,CREME,.023,6)
			line(lower[i],lower[i+1],.024,INK,.024,6)
		line(Vector3(.92*side,-.213,-.17),Vector3(.919*side,-.213,.08),.03,METAL,.026)
		# A cream service stripe, step and door-edge detailing.
		for edge in [[Vector3(.91*side,-.146,-1.43),Vector3(.936*side,-.146,-.55)],
			[Vector3(.936*side,-.146,-.55),Vector3(.922*side,-.142,.44)],
			[Vector3(.922*side,-.142,.44),Vector3(.751*side,-.102,1.18)],
			[Vector3(.751*side,-.102,1.18),Vector3(.535*side,-.045,1.63)]]:
			line(edge[0],edge[1],.023,CREME,.019,5)
		line(Vector3(.734*side,-.526,-.66),Vector3(.952*side,-.73,-.59),.038,METAL)
		line(Vector3(.952*side,-.73,-.59),Vector3(.952*side,-.73,.38),.045,INK,.042)
		line(Vector3(.952*side,-.73,.38),Vector3(.735*side,-.52,.44),.038,METAL)
		for i in 5:
			var z:=.45+i*.125
			line(Vector3(.399*side,.795,z),Vector3(.398*side,.931,z+.02),.018,INK,.014,5)
		# Curved skid tips and cross braces; middle run stays exactly at contact.
		var skid:=[Vector3(1.172*side,-.863,-2.49),Vector3(1.236*side,-1.034,-2.27),
			Vector3(1.276*side,-1.119,-1.95),Vector3(1.276*side,-1.119,1.42),
			Vector3(1.248*side,-1.09,1.71),Vector3(1.213*side,-.994,1.87)]
		for i in range(skid.size()-1):
			line(skid[i],skid[i+1],.071,INK,.071,12)
		for z in [-1.11,.89]:
			line(Vector3(.56*side,-.51,z),Vector3(.96*side,-.77,z),.078,CREME,.064)
			line(Vector3(.96*side,-.77,z),Vector3(1.276*side,-1.109,z),.064,CREME,.058)
		prism([Vector3(.12*side,.37,3.73),Vector3(1.06*side,.42,3.74),Vector3(.96*side,.41,4.27),Vector3(.10*side,.38,4.27)],Vector3.UP,.039,CREME,RED)
		line(Vector3(.991*side,.427,3.84),Vector3(1.018*side,.427,3.96),.038,RED if s<0 else Color("58a880"),.036,8,5)
	prism([Vector3(0,.41,4.47),Vector3(0,1.56,5.12),Vector3(0,1.55,5.36),Vector3(0,.51,5.31)],Vector3.RIGHT,.052,RED,CREME)
	line(Vector3(0,1.024,-.05),Vector3(0,1.584,-.05),.083,METAL,.079)
	line(Vector3(-.049,1.61,5.15),Vector3(-.183,1.001,5.14),.027,CREME,.041)
	line(Vector3(0,-.473,-2.69),Vector3(0,-.606,-2.86),.123,METAL,.092,12,6)

func build(parent:Node3D,mat:ShaderMaterial,type:int) -> void:
	b=Batch.new()
	if type==1:
		jet()
		b.attach(parent,mat)
		b=Batch.new()
		for s in [-1,1]:
			var x:=float(s)
			prism([Vector3(.80*x,0,-.32),Vector3(3.16*x,.13,.34),Vector3(3.22*x,.098,1.08),
				Vector3(.89*x,-.02,1.29)],Vector3.UP,.068,BLUE,PALE)
			line(Vector3(1.43*x,.062,1.14),Vector3(3.19*x,.15,1.05),.015,INK,.011,5)
		control=b.attach(parent,mat)
		control.position=Vector3(0,.006,5.68)
		build_exhaust(parent)
	else:
		heli()
		b.attach(parent,mat)
		b=Batch.new()
		line(Vector3.DOWN*.07,Vector3.UP*.122,.236,METAL,.169,12)
		for i in 3:
			var dir:=Vector3.RIGHT.rotated(Vector3.UP,TAU*i/3)
			var chord:=dir.cross(Vector3.UP)
			line(dir*.15,dir*.72,.076,METAL,.048,8)
			prism([dir*.43-chord*.142,dir*4.86-chord*.179,dir*4.91+chord*.123,dir*.55+chord*.145],Vector3.UP,.024,RUBBER,INK)
			prism([dir*4.78-chord*.177,dir*5.17-chord*.196,dir*5.21+chord*.061,dir*4.8+chord*.132],Vector3.UP,.022,MUSTARD,CREME)
		rotor=b.attach(parent,mat)
		rotor.position=Vector3(0,1.587,-.05)
		b=Batch.new()
		line(Vector3.ZERO,Vector3.LEFT*.16,.095,METAL,.068,10)
		for s in [-1,1]:
			prism([Vector3(-.105,.058*s,-.068),Vector3(-.113,.526*s,-.112),Vector3(-.112,.56*s,.035),
				Vector3(-.109,.077*s,.094)],Vector3.LEFT,.013,RUBBER,INK)
			prism([Vector3(-.114,.465*s,-.104),Vector3(-.115,.526*s,-.112),Vector3(-.115,.56*s,.035),
				Vector3(-.114,.487*s,.044)],Vector3.LEFT,.016,MUSTARD,RED)
		tail_rotor=b.attach(parent,mat)
		tail_rotor.position=Vector3(-.134,.988,5.11)
	b=null

func animate(dt:float,speed:float,throttle:float,turn:float,pitch:float) -> void:
	var blend:=1.-exp(-dt*8.)
	if rotor!=null:
		rotor_rate=lerpf(rotor_rate,4.5+throttle*21.+minf(speed,25.)*.26,1.-exp(-dt*2.2))
		rotor.rotation.y=fposmod(rotor.rotation.y+dt*rotor_rate,TAU)
		rotor.rotation.z=lerpf(rotor.rotation.z,-turn*.10,blend)
		rotor.rotation.x=lerpf(rotor.rotation.x,-pitch*.13,blend)
		tail_rotor.rotation.x=fposmod(tail_rotor.rotation.x-dt*rotor_rate*2.18,TAU)
	if control!=null:
		control.rotation.x=lerpf(control.rotation.x,-pitch*.19,blend)
