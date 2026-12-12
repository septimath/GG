extends Node3D
## A small civilian arcade biplane. Launch on the local street network.
const Model=preload("res://art/biplane.gd")
const SEARCH=120. # Same radius as G. The upper wing spans 7.44 m.
const APPROACH=54.
const HALF_SPAN=3.8
const ROLL=32.
const HUB=.938
const LIMIT=640.
var launch:Vector2
var along:Vector2
var heading:float
var pavement:float
var model=Model.new()
var built=false
var active=false
var grounded=true
var previous
var speed=0.
var throttle=0.
var attitude=Basis.IDENTITY
var rates=Vector3.ZERO
var floor_y=0.
var assistance=0 # 1: takeoff climb, 2: final approach, 3: rollout
var cockpit=false
var orbit=0.
var chase=Basis.IDENTITY
var impact=false
var briefing=""

func _ready():
	hide()

func quick_start(g):
	g.ui.atlas.choose(0)
	g.ui.submit()
	# The direct link is the same B action, not a separate training strip.
	while g.active and g.ready_ms<0 and not g.city.failure:
		await g.get_tree().process_frame
	if g.active and not active and not g.ui.options.visible: toggle(g)

# Every wheel sample must lie on a street, not an apparent gap in the
# building layer. OSM blocks split even straight carriageways at short joins.
func paved(q:Vector2,dir:Vector2,roads:Array)->bool:
	for road in roads:
		var alignment:float=road[3].dot(dir)
		if (alignment if road[4] else absf(alignment))<.9: continue
		var nearest:=Geometry2D.get_closest_point_to_segment(q,road[0],road[1])
		if nearest.distance_squared_to(q)<=pow(road[2]*.5-1.25,2): return true
	return false

# A long polygon ray can graze a vertex and fail at one interior point
# (observed above the metro). Require BOTH sides of a 6 cm span inside.
func inside(region,q:Vector2)->bool:
	return region.contains(q) or (region.contains(q+Vector2(0,.03)) and region.contains(q-Vector2(0,.03)))

func in_lane(offset:Vector2,dir:Vector2,kind:int,bus:bool,landing:bool)->bool:
	var side=.32 if kind else (1.35 if bus else 1.08)
	if absf(offset.cross(dir))>HALF_SPAN+side: return false
	var margin=.35 if kind else (5.7 if bus else 2.65)
	var station=offset.dot(dir)
	return station>=(-24. if landing else -3.)-margin and station<=ROLL+margin

# Only hold traffic on this short stretch, and only during rollout or
# final approach. No changes to agent counts, routes or the airborne world.
func reserves(g,q:Vector2,kind:int,bus:bool)->bool:
	if g.lift>4. and assistance!=2: return false
	var here:Vector2=g.p-launch
	if absf(here.cross(along))>5. or absf(here.dot(along))>APPROACH+.1: return false
	return in_lane(q-launch,along,kind,bus,assistance==2)

func clear_line(g,origin:Vector2,dir:Vector2,roads:Array)->bool:
	for agent in g.traffic.agents:
		if in_lane(agent.pos-origin,dir,agent.kind,agent.bus,false): return false
	for d in range(-8,int(ROLL)+1,4):
		if not paved(origin+dir*d,dir,roads): return false
	# A static check at spawn only. Test the full wingspan swept past poles,
	# shelters and trees, including small posts between the flight probes.
	var start=origin-dir*APPROACH
	var end=origin+dir*52.
	var cell=Vector2i((origin/256.).floor())
	var size:float=g.city.StreetSolids.SIZE
	var lo=Vector2i(((start.min(end)-Vector2.ONE*HALF_SPAN)/size).floor())
	var hi=Vector2i(((start.max(end)+Vector2.ONE*HALF_SPAN)/size).floor())
	for x in range(-1,2):
		for z in range(-1,2):
			var entry=g.city.loaded.get(cell+Vector2i(x,z))
			if entry==null or entry.solids.is_empty(): continue
			for u in range(lo.x,hi.x+1):
				for v in range(lo.y,hi.y+1):
					for post in entry.solids.get(Vector2i(u,v),[]):
						var nearest:=Geometry2D.get_closest_point_to_segment(post[0],start,end)
						if nearest.distance_to(post[0])<HALF_SPAN+sqrt(post[1]): return false
	# Include both the short final behind us and the initial automatic climb.
	var right:=Vector2(-dir.y,dir.x)
	var datum:float=g.region.altitude(origin)
	for d in range(-int(APPROACH),181,2):
		var center=origin+dir*d
		var entry=g.city.loaded.get(Vector2i((center/256.).floor()))
		if entry==null or entry.far or not inside(g.region,center): return false
		var climb=maxf(0.,(d-24.)*.36)
		for side in [-HALF_SPAN,0.,HALF_SPAN]:
			var q=center+right*side
			var wall=g.city.obstacle(q)
			if wall and (climb==0. or g.region.altitude(q)+wall[3]+1.>datum+climb): return false
	return true

