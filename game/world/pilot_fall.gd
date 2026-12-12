extends RefCounted
## Arcade fall. Player position always starts at the aircraft, never a ground marker.
const Wreck=preload("res://world/aircraft_wreck.gd")
const GRAVITY=15.4
const TERMINAL=58.
var active:=false
var descending:=0.
var drift:=Vector2.ZERO
var goal:=Vector2.ZERO
var world_y:=0.
var third_before:=false
var age:=0.

func start(g,feet:Vector3,velocity:Vector3,away:Vector2,wall:bool,restore_third:bool):
	var p:=Vector2(feet.x,feet.z)
	var sideways:=away.normalized().orthogonal()
	if sideways.length_squared()<.5: sideways=Vector2.RIGHT
	var preferred:Vector2=p+sideways*11.
	if wall:
		# Pull away from the wall while still airborne, rather than jumping
		# directly to the suggested clear spot.
		preferred=Wreck.nearby_ground(g,p,away,p)
	elif not open_ground(g,preferred):
		preferred=Wreck.nearby_ground(g,p,sideways,p,true)
	goal=preferred
	if goal.distance_to(p)<1.1 and open_ground(g,p+sideways*6.):
		goal=p+sideways*6.
	world_y=feet.y
	descending=clampf(velocity.y,-27.,-3.)
	drift=p.direction_to(goal)*minf(13.,maxf(5.,Vector2(velocity.x,velocity.z).length()*.16))
	third_before=restore_third
	age=0.
	active=true
	g.p=p
	g.lift=maxf(0.,world_y-g.region.altitude(p))
	g.vertical=descending
	g.third=true
	g.pitch=-.22
	g.flying=false

func step(g,dt:float):
	if not active: return
	var n:=maxi(1,ceili(dt/.025))
	for _i in n:
		advance(g,dt/n)
		if not active: return

func advance(g,dt:float):
	age+=dt
	var p:Vector2=g.p
	if not open_ground(g,goal) or (p.distance_to(goal)<.4 and not open_ground(g,p)):
		goal=Wreck.nearby_ground(g,p,drift,p,true)
	var delta:=goal-p
	var desired:=delta.normalized()*minf(14.,delta.length()*3.4)
	drift=drift.move_toward(desired,26.*dt)
	var ground:float=g.region.altitude(p)
	for direction in [Vector2(drift.x,0),Vector2(0,drift.y)]:
		var q:Vector2=p+direction*dt
		if q==p: continue
		var wall_top:=top(g,q)
		# A body above a roof can drift over its edge. A body below it
		# cannot enter through the wall while clearing the impact point.
		var previous_top:=top(g,p)
		if wall_top<world_y+.085 or (previous_top>=world_y and wall_top<=previous_top+.05 and q.distance_to(goal)<p.distance_to(goal)):
			p=q
			ground=g.region.altitude(p)
	var roof:=top(g,p)
	var support:=roof if roof>ground+.39 and world_y>=roof-.15 else ground
	descending=maxf(-TERMINAL,descending-GRAVITY*dt)
	var next_y:=world_y+descending*dt
	g.p=p
	if next_y<=support:
		next_y=support
		descending=0.
		if support<=ground+.06 and open_ground(g,p):
			world_y=ground
			g.lift=0.
			g.vertical=0.
			g.third=third_before
			active=false
			g.tell("Вы на земле  ·  WASD — идти  ·  B — авиация")
			print("EW PILOT RECOVER ",g.p)
			return
	world_y=next_y
	g.lift=maxf(0.,world_y-ground)
	g.vertical=descending

static func top(g,p:Vector2)->float:
	var ground:float=g.region.altitude(p)
	var wall=g.city.obstacle(p,false)
	return ground+maxf(0.,float(wall[3])) if wall else ground

static func open_ground(g,p:Vector2)->bool:
	for offset in [Vector2.ZERO,Vector2(.52,0),Vector2(-.52,0),Vector2(0,.52),Vector2(0,-.52)]:
		if g.city.obstacle(p+offset): return false
	return true

func cancel():
	active=false
