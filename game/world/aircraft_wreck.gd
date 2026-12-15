extends Node3D
## Short, non-graphic arcade wreck: one fixed pool, no bodies or physics nodes.
const PARTS=10
const SMOKE=6
const DURATION=12.4
const FADE_AT=9.15
const FragmentShader=preload("res://art/wreck_dissolve.gdshader")
const Haze=preload("res://art/wreck_puff.gdshader")
const Fire=preload("res://art/wreck_fire.gdshader")
const COLORS=[
	[Color("d8a345"),Color("d99e36"),Color("9d6326"),Color("d2b56f")],
	[Color("6a92ac"),Color("8aabbf"),Color("263b47"),Color("a44846")]]
var age:=0.
var playback:=false
var last_tick:=0
var parts:Array[MeshInstance3D]=[]
var puffs:Array[MeshInstance3D]=[]
var burst:MeshInstance3D
var flare:MeshInstance3D
var flash:MeshInstance3D
var scale_fx:=1.
var is_car:=false
var panels:=[]
var wheel:Mesh
var launch_origin:=Vector3.ZERO
var heading:=Vector3.FORWARD
var velocities:=PackedVector3Array()
var spins:=PackedVector3Array()
var positions:=PackedVector3Array()
var at_rest:=PackedByteArray()
var region
var city

func init_pool():
	for i in PARTS:
		panels.append(shard_mesh(i))
		parts.append(add_piece(panels[i],FragmentShader))
	wheel=TorusMesh.new()
	wheel.rings=12
	wheel.ring_segments=6
	wheel.outer_radius=.69
	wheel.inner_radius=.29
	var sphere:=SphereMesh.new()
	sphere.radial_segments=10
	sphere.rings=5
	for i in SMOKE:
		puffs.append(add_piece(sphere,Haze))
	burst=add_piece(sphere,Fire)
	flare=add_piece(sphere,Fire)
	flash=add_piece(sphere,Fire)
	velocities.resize(PARTS)
	spins.resize(PARTS)
	positions.resize(PARTS)
	at_rest.resize(PARTS)
	hide()

func add_piece(mesh:Mesh,shader:Shader)->MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.mesh=mesh
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material:=ShaderMaterial.new()
	material.shader=shader
	node.material_override=material
	add_child(node)
	return node

# Torn asymmetric shells: three panel shapes and two tapered body profiles.
func shard_mesh(index:int)->ArrayMesh:
	var outline=[
		[Vector2(-.66,-1.),Vector2(.51,-1.19),Vector2(.78,-.36),Vector2(.53,.67),Vector2(.12,1.02),Vector2(-.66,.39)],
		[Vector2(-1.26,-.36),Vector2(.16,-.71),Vector2(.92,-.18),Vector2(1.17,.40),Vector2(-.22,.31),Vector2(-.47,.67)],
		[Vector2(-.48,-.40),Vector2(.03,-.70),Vector2(.69,-.21),Vector2(.23,.65),Vector2(-.17,.30),Vector2(-.59,.44)]][0 if index<2 else (1 if index<5 else 2)]
	# The two largest pieces retain the outline of a broken wing and tail.
	if index==0:
		outline=[Vector2(-1.54,.14),Vector2(-.66,-.21),Vector2(1.43,-.84),Vector2(1.32,-.07),Vector2(-.316,.39),Vector2(-1.32,.42)]
	elif index==1:
		outline=[Vector2(-.67,-1.39),Vector2(.4,-1.13),Vector2(.82,-.117),Vector2(.56,1.141),Vector2(-.4,1.282),Vector2(-.59,.364)]
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in outline.size():
		var a:Vector2=outline[i]
		var b:Vector2=outline[(i+1)%outline.size()]
		var pa:=Vector3(a.x,sin(i*1.3)*.13,a.y)
		var pb:=Vector3(b.x,sin(((i+1)%outline.size())*1.3)*.13,b.y)
		var lip:=Vector3.UP*(.09 if index>=2 else .18)
		tri(st,pa,Vector3(.09,.43 if index<2 else .19,.04),pb)
		tri(st,pb,Vector3(.08,-.21,.05),pa)
		tri(st,pa,pb,pb-lip)
		tri(st,pb-lip,pa-lip,pa)
	st.generate_normals()
	return st.commit()

func tri(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3):
	for point in [a,b,c]:
		st.set_uv(Vector2(point.x,clampf(point.y+.4,0.,1.)))
		st.add_vertex(point)