func find_launch(g)->bool:
	var roads=[]
	var spots=[]
	var facing:=Vector2.UP.rotated(-g.yaw)
	var cell=Vector2i((g.p/256.).floor())
	for x in range(-1,2):
		for z in range(-1,2):
			var entry=g.city.loaded.get(cell+Vector2i(x,z))
			if entry==null or entry.far: continue
			for row in entry.roads:
				if row[4]<6.: continue
				var a=Vector2(row[0],row[1])
				var b=Vector2(row[2],row[3])
				var base=Geometry2D.get_closest_point_to_segment(g.p,a,b)
				if base.distance_to(g.p)>SEARCH+ROLL: continue
				var dir=a.direction_to(b)
				var flag:int=g.traffic.direction_for(a,b,row[4])
				if flag<0 or flag==0 and dir.dot(facing)<0.: dir=-dir
				roads.append([a,b,row[4],dir,flag!=0])
				if base.distance_to(g.p)>SEARCH or a.distance_to(b)<5.: continue
				# Take the centre of a carriageway, never the median. Try
				# adjacent points too when an agent occupies the closest one.
				for offset in [0.,-9.,9.,-18.,18.]:
					var point=base+dir*offset
					var dist=point.distance_to(g.p)
					if dist>SEARCH or (point-a).dot(point-b)>.05: continue
					spots.append([dist,point,dir,row[4]])
					if flag==0: spots.append([dist+.01,point,-dir,row[4]])
	spots.sort_custom(func(a,b): return a[0]<b[0])
	for spot in spots:
		var origin:Vector2=spot[1]
		var dir:Vector2=spot[2]
		if not clear_line(g,origin,dir,roads): continue
		launch=origin
		along=dir
		heading=atan2(-dir.x,-dir.y)
		pavement=.05+.009*spot[3]
		return true
	return false

func toggle(g):
	if g.mall.active: return
	if g.ui.options.visible: g.menu(false)
	if active:
		stop(g,true)
		return
	if g.driving or g.flying:
		g.tell("Сначала выйдите из машины или выключите свободный полёт")
		return
	if not g.active or g.ready_ms<0 or g.city.failure:
		g.tell("Дождитесь загрузки улиц")
		return
	if not find_launch(g):
		g.tell("Нет места для разбега в радиусе 120 м. Подойдите к широкой прямой улице")
		return
	previous=[g.p,g.yaw,g.pitch,g.third]
	g.remove_car()
	if not built:
		model.build(self,g.city.mat)
		built=true
	show()
	active=true
	g.avatar.hide()
	g.ui.dot.hide()
	reset(g,false,true)
	print("EW PLANE on ",launch," distance=",snappedf(g.p.distance_to(previous[0]),.1))

func stop(g,restore=false):
	if not active: return
	active=false
	g.audio.stop()
	g.ui.dot.show()
	hide()
	g.lift=0.
	g.vertical=0.
	if restore:
		g.p=previous[0]
		g.yaw=previous[1]
		g.pitch=previous[2]
		g.third=previous[3]
		relocate(g)
		g.tell("Возврат к прогулке")
	print("EW PLANE off")

func relocate(g):
	# A retry or a short approach usually shares most cells with the current
	# view. Keep the streamed meshes instead of rebuilding a second whole city.
	g.started=Time.get_ticks_msec()
	g.ready_ms=-1
	if g.city.failure: g.refresh()
	else:
		g.traffic.clear()
		g.city.update_area(g.p)

