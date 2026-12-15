extends RefCounted
## Compact horizontal arcade simulation. Metres, seconds, forward = local -Z.
## The direction the tyres point and the direction of travel remain independent.
const Ped=preload("res://world/pedestrian.gd")
const Pack=preload("res://art/vehicle_pack.gd")
const SPORT=2
# Sedan, 4×4, coupé, pickup, formula racer, loaded tipper, rally hatch.
# Metres include bumper lips, but not mirrors. Masses are in tonnes.
const HALF_LENGTH=[2.45,2.52,2.34,2.68,2.65,3.85,2.09]
const HALF_WIDTH=Pack.HALF_WIDTH
const POWER=[6.7,5.6,9.3,5.4,14.7,3.82,8.82]
const TOP=[39.,34.,49.,36.,72.,27.,46.]
const WHEELBASE=[2.78,2.85,2.67,3.15,3.392,4.462,2.52]
const GRIP=[9.8,8.55,11.85,7.89,14.7,7.14,10.9]
const MASS=[1.42,2.,1.32,2.14,.81,9.65,1.19]
const BRAKE=[13.2,11.5,15.1,11.4,19.8,8.76,14.1]
const RESPONSE=[9.3,7.4,11.8,7.2,17.2,4.55,13.4]
const LOCK=[.563,.57,.499,.546,.435,.659,.591]
const TRANSFER=[1.,1.27,.78,1.13,.46,1.49,1.09]
var velocity:=Vector2.ZERO
var steer:=0.
var braking:=false
var drifting:=false
var nitro:=false
var reserve:=1.
var damage:=0.
var destroyed:=false
var impact_speed:=0.
const WARNING=.62
var roll:=0.
var dive:=0.
var yaw_rate:=0.
var acceleration:=0.
var wheel_angle:=0.
var rolling:=false
var brake_load:=0.
var _steer_velocity:=0.
var _cooldown:=0.
var _touch:=Vector2.ZERO
var _charge_delay:=0.
var _skid:=0.
var _arm_boost:=true

func park():
	velocity=Vector2.ZERO
	rolling=false
	acceleration=0.
	brake_load=0.
	wheel_angle=0.
	_steer_velocity=0.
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
	destroyed=false
	impact_speed=0.
	_cooldown=0.
	_charge_delay=0.
	_arm_boost=true

func meter(speed:float,model:int)->String:
	var gear="R" if speed<-.15 else "D"
	var tag="ДРИФТ" if drifting else ("N2O %d%%"%roundi(reserve*100.) if model==SPORT else "")
	if damage>.03: tag+=("  АВАРИЯ %d%%" if damage>=WARNING else "  УР. %d%%")%roundi(damage*100.)
	return "  %03d км/ч  %s  %s  "%[roundi(velocity.length()*3.6),gear,tag]

func leave():
	nitro=false
	braking=false
	drifting=false
	rolling=velocity.length_squared()>.01
	if not rolling: park()

func coast(g,dt:float):
	if not rolling: return
	_integrate(g,dt,0.,0.,false,false,true)
	if velocity.length_squared()<.021 or g.car_pos.distance_squared_to(g.p)>400.*400.:
		g.speed=0.
		park()

func step(g,dt:float,throttle:float,turn:float,hand:bool,boost:bool):
	rolling=false
	_integrate(g,dt,throttle,turn,hand,boost,false)