func start(region_,city_,center:Vector3,fwd:Vector3,kind:int,approach_speed:=0.,wall_hit:=false,paint:=Color.TRANSPARENT,magnitude:=1.):
	if parts.is_empty(): init_pool()
	region=region_
	city=city_
	launch_origin=center
	heading=Vector3(fwd.x,0.,fwd.z).normalized()
	if heading.length_squared()<.5: heading=Vector3.FORWARD
	var side:=heading.cross(Vector3.UP)
	var forward_impulse:=minf(13.,approach_speed*.054)
	scale_fx=magnitude
	is_car=paint.a>.1
	var size_factor:float=(1.25 if kind==1 else .94)*scale_fx
	age=0.
	last_tick=Time.get_ticks_usec()
	playback=true
	show()
	for i in PARTS:
		var phase:=i*2.40
		var width:float=[2.15,1.67,1.93,1.73,1.25,.87,.72,.58,.43,.32][i]
		var lateral:=sin(phase)
		var longitudinal:=cos(phase)
		positions[i]=center+side*lateral*(.88+width*.36)+heading*longitudinal*(.93+width*.25)+Vector3.UP*(.24+longitudinal*.28)
		var spread:=(8.2+float(i)*.89)*sqrt(scale_fx)
		var drift:float=-6.3 if wall_hit else forward_impulse
		velocities[i]=side*lateral*spread+heading*(longitudinal*spread+drift)+Vector3.UP*(1.9+absf(lateral)*6.2+float(i%3)*1.15)
		spins[i]=Vector3(.64+lateral*1.2,.58+longitudinal*1.6,lateral*1.65)
		at_rest[i]=0
		var node:=parts[i]
		node.mesh=wheel if is_car and i in [3,4] else panels[i]
		node.position=positions[i]
		node.rotation=Vector3(phase*.6,.3+phase*.4,phase*.3)
		node.scale=Vector3(width,width*.75,width*1.16)*size_factor
		var tint:Color=COLORS[mini(1,kind)][i%4]
		if is_car:
			tint=paint
			if i in [3,4]:
				node.scale=Vector3.ONE*.51
				tint=Color("222427")
		if not is_car and i==0: node.scale.x*=1.26
		node.show()
		var mat:=node.material_override as ShaderMaterial
		mat.set_shader_parameter("surface_color",tint.lerp(Color("2d2824"),.12+float(i%3)*.12))
		mat.set_shader_parameter("presence",1.)
		mat.set_shader_parameter("spark",.8 if i>=5 else .12)
	for i in SMOKE:
		puffs[i].hide()
		puffs[i].material_override.set_shader_parameter("tint",Color("484953").lerp(Color("96918a"),float(i)*.12))
		puffs[i].material_override.set_shader_parameter("warm",Color("fdab61"))
	burst.position=center
	burst.scale=Vector3.ONE*3.7*scale_fx
	burst.material_override.set_shader_parameter("phase",0.)
	burst.material_override.set_shader_parameter("intensity",1.)
	burst.show()
	flare.position=center+Vector3.UP*.36
	flare.scale=Vector3(2.6,2.2,2.6)*scale_fx
	flare.material_override.set_shader_parameter("phase",.09)
	flare.material_override.set_shader_parameter("intensity",.94)
	flare.show()
	flash.position=center+Vector3.UP*.7
	flash.scale=Vector3(4.1,1.46,4.1)*scale_fx
	flash.material_override.set_shader_parameter("phase",.04)
	flash.material_override.set_shader_parameter("intensity",1.8)
	flash.show()
	print("EW WRECK on ",kind," ",center)

func _process(_delta:float):
	if not playback: return
	# Engine simulation time can be throttled below real time in WebGL.
	# Time the cosmetic expiry from a monotonic clock anyway.
	var now:=Time.get_ticks_usec()
	var elapsed:=float(now-last_tick)*.000001
	last_tick=now
	# A first-use WebGL compile can stall for seconds. Keep the initial
	# flash visible for at least one presented frame, even on a cold driver.
	advance(minf(elapsed,.06) if age<.085 else elapsed)

