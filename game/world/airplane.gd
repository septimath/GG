extends Node3D
## Arcade aircraft and launches from authored game sites.
const Model=preload("res://art/biplane.gd")
const APPROACH=1.
const HUBS=[.938,1.56,1.19]
const SPANS=[3.34,5.9,5.2]
const NAMES=["Биплан", "Реактивный самолёт", "Вертолёт"]
const Pads=preload("res://world/flight_pads.gd")
const AirPack=preload("res://art/aircraft_pack.gd")
const Region=preload("res://world/region.gd")
# Tuned for this fictional game map, not real aircraft performance.
const JET_CRUISE=120.
const JET_BOOST=285.
const BASE_FOV=72.
const Deck=preload("res://world/walk_surface.gd")
const Wreck=preload("res://world/aircraft_wreck.gd")
var pilot_fall=preload("res://world/pilot_fall.gd").new()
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
var coasting:=false
var loose_velocity:=Vector3.ZERO
var empty_time:=0.
var last_blast:Dictionary={}
var blast_id:=0
var parked:=false
var parked_yaw:=0.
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
var touch_look:=Vector2.ZERO
var cabin=preload("res://art/cabin.gd").new()
var orbit=0.
var chase=Basis.IDENTITY
var impact=false
var wall_impact:=false
var impact_point:=Vector2.ZERO
var crash_fx:Node3D
var road_landing:Dictionary={}
var road_phase=0 # 1: fly to entry, 2: descend along road, 3: ground rollout
var road_elapsed=0.
var road_entry_ready=false
const ROAD_RADIUS=590.
const ROAD_ROLLOUT=31.
const ROAD_ENTRY=165.
# Only the road pilot and its rollout clock run faster. Keep the exact
# substeps (including terrain, deck contact and both wingtip probes).
const ROAD_TIME_SCALE=3
const HELI_MAX=150./3.6
const HELI_REVERSE=18.
const HELI_LATERAL=16.
var lateral_speed:=0.
var yaw_rate:=0.
var hover_brake:=false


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

func reserves(g,q:Vector2,kind:int,bus:bool)->bool:
	if road_phase<2 or (grounded and speed<.1) or (road_phase==2 and g.lift>9.): return false
	var offset:Vector2=q-road_landing.p
	var d:Vector2=road_landing.dir
	var extra=4.5 if bus else 2.0
	return absf(offset.cross(d))<SPANS[selected]+extra and offset.dot(d)>-18.-extra and offset.dot(d)<ROAD_ROLLOUT+extra

func road_loaded(g,q:Vector2)->bool:
	return g.city.loaded.has(Vector2i((q/256.).floor()))

func road_window(g,p:Vector2,d:Vector2,roads:Array)->bool:
	var side=d.orthogonal()
	var height:float=g.region.altitude(p)
	var nearby=[]
	for line in roads:
		if absf(line.dir.dot(d))<.985: continue
		if p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p,line.a,line.b))<45.*45.:
			nearby.append(line)
	# Check the whole contact/rollout corridor, not just a point at touchdown.
	for metre in range(-12,37,4):
		var q=p+d*metre
		if not road_loaded(g,q): return false
		if absf(g.region.altitude(q)-height)>2.3: return false
		var paved=false
		for line in nearby:
			if q.distance_squared_to(Geometry2D.get_closest_point_to_segment(q,line.a,line.b))<1.8*1.8:
				paved=true
				break
		if not paved: return false
		for x in [0.,-SPANS[selected],SPANS[selected]]:
			if g.city.obstacle(q+side*x): return false
	return true