func _integrate(g,dt:float,throttle:float,turn:float,hand:bool,boost:bool,empty:bool):
	var model:int=g.ui.settings.model
	var season:int=g.ui.settings.season
	var wet:bool=g.ui.settings.get("weather",1) in [3,5]
	var road:=.65 if season>=3 else (.83 if wet else 1.)
	if model==1: road=lerpf(road,1.,.30)
	if model==Pack.RALLY: road=lerpf(road,1.,.52)
	var response:float=RESPONSE[model]
	var angle_limit:float=LOCK[model]
	var center:Vector2=g.car_pos if empty else g.p
	var before:=velocity.dot(Vector2.UP.rotated(-g.car_yaw))
	# Keep movement under 34 cm between probes even at low frame rates.
	var count:=maxi(1,ceili(dt*maxf(60.,(velocity.length()+2.)/.34)-.0001))
	var h:=dt/count
	for i in count:
		if destroyed: break
		_cooldown=maxf(0.,_cooldown-h)
		var forward:=Vector2.UP.rotated(-g.car_yaw)
		var longitudinal:=forward.dot(velocity)
		var km:=absf(longitudinal)
		var brake:=throttle*longitudinal<-.1
		braking=brake or hand
		# Critically damped rack with a faster return through the centre. The
		# velocity state is carried across substeps, including a released stick.
		var rate:=response*(2.53 if absf(turn)<.1 or turn*steer<0. else 1.74)
		var offset:=steer-turn
		var spring:=_steer_velocity+rate*offset
		var decay:=exp(-rate*h)
		steer=clampf(turn+(offset+spring*h)*decay,-1.,1.)
		_steer_velocity=(_steer_velocity-rate*spring*h)*decay
		brake_load=lerpf(brake_load,1. if brake else 0.,1.-exp(-h*response*1.64))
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
			change=move_toward(longitudinal,0.,h*BRAKE[model]*road*lerpf(.56,1.,brake_load))-longitudinal
		elif throttle!=0.:
			var power:float=(POWER[model] if throttle>0. else 4.)*road
			if nitro: power+=8.7
			var cap:float=(TOP[model]+(13. if nitro else 0.)) if throttle>0. else 10.
			change=throttle*power*(1.-.78*minf(1.,km/cap)**2)*h
			if km>=cap: change=-signf(longitudinal)*minf(km-cap,4.7*h)
			if model==Pack.TRUCK and throttle>0.: change*=lerpf(.91,1.,smoothstep(0.,4.,km))
		velocity+=forward*change
		var drag:=.28+velocity.length_squared()*.00072
		if not throttle: drag+=.54
		if empty: drag+=1.05 if model!=Pack.TRUCK else .81
		if model==Pack.FORMULA: drag-=velocity.length_squared()*.00019
		if hand: drag+=6.8 if throttle<=0. or km<5. else 4.7
		velocity=velocity.move_toward(Vector2.ZERO,drag*h)
		var downforce:=smoothstep(10.,52.,km) if model==Pack.FORMULA else 0.
		var ratio:=.00565 if model!=Pack.RALLY else .00488
		var lock:=angle_limit/(1.+ratio*km*km)
		# Counter-steering while sliding restores lateral grip progressively.
		var side_slip:=forward.cross(velocity)
		var catch:=_skid*clampf(-signf(side_slip)*turn,0.,1.)
		wheel_angle=steer*lock*(1.+catch*.45)
		var desired:float=longitudinal/WHEELBASE[model]*tan(wheel_angle)
		var kick:=.56 if model==Pack.TRUCK else (1.04 if model==Pack.RALLY else .88)
		desired*=lerpf(road,1.,.35)*(1.+_skid*kick+downforce*.25)
		var yaw_cap:=1.17 if model==Pack.TRUCK else (2.1 if model==Pack.RALLY else 1.91)
		yaw_rate=lerpf(yaw_rate,clampf(desired,-yaw_cap,yaw_cap),1.-exp(-h*response*(1.-_skid*.47+catch)))
		var rotation:=yaw_rate*h
		var front:=forward.rotated(-rotation)
		var side:=Vector2(-front.y,front.x)
		var slip:=velocity.dot(side)
		var load:=1.+downforce*.64-.085*brake_load
		var grip:float=GRIP[model]*road*load*lerpf(1.,.13,_skid)*(1.+catch*2.42)
		var lateral_loss:=slip*(1.-exp(-h*grip))
		velocity-=side*lateral_loss
		drifting=absf(slip)>1.48 and _skid>.08
		var q:Vector2=center+velocity*h
		var wall:=Vector2.ZERO
		if velocity.length_squared()>.0001 or absf(rotation)>.0001:
			wall=_world_contact(g,q,front,side,model)
		if wall!=Vector2.ZERO and velocity.dot(wall)>0.:
			_impact(g,wall,front,model,velocity.dot(wall),_touch)
			yaw_rate*=.42
			continue
		if _agent_contact(g,q,front,model): continue
		g.car_yaw+=rotation
		if not empty: g.yaw+=rotation
		center=q
	if not empty: g.p=center
	g.car_pos=center
	g.speed=velocity.dot(Vector2.UP.rotated(-g.car_yaw))
	var ease:=1.-exp(-dt*clampf(response,5.8,11.))
	acceleration=lerpf(acceleration,clampf((g.speed-before)/maxf(dt,.001),-18.,16.),ease)
	var travel:float=TRANSFER[model]
	dive=lerpf(dive,clampf(acceleration*.00264*travel,-.054,.041),ease)
	roll=lerpf(roll,clampf(-yaw_rate*g.speed*.0048*travel,-.09,.09),ease)
	if empty: return
	g.audio.pitch_scale=clampf(.78+absf(g.speed)*.06+(.2 if nitro else 0.),.65,3.4)

