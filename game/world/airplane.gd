extends Node3D
## Arcade aircraft and launches from authored game sites.
const Model=preload("res://art/biplane.gd")
const APPROACH=1.
const HUBS=[.938,1.56,1.19]
const SPANS=[3.34,5.9,5.2]
const NAMES=["Биплан", "Реактивный самолёт", "Вертолёт"]
const Pads=preload("res://world/flight_pads.gd")
const AirPack=preload("res://art/aircraft_pack.gd")
const LIMIT=640.
# Tuned for this fictional game map, not real aircraft performance.
const JET_CRUISE=120.
const JET_BOOST=285.
const BASE_FOV=72.
var launch:Vector2
var along:Vector2
var heading:float
var models={}
var visuals={}
var selected=0
var launch_name=""
var launch_site:Dictionary
var roofs:Array[Dictionary]=[]
var vertical_speed=0.
var active=false
var grounded=true
var previous
var speed=0.
var throttle=0.
var boost=0.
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

func quick_start(g,kind:int=0):
	selected=kind
	g.ui.atlas.choose(0)
	g.ui.submit()
	# The direct link enters through the same pad selection as B.
	while g.active and g.ready_ms<0 and not g.city.failure:
		await g.get_tree().process_frame
	if g.active and not active and not g.ui.options.visible: toggle(g)

func inside(region,q:Vector2)->bool:
	return region.contains(q) or (region.contains(q+Vector2(0,.03)) and region.contains(q-Vector2(0,.03)))

func reserves(_g,_q:Vector2,_kind:int,_bus:bool)->bool:
	# Dedicated sites never hold traffic on the surrounding road lanes.
	return false

func find_launch(g,home:Vector2)->bool:
	var site=Pads.nearest(g.region,home,Pads.ROOF if selected==2 else Pads.STRIP)
	if site.is_empty(): return false
	launch_site=site
	if selected==2: roofs=Pads.all(g.region,Pads.ROOF)
	launch=site.p
	along=site.dir
	heading=atan2(-along.x,-along.y)
	launch_name=site.name
	return true

func select(g,kind:int):
	if kind<0 or kind>=NAMES.size() or kind==selected: return
	var old=selected
	selected=kind
	if not active: return
	if not find_launch(g,previous[0]):
		selected=old
		g.tell("Площадка не найдена")
		return
	prepare_model(g)
	reset(g)

func prepare_model(g):
	if not models.has(selected):
		var mesh_root=Node3D.new()
		add_child(mesh_root)
		visuals[selected]=mesh_root
		models[selected]=Model.new() if selected==0 else AirPack.new()
		if selected==0: models[selected].build(mesh_root,g.city.mat)
		else: models[selected].build(mesh_root,g.city.mat,selected)
	for i in visuals:
		visuals[i].visible=i==selected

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
	if not find_launch(g,g.p):
		g.tell("Площадка не найдена")
		return
	previous=[g.p,g.yaw,g.pitch,g.third]
	g.remove_car()
	prepare_model(g)
	show()
	active=true
	g.avatar.hide()
	g.ui.dot.hide()
	reset(g)
	print("EW PLANE on ",launch," distance=",snappedf(g.p.distance_to(previous[0]),.1))
	print("EW PAD ",selected," ",launch_name)

func stop(g,restore=false):
	if not active: return
	active=false
	g.audio.stop()
	g.cam.fov=BASE_FOV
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

func reset(g,approach=false):
	var helicopter=selected==2
	g.p=launch+along*APPROACH if approach and not helicopter else launch
	g.lift=15. if approach and helicopter else (6. if approach else 0.)
	g.vertical=0.
	vertical_speed=0.
	relocate(g)
	speed=(11. if selected==1 else 9.) if approach and not helicopter else 0.
	throttle=.18 if approach and not helicopter else 0.
	boost=0.
	g.cam.fov=BASE_FOV
	if selected==1: models[selected].set_afterburner(0.)
	grounded=not approach
	assistance=2 if approach else 0
	impact=false
	rates=Vector3.ZERO
	g.yaw=heading
	g.pitch=0.
	attitude=Basis(Vector3.UP,g.yaw)*Basis(Vector3.RIGHT,(-.21 if approach else .151) if selected==0 else 0.)
	chase=Basis(Vector3.UP,g.yaw)
	orbit=0. if approach else .42
	cockpit=false
	floor_y=get_floor(g,g.p)
	position=Vector3(g.p.x,floor_y+g.lift,g.p.y)
	basis=attitude
	if approach:
		briefing="Посадка  ·  W — прервать"
	elif helicopter:
		briefing=launch_name+"  ·  W/S — высота  ·  Вверх/Вниз — ход  ·  A/D — поворот  ·  L — посадка  ·  B — выход"
	else:
		briefing=launch_name+"  ·  W — взлёт  ·  Вниз: нос вверх  ·  Вверх: нос вниз  ·  A/D крен  ·  B выход"
	if selected==1 and not approach: briefing+="  ·  Shift — форсаж"
	print("EW PLANE ", "approach" if approach else "ready")