func advance(delta:float):
	if not playback: return
	age+=delta
	if age>=DURATION:
		playback=false
		hide()
		print("EW WRECK cleared")
		return
	# Substep with actual elapsed render time, including software WebGL:
	# a slower renderer must not dissolve still-falling parts prematurely.
	var movement:=minf(delta,1.25)
	var frame_steps:=maxi(1,ceili(movement/.075))
	for _i in frame_steps:
		advance_debris(movement/float(frame_steps))
	var life:=1.-smoothstep(FADE_AT,DURATION,age)
	for i in PARTS:
		var node:=parts[i]
		var mat:=node.material_override as ShaderMaterial
		mat.set_shader_parameter("presence",life)
		mat.set_shader_parameter("spark",(1.-smoothstep(.05,1.25,age))*(.63 if i>=5 else .12))
	if age<.27:
		flash.scale=Vector3(1.,.186,1.)*(3.2+age*40.)*scale_fx
		flash.material_override.set_shader_parameter("intensity",1.8*(1.-smoothstep(.0,.27,age)))
	else: flash.hide()
	var fire_time:=1.22
	if age<fire_time:
		var flame:float=clampf(age/fire_time,0.,1.)
		burst.position=launch_origin+Vector3.UP*(age*.94)
		burst.scale=Vector3(1.16,1.08,1.)*(3.7+age*11.3)*scale_fx
		burst.material_override.set_shader_parameter("phase",flame)
		burst.material_override.set_shader_parameter("intensity",.96*(1.-smoothstep(.12,1.,flame)))
		flare.position=launch_origin+Vector3.UP*(age*2.28+.36)-heading*age*.54
		flare.scale=Vector3(.86,1.32,.93)*(2.7+age*7.8)*scale_fx
		flare.material_override.set_shader_parameter("phase",minf(1.,flame+.15))
		flare.material_override.set_shader_parameter("intensity",.92*(1.-smoothstep(.08,.84,flame)))
	elif age<4.76:
		burst.hide()
		var lit:=1.-smoothstep(2.1,4.76,age)
		flare.position=positions[0]+Vector3.UP*.47*scale_fx
		flare.scale=Vector3(1.29,1.85+.29*sin(age*19.),1.26)*scale_fx*lit
		flare.material_override.set_shader_parameter("phase",.43+.22*sin(age*12.))
		flare.material_override.set_shader_parameter("intensity",lit*.85)
	else:
		burst.hide()
		flare.hide()
	for i in SMOKE:
		var t:=age-float(i)*.185
		if t<0.:
			continue
		var puff:=puffs[i]
		puff.show()
		var source:=launch_origin
		# Mix the initial bloom with light trails on the major falling pieces.
		if i>=4:
			source=positions[i-4]-velocities[i-4]*minf(t*.27,.64)
		puff.position=source+Vector3(sin(i*2.4)*t*.67,t*(1.02+i*.095),cos(i*2.4)*t*.53)-heading*(.6+float(i)*.46+t*.52)
		puff.scale=Vector3(1.,.82+.09*i,1.)*(3.75+.79*t)*scale_fx
		var mat:=puff.material_override as ShaderMaterial
		mat.set_shader_parameter("glow",1.-smoothstep(.07,.76,t))
		mat.set_shader_parameter("opacity",(.50-i*.044)*smoothstep(0.,.38,t)*(1.-smoothstep(2.7,8.7,t))*life)

func advance_debris(step:float):
	for i in PARTS:
		var node:=parts[i]
		if not at_rest[i]:
			velocities[i].y-=16.1*step
			var next:=positions[i]+velocities[i]*step
			var q:=Vector2(next.x,next.z)
			var ground:float=region.altitude(q)+.17+node.scale.x*.15
			var wall=city.obstacle(q,false)
			if wall and next.y<ground+float(wall[3])+.15:
				var roof:=ground+float(wall[3])+.15
				if positions[i].y>=roof:
					ground=roof
				else:
					velocities[i].x*=-.28
					velocities[i].z*=-.28
					next.x=positions[i].x
					next.z=positions[i].z
			if next.y<=ground:
				next.y=ground
				if absf(velocities[i].y)<2.5:
					at_rest[i]=1
					node.rotation.x*=.2
					node.rotation.z*=.3
				else:
					velocities[i].y=minf(2.65,-velocities[i].y*.26)
				velocities[i].x*=.55
				velocities[i].z*=.55
			positions[i]=next
			node.position=next
			node.rotation+=spins[i]*step

# Search only the local, already streamed ground. Offset from both building
# polygons and street props; leave room for the player's first steps.
static func nearby_ground(g,hit:Vector2,away:Vector2,last:Vector2,allow_outside:=false)->Vector2:
	var backward:=away.normalized()
	if backward.length_squared()<.5: backward=Vector2.DOWN
	# Prefer slightly to the side of the inbound line so the debris flies
	# past the player, rather than obscuring the whole eye-level view.
	for distance in [11.,14.,18.,24.,32.,42.,54.,69.,90.,118.,146.,7.]:
		for degrees in [37.,-37.,58.,-58.,12.,-12.,84.,-84.,0.,124.,-124.,180.]:
			var point:Vector2=hit+backward.rotated(deg_to_rad(degrees))*distance
			if clear_ground(g,point,allow_outside):
				return point
	if clear_ground(g,last,allow_outside): return last
	# Rare giant parcels: walk back along the inbound segment, not to a pad.
	for distance in range(150,401,8):
		var point:=hit+backward*float(distance)
		if clear_ground(g,point,allow_outside): return point
	return last

static func clear_ground(g,p:Vector2,allow_outside:=false)->bool:
	var id:=Vector2i((p/256.).floor())
	if not g.city.loaded.has(id) or g.city.loaded[id].far or (not allow_outside and not g.region.contains(p)): return false
	for offset in [Vector2.ZERO,Vector2.LEFT*.72,Vector2.RIGHT*.72,Vector2.UP*.72,Vector2.DOWN*.72]:
		if g.city.obstacle(p+offset): return false
	return true