func pose(g):
	var forward:=Vector2.UP.rotated(-g.car_yaw)
	var right:=Vector2(-forward.y,forward.x)
	var wheelbase:float=WHEELBASE[g.ui.settings.model]
	var half_axle:=forward*(wheelbase*.5)
	var grade:float=g.region.altitude(g.car_pos+half_axle)-g.region.altitude(g.car_pos-half_axle)
	var cross_grade:float=g.region.altitude(g.car_pos+right)-g.region.altitude(g.car_pos-right)
	g.car.rotation=Vector3(atan2(grade,wheelbase)+dive,g.car_yaw,atan2(cross_grade,2.)+roll)
	Pack.animate(g.car,minf(.085,g.get_process_delta_time()) if (g.driving or rolling) and not g.ui.options.visible else 0.,
		g.speed,wheel_angle/.48,braking,g.lamp.visible,nitro,dive,roll)

# Front bumper, plus swept flanks when steering/slipping. The collision API is
# shared with walking, including water, trees, bus stops, and street lighting.
func _world_contact(g,q:Vector2,front:Vector2,side:Vector2,model:int)->Vector2:
	var nose:Vector2=front*signf(velocity.dot(front))*HALF_LENGTH[model]
	var center:=q+nose
	_touch=velocity.normalized()
	if not g.region.contains(q) or not g.region.contains(center): return _touch
	var span:Vector2=side*(HALF_WIDTH[model]-.09)
	for offset in [0.,1.,-1.,.5,-.5]:
		var probe:Vector2=center+span*offset
		var hit=g.city.obstacle(probe)
		if hit: return _normal(g,q,probe,hit)
	var sideways:=velocity.dot(side)
	if absf(sideways)>.06 or absf(yaw_rate)>.04:
		for s in [-1.,1.]:
			var edge:Vector2=q+span*s
			# Tail swings out on the opposite side of the steering arc.
			if s*sideways<0. and absf(yaw_rate)<.04: continue
			var steps:=16 if model==Pack.TRUCK else 11
			for i in steps+1:
				var probe:Vector2=edge+front*HALF_LENGTH[model]*(2.*i/steps-1.)
				var hit=g.city.obstacle(probe)
				if hit: return _normal(g,q,probe,hit)
	return Vector2.ZERO

# A corner of the bumper can just brush a wall at full speed. Separate the
# location of the crease from the surface normal that absorbs the impact.
func _normal(g,q:Vector2,probe:Vector2,hit)->Vector2:
	_touch=q.direction_to(probe)
	if not hit is Array: return _touch
	if hit[1]=="street-fixture":
		for item in g.city.candidates(probe,true):
			if probe.distance_squared_to(item[0])<item[1]:
				return q.direction_to(item[0])
	var dist:=INF
	var result:=_touch
	for ring in hit[0]:
		var last:Vector2=ring[-1]
		for vertex in ring:
			var foot:=Geometry2D.get_closest_point_to_segment(probe,last,vertex)
			var d:=probe.distance_squared_to(foot)
			if d<dist and last!=vertex:
				var inward:=last.direction_to(vertex).orthogonal()
				result=inward if inward.dot(_touch)>0. else -inward
				dist=d
			last=vertex
	return result