func landing_roof(q:Vector2)->Dictionary:
	for site in roofs:
		if q.distance_squared_to(site.p)<=pow(site.radius-.3,2): return site
	return {}

func on_strip(q:Vector2,margin=0.)->bool:
	var offset:Vector2=q-launch_site.center
	return absf(offset.dot(along))<=launch_site.length*.5+margin and absf(offset.cross(along))<=launch_site.radius+margin

func get_floor(g,q:Vector2)->float:
	var y:float=g.region.altitude(q)
	if selected==2:
		var site=landing_roof(q)
		if not site.is_empty(): y=site.asl
	elif on_strip(q):
		y+=Pads.STRIP_RISE
	return y+HUBS[selected]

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
	var pitch_input:float=g.axis(KEY_DOWN,KEY_UP)
	if selected==0: pitch_input+=g.axis(KEY_SPACE,KEY_SHIFT)
	elif selected==1 and g.held(KEY_SPACE): pitch_input+=1.
	pitch_input=clampf(pitch_input,-1.,1.)
	var boost_requested:bool=selected==1 and g.held(KEY_SHIFT) and power>=0.
	var roll_input=g.axis(KEY_A,KEY_D)
	var turn=g.axis(KEY_Q,KEY_E)
	if selected==2: turn=clampf(turn+g.axis(KEY_LEFT,KEY_RIGHT),-1.,1.)
	# Small steps bound ground penetration even with a slow software renderer.
	var n=maxi(1,ceili(dt/minf(.025,3.0/maxf(120.,speed+4.))))
	for i in n:
		step(g,dt/n,power,pitch_input,roll_input,turn,boost_requested)
		if impact:
			reset(g)
			briefing="Возврат к месту старта   ·   W — взлёт"
			break
	var visual_turn=clampf(turn+roll_input,-1.,1.) if selected==2 else (turn if not grounded else roll_input)
	models[selected].animate(dt,absf(speed),throttle,visual_turn,pitch_input)
	if selected==1: models[selected].set_afterburner(boost)
	g.cam.fov=lerpf(g.cam.fov,BASE_FOV+10.*boost,1.-exp(-dt*3.8))

func stream_lead() -> Vector2:
	if not active or selected!=1 or grounded or speed<85.: return Vector2.ZERO
	return -Vector2(attitude.z.x,attitude.z.z)*minf(speed*1.65,440.)

func step(g,dt,power,pitch_input,roll_input,turn,boost_requested=false):
	if selected==2:
		helicopter_step(g,dt,power,pitch_input,roll_input,turn)
		return
	var jet=selected==1
	var boosting:bool=jet and boost_requested and not grounded and g.lift>12. and assistance!=2
	boost=move_toward(boost,1. if boosting else 0.,dt*(2.7 if boosting else 4.))
	var climb_pitch=.83 if jet else .66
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
			speed=move_toward(speed,throttle*(50. if jet else 30.),dt*(10. if power<0 else (5.36 if jet else 4.9)))
		g.yaw+=(turn+roll_input)*dt*minf(1.37,speed*.18)
		attitude=Basis(Vector3.UP,g.yaw)*Basis(Vector3.RIGHT,0. if jet else lerpf(.151,.04,clampf(speed/14.,0.,1.)))
		if speed>=(17. if jet else 15.) and throttle>.56:
			grounded=false
			assistance=1
			attitude=Basis(Vector3.UP,g.yaw)*Basis(Vector3.RIGHT,climb_pitch)
			g.tell("A/D — бочка  ·  Пробел — петля  ·  X — горизонт  ·  L — посадка"+("  ·  Shift — форсаж" if jet else ""))
			print("EW PLANE airborne")
	var sink=0.
	if not grounded:
		if assistance==1 and (pitch_input or roll_input or turn or power<0): assistance=0
		if assistance==2:
			var remain=(launch+along*11.-g.p).dot(along)
			# Short assisted approach, then flare and brake. W cancels.
			var slope=clampf(g.lift/maxf(remain+2.,1.),.19,.68)
			attitude=Basis(Vector3.UP,heading)*Basis(Vector3.RIGHT,-atan(slope))
			speed=move_toward(speed,10. if jet else 9.,3.1*dt)
			sink=.37
		else:
			var gain=clampf((speed-4.)/13.,.25,1.)
			rates=rates.lerp(Vector3(1.12*pitch_input,.63*turn,1.86*roll_input)*gain,1.-exp(-dt*5.7))
			var target_speed=6.+throttle*((JET_CRUISE-6.) if jet else 44.)
			var acceleration=7.5 if power<0 else 5.6
			if jet:
				target_speed=lerpf(target_speed,JET_BOOST,boost)
				acceleration=lerpf(13. if speed>target_speed else 9.,78.,boost)
			speed=clampf(move_toward(speed,target_speed,dt*acceleration)+attitude.z.y*dt*4.8,5.,(JET_BOOST if jet else 62.))
			if assistance==1:
				attitude=Basis(Vector3.UP,g.yaw)*Basis(Vector3.RIGHT,climb_pitch*clampf((119.-g.lift)/27.,0.,1.))
				if g.lift>=118.: assistance=0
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
	floor_y=get_floor(g,target)
	var next_y=floor_y if grounded else position.y+(vel.y-sink)*dt
	if next_y-floor_y>LIMIT:
		next_y=floor_y+LIMIT
		if vel.y>0.:
			attitude=Basis(Vector3.UP,g.yaw)
			rates=Vector3.ZERO
			g.tell("Верхняя граница полёта")
	if not grounded and next_y<=floor_y:
		if not on_strip(target):
			impact=true
			return
		if attitude.y.y<.81 or absf(vel.y-sink)>7.1 or speed>(32. if jet else 26.):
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
		for i in [0.,-SPANS[selected],SPANS[selected]]:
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

