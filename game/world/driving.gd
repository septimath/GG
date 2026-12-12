extends RefCounted
## Compact horizontal arcade simulation. Metres, seconds, forward = local -Z.
## The direction the tyres point and the direction of travel remain independent.
const Pack=preload("res://art/vehicle_pack.gd")
const SPORT=2
# Sedan, 4x4, sports coupé, pickup. Extents omit the mirrors.
const HALF_LENGTH=[2.33,2.4,2.21,2.57]
const HALF_WIDTH=[.94,1.005,.982,1.]
const EYE=[1.22,1.50,1.06,1.47]
const POWER=[6.7,5.6,9.3,5.4]
const TOP=[39.,34.,49.,36.]
const WHEELBASE=[2.72,2.84,2.56,3.10]
const GRIP=[9.4,8.5,11.8,7.7]
const MASS=[1.42,2.,1.32,2.14]
var velocity:=Vector2.ZERO
var steer:=0.
var braking:=false
var drifting:=false
var nitro:=false
var reserve:=1.
var damage:=0.
var roll:=0.
var dive:=0.
var yaw_rate:=0.
var _cooldown:=0.
var _charge_delay:=0.
var _skid:=0.
var _arm_boost:=true

func park():
	velocity=Vector2.ZERO
	steer=0.
	yaw_rate=0.
	roll=0.
	dive=0.
	_skid=0.
	braking=false
	drifting=false
	nitro=false

func reset():
	park()
	reserve=1.
	damage=0.
	_cooldown=0.
	_charge_delay=0.
	_arm_boost=true

func meter(speed:float,model:int)->String:
	var gear="R" if speed<-.15 else "D"
	var tag="ДРИФТ" if drifting else ("N2O %d%%"%roundi(reserve*100.) if model==SPORT else "")
	if damage>.03: tag+="  УР.%d%%"%roundi(damage*100.)
	return "  %03d км/ч  %s  %s  "%[roundi(velocity.length()*3.6),gear,tag]

func step(g,dt:float,throttle:float,turn:float,hand:bool,boost:bool):
	var model:int=g.ui.settings.model
	var season:int=g.ui.settings.season
	var wet:bool=g.ui.settings.get("weather",1) in [3,5]
	var road:=.65 if season>=3 else (.83 if wet else 1.)
	if model==1: road=lerpf(road,1.,.30)
	var before:float=g.speed
	# Keep movement under 34 cm between probes even at low frame rates.
	var count:=maxi(1,ceili(dt*maxf(60.,(velocity.length()+2.)/.34)-.0001))
	var h:=dt/count
	for i in count:
		_cooldown=maxf(0.,_cooldown-h)
		var forward:=Vector2.UP.rotated(-g.car_yaw)
		var longitudinal:=forward.dot(velocity)
		var km:=absf(longitudinal)
		var brake:=throttle*longitudinal<-.1
		braking=brake or hand
		steer=move_toward(steer,turn,h*(5.2 if absf(turn)<.1 or turn*steer<0. else 3.4))
		_skid=move_toward(_skid,1. if hand and km>4. else 0.,h*(4.6 if hand else 2.85))
		# A battery cannot cycle every other frame when Shift remains held.
		if not boost or reserve>.24: _arm_boost=true
		nitro=model==SPORT and boost and _arm_boost and throttle>0. and longitudinal>2. and not hand and reserve>0.
		if nitro:
			reserve=maxf(0.,reserve-h*.27)
			if reserve<=0.: _arm_boost=false
			_charge_delay=1.35
		else:
			_charge_delay=maxf(0.,_charge_delay-h)
			if _charge_delay<=0.: reserve=minf(1.,reserve+h*.09)
		var change:=0.
		if brake:
			change=move_toward(longitudinal,0.,h*13.8*road)-longitudinal
		elif throttle!=0.:
			var power:float=(POWER[model] if throttle>0. else 4.)*road
			if nitro: power+=8.7
			var cap:float=(TOP[model]+(13. if nitro else 0.)) if throttle>0. else 10.
			change=throttle*power*(1.-.78*minf(1.,km/cap)**2)*h
			if km>=cap: change=-signf(longitudinal)*minf(km-cap,4.7*h)
		velocity+=forward*change
		var drag:=.28+velocity.length_squared()*.00072
		if not throttle: drag+=.54
		if hand: drag+=6.8 if throttle<=0. or km<5. else 4.7
		velocity=velocity.move_toward(Vector2.ZERO,drag*h)
		var lock:=.54/(1.+.0063*km*km)
		var desired:float=longitudinal/WHEELBASE[model]*tan(steer*lock)
		desired*=lerpf(road,1.,.35)*(1.+_skid*.96)
		yaw_rate=lerpf(yaw_rate,clampf(desired,-1.85,1.85),1.-exp(-h*(10.-_skid*5.)))
		var rotation:=yaw_rate*h
		var front:=forward.rotated(-rotation)
		var side:=Vector2(-front.y,front.x)
		var slip:=velocity.dot(side)
		var grip:float=GRIP[model]*road*lerpf(1.,.14,_skid)
		velocity-=side*slip*(1.-exp(-h*grip))
		drifting=absf(slip)>1.65 and _skid>.08
		var q:Vector2=g.p+velocity*h
		var wall:=Vector2.ZERO
		if velocity.length_squared()>.0001 or absf(rotation)>.0001:
			wall=_world_contact(g,q,front,side,model)
		if wall!=Vector2.ZERO:
			_impact(g,wall,front,model,velocity.dot(wall))
			yaw_rate*=.42
			continue
		if _agent_contact(g,q,front,model): continue
		g.car_yaw+=rotation
		g.yaw+=rotation
		g.p=q
	g.car_pos=g.p
	g.speed=velocity.dot(Vector2.UP.rotated(-g.car_yaw))
	var ease:=1.-exp(-dt*8.)
	dive=lerpf(dive,clampf((g.speed-before)/maxf(dt,.001)*.002,-.041,.025),ease)
	roll=lerpf(roll,clampf(-yaw_rate*g.speed*.004,-.074,.074),ease)
	g.audio.pitch_scale=clampf(.78+absf(g.speed)*.06+(.2 if nitro else 0.),.65,3.4)