func _impact(g,normal:Vector2,front:Vector2,model:int,closing:float,contact:=Vector2.ZERO):
	if closing<=0.: return
	var vn:=maxf(velocity.dot(normal),0.)
	velocity=(velocity-normal*vn)*.74-normal*minf(2.8,closing*.17)
	if closing<3. or _cooldown>0.: return
	_cooldown=.24
	# Use only normal speed. Sliding along a wall, a light tap, or colliding
	# again on the next physics substep cannot trigger the critical state.
	var strength:=sqrt(clampf(MASS[model],.95,2.36))
	var severe:float=[27.,29.5,26.,29.,25.,32.,26.5][model]
	var dent:=clampf(pow((closing-2.)/24.,1.44)*.698/strength,.012,.68)
	damage=minf(1.,damage+dent)
	if closing>=severe or damage>=1.:
		destroyed=true
		impact_speed=closing
		damage=1.
		velocity=Vector2.ZERO
	if contact==Vector2.ZERO: contact=normal
	Pack.dent(g.car,dent,Vector2(front.cross(contact),-front.dot(contact)))

# NPC body colliders are capsules, so we catch buses along their flanks too.
func _agent_contact(g,q:Vector2,front:Vector2,model:int)->bool:
	var span:Vector2=front*(HALF_LENGTH[model]-HALF_WIDTH[model]+.07)
	for a in g.traffic.agents:
		if q.distance_squared_to(a.pos)>110.25: continue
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
			if closing<1.25 or a.has("impact") or a.get("recovered",0.)>0.: continue
			if closing<3.15:
				Ped.scare(a,normal,1.48)
				a.recovered=1.12
				continue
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
	if a.kind:
		var energy:=smoothstep(2.8,19.,closing)
		a.impact.duration=1.58+.74*energy
		a.impact.air=.255+.39*energy
		a.impact.launch=normal*(1.62+energy*3.03)
		a.impact.energy=energy
	if a.kind and a.node is MeshInstance3D and a.node.mesh:
		# A private pose keeps the three index buffers and the atlas shared.
		if not a.node.material_override:
			a.node.material_override=a.node.mesh.surface_get_material(0).duplicate()
		a.impact.pose=a.node.material_override
	elif not a.bus and closing>3. and a.node is MeshInstance3D and a.node.mesh:
		# Traffic shares its meshes; a material override isolates this accident.
		var mat=a.node.mesh.surface_get_material(0)
		if mat is ShaderMaterial and mat.shader==Pack.Finish:
			if not a.node.material_override: a.node.material_override=mat.duplicate()
			var local:Vector2=(-normal).rotated(a.node.rotation.y)
			var dent:=Vector4(maxf(0.,-local.y),maxf(0.,local.y),maxf(0.,-local.x),maxf(0.,local.x))
			a.node.material_override.set_shader_parameter(&"damage",dent*scale*.43)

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
		if not a.kind: a.pos=hit.pos
		a.node.position=g.region.point(a.pos,.07 if a.kind else .16)
		if hit.has("pose"): hit.pose.set_shader_parameter(&"fold",0.)
		if a.kind:
			a.recovered=1.65
			if a.has("gait"): Ped.scare(a,hit.normal,2.06)
		a.erase("impact")
		return false
	var settle:=1.-smoothstep(.59,1.,t)
	var launch:=1.-exp(-13.*t)
	if a.kind:
		var phase:float=clampf(hit.elapsed/hit.air,0.,1.)
		var throw:Vector2=hit.launch*hit.air*(phase-.41*phase*phase)
		var next:Vector2=a.pos.move_toward(hit.pos+throw,dt*hit.launch.length())
		if not g.city.obstacle(next) and not g.city.obstacle(a.pos.lerp(next,.5)): a.pos=next
		var slump:float=clampf(launch+.1*sin(t*24.)*exp(-5.*t),0.,1.)*settle
		if hit.has("pose"): hit.pose.set_shader_parameter(&"fold",slump)
		var axis:=Vector3(hit.normal.y,0.,-hit.normal.x)
		var lean:=Basis(axis,slump*(1.17+.28*hit.scale))
		var twist:=Basis(Vector3.UP,sin(phase*PI)*.23*hit.scale)
		a.node.basis=twist*lean*hit.basis
		var arc:float=(.061+.46*hit.energy)*4.*phase*(1.-phase)
		a.node.position=g.region.point(a.pos,.075+arc+slump*.225)
	else:
		a.pos=hit.pos+hit.offset*launch*settle
		var wobble:float=sin(t*12.)*exp(-4.2*t)*hit.scale
		a.node.rotation=hit.rot+Vector3(.06,.12,.04)*wobble
		a.node.position=g.region.point(a.pos,.16+.04*absf(wobble))
	return true

