extends RefCounted
## The walking hitbox, eye and procedural skeleton use one continuous blend.
## All limb targets are in the actor's local frame, facing -Z.
const Deck=preload("res://world/walk_surface.gd")
const STANDING=1.79
const LOW=1.28
var crouch:=0.
var travel:=0.
var ladder:=Vector4.ZERO # grip, climbing, rung phase, vault
var ladder_bend:=0.
var ladder_yaw:=0.
var hands:=[Vector3(.2,1.44,-.4),Vector3(.2,1.74,-.4)]
var shoes:=Vector4.ZERO
var snow:=Vector4.ZERO # holding, scooping, winding up, release progress
var pack_lag:=0.
var pack_velocity:=0.
var last_vertical:=0.
var ball_sway:=Vector3.ZERO

func reset():
	crouch=0.
	travel=0.
	snow=Vector4.ZERO
	ladder=Vector4.ZERO
	ladder_bend=0.
	pack_lag=0.
	pack_velocity=0.
	last_vertical=0.
	ball_sway=Vector3.ZERO

func height()->float:
	return lerpf(STANDING,LOW,crouch)

func eye()->float:
	return 1.67-.54*crouch

func speed()->float:
	return 1.-.48*crouch

func update(g,dt:float):
	if g.flying or g.driving or g.plane.active or g.plane.pilot_fall.active or g.mall.ride or g.seating.active or g.seating.mix_pose>0. or g.school.busy:
		travel=0.
		crouch=0.
		return
	var down:bool=g.held(KEY_CTRL)
	if not down and travel>0. and not g.mall.active and not g.school.inside:
		var feet:float=g.region.altitude(g.p)+g.lift
		# Remain tucked under low canopies until the entire head can clear.
		if Deck.level(g.city,g.p,feet+height()-.002,feet+STANDING)!=-INF: return
	travel=move_toward(travel,1. if down else 0.,dt*(4.4 if down else 3.7))
	crouch=smoothstep(0.,1.,travel)

# Drop, hip setback, forward flexion, gait compression. Keep this calculation
# on the CPU, shared by the hand solver and online avatars.
static func pelvis(low:float,bend:=0.,climb:=0.)->Vector4:
	return Vector4(.46*low+.09*bend+.13*climb,.14*low-.035*climb,.48*low+.54*bend+.46*climb,low)

func ball_local()->Vector3:
	return palm_target()+ball_sway

func palm_target()->Vector3:
	var target:=Vector3(.165,1.25,-.47).lerp(Vector3(.27,1.64,.02),snow.z)
	target+=Vector3(.042,.11,-.047)*sin(PI*snow.z)
	target.y-=.5*crouch
	target.z-=.09*crouch
	return target.lerp(Vector3(0.,.103,-.43),snow.y)

# The arm lengths and rest angles come from the baked pivots in person.gdshader.
# Solve the two links once per hand per frame rather than per vertex.
static func grip(target:Vector3,body:Vector4,strength:float)->Vector4:
	const UPPER=.25251
	const LOWER=.37286
	var delta:=Vector2(target.y-.954+body.x,target.z-body.y).rotated(body.z)-Vector2(.466,0.)
	var flex:=acos(clampf((delta.length_squared()-UPPER*UPPER-LOWER*LOWER)/(2.*UPPER*LOWER),-1.,1.))
	var shoulder:=atan2(-delta.y,-delta.x)-atan2(LOWER*sin(flex),UPPER+LOWER*cos(flex))
	return Vector4(shoulder+.0634,flex-.225,target.x-.212,strength)

func arm(side:float,body:Vector4)->Vector4:
	if ladder.x>0.:
		return grip(hands[1 if side>0. else 0],body,ladder.x)
	if side<0.:
		if snow.y>0.: return grip(palm_target()+Vector3(.064,-.02,.015),body,snow.y)
		if snow.z>0.: return grip(Vector3(.18,1.31-.5*crouch,-.55),body,.84*snow.z)
	elif snow.w>0.:
		var follow:=smoothstep(0.,.64,snow.w)
		var target:=Vector3(.31,1.59,.037).lerp(Vector3(.18,1.35,-.61),follow)
		target.y+=.31*sin(PI*follow)-.5*crouch
		target.z-=.09*crouch
		return grip(target,body,1.-smoothstep(.64,1.,snow.w))
	elif snow.x>0.:
		return grip(palm_target()+Vector3(.055,-.042,.021),body,snow.x)
	return Vector4.ZERO

func pose(g,dt:float):
	if ladder.x>0.: g.heading=lerp_angle(g.heading,ladder_yaw,ladder.x)
	elif snow.z>0. or snow.w>0.: g.heading=g.yaw
	if not g.third or g.driving or g.plane.active:
		last_vertical=g.vertical
		return
	var mat:ShaderMaterial=g.avatar.material_override
	var bend:=maxf(ladder_bend*ladder.x,snow.y)
	var climb:=ladder.y*ladder.x*(1.-ladder.w)
	var body:=pelvis(maxf(crouch,maxf(bend,ladder.w*ladder.x)),bend,climb)
	ball_sway=Vector3.ZERO
	if snow.x>0. and g.blend>.001:
		# Follow the same spine lean, yaw and gait displacement as the glove.
		var wave:=sin(g.gait)
		var pace:float=g.sprint*(1.-body.w)
		var sink:=lerpf(.012+.059*wave*wave,.045-.064*wave*wave,pace)*(1.-body.w*.72)
		var rest:=palm_target()-Vector3(0.,.954-body.x,body.y)
		var twist:=.064*wave*float(g.blend)*(1.-body.w*.6)
		var carried:=rest.rotated(Vector3.RIGHT,body.z).rotated(Vector3.UP,-twist)
		ball_sway=carried.rotated(Vector3.RIGHT,-body.z-.116*pace*g.blend)-rest
		ball_sway-=Vector3(.023*cos(g.gait),sink,0.)*g.blend
	# A critically damped strap response to takeoff, landing and footfalls.
	# The closed form is stable even on long web frames. Travel is bounded
	# to millimetres at the bottom, zero at the shoulder attachment.
	var target:float=sin(2.*g.gait)*g.blend*lerpf(.003,.009,g.sprint)*(1.-crouch*.6)
	pack_velocity-=clampf(g.vertical-last_vertical,-6.,6.)*.052
	last_vertical=g.vertical
	var offset:=pack_lag-target
	var slope:=pack_velocity+24.*offset
	var decay:=exp(-24.*dt)
	pack_lag=clampf(target+(offset+slope*dt)*decay,-.009,.009)
	pack_velocity=(pack_velocity-24.*slope*dt)*decay
	mat.set_shader_parameter(&"posture",body)
	mat.set_shader_parameter(&"gear",Vector4(climb,ladder.z,ladder.x,pack_lag))
	if climb>0.: mat.set_shader_parameter(&"rungs",shoes)
	mat.set_shader_parameter(&"grip_left",arm(-1.,body))
	mat.set_shader_parameter(&"grip_right",arm(1.,body))
