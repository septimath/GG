extends RefCounted
## Each model is a single draw. UV2 keeps the actor's four joint groups
## compatible with the existing traffic contact and recovery poses.
const Batch=preload("res://world/batch.gd")
const ShaderBody=preload("res://art/person.gdshader")
const RUBBER=Color("25282e")
const SOLE=Color("dedbd6")
var b=Batch.new()
var detail=false

# Smooth, elliptical garment and anatomy sections: y, radius X, radius Z, centre Z.
func cut(x,rows,col,n=9):
	var count=n if detail else 6
	b.tint=col
	b.kind=Vector2(4,0)
	for i in count:
		var a=TAU*i/count
		var d=TAU*(i+1)/count
		var prev=Vector3.ZERO
		var edge=Vector3.ZERO
		for j in rows.size():
			var r=rows[j]
			var u=Vector3(x+cos(a)*r[1],r[0],r[3]+sin(a)*r[2])
			var v=Vector3(x+cos(d)*r[1],r[0],r[3]+sin(d)*r[2])
			if j:
				var normal=(u-prev).cross(edge-prev).normalized()
				b.quad(prev,u,v,edge,normal)
			if j==0: b.tri(Vector3(x,r[0],r[3]),u,v)
			if j==rows.size()-1: b.tri(Vector3(x,r[0],r[3]),v,u)
			prev=u
			edge=v

func patch(x,y,z,w,h,d,col,angle=0.):
	b.box(Vector3(x,y,z),Vector3(w,h,d),col,angle)

