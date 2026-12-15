extends RefCounted
## Camera angles are separate from the steering rack and the driver's orbit.
## Work in metres and radians, with time-based damping across different FPS.
const Pack=preload("res://art/vehicle_pack.gd")
const ARM=[6.74,7.24,6.55,7.43,7.36,10.84,6.37]
const HEIGHT=[1.32,1.54,1.14,1.52,1.04,2.64,1.31]
var valid:=false
var yaw:=0.
var height:=0.
var lead:=Vector2.ZERO
var side_lag:=0.
var load:=0.
var travel:=0.
var view_pitch:=0.
var roll:=0.
var previous:=Vector2.ZERO
var extended:=0.

func reset():
	valid=false

func update(g,dt:float):
	var id:int=g.ui.settings.model
	var drive=g.drivetrain
	var current:Vector2=g.car_pos
	var moving:Vector2=drive.velocity
	var speed:=moving.length()
	var forward:=Vector2.UP.rotated(-g.car_yaw)
	var reverse:=clampf(-forward.dot(moving)/6.,0.,1.)
	var orbit:=absf(angle_difference(g.car_yaw,g.yaw))
	var follow:=1.-smoothstep(.21,1.43,orbit)
	var radius:float=ARM[id]
	var pitch_target:=clampf(g.pitch,-1.24,.316)
	var ground:float=g.car.position.y
	var snap:bool=not valid or current.distance_squared_to(previous)>100.
	var smooth:=1. if snap else 1.-exp(-dt*8.6)
	previous=current
	valid=true
	load=lerpf(load,clampf(drive.acceleration/13.,-1.,1.),smooth)
	roll=lerpf(roll,g.car.rotation.z,1. if snap else 1.-exp(-dt*6.))
	if g.cabin:
		view_pitch=lerpf(view_pitch,g.car.rotation.x,1. if snap else 1.-exp(-dt*9.))
		var eye:Vector3=Pack.EYES[id]
		eye.z+=load*.026
		eye.y-=absf(load)*.012
		g.cam.position=g.car.to_global(eye)
		g.cam.rotation=Vector3(g.pitch+view_pitch*.77,g.yaw,roll*.66)
		return
	var slip_angle:=atan2(forward.cross(moving),maxf(4.,absf(forward.dot(moving))))
	var desired:float=g.yaw-clampf(slip_angle,-.64,.64)*.29*follow*(1.-reverse)
	yaw=lerp_angle(yaw,desired,1. if snap else 1.-exp(-dt*(8.6+orbit*2.)))
	view_pitch=lerpf(view_pitch,pitch_target,smooth)
	height=lerpf(height,ground,1. if snap else 1.-exp(-dt*6.1))
	height=clampf(height,ground-.26,ground+.26)
	side_lag=lerpf(side_lag,clampf(drive.yaw_rate*speed*.026,-.49,.49),smooth)
	lead=lead.lerp(moving.limit_length(39.)*.088*follow,smooth)
	var arm_target:float=radius+.44*load+.91*reverse+.36*smoothstep(11.,37.,speed)
	travel=lerpf(travel,arm_target,smooth)
	var pivot=Vector3(current.x,height+HEIGHT[id],current.y)
	var direction:=Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,view_pitch-.135-.073*reverse)
	var tail:Vector3=direction.z*travel+direction.x*side_lag
	var right=Vector3(direction.x.x,0.,direction.x.z)
	var free:=clearance(g,pivot,tail,right)
	# Retract immediately inside a corner. Rise over the boot, avoiding a view
	# from inside the rear window. Ease back to normal only on clear ground.
	if free<3.25:
		var lift:=clampf((3.25-free)*1.25,0.,3.45)
		var elevated:Vector3=pivot+Vector3.UP*lift
		free=minf(free,clearance(g,elevated,tail,right))
		pivot=elevated
	extended=free if snap or free<extended else lerpf(extended,free,1.-exp(-dt*4.1))
	var view:Vector3=pivot+tail.normalized()*extended
	var along:=Vector3(lead.x,0.,lead.y)
	var aim=Vector3(current.x,height+HEIGHT[id]-.13,current.y)+along
	aim-=right*side_lag*.82
	aim.y-=load*.048
	g.cam.position=view
	g.cam.look_at(aim)

# Three rails include the aperture, not just a zero-radius centre ray. The wall
# test honours polygon holes. The eye can also pass over a genuinely lower roof.
func clearance(g,pivot:Vector3,arm:Vector3,right:Vector3)->float:
	var length:=arm.length()
	var count:=ceili(length/.235)
	var stride:=arm/count
	for i in range(1,count+1):
		var at:=pivot+stride*i
		var pt:=Vector2(at.x,at.z)
		var level:float=g.region.altitude(pt)
		var low:=at.y-level
		var limit:=maxf(.12,i*length/count-.38)
		if low<.42: return limit
		var span:=Vector2(right.x,right.z)*.231
		for k in [0.,-1.,1.]:
			var probe:Vector2=pt+span*k
			var wall=g.city.obstacle(probe,false)
			if wall and low<wall[3]+.36: return limit
			if low<4.5 and g.city.prop_hit(probe): return limit
	return length