func road_plan(g)->Dictionary:
	var roads=[]
	var origin:Vector2=g.p
	for key in g.city.loaded:
		if (Vector2(key)*256.+Vector2(128.,128.)).distance_to(origin)>ROAD_RADIUS+190.: continue
		for r in g.city.loaded[key].roads:
			if r[4]<(7.5 if selected==1 else 6.): continue
			var a=Vector2(r[0],r[1])
			var b=Vector2(r[2],r[3])
			if a.distance_squared_to(b)<4.: continue
			roads.append({"a":a,"b":b,"dir":a.direction_to(b),"width":float(r[4])})
	var trials=[]
	for line in roads:
		var mid=Geometry2D.get_closest_point_to_segment(origin,line.a,line.b)
		if mid.distance_squared_to(origin)>ROAD_RADIUS*ROAD_RADIUS: continue
		for offset in [0.,-36.,36.,-72.,72.]:
			var q=Geometry2D.get_closest_point_to_segment(mid+line.dir*offset,line.a,line.b)
			if q.distance_squared_to(origin)>ROAD_RADIUS*ROAD_RADIUS: continue
			# Leave the FORT plaza, lots and approaches to ordinary traffic.
			if q.distance_squared_to(g.city.district.FORT)<187.*187.: continue
			trials.append({"p":q,"dir":line.dir,"width":line.width,"d2":q.distance_squared_to(origin)})
	trials.sort_custom(func(a,b):return a.d2<b.d2)
	var seen={}
	for site in trials:
		var p:Vector2=site.p
		var cell=Vector3i(floori(p.x/5.),floori(p.y/5.),roundi(fposmod(site.dir.angle(),PI)*5.))
		if seen.has(cell): continue
		seen[cell]=true
		var dir:Vector2=site.dir
		var forward=-Vector2(attitude.z.x,attitude.z.z)
		# Prefer the direction with the smaller repositioning turn.
		if dir.dot(forward)<0.: dir=-dir
		for d in [dir,-dir]:
			var entry=p-d*ROAD_ENTRY
			if not road_window(g,p,d,roads): continue
			var y:float=g.region.altitude(p)+.05+site.width*.009+HUBS[selected]
			var clear=true
			for i in range(12,int(ROAD_ENTRY)+34,8):
				var t=p-d*i
				if not road_loaded(g,t):
					clear=false
					break
				var sample_y=y+minf(i*.42,ROAD_ENTRY*.42)
				for lateral in [0.,-SPANS[selected],SPANS[selected]]:
					var sample=t+d.orthogonal()*lateral
					var wall=g.city.obstacle(sample,false)
					var obstacle_y:float=g.region.altitude(sample)+(float(wall[3]) if wall else 0.)
					if obstacle_y+2.>sample_y:
						clear=false
						break
				if not clear: break
			if clear:
				return {"p":p,"dir":d,"entry":entry,"y":y,"width":site.width}
	return {}

func start_road_approach(g):
	if grounded:
		g.tell("Самолёт уже на земле")
		return
	if road_phase in [1,2]:
		g.tell("Заход на дорогу")
		return
	road_landing=road_plan(g)
	if road_landing.is_empty():
		g.tell("Рядом нет достаточно прямой и свободной дороги для посадки")
		print("EW ROAD no safe road")
		return
	road_phase=1
	road_elapsed=0.
	road_entry_ready=false
	assistance=0
	throttle=.22
	g.tell("Быстрая посадка ×3")
	print("EW ROAD approach ",road_landing.p)

func cancel_road(g,message:String):
	road_phase=0
	road_landing={}
	assistance=0
	rates=Vector3.ZERO
	g.tell(message)
	print("EW ROAD cancel")

func entry_clearance(g,from:Vector2,angle:float)->float:
	var d=Vector2.UP.rotated(-angle)
	var required=-INF
	var look=clampf(speed*1.9,14.,75.)
	for fraction in [.25,.50,.75,1.]:
		var q=from+d*look*fraction
		for lateral in [0.,-SPANS[selected],SPANS[selected]]:
			var p=q+d.orthogonal()*lateral
			var wall=g.city.obstacle(p,false)
			var y:float=g.region.altitude(p)+(float(wall[3]) if wall else 0.)
			required=maxf(required,y+9.)
	return required