func build(color,variant,player):
	detail=player
	var k=variant%6
	var skin=Color(["d79c76","9c664b","e1b692","915c43","bc8466","d49b76"][k])
	var hair=Color(["3c2c28","302623","77442d","24201f","634735","423029"][k])
	var jeans=Color(["30415a","484b50","776c60","303842","465957","30333d"][k])
	var trim=color.darkened(.34)
	var w=[.207,.184,.218,.195,.173,.201][k]
	var coat=k in [1,4]
	cut(0,[[.806,.156,.111,.014],[.9,.175,.132,.01],[.985,.153,.12,.002]],jeans)
	cut(0,[[.77 if coat else .913,.186,.146,.02],[1.005,.166,.126,.015],[1.09,.171,.138,.006],[1.276,w,.148,.0],[1.365,w+.012,.126,.008],[1.441,.105,.098,.018]],color,16)
	cut(0,[[1.393,.073,.068,.0],[1.565,.066,.07,-.002]],skin.darkened(.16))
	cut(0,[[1.382,.14,.131,.016],[1.471,.115,.108,.026]],trim)
	patch(0,1.162,-.139,.014,.494,.018,trim)
	for s in [-1,1]:
		patch(s*.09,1.017,-.109,.093,.117,.027,trim,-s*.33)
		if detail:
			patch(s*.055,1.317,-.144,.009,.186,.01,SOLE)
			patch(s*.055,1.223,-.144,.012,.029,.012,RUBBER)
			patch(s*.094,1.072,-.132,.106,.014,.029,SOLE,-s*.33)
	if k in [0,5]:
		var bag=Color("203743") if player else Color("554638")
		for s in [-1,1]:
			patch(s*.127,1.27,-.118,.043,.279,.04,bag)
			patch(s*.127,1.404,.014,.044,.039,.216,bag)
		cut(0,[[.935,.123,.059,.162],[1.01,.153,.091,.161],[1.302,.149,.083,.16],[1.377,.087,.05,.146]],bag,12)
		patch(0,1.094,.233,.217,.166,.052,bag.lightened(.09))
		patch(0,1.169,.263,.202,.014,.012,RUBBER)
		if detail:
			patch(0,1.267,.249,.084,.046,.013,Color("dfaf70"))
			patch(.075,1.148,.272,.012,.042,.012,Color("adb2b4"))
			for s in [-1,1]:
				patch(s*.122,1.123,.225,.014,.307,.013,RUBBER)
				patch(s*.135,1.016,.239,.032,.04,.018,SOLE)
	b.stride=3
	cut(0,[[1.505,.047,.059,-.062],[1.54,.084,.088,-.038],[1.622,.104,.113,-.018],[1.715,.097,.102,.0],[1.749,.068,.071,.0]],skin,16)
	cut(0,[[1.67,.107,.1,.016],[1.724,.12,.121,.005],[1.777,.096,.097,.012],[1.797,.047,.059,.017]],hair,16)
	cut(0,[[1.565,.084,.045,.058],[1.68,.106,.086,.033]],hair)
	if coat or k==5: cut(0,[[1.386,.105,.063,.086],[1.646,.111,.079,.053]],hair)
	if k==2:
		cut(0,[[1.694,.124,.138,-.003],[1.795,.082,.086,.01]],trim)
		patch(0,1.705,-.115,.184,.021,.187,trim)
	patch(0,1.596,-.131,.027,.048,.033,skin.darkened(.04))
	patch(0,1.558,-.127,.052,.008,.008,skin.darkened(.31))
	for s in [-1,1]:
		b.stride=3
		patch(s*.102,1.606,-.004,.024,.051,.037,skin)
		patch(s*.044,1.63,-.123,.025,.012,.013,hair)
		patch(s*.044,1.65,-.122,.041,.009,.01,hair,-s*.15)
		if detail:
			patch(s*.056,1.632,-.133,.006,.006,.003,SOLE)
			patch(s*.092,1.665,-.04,.02,.059,.053,hair)
			for i in 5: patch(s*(.012+i*.018),1.72-.005*i,-.104+i*.005,.023,.059,.047,hair.lightened(.018*i),s*.18)
		b.stride=s
		var x=s*.093
		cut(x,[[.449,.076,.082,-.028],[.56,.084,.091,-.022],[.78,.095,.108,0.],[.912,.091,.106,.009]],jeans,12)
		cut(x,[[.11,.053,.057,.012],[.287,.069,.076,.012],[.459,.075,.077,-.028],[.5,.073,.076,-.028]],jeans.darkened(.057),10)
		cut(x,[[.096,.064,.069,.012],[.151,.065,.064,.012]],jeans.darkened(.22))
		cut(x,[[.015,.073,.143,-.046],[.047,.074,.144,-.046]],SOLE,12)
		cut(x,[[.046,.072,.142,-.046],[.084,.072,.132,-.04],[.136,.059,.078,.014]],RUBBER,12)
		if detail:
			for i in 3: patch(x,.089+i*.009,-.117+i*.017,.076,.009,.013,SOLE)
			patch(x,.205,.077,.069,.092,.015,jeans.lightened(.072))
			patch(x,.112,.084,.036,.027,.013,color)
		b.stride=s*2
		x=s*(w+.038)
		cut(x,[[1.02,.065,.066,.016],[1.14,.072,.077,.018],[1.32,.084,.086,.0],[1.379,.062,.062,.004]],color)
		cut(x,[[.846,.052,.055,-.018],[.97,.061,.069,.004],[1.074,.068,.074,.016]],color.darkened(.06))
		cut(x,[[.814,.053,.06,-.019],[.867,.057,.055,-.015]],trim)
		cut(x,[[.686,.025,.038,-.043],[.743,.041,.059,-.038],[.834,.037,.041,-.021]],skin)
		patch(x-s*.032,.761,-.077,.029,.069,.03,skin)
		if detail:
			cut(x,[[1.17,.075,.081,.014],[1.2,.078,.081,.014]],SOLE)
			patch(x+s*.069,1.274,.01,.02,.076,.065,trim)
			for i in 4: patch(x,.704,-.075+i*.021,.056,.05,.017,skin)
	var mat=ShaderMaterial.new()
	mat.shader=ShaderBody
	var mesh=b.mesh(mat)
	mesh.custom_aabb=AABB(Vector3(-.58,-.16,-1.56),Vector3(1.16,2.53,3.12))
	return mesh

static func drive(body,phase,amount,run=0.,flight=0.,bank=0.,climb=0.):
	if not body.material_override:
		body.material_override=body.mesh.surface_get_material(0).duplicate()
	body.material_override.set_shader_parameter("motion",Vector4(phase,amount,run,flight))
	if flight>0.:
		body.material_override.set_shader_parameter("lean",bank)
		body.material_override.set_shader_parameter("climb",climb)
