extends Node3D
## A small, civilian arcade biplane. Grass course markers exist only in this
## mode; they are not a claim that Otradnoye contains an actual aerodrome.
const Model=preload("res://art/biplane.gd")
const Batch=preload("res://world/batch.gd")
const START=Vector2(-772,43)
const RUN=Vector2(.92387953,.38268343)
const HEADING=-1.963495408
const HUB=.938
const LIMIT=640.
var model=Model.new()
var built=false
var markers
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

func make_course(g):
	model.build(self,g.city.mat)
	var b=Batch.new()
	for i in 12:
		for side in [-1,1]:
			var p=START+RUN*(i*11.-4.)+Vector2(-RUN.y,RUN.x)*6.7*side
			var foot=g.region.point(p)
			b.box(foot+Vector3.UP*.052,Vector3(.32,.107,.32),Color("293f44"))
			b.box(foot+Vector3.UP*.218,Vector3(.12,.25,.12),Color("f7ead6"))
			b.box(foot+Vector3.UP*.375,Vector3(.132,.12,.132),Color("e96128"),0.,true)
	markers=b.attach(g,g.city.mat)
	markers.visibility_range_end=260.
	built=true

func quick_start(g):
	g.ui.atlas.choose(0)
	g.ui.submit()
	toggle(g,true)

func toggle(g,initial=false):
	if g.ui.options.visible: g.menu(false)
	if active:
		stop(g,true)
		return
	if g.driving or g.flying:
		g.tell("Сначала выйдите из машины или выключите свободный полёт")
		return
	if not g.active or (g.ready_ms<0 and not initial):
		g.tell("Дождитесь загрузки улиц")
		return
	previous=[g.p,g.yaw,g.pitch,g.third]
	g.remove_car()
	if not built: make_course(g)
	show()
	markers.show()
	active=true
	g.avatar.hide()
	g.ui.dot.hide()
	reset(g)
	print("EW PLANE on")

func stop(g,restore=false):
	if not active: return
	active=false
	g.audio.stop()
	g.ui.dot.show()
	hide()
	markers.hide()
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

func reset(g,approach=false):
	g.p=START+RUN*132. if approach else START
	g.lift=18. if approach else 0.
	g.vertical=0.
	relocate(g)
	speed=17. if approach else 0.
	throttle=.18 if approach else 0.
	grounded=not approach
	assistance=2 if approach else 0
	impact=false
	rates=Vector3.ZERO
	g.yaw=HEADING+PI if approach else HEADING
	g.pitch=0.
	attitude=Basis(Vector3.UP,g.yaw)*Basis(Vector3.RIGHT,-.21 if approach else .151)
	chase=Basis(Vector3.UP,g.yaw)
	orbit=0. if approach else 2.26
	cockpit=false
	position=g.region.point(g.p,HUB+g.lift)
	basis=attitude
	briefing="Заход на посадку  ·  W — прервать" if approach else "W — взлёт   ·   A/D — крен   ·   Пробел/Shift — тангаж   ·   B — выйти"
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
	var pitch_input=clampf(g.axis(KEY_UP,KEY_DOWN)+g.axis(KEY_SPACE,KEY_SHIFT),-1.,1.)
	var roll_input=g.axis(KEY_A,KEY_D)
	var turn=g.axis(KEY_Q,KEY_E)
	# Small steps bound ground penetration even with a slow software renderer.
	var n=maxi(1,ceili(dt/.025))
	for i in n:
		step(g,dt/n,power,pitch_input,roll_input,turn)
		if impact:
			reset(g)
			briefing="Вынужденный возврат на полосу   ·   W — взлёт"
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
			var remain=(g.p-START).dot(RUN)
			# Short assisted approach, then flare and brake. W cancels.
			var slope=clampf(g.lift/maxf(remain-49.,1.),.067,.242)
			attitude=Basis(Vector3.UP,HEADING+PI)*Basis(Vector3.RIGHT,-atan(slope))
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
	if not g.region.contains(target):
		impact=true
		return
	floor_y=g.region.altitude(target)+HUB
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