func route_to_road(g,dt:float,jet:bool):
	road_elapsed+=dt
	if road_elapsed>150.:
		cancel_road(g,"Не удалось зайти на дорогу. Управление возвращено")
		return
	var d:Vector2=road_landing.dir
	var target:Vector2=road_landing.p
	var entry:Vector2=road_landing.entry
	var from:Vector2=g.p
	var road_heading=atan2(-d.x,-d.y)
	var waypoint=entry-d*28.
	var aim:Vector2=waypoint-from
	var remain=(target-from).dot(d)
	var cross=(from-target).dot(d.orthogonal())
	var aim_heading=atan2(-aim.x,-aim.y)
	var target_y:float
	var target_speed:float
	if road_phase==1:
		var distance=aim.length()
		var entry_y:float=road_landing.y+ROAD_ENTRY*.42
		target_y=maxf(entry_y+minf(from.distance_to(entry)*.12,50.),g.region.altitude(from)+65.)
		target_speed=clampf(distance*.40,5.,38. if jet else 28.)
		if distance<12.: road_entry_ready=true
		if road_entry_ready:
			var corrected=d*34.-d.orthogonal()*clampf(cross,-30.,30.)*.8
			aim_heading=atan2(-corrected.x,-corrected.y)
			target_speed=14. if jet else 12.
		if remain<ROAD_ENTRY+15. and remain>ROAD_ENTRY-28. and absf(cross)<12. and absf(angle_difference(g.yaw,road_heading))<.5 and absf(position.y-entry_y)<19.:
			road_phase=2
			g.tell("Посадка ×3")
	else:
		var corrected=d*21.-d.orthogonal()*clampf(cross,-20.,20.)*.72
		aim_heading=atan2(-corrected.x,-corrected.y)
		target_y=road_landing.y+clampf(remain*.42-1.6,-2.0,75.)
		target_speed=clampf(maxf(remain,0.)*.16,10. if jet else 9.,23. if jet else 18.)
		if remain < -12. or absf(cross)>26.:
			cancel_road(g,"Заход прерван, дорога вне траектории")
			return
	if road_phase==1: target_y=maxf(target_y,entry_clearance(g,from,g.yaw))
	var yaw_delta=angle_difference(g.yaw,aim_heading)
	g.yaw+=clampf(yaw_delta,-1.65*dt,1.65*dt)
	speed=move_toward(speed,target_speed,dt*(48. if speed>target_speed else 14.))
	var vertical:float=clampf((target_y-position.y)*1.12,-speed*.54,speed*.55)
	if road_phase==2:
		vertical=clampf(vertical-minf(speed*.39,maxf(2.2,remain)*.17),-speed*.54,speed*.50)
	var pitch=asin(clampf(vertical/maxf(speed,1.),-.85,.85))
	var bank=clampf(yaw_delta*.32,-.45,.45)*(1. if road_phase==1 else clampf(remain/48.,0.,1.))
	var desired=Basis(Vector3.UP,g.yaw)*Basis(Vector3.RIGHT,pitch)*Basis(Vector3.BACK,bank)
	attitude=attitude.slerp(desired,1.-exp(-dt*6.))
	throttle=.17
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
	if coasting: return
	if kind<0 or kind>=NAMES.size() or kind==selected: return
	var old=selected
	if parked: stop(g)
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
		if selected==0: models[selected].build(mesh_root,g.city.mat,g.city.biplane_glass)
		else: models[selected].build(mesh_root,g.city.mat,selected)
		cabin.install(mesh_root,g,selected,models[selected])
	for i in visuals:
		visuals[i].visible=i==selected

func toggle(g):
	if coasting:
		g.tell("Дождитесь остановки самолёта")
		return
	if pilot_fall.active:
		g.tell("Сначала дождитесь приземления")
		return
	if g.mall.active: return
	if g.ui.options.visible: g.menu(false)
	if active:
		exit_here(g)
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
	board(g,false)
	reset(g)
	print("EW PLANE on ",launch," distance=",snappedf(g.p.distance_to(previous[0]),.1))
	print("EW PAD ",selected," ",launch_name)

func can_board(g)->bool:
	return parked and g.p.distance_to(Vector2(position.x,position.z))<=7. and absf(g.region.altitude(g.p)+g.lift-(position.y-HUBS[selected]))<2.5

func board(g,returning:=true):
	coasting=false
	previous=[g.p,g.yaw,g.pitch,g.third]
	g.helipad={}
	prepare_model(g)
	show()
	active=true
	parked=false
	g.avatar.hide()
	g.ui.dot.hide()
	if returning:
		g.p=Vector2(position.x,position.z)
		g.yaw=parked_yaw
		g.pitch=0.
		g.lift=0.
		g.vertical=0.
		g.ui.note.hide()
		print("EW PLANE on parked ",g.p)

func exit_here(g):
	if not active: return
	var here:=Vector2(position.x,position.z)
	var deck:=landing_roof(here) if selected==2 and grounded else {}
	parked_yaw=g.yaw
	stop(g)
	g.p=here
	g.pitch=previous[2]
	g.third=previous[3]
	g.heading=g.yaw
	if not grounded:
		var motion:Vector3=-attitude.z*speed
		if selected==2:
			var planar:=Vector2(lateral_speed,-speed).rotated(-parked_yaw)
			motion=Vector3(planar.x,vertical_speed,planar.y)
		else:
			motion.y=vertical_speed if absf(vertical_speed)>.001 else motion.y
		cockpit=false
		assistance=0
		road_phase=0
		cabin.pilots[selected].hide()
		coasting=true
		empty_time=0.
		loose_velocity=motion
		boost=0.
		if selected==1: models[selected].set_afterburner(0.)
		show()
		pilot_fall.release(g,position,motion,previous[3])
		return
	parked=true
	speed=0.
	throttle=0.
	vertical_speed=0.
	lateral_speed=0.
	yaw_rate=0.
	assistance=0
	road_phase=0
	cockpit=false
	touch_look=Vector2.ZERO
	cabin.pilots[selected].hide()
	cabin.beacons[selected].hide()
	show()
	var side:=Vector2.RIGHT.rotated(-parked_yaw)
	for offset in [side,-side,side.orthogonal(),-side.orthogonal()]:
		var q:Vector2=here+offset*2.6
		if not deck.is_empty():
			if q.distance_to(deck.p)>deck.radius-.35: continue
		elif g.city.obstacle(q): continue
		g.p=q
		break
	g.helipad=deck
	if not deck.is_empty(): g.lift=deck.asl-g.region.altitude(g.p)
	g.ui.note.hide()