func reset(g,approach=false,entering=false):
	g.p=launch-along*APPROACH if approach else launch
	g.lift=11. if approach else 0.
	g.vertical=0.
	# B leaves the loaded street and its traffic in place. A retry or final
	# approach can originate far away and needs to stream the launch site.
	if entering: g.city.update_area(g.p)
	else: relocate(g)
	speed=17. if approach else 0.
	throttle=.18 if approach else 0.
	grounded=not approach
	assistance=2 if approach else 0
	impact=false
	rates=Vector3.ZERO
	g.yaw=heading
	g.pitch=0.
	attitude=Basis(Vector3.UP,g.yaw)*Basis(Vector3.RIGHT,-.21 if approach else .151)
	chase=Basis(Vector3.UP,g.yaw)
	orbit=0. if approach else .42
	cockpit=false
	position=g.region.point(g.p,HUB+pavement+g.lift)
	basis=attitude
	briefing="Заход на посадку  ·  W — прервать" if approach else "W — взлёт  ·  Вниз: нос вверх  ·  Вверх: нос вниз  ·  A/D крен  ·  B выход"
	print("EW PLANE ", "approach" if approach else "ready")

func key(g,k):
	match k:
		KEY_V: cockpit=not cockpit
		KEY_R: reset(g)
		KEY_L: reset(g,true)
		KEY_X:
			if not grounded:
				assistance=0
				attitude=Basis(Vector3.UP,g.yaw)
				rates=Vector3.ZERO
				g.tell("Горизонт выровнен")
		KEY_F,KEY_G: g.tell("B — вернуться к прогулке")

func tick(g,dt):
	if not briefing.is_empty():
		g.tell(briefing)
		briefing=""
	var power=g.axis(KEY_W,KEY_S)
	var pitch_input=clampf(g.axis(KEY_DOWN,KEY_UP)+g.axis(KEY_SPACE,KEY_SHIFT),-1.,1.)
	var roll_input=g.axis(KEY_A,KEY_D)
	var turn=g.axis(KEY_Q,KEY_E)
	# Small steps bound ground penetration even with a slow software renderer.
	var n=maxi(1,ceili(dt/.025))
	for i in n:
		step(g,dt/n,power,pitch_input,roll_input,turn)
		if impact:
			reset(g)
			briefing="Возврат к месту старта   ·   W — взлёт"
			break
	model.animate(dt,speed,throttle,turn if not grounded else roll_input,pitch_input)