func spawn_gap(model:int)->float:
	return maxf(4.2,HALF_LENGTH[model]+1.84)

func fits_here(g,model:int)->bool:
	if not free_space(g,g.car_pos,Vector2.UP.rotated(-g.car_yaw),model): return false
	return not g.traffic.blocked(g.car_pos,null,spawn_gap(model))

func free_space(g,pos:Vector2,front:Vector2,model:int)->bool:
	var span:Vector2=Vector2(-front.y,front.x)*(HALF_WIDTH[model]-.09)
	var steps:=16 if model==Pack.TRUCK else 11
	for k in steps+1:
		var center:Vector2=pos+front*HALF_LENGTH[model]*(2.*k/steps-1.)
		if not g.region.contains(center): return false
		for offset in [0.,1.,-1.,.5,-.5]:
			if g.city.obstacle(center+span*offset): return false
	return true

# Search from a door or the tail, never jump through a wall to get out.
func exit_point(g)->Vector2:
	var id:int=g.ui.settings.model
	var forward:=Vector2.UP.rotated(-g.car_yaw)
	var side:=Vector2(-forward.y,forward.x)
	var door:float=-Pack.EYES[id].z-.15
	for offset in [door,0.,-HALF_LENGTH[id]*.55,HALF_LENGTH[id]*.56]:
		for sign_ in [-1.,1.]:
			var from:Vector2=g.car_pos+forward*offset+side*sign_*(HALF_WIDTH[id]-.06)
			var target:Vector2=from+side*sign_*.92
			if _safe_exit(g,from,target): return target
	for sign_ in [-1.,1.]:
		if velocity.dot(forward)*sign_>.45: continue
		var from:Vector2=g.car_pos+forward*sign_*(HALF_LENGTH[id]-.04)
		var target:Vector2=from+forward*sign_*.97
		if _safe_exit(g,from,target): return target
	return Vector2.INF

func _safe_exit(g,from:Vector2,to:Vector2)->bool:
	if not g.region.contains(to) or g.traffic.blocked(to,null,1.55): return false
	for i in 4:
		if g.city.obstacle(from.lerp(to,(i+1)*.25)): return false
	for offset in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		if g.city.obstacle(to+offset*.245): return false
	return true

func can_board(g)->bool:
	if not g.car.visible or g.flying or g.lift>1.4 or g.plane.pilot_fall.active: return false
	var distance:float=g.p.distance_to(g.car_pos)
	if distance>6.: return false
	var count:=ceili(distance/.24)
	for i in range(1,count):
		if g.city.obstacle(g.p.lerp(g.car_pos,float(i)/count),false): return false
	return true

func occupies(g,point:Vector2,padding:=.22)->bool:
	if not g.car.visible: return false
	var id:int=g.ui.settings.model
	var local:Vector2=(point-g.car_pos).rotated(g.car_yaw).abs()
	return local.x<HALF_WIDTH[id]+padding and local.y<HALF_LENGTH[id]+padding