func stop(g):
	coasting=false
	cabin.hide_panel()
	parked=false
	hide()
	if not active: return
	active=false
	g.audio.stop()
	g.cam.fov=BASE_FOV
	g.ui.dot.show()
	g.lift=0.
	g.vertical=0.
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
	road_landing={}
	road_phase=0
	var helicopter=selected==2
	g.p=launch+along*APPROACH if approach and not helicopter else launch
	g.lift=15. if approach and helicopter else (6. if approach else 0.)
	g.vertical=0.
	vertical_speed=0.
	lateral_speed=0.
	yaw_rate=0.
	hover_brake=false
	relocate(g)
	speed=(11. if selected==1 else 9.) if approach and not helicopter else 0.
	throttle=.18 if approach and not helicopter else 0.
	boost=0.
	g.cam.fov=BASE_FOV
	if selected==1: models[selected].set_afterburner(0.)
	grounded=not approach
	assistance=2 if approach else 0
	impact=false
	wall_impact=false
	rates=Vector3.ZERO
	g.yaw=heading
	g.pitch=0.
	attitude=Basis(Vector3.UP,g.yaw)*Basis(Vector3.RIGHT,(-.21 if approach else .151) if selected==0 else 0.)
	chase=Basis(Vector3.UP,g.yaw)
	orbit=0. if approach else .42
	cockpit=false
	touch_look=Vector2.ZERO
	floor_y=get_floor(g,g.p)
	position=Vector3(g.p.x,floor_y+g.lift,g.p.y)
	basis=attitude
	g.ui.note.hide()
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
		KEY_V:
			cockpit=not cockpit
			touch_look=Vector2.ZERO
		KEY_R: reset(g)
		KEY_L:
			if selected==2: reset(g,true)
			else: start_road_approach(g)
		KEY_X:
			if not grounded:
				if selected==2:
					hover_brake=true
					assistance=0
					g.tell("Торможение до зависания")
					return
				if road_phase in [1,2]: cancel_road(g,"Заход отменён. Ручное управление")
				assistance=0
				attitude=Basis(Vector3.UP,g.yaw)
				rates=Vector3.ZERO
				g.tell("Горизонт выровнен")
		KEY_F,KEY_G: g.tell("E — выйти из кабины")

func tick(g,dt):
	var power=g.axis(KEY_W,KEY_S)
	var pitch_input:float=g.axis(KEY_DOWN,KEY_UP)
	if selected==0: pitch_input+=g.axis(KEY_SPACE,KEY_SHIFT)
	elif selected==1 and g.held(KEY_SPACE): pitch_input+=1.
	pitch_input=clampf(pitch_input,-1.,1.)
	var boost_requested:bool=selected==1 and g.held(KEY_SHIFT) and power>=0.
	var roll_input=g.axis(KEY_A,KEY_D)
	var turn:=float(g.held(KEY_Z) or g.held(KEY_Q))-float(g.held(KEY_C))
	var move:Vector2=g.ui.touch_control.axes[0]
	var control:Vector2=g.ui.touch_control.axes[1]
	turn=clampf(turn-move.x,-1.,1.)
	if selected==2:
		# The only mobile stick flies horizontally; W/S (including the
		# mobile altitude buttons) remain independent vertical commands.
		pitch_input=clampf(pitch_input+move.y,-1.,1.)
		roll_input=clampf(roll_input+g.axis(KEY_LEFT,KEY_RIGHT),-1.,1.)
		if g.held(KEY_SPACE):
			hover_brake=true
			assistance=0
	else:
		power=clampf(power-move.y,-1.,1.)
		pitch_input=clampf(pitch_input+control.y,-1.,1.)
		roll_input=clampf(roll_input-control.x,-1.,1.)
	# Boost is a held command, but must respect combined reverse thrust.
	boost_requested=boost_requested and power>=0.
	# Small steps bound ground penetration even with a slow software renderer.
	var n=maxi(1,ceili(dt/minf(.025,3.0/maxf(120.,speed+4.))))
	for i in n:
		step(g,dt/n,power,pitch_input,roll_input,turn,boost_requested)
		if impact:
			if selected!=2 and crash_in_air(g,position):
				return
			reset(g)
			g.tell("Возврат к месту старта")
			break
	var visual_turn=clampf(yaw_rate*.34+turn*.45,-1.,1.) if selected==2 else (turn if not grounded else roll_input)
	models[selected].animate(dt,travel_speed(),throttle,visual_turn,-speed/HELI_MAX if selected==2 else pitch_input)
	if selected==1: models[selected].set_afterburner(boost)
	g.cam.fov=lerpf(g.cam.fov,BASE_FOV+10.*boost,1.-exp(-dt*3.8))

