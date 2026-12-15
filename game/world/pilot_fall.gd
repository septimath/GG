extends RefCounted
## Arcade fall. Player position always starts at the aircraft, never a ground marker.
const Canopy=preload("res://art/parachute.gd")
const Deck=preload("res://world/walk_surface.gd")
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
var jump:=false
var inflate:=0.
var opening:=false
var bank:=0.
var wing:MeshInstance3D
var flare:=0.
var initial_velocity:=Vector3.ZERO
var clearance:=0.

func start(g,feet:Vector3,velocity:Vector3,away:Vector2,wall:bool,restore_third:bool):
	cancel()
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
	if jump:
		control(g,dt)
		return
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

func release(g,feet:Vector3,velocity:Vector3,restore:bool):
	cancel()
	jump=true
	active=true
	initial_velocity=velocity
	drift=Vector2(velocity.x,velocity.z)
	descending=velocity.y
	g.p=Vector2(feet.x,feet.z)
	world_y=feet.y
	g.lift=maxf(0.,world_y-g.region.altitude(g.p))
	g.vertical=descending
	g.flying=false
	g.helipad={}
	third_before=restore
	g.third=true
	g.pitch=-.27
	g.heading=g.yaw
	clearance=world_y-Deck.below(g,g.p,world_y+.22)
	opening=clearance>=9.
	if opening:
		wing=Canopy.equip(g,g.city.mat)
		wing.hide()
		g.tell("Парашют  ·  стик или A/D поворот  ·  W вперёд  ·  S торможение")
	print("EW JUMP ",g.p," asl=",world_y," velocity=",velocity," canopy=",opening)

func control(g,dt:float):
	var move:Vector2=g.ui.touch_control.axes[0]
	var steer:=clampf(g.axis(KEY_A,KEY_D)-move.x,-1.,1.)
	var glide:=clampf(g.axis(KEY_W,KEY_S)-move.y,-1.,1.)
	var steps:=maxi(1,ceili(dt*maxf(50.,drift.length()/.395)))
	for i in steps:
		if not active: return
		glide_step(g,dt/steps,steer,glide)

func glide_step(g,dt:float,steer:float,glide:float):
	var p:Vector2=g.p
	var current=g.city.loaded.get(Vector2i((p/256.).floor()))
	if not current or current.far: return
	age+=dt
	var was:=inflate
	if opening: inflate=smoothstep(.135,.85,age)
	if was<1. and inflate>=1.: print("EW PARACHUTE ",g.p," ",world_y)
	bank=lerpf(bank,steer,1.-exp(-dt*4.5))
	g.yaw+=bank*dt*lerpf(.44,1.81,inflate)
	var facing:=Vector2.UP.rotated(-g.yaw)
	var airspeed:=lerpf(4.45,14.25,maxf(0.,glide))*(1.+minf(0.,glide))
	var target:=facing*airspeed
	# Inherit the complete aircraft velocity, then progressively brake it.
	# Subdivision keeps a jet from skipping a wall during the opening phase.
	var rate:=1.36+inflate*3.65
	drift=drift.lerp(target,1.-exp(-rate*dt))
	if inflate>0.:
		var sink:=4.27+maxf(glide,0.)*1.74+minf(glide,0.)*.93
		descending=lerpf(descending,-sink,1.-exp(-dt*inflate*5.9))
	descending-=GRAVITY*dt*(1.-inflate)
	if absf(descending)>TERMINAL: descending=move_toward(descending,signf(descending)*TERMINAL,dt*65.)
	for delta in [Vector2(drift.x*dt,0.),Vector2(0.,drift.y*dt)]:
		if delta==Vector2.ZERO: continue
		var q:Vector2=p+delta
		var part=g.city.loaded.get(Vector2i((q/256.).floor()))
		if not part or part.far: continue
		var agl:float=world_y-g.region.altitude(q)
		if agl<255. and not Deck.can_walk(g,q,world_y,.085):
			drift-=delta.normalized()*drift.dot(delta.normalized())
			continue
		p=q
	var ground:float=g.region.altitude(p)
	var support:=Deck.below(g,p,world_y+.093) if world_y-ground<255. else ground
	clearance=world_y-support
	if not opening and clearance>=9.:
		opening=true
		age=0.
		wing=Canopy.equip(g,g.city.mat)
		wing.hide()
	flare=1.-smoothstep(.13,2.1,clearance)
	if inflate>.9 and flare>0.:
		descending=move_toward(descending,-1.6,dt*7.)
	world_y+=descending*dt
	g.p=p
	if world_y<=support:
		world_y=support
		descending=0.
		g.vertical=0.
		g.lift=maxf(0.,world_y-ground)
		g.third=third_before
		g.heading=g.yaw
		g.blend=0.
		g.pitch=-.06
		cancel()
		g.tell("Приземление  ·  WASD идти  ·  V камера")
		print("EW TOUCHDOWN ",g.p," asl=",world_y," lift=",g.lift)
		return
	g.lift=maxf(0.,world_y-ground)
	g.vertical=descending

func show_canopy(g):
	if not wing: return
	if not (active and jump and opening):
		wing.hide()
		return
	Canopy.deploy(wing,g.region.point(g.p,g.lift),g.heading,inflate,bank,age)

func cancel():
	if wing: wing.hide()
	active=false
	jump=false
	bank=0.
	inflate=0.
	age=0.
	opening=false
	flare=0.