func step(g,dt,power,pitch_input,roll_input,turn):
	if assistance==2 and power>0:
		assistance=1
		throttle=1.
	if assistance==3 and power>0: assistance=0
	throttle=clampf(throttle+power*dt*.94,0.,1.)
	if grounded:
		if assistance==3:
			throttle=0.
			speed=move_toward(speed,0.,7.4*dt)
		else:
			speed=move_toward(speed,throttle*30.,dt*(8. if power<0 else 5.7))
		g.yaw+=(turn+roll_input)*dt*minf(1.37,speed*.18)
		attitude=Basis(Vector3.UP,g.yaw)*Basis(Vector3.RIGHT,lerpf(.151,.04,clampf(speed/14.,0.,1.)))
		if speed>=15. and throttle>.56:
			grounded=false
			assistance=1
			attitude=Basis(Vector3.UP,g.yaw)*Basis(Vector3.RIGHT,.38)
			g.tell("A/D — бочка  ·  Пробел — петля  ·  X — горизонт  ·  L — посадка")
			print("EW PLANE airborne")
	var sink=0.
	if not grounded:
		if assistance==1 and (pitch_input or roll_input or turn or power<0): assistance=0
		if assistance==2:
			var remain=(launch-g.p).dot(along)
			# Short assisted approach, then flare and brake. W cancels.
			var slope=clampf(g.lift/maxf(remain+2.,1.),.067,.242)
			attitude=Basis(Vector3.UP,heading)*Basis(Vector3.RIGHT,-atan(slope))
			speed=move_toward(speed,14.4,1.3*dt)
			sink=.37
		else:
			var gain=clampf((speed-4.)/13.,.25,1.)
			rates=rates.lerp(Vector3(1.12*pitch_input,.63*turn,1.86*roll_input)*gain,1.-exp(-dt*5.7))
			var target_speed=6.+throttle*44.
			speed=clampf(move_toward(speed,target_speed,dt*(7.5 if power<0 else 5.6))+attitude.z.y*dt*4.8,5.,62.)
			if assistance==1:
				attitude=Basis(Vector3.UP,g.yaw)*Basis(Vector3.RIGHT,.38*clampf((94.-g.lift)/23.,0.,1.))
				if g.lift>=93.: assistance=0
			else:
				attitude=attitude*Basis(Vector3.RIGHT,rates.x*dt)*Basis(Vector3.UP,rates.y*dt)*Basis(Vector3.BACK,rates.z*dt)
				attitude=Basis(Vector3.UP,attitude.x.y*clampf(attitude.y.y,0.,1.)*.47*dt)*attitude
				attitude=attitude.orthonormalized()
			sink=clampf((14.-speed)*.65,0.,6.)
		if absf(attitude.z.y)<.98: g.yaw=atan2(attitude.z.x,attitude.z.z)
	var vel=-attitude.z*speed
	var target=g.p+Vector2(vel.x,vel.z)*dt
	if not inside(g.region,target):
		impact=true
		return
	floor_y=g.region.altitude(target)+HUB
	if absf((target-launch).dot(along))<60. and absf((target-launch).cross(along))<4.:
		floor_y+=pavement
	var next_y=floor_y if grounded else position.y+(vel.y-sink)*dt
	if next_y-floor_y>LIMIT:
		next_y=floor_y+LIMIT
		if vel.y>0.:
			attitude=Basis(Vector3.UP,g.yaw)
			rates=Vector3.ZERO
			g.tell("Верхняя граница полёта")
	if not grounded and next_y<=floor_y:
		if attitude.y.y<.81 or absf(vel.y-sink)>7.1 or speed>26.:
			impact=true
			return
		grounded=true
		assistance=3
		throttle=0.
		next_y=floor_y
		rates=Vector3.ZERO
		g.tell("Мягкая посадка   ·   W — взлететь   ·   R — к старту   ·   B — выйти")
		print("EW PLANE landed")
	# Respect mapped obstacles, including local height above ground. Never
	# paint or modify surrounding buildings on impact.
	if next_y-floor_y<220.:
		for i in [0.,-3.34,3.34]:
			var q=target+Vector2(attitude.x.x,attitude.x.z)*i
			var wall=g.city.obstacle(q)
			if wall and g.region.altitude(q)+maxf(1.,wall[3])>next_y+attitude.x.y*i-.46:
				impact=true
				return
	g.p=target
	g.lift=next_y-floor_y
	position=Vector3(g.p.x,next_y,g.p.y)
	basis=attitude
	if speed>1.: orbit=move_toward(orbit,0.,dt*1.14)
	var following=Basis(Vector3.UP,g.yaw+orbit)
	if not grounded:
		# Chase heading follows the nose; only a fraction of bank is transferred.
		following=following*Basis(Vector3.RIGHT,asin(clampf(-attitude.z.y,-1.,1.))*.65)*Basis(Vector3.BACK,attitude.x.y*.19)
	chase=chase.slerp(following,1.-exp(-dt*5.5))

func camera(g):
	g.sky.flakes.position=position+Vector3.UP*10.
	if cockpit:
		g.cam.basis=attitude
		g.cam.position=position+attitude*Vector3(0,.64,-1.47)
	else:
		var back=chase.z*(6.1+minf(speed,45.)*.066)
		g.cam.position=position+back+Vector3.UP*(2.43+minf(speed,45.)*.033)
		var below=g.region.altitude(Vector2(g.cam.position.x,g.cam.position.z))
		g.cam.position.y=maxf(g.cam.position.y,below+.65)
		g.cam.look_at(position-chase.z*1.06,chase.y)

func hud(g):
	if g.ui.settings.audio and not g.ui.options.visible:
		g.audio.pitch_scale=.68+.92*throttle+minf(speed,45.)*.012
		if not g.audio.playing: g.audio.play()
	elif g.audio.playing: g.audio.stop()
	g.ui.meter.visible=not g.ui.options.visible
	g.ui.meter.text="  %d км/ч   ·   %d м  "%[roundi(speed*3.6),roundi(g.lift)]
	g.ui.note.position.y=g.ui.hud.size.y-134