# For local or validated online arcade contact. The supplied point only
# anchors the cosmetic effect; the pilot always leaves their own aircraft.
func crash_in_air(g,contact:Vector3=Vector3.INF)->bool:
	if not active or selected==2 or pilot_fall.active: return false
	var inbound:Vector3=-attitude.z
	var away:=Vector2(-inbound.x,-inbound.z)
	if away.length_squared()<.04: away=Vector2.UP.rotated(-g.yaw)
	var from_body:Vector3=position
	var saved_speed:float=speed
	var is_wall:=wall_impact
	var center:=from_body if not contact.is_finite() else from_body.lerp(contact,clampf(4./maxf(4.,from_body.distance_to(contact)),0.,1.))
	if is_wall: center-=inbound*.42
	explode(g,center,inbound,saved_speed,is_wall)
	var was_third:bool=bool(previous[3]) if previous!=null else g.third
	stop(g)
	pilot_fall.start(g,from_body,inbound*saved_speed,away,is_wall,was_third)
	impact=false
	wall_impact=false
	g.tell("Аварийный выход  ·  дождитесь приземления")
	print("EW PILOT EXIT ",g.p," height=",snappedf(g.lift,.1))
	return true

func explode(g,center:Vector3,inbound:Vector3,approach:float,wall:bool):
	if not crash_fx:
		crash_fx=Wreck.new()
		g.add_child(crash_fx)
	blast_id+=1
	last_blast={"id":blast_id,"time":Time.get_ticks_msec(),"position":center,"model":selected,"direction":inbound,"speed":approach,"wall":wall}
	crash_fx.start(g.region,g.city,center,inbound,selected,approach,wall)

# A second trajectory, never writes to the pilot, camera, or player input.
func tick_empty(g,dt:float):
	if not coasting: return
	var n:=maxi(1,ceili(dt*maxf(40.,loose_velocity.length()/1.25)))
	for i in n:
		if not coasting: return
		coast_step(g,dt/n)
	throttle=move_toward(throttle,0.,dt*.74)
	models[selected].animate(dt,speed,throttle,0.,0.)

func coast_step(g,dt:float):
	empty_time+=dt
	var lost_lift:=smoothstep(0.,2.3,empty_time)
	var drag:=.092+lost_lift*.092+loose_velocity.length()*.00081
	loose_velocity.x*=exp(-drag*dt)
	loose_velocity.z*=exp(-drag*dt)
	loose_velocity.y=move_toward(loose_velocity.y,-43.,dt*(2.32+lost_lift*6.3+absf(loose_velocity.y)*.31))
	var next:Vector3=position+loose_velocity*dt
	var q:=Vector2(next.x,next.z)
	var horizontal:=Vector2(loose_velocity.x,loose_velocity.z)
	if selected!=2 and horizontal.length_squared()>.3: parked_yaw=atan2(-horizontal.x,-horizontal.y)
	var tilt:=clampf(atan2(loose_velocity.y,maxf(4.,horizontal.length())),-1.14,.83)
	if selected==2: tilt=-.21*lost_lift
	var roll:=sin(empty_time*.94)*.198*lost_lift
	attitude=attitude.slerp(Basis(Vector3.UP,parked_yaw)*Basis(Vector3.RIGHT,tilt)*Basis(Vector3.BACK,roll),1.-exp(-dt*1.64))
	basis=attitude
	speed=horizontal.length()
	vertical_speed=loose_velocity.y
	var ground:float=g.region.altitude(q)
	if next.y-ground<255.:
		var rest:float=ground+HUBS[selected]
		var hit_wall:=false
		for wing in [0.,-SPANS[selected],SPANS[selected]]:
			var edge:Vector2=q+Vector2(attitude.x.x,attitude.x.z)*wing
			var y:float=next.y+attitude.x.y*wing
			var wall=g.city.obstacle(edge)
			var h:float=g.region.altitude(edge)
			if wall and h+wall[3]>y-.38:
				hit_wall=true
				break
			if wing==0.:
				# Bridges, landing pads and actual roofs, also when a building
				# has a datum different from the terrain at this point.
				rest=maxf(rest,Deck.below(g,edge,position.y+.01)+HUBS[selected])
		if hit_wall or next.y<=rest:
			var hard:bool=hit_wall or absf(vertical_speed)>7.1 or speed>24. or attitude.y.y<.78
			coasting=false
			if hard:
				hide()
				parked=false
				explode(g,position,-attitude.z,loose_velocity.length(),hit_wall)
				print("EW EMPTY CRASH ",selected," ",position)
				return
			next.y=rest
			attitude=Basis(Vector3.UP,parked_yaw)
			basis=attitude
			grounded=true
			parked=true
			vertical_speed=0.
			speed=0.
			lateral_speed=0.
			throttle=0.
			loose_velocity=Vector3.ZERO
			cabin.beacons[selected].hide()
			print("EW EMPTY LANDED ",next)
	position=next