func pose(g):
	var forward:=Vector2.UP.rotated(-g.car_yaw)
	var right:=Vector2(-forward.y,forward.x)
	var wheelbase:float=WHEELBASE[g.ui.settings.model]
	var half_axle:=forward*(wheelbase*.5)
	var grade:float=g.region.altitude(g.car_pos+half_axle)-g.region.altitude(g.car_pos-half_axle)
	var cross_grade:float=g.region.altitude(g.car_pos+right)-g.region.altitude(g.car_pos-right)
	g.car.rotation=Vector3(atan2(grade,wheelbase)+dive,g.car_yaw,atan2(cross_grade,2.)+roll)
	Pack.animate(g.car,minf(.085,g.get_process_delta_time()) if g.driving and not g.ui.options.visible else 0.,
		g.speed,steer,braking,g.lamp.visible,nitro)

# Front bumper, plus swept flanks when steering/slipping. The collision API is
# shared with walking, including water, trees, bus stops, and street lighting.
func _world_contact(g,q:Vector2,front:Vector2,side:Vector2,model:int)->Vector2:
	var nose:Vector2=front*signf(velocity.dot(front))*HALF_LENGTH[model]
	var center:=q+nose
	if not g.region.contains(q) or not g.region.contains(center): return velocity.normalized()
	var span:Vector2=side*(HALF_WIDTH[model]-.09)
	for offset in [0.,1.,-1.,.5,-.5]:
		var probe:Vector2=center+span*offset
		if g.city.obstacle(probe): return (probe-q).normalized()
	var sideways:=velocity.dot(side)
	if absf(sideways)>.06 or absf(yaw_rate)>.04:
		for s in [-1.,1.]:
			var edge:Vector2=q+span*s
			# Tail swings out on the opposite side of the steering arc.
			if s*sideways<0. and absf(yaw_rate)<.04: continue
			for i in 10:
				var probe:Vector2=edge+front*HALF_LENGTH[model]*(i*.2-1.)
				if g.city.obstacle(probe): return side*s
	return Vector2.ZERO

func _impact(g,normal:Vector2,front:Vector2,model:int,closing:float):
	if closing<=0.: return
	var vn:=maxf(velocity.dot(normal),0.)
	velocity=(velocity-normal*vn)*.74-normal*minf(2.8,closing*.17)
	if closing<3. or _cooldown>0.: return
	_cooldown=.24
	var dent:=clampf((closing-2.)/(31.*sqrt(MASS[model])),.04,.38)
	damage=minf(1.,damage+dent)
	Pack.dent(g.car, dent, Vector2(front.cross(normal),-front.dot(normal)))

# NPC body colliders are capsules, so we catch buses along their flanks too.
func _agent_contact(g,q:Vector2,front:Vector2,model:int)->bool:
	var span:Vector2=front*(HALF_LENGTH[model]-HALF_WIDTH[model]+.07)
	for a in g.traffic.agents:
		if q.distance_squared_to(a.pos)>81.: continue
		var dir:Vector2=a.route[0].direction_to(a.route[1])
		var length:=4.12 if a.bus else (0. if a.kind else 1.36)
		var radius:=1.19 if a.bus else (.28 if a.kind else .91)
		var pair:PackedVector2Array=Geometry2D.get_closest_points_between_segments(q-span,q+span,a.pos-dir*length,a.pos+dir*length)
		if pair[0].distance_squared_to(pair[1])>pow(HALF_WIDTH[model]+radius,2): continue
		var normal:=pair[0].direction_to(pair[1])
		if normal==Vector2.ZERO: normal=q.direction_to(a.pos)
		if normal==Vector2.ZERO: normal=front
		var closing:=velocity.dot(normal)
		if a.kind:
			if closing<1.2 or a.has("impact") or a.get("recovered",0.)>0.: continue
			_bump(g,a,normal,closing)
			velocity*=.89
			continue
		# Treat a dwelling or previously stopped vehicle as stationary.
		var other:Vector2=(a.pos-a.get("prev_pos",a.pos))/maxf(.001,a.get("prev_dt",.016))
		closing-=clampf(other.dot(normal),-a.speed,a.speed)
		if closing<.01: continue
		if not a.has("impact"): _bump(g,a,normal,closing)
		_impact(g,normal,front,model,closing*(1.17 if a.bus else .87))
		return true
	return false

