extends RefCounted
## A sidewalk cursor measures metres travelled, even on short pieces that
## only approximately share endpoints. It never moves to an unvisited node.
const People=preload("res://art/person.gd")

static func init(a):
	a.heading=a.route[0].direction_to(a.route[1])
	a.node.rotation.y=atan2(-a.heading.x,-a.heading.y)
	a.pace=a.speed
	a.blend=0.
	a.wait=0.
	a.flee=0.
	a.away=Vector2.ZERO
	a.side=1. if sin(a.gait)>0. else -1.
	a.blocked=0.
	a.detour=0.
	a.bypass=Vector2.ZERO
	a.recoil=0.

static func reverse(a):
	var r=a.route
	a.route=[r[1],r[0],r[2],r[3]]
	a.t=clampf(1.-a.t,0.,1.)
	a.wait=.22
	a.blocked=0.
	a.side=-a.side
	a.detour=0.

static func scare(a,away:Vector2,time:=2.75):
	if not a.has("pace"): init(a)
	a.flee=time
	a.detour=0.
	a.recoil=.235
	a.away=away.normalized()
	a.wait=0.
	a.pace=maxf(a.pace,1.43)
	if a.route[0].direction_to(a.route[1]).dot(a.away)<0.:
		reverse(a)
		a.wait=0.

static func clear(g,p:Vector2)->bool:
	if g.city.obstacle(p): return false
	if g.seating.active and g.p.distance_squared_to(p)<.56: return false
	if g.car.visible and g.car_pos.distance_squared_to(p)<30. and g.drivetrain.occupies(g,p,.38): return false
	return true

static func walk(g,a,dt:float)->bool:
	if not a.has("pace"): init(a)
	var r:Array=a.route
	var dir:Vector2=r[0].direction_to(r[1])
	var length:float=maxf(.05,r[0].distance_to(r[1]))
	var previous:Vector2=a.pos
	var run:float=smoothstep(0.,.86,a.flee)
	a.wait=maxf(0.,a.wait-dt)
	a.flee=maxf(0.,a.flee-dt)
	a.recoil=maxf(0.,a.recoil-dt)
	a.detour=maxf(0.,a.detour-dt)
	var along:float=clampf((previous-r[0]).dot(dir),0.,length)
	var goal:Vector2=r[0]+dir*minf(length,along+.71+run*.81)
	var facing:=previous.direction_to(goal)
	if a.flee>1.9: facing=(a.away*.88+dir*.44).normalized()
	if a.recoil>0.: facing=a.away
	var speed:=lerpf(a.speed,3.83,run) if a.wait==0. else 0.
	var step:=maxf(.11,a.pace*dt+.015)
	# Stick to a clear bypass for a few steps instead of picking a different
	# direction every frame at railing posts. Release it on a new obstacle.
	if a.detour>0. and a.recoil<=0.:
		if clear(g,previous+a.bypass*maxf(.36,step)):
			facing=a.bypass
		else: a.detour=0.
	if speed>0. and not facing.is_zero_approx() and not clear(g,previous+facing*maxf(.47,step)):
		var found:=false
		for angle in [.58,1.13,1.56,1.97,-.78,-1.27,-1.63]:
			var side:Vector2=dir.rotated(angle*a.side)
			if not clear(g,previous+side*.58) or not clear(g,previous+side*step): continue
			var lateral:float=absf((previous-r[0]).cross(dir))
			if absf((previous+side*.58-r[0]).cross(dir))>maxf(1.83,lateral-.04): continue
			facing=side
			if angle<0.: a.side=-a.side
			found=true
			a.bypass=side
			a.detour=.39
			break
		if not found: speed=0.
	var yaw:float=a.node.rotation.y
	if facing!=Vector2.ZERO and speed>0.:
		if a.recoil<=0.:
			var target:=atan2(-facing.x,-facing.y)
			yaw=rotate_toward(yaw,target,dt*(4.1+run*2.22))
			speed*=1.-smoothstep(.49,1.65,absf(angle_difference(yaw,target)))
			a.node.rotation.y=yaw
		else: speed=1.94
	a.pace=move_toward(a.pace,speed,dt*(7.9 if speed<a.pace else 4.67))
	var advance:float=a.pace*dt
	var travel:Vector2=facing if a.recoil>0. else Vector2.UP.rotated(-yaw)
	var next:Vector2=previous+travel*advance
	if a.wait==0. and advance>.00001 and clear(g,next):
		a.pos=next
		a.blocked=maxf(0.,a.blocked-dt)
	else:
		a.blocked+=dt
		if a.blocked>1.15: reverse(a)
	var distance:float=a.pos.distance_to(previous)
	a.blend=lerpf(a.blend,clampf(distance/maxf(.0001,dt*.91),0.,1.),1.-exp(-dt*11.))
	a.gait=fposmod(a.gait+distance*TAU/(lerpf(1.52,2.62,run)*a.node.scale.y),TAU)
	People.drive(a.node,a.gait,a.blend,run)
	a.node.position=g.region.point(a.pos,.05+r[2]*.009)
	a.t=clampf((a.pos-r[0]).dot(dir)/length,0.,1.)
	# A long wall or fenced parcel can end a sidewalk. Turn around in
	# place, with no visible despawn or jump to its distant endpoint.
	if a.detour>0. and a.pos.distance_squared_to(goal)>5.36 and a.flee<=0.: reverse(a)
	return a.pos.distance_squared_to(r[1])<.148 and a.flee<1.9