func stream_lead() -> Vector2:
	if not active or selected!=1 or grounded or speed<85.: return Vector2.ZERO
	return -Vector2(attitude.z.x,attitude.z.z)*minf(speed*1.65,440.)

func step(g,dt,power,pitch_input,roll_input,turn,boost_requested=false):
	if selected==2:
		helicopter_step(g,dt,power,pitch_input,roll_input,turn)
		return
	var fast:bool=road_phase!=0 and power<=0. and (road_phase!=3 or speed>0.)
	for i in (ROAD_TIME_SCALE if fast else 1):
		fixed_wing_step(g,dt,power,pitch_input,roll_input,turn,boost_requested)
		if impact or road_phase==0 or (grounded and speed==0.): break

func fixed_wing_step(g,dt,power,pitch_input,roll_input,turn,boost_requested):
	var jet=selected==1
	var boosting:bool=jet and boost_requested and not grounded and g.lift>12. and assistance!=2 and road_phase==0
	boost=move_toward(boost,1. if boosting else 0.,dt*(2.7 if boosting else 4.))
	var climb_pitch=.83 if jet else .66
	var rotation_speed=17. if jet else 15.
	if road_phase in [1,2] and power>0.:
		cancel_road(g,"Заход отменён. Ручное управление")
		throttle=.58
	if road_phase==3 and power>0.:
		road_phase=0
		road_landing={}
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
			var acceleration=10. if power<0 else (5.36 if jet else 4.9)*lerpf(.33,1.,smoothstep(.0,.50,throttle))
			speed=move_toward(speed,throttle*(50. if jet else 30.),dt*acceleration)
		g.yaw+=(turn+roll_input)*dt*minf(1.37,speed*.18)
		var resting_pitch=0. if jet else lerpf(.151,.04,clampf(speed/14.,0.,1.))
		var rotate=smoothstep(rotation_speed*.68,rotation_speed,speed) if assistance!=3 else 0.
		attitude=Basis(Vector3.UP,g.yaw)*Basis(Vector3.RIGHT,resting_pitch+.17*rotate)
		if speed>=rotation_speed and throttle>.56:
			grounded=false
			assistance=1
			print("EW PLANE airborne")
	var sink=0.
	if not grounded:
		if assistance==1 and (pitch_input or roll_input or turn or power<0): assistance=0
		if road_phase in [1,2]:
			route_to_road(g,dt,jet)
		elif assistance==2:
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
				var current_pitch=asin(clampf(-attitude.z.y,-1.,1.))
				var desired_pitch=climb_pitch*clampf((119.-g.lift)/27.,0.,1.)
				var rising_pitch=move_toward(current_pitch,desired_pitch,dt*(1.34 if jet else 1.06))
				attitude=Basis(Vector3.UP,g.yaw)*Basis(Vector3.RIGHT,rising_pitch)
				if g.lift>=118. and absf(rising_pitch)<.09: assistance=0
			else:
				attitude=attitude*Basis(Vector3.RIGHT,rates.x*dt)*Basis(Vector3.UP,rates.y*dt)*Basis(Vector3.BACK,rates.z*dt)
				attitude=Basis(Vector3.UP,attitude.x.y*clampf(attitude.y.y,0.,1.)*.47*dt)*attitude
				attitude=attitude.orthonormalized()
			sink=clampf((14.-speed)*.65,0.,6.)
		if road_phase not in [1,2] and absf(attitude.z.y)<.98: g.yaw=atan2(attitude.z.x,attitude.z.z)
	var vel=-attitude.z*speed
	var target=g.p+Vector2(vel.x,vel.z)*dt
	floor_y=get_floor(g,target)
	if road_phase>=2:
		var offset:Vector2=target-road_landing.p
		if absf(offset.cross(road_landing.dir))<road_landing.width*.5 and absf(offset.dot(road_landing.dir))<ROAD_ROLLOUT+5.:
			floor_y=g.region.altitude(target)+.05+road_landing.width*.009+HUBS[selected]
	var next_y=floor_y if grounded else position.y+(vel.y-sink)*dt
	var ceiling:float=g.region.altitude(target)+Region.FLIGHT_CEILING_AGL
	if next_y>ceiling:
		next_y=ceiling
		if vel.y>0.:
			attitude=Basis(Vector3.UP,g.yaw)
			rates=Vector3.ZERO
			if position.y<ceiling-.65: g.tell("Верхняя граница полёта · 2 км")
	if not grounded and next_y<=floor_y:
		var road_touchdown=false
		if road_phase==2:
			var offset:Vector2=target-road_landing.p
			road_touchdown=absf(offset.cross(road_landing.dir))<2.2 and absf(offset.dot(road_landing.dir))<12.
		if not road_touchdown and not on_strip(target):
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
		g.tell("Мягкая посадка")
		if road_touchdown:
			road_phase=3
			print("EW ROAD landed ",target)
		print("EW PLANE landed")
	# Respect mapped obstacles, including local height above ground. Never
	# paint or modify surrounding buildings on impact.
	if next_y-floor_y<220.:
		for i in [0.,-SPANS[selected],SPANS[selected]]:
			var q=target+Vector2(attitude.x.x,attitude.x.z)*i
			var wall=g.city.obstacle(q)
			if wall and g.region.altitude(q)+maxf(1.,wall[3])>next_y+attitude.x.y*i-.46:
				impact=true
				# A wall causes outward ejection drift rather than the
				# normal sideways drift used for other fixed-wing impacts.
				if not wall[0].is_empty():
					wall_impact=true
					impact_point=q
				return
	g.p=target
	g.lift=next_y-floor_y
	vertical_speed=0. if grounded else (next_y-position.y)/maxf(dt,.00001)
	position=Vector3(g.p.x,next_y,g.p.y)
	basis=attitude
	if speed>1.: orbit=move_toward(orbit,0.,dt*1.14)
	var following=Basis(Vector3.UP,g.yaw+orbit)
	if not grounded:
		# Chase heading follows the nose; only a fraction of bank is transferred.
		following=following*Basis(Vector3.RIGHT,asin(clampf(-attitude.z.y,-1.,1.))*.65)*Basis(Vector3.BACK,attitude.x.y*.19)
	chase=chase.slerp(following,1.-exp(-dt*5.5))