func helicopter_step(g,dt,power,pitch_input,roll_input,turn):
	if assistance==2 and power>0: assistance=0
	if assistance==2: power=-.48
	var yaw_input=clampf(roll_input+turn,-1.,1.)
	g.yaw+=yaw_input*dt*1.38
	var level=Basis(Vector3.UP,g.yaw)
	var desired_speed=0. if grounded or assistance==2 else -pitch_input*14.
	speed=move_toward(speed,desired_speed,dt*11.)
	if grounded and power<=0.: speed=0.
	var next=g.p-Vector2(level.z.x,level.z.z)*speed*dt
	if not inside(g.region,next):
		impact=true
		return
	var roof=landing_roof(next)
	floor_y=float(roof.asl if not roof.is_empty() else g.region.altitude(next))+HUBS[2]
	vertical_speed=move_toward(vertical_speed,power*7.3,dt*15.)
	var y=minf(position.y+vertical_speed*dt,floor_y+LIMIT)
	if y<=floor_y+0.00002 and vertical_speed<=0.:
		if roof.is_empty():
			impact=true
			return
		if vertical_speed < -6.1 or absf(speed)>4.:
			impact=true
			return
		if not grounded:
			g.tell("Вертолёт сел  ·  W — взлететь  ·  B — выйти")
			print("EW HELI landed")
		y=floor_y
		grounded=true
		assistance=0
		vertical_speed=0.
	else:
		if grounded: print("EW HELI airborne")
		grounded=false
	if y-floor_y<220.:
		for offset in [Vector2.ZERO,Vector2(level.x.x,level.x.z)*SPANS[2],Vector2(-level.x.x,-level.x.z)*SPANS[2]]:
			var q=next+offset
			# The deck is the intended contact surface, not a wall.
			if not roof.is_empty() and y>=floor_y-.15: continue
			var wall=g.city.obstacle(q)
			if wall and g.region.altitude(q)+maxf(1.,wall[3])>y-.55:
				impact=true
				return
	throttle=move_toward(throttle,0. if grounded else .52+maxf(0.,power)*.36,dt*1.3)
	g.p=next
	g.lift=y-floor_y
	position=Vector3(next.x,y,next.y)
	attitude=attitude.slerp(level*Basis(Vector3.RIGHT,-speed*.015)*Basis(Vector3.BACK,yaw_input*.14 if not grounded else 0.),1.-exp(-dt*6.))
	basis=attitude
	orbit=move_toward(orbit,0.,dt*.8)
	chase=chase.slerp(Basis(Vector3.UP,g.yaw+orbit),1.-exp(-dt*5.5))

func camera(g):
	g.sky.flakes.position=position+Vector3.UP*10.
	if cockpit:
		g.cam.basis=attitude
		g.cam.position=position+attitude*(Vector3(0,.64,-1.47) if selected==0 else (Vector3(0,1.4,-5.8) if selected==1 else Vector3(0,1.2,-2.25)))
	else:
		var back=chase.z*((6.1 if selected==0 else 11.5)+minf(absf(speed),45.)*.066)
		g.cam.position=position+back+Vector3.UP*(2.43+minf(speed,45.)*.033)
		var below=g.region.altitude(Vector2(g.cam.position.x,g.cam.position.z))
		g.cam.position.y=maxf(g.cam.position.y,below+.65)
		g.cam.look_at(position-chase.z*1.06,chase.y)

func hud(g):
	if g.ui.settings.audio and not g.ui.options.visible:
		g.audio.pitch_scale=.68+.92*throttle+minf(speed,45.)*.012+boost*.28
		if not g.audio.playing: g.audio.play()
	elif g.audio.playing: g.audio.stop()
	g.ui.meter.visible=not g.ui.options.visible
	g.ui.meter.text="  %d км/ч   ·   %d м  "%[roundi(absf(speed)*3.6),roundi(g.lift)]
	if selected==1: g.ui.meter.text+=" ·  "+("ФОРСАЖ  " if boost>.12 else "Shift: форсаж  ")
	g.ui.note.position.y=g.ui.hud.size.y-134