func _bump(g,a,normal:Vector2,closing:float):
	var scale:=clampf(closing*.075,.3,1.)
	var offset:=normal*(.85 if a.kind else (.18 if a.bus else .46))*scale
	if g.city.obstacle(a.pos+offset): offset=Vector2.ZERO
	a.impact={"pos":a.pos,"rot":a.node.rotation,"basis":a.node.basis,"elapsed":0.,"normal":normal,
		"offset":offset,"scale":scale,"duration":2.25 if a.kind else .83}
	if a.kind and a.node is MeshInstance3D and a.node.mesh:
		a.impact.mesh=a.node.mesh
		a.node.mesh=_fold_limbs(a.node.mesh)
	elif not a.bus and closing>3. and a.node is MeshInstance3D and a.node.mesh:
		# Traffic shares its meshes; a material override isolates this accident.
		var mat=a.node.mesh.surface_get_material(0)
		if mat is ShaderMaterial and mat.shader==Pack.Finish:
			if not a.node.material_override: a.node.material_override=mat.duplicate()
			var local:Vector2=(-normal).rotated(a.node.rotation.y)
			var dent:=Vector4(maxf(0.,-local.y),maxf(0.,local.y),maxf(0.,-local.x),maxf(0.,local.x))
			a.node.material_override.set_shader_parameter(&"damage",dent*scale*.43)

# MeshInstance3D pedestrians are batched, not skeletons. Bend arms and knees
# once in a private copy and stop the walking shader until they get up.
func _fold_limbs(mesh):
	if mesh.get_surface_count()!=1: return mesh
	var arrays=mesh.surface_get_arrays(0)
	var stride=arrays[Mesh.ARRAY_TEX_UV2]
	if stride==null: return mesh
	var verts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	for i in verts.size():
		if absf(stride[i].x-13.)>.1 or absf(stride[i].y)>2.5: continue
		var point:=verts[i]
		var hand:=absf(stride[i].y)>1.5
		var pivot:=Vector3(point.x,.46 if not hand else 1.32,0.)
		var angle:float=(.52+.22*signf(stride[i].y)) if hand else -.7
		if hand or point.y<.46: verts[i]=pivot+(point-pivot).rotated(Vector3.RIGHT,angle)
		stride[i]=Vector2(4,0)
	arrays[Mesh.ARRAY_VERTEX]=verts
	arrays[Mesh.ARRAY_TEX_UV2]=stride
	var bent=ArrayMesh.new()
	bent.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	bent.surface_set_material(0,mesh.surface_get_material(0))
	return bent

# Called once per agent before advancing its route. Pausing the route keeps
# recovery deterministic even when the path spans two loaded cells.
func recover_agent(g,a,dt:float)->bool:
	if not a.kind:
		a.prev_pos=a.pos
		a.prev_dt=dt
	if a.get("recovered",0.)>0.: a.recovered=maxf(0.,a.recovered-dt)
	if not a.has("impact"): return false
	var hit=a.impact
	hit.elapsed+=dt
	var t:float=minf(1.,hit.elapsed/hit.duration)
	if t>=1.:
		a.node.basis=hit.basis
		a.pos=hit.pos
		a.node.position=g.region.point(a.pos,.07 if a.kind else .16)
		if hit.has("mesh"): a.node.mesh=hit.mesh
		if a.kind: a.recovered=1.5
		a.erase("impact")
		return false
	var settle:=1.-smoothstep(.59,1.,t)
	var launch:=1.-exp(-13.*t)
	a.pos=hit.pos+hit.offset*launch*settle
	if a.kind:
		var slump:float=clampf(launch+.15*sin(t*24.)*exp(-5.*t),0.,1.)*settle
		var axis:=Vector3(hit.normal.y,0.,-hit.normal.x)
		var lean:=Basis(axis,slump*(1.17+.28*hit.scale))
		a.node.basis=lean*hit.basis
		a.node.position=g.region.point(a.pos,.07+slump*.15)
	else:
		var wobble:float=sin(t*12.)*exp(-4.2*t)*hit.scale
		a.node.rotation=hit.rot+Vector3(.06,.12,.04)*wobble
		a.node.position=g.region.point(a.pos,.16+.04*absf(wobble))
	return true

func free_space(g,pos:Vector2,front:Vector2,model:int)->bool:
	var span:Vector2=Vector2(-front.y,front.x)*(HALF_WIDTH[model]-.09)
	for k in 11:
		var center:Vector2=pos+front*HALF_LENGTH[model]*(k*.2-1.)
		if not g.region.contains(center): return false
		for offset in [0.,1.,-1.,.5,-.5]:
			if g.city.obstacle(center+span*offset): return false
	return true