func travel_speed() -> float:
	return Vector2(speed,lateral_speed).length() if selected==2 else absf(speed)

func helicopter_step(g,dt,power,pitch_input,roll_input,turn):
	if assistance==2 and power>0: assistance=0
	# A/D yaw and Z/C sideways are independent. Both are body-relative,
	# so yawing in a hover cannot push the aircraft out of a rooftop circle.
	if assistance==2:
		power=-clampf(g.lift*.13,.13,.54)
		roll_input=0.
	if hover_brake:
		power=0.
		roll_input=0.
	var yaw_limit=lerpf(2.12,1.20,travel_speed()/HELI_MAX)
	yaw_rate=move_toward(yaw_rate,0. if grounded else roll_input*yaw_limit,dt*(13. if roll_input==0. else 9.6))
	g.yaw=wrapf(g.yaw+yaw_rate*dt,-PI,PI)
	var level=Basis(Vector3.UP,g.yaw)
	var velocity=Vector2(speed,lateral_speed)
	var stick=Vector2(-pitch_input*(HELI_MAX if pitch_input<0. else HELI_REVERSE),-turn*HELI_LATERAL)
	if grounded or assistance==2 or hover_brake: stick=Vector2.ZERO
	var brake=velocity.dot(stick)<=0. or stick.length_squared()<velocity.length_squared()
	var accel=34. if hover_brake else (21. if brake else 13.5)
	velocity=velocity.move_toward(stick.limit_length(HELI_MAX),dt*accel)
	speed=velocity.x
	lateral_speed=velocity.y
	var next=g.p+Vector2(lateral_speed,-speed).rotated(-g.yaw)*dt
	var roof=landing_roof(next)
	floor_y=float(roof.asl if not roof.is_empty() else g.region.altitude(next))+HUBS[2]
	vertical_speed=move_toward(vertical_speed,power*(10. if power>0. else 8.),dt*(32. if power==0. else 19.))
	if hover_brake and velocity==Vector2.ZERO and vertical_speed==0. and yaw_rate==0.: hover_brake=false
	var ceiling:float=g.region.altitude(next)+Region.FLIGHT_CEILING_AGL
	var y=minf(position.y+vertical_speed*dt,ceiling)
	if y>=ceiling: vertical_speed=minf(0.,vertical_speed)
	if y<=floor_y+0.00002 and vertical_speed<=0.:
		if roof.is_empty():
			impact=true
			return
		if vertical_speed < -6.1 or velocity.length()>4.:
			impact=true
			return
		if not grounded:
			g.tell("Вертолёт сел")
			print("EW HELI landed")
		y=floor_y
		grounded=true
		assistance=0
		vertical_speed=0.
		speed=0.
		lateral_speed=0.
		yaw_rate=0.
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
	throttle=move_toward(throttle,0. if grounded else .48+maxf(0.,power)*.31+.18*travel_speed()/HELI_MAX,dt*1.6)
	g.p=next
	g.lift=y-floor_y
	position=Vector3(next.x,y,next.y)
	var bank=clampf(yaw_rate*(.025+.14*absf(speed)/HELI_MAX)-.14*lateral_speed/HELI_LATERAL,-.28,.28)
	var tilt=-.24*speed/HELI_MAX
	attitude=attitude.slerp(level*Basis(Vector3.RIGHT,tilt)*Basis(Vector3.BACK,bank),1.-exp(-dt*9.))
	basis=attitude
	orbit=move_toward(orbit,0.,dt*.8)
	chase=chase.slerp(Basis(Vector3.UP,g.yaw+orbit),1.-exp(-dt*8.))

# Independent of attitude, yaw and simulation input. A swipe only moves the view.
func look_touch(relative:Vector2):
	var sensitivity:=.006
	touch_look.x=clampf(touch_look.x-relative.x*sensitivity,-2.8,2.8)
	touch_look.y=clampf(touch_look.y+relative.y*sensitivity,-.48,.85)

func camera(g):
	cabin.update(self,g)
	g.sky.flakes.position=position+Vector3.UP*10.
	if cockpit:
		g.cam.basis=attitude*Basis(Vector3.UP,touch_look.x)*Basis(Vector3.RIGHT,-touch_look.y) if touch_look!=Vector2.ZERO else attitude
		g.cam.position=position+attitude*(Vector3(0,.64,-1.47) if selected==0 else (Vector3(0,1.4,-5.8) if selected==1 else Vector3(0,1.2,-2.25)))
	else:
		var frame:Basis=Basis(Vector3.UP,touch_look.x)*chase if touch_look!=Vector2.ZERO else chase
		var back=frame.z*((6.1 if selected==0 else 11.5)+minf(absf(speed),45.)*.066)
		var offset:Vector3=back+Vector3.UP*(2.43+minf(speed,45.)*.033)
		if touch_look.y!=0.: offset=offset.rotated(frame.x,-touch_look.y)
		g.cam.position=position+offset
		var below=g.region.altitude(Vector2(g.cam.position.x,g.cam.position.z))
		g.cam.position.y=maxf(g.cam.position.y,below+.65)
		g.cam.look_at(position-frame.z*1.06,frame.y)

func hud(g):
	if g.ui.settings.audio and not g.ui.options.visible:
		g.audio.pitch_scale=.68+.92*throttle+minf(travel_speed(),45.)*.012+boost*.28
		if not g.audio.playing: g.audio.play()
	elif g.audio.playing: g.audio.stop()
	if g.ui.meter.visible and selected==2:
		var status="На площадке" if grounded else ("Зависание" if travel_speed()<.2 else "Полёт")
		if assistance==2: status="Посадка"
		elif hover_brake: status="Торможение"
		elif absf(vertical_speed)>.2: status="Вертикаль  %+.1f м/с"%vertical_speed
		elif absf(lateral_speed)>absf(speed): status="Сдвиг влево" if lateral_speed<0. else "Сдвиг вправо"
		elif speed<-.2: status="Назад"
		g.ui.meter.text="  %d км/ч   ·   %d м   ·   %s  "%[roundi(travel_speed()*3.6),roundi(g.lift),status]
	if cockpit: g.ui.note.hide()
	if g.ui.note.visible and not g.ui.touch_control.enabled:
		var y:float=g.ui.hud.size.y-112.
		if selected!=2 and g.ui.note.position.x+g.ui.note.size.x>g.ui.flight_meter.position.x:
			y=g.ui.flight_meter.position.y-g.ui.note.size.y-9.
		g.ui.note.position.y=y
