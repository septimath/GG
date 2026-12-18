extends Node3D
const Deck=preload("res://world/walk_surface.gd")
const Flight=preload("res://world/snow_flight.gd")
const Props=preload("res://world/snow_props.gd")
const PACK_TIME=.68
const THROW_TIME=.34
const CAPACITY=16
var drifts=preload("res://world/snow_drifts.gd").new()
var party=preload("res://world/confetti.gd").new()
var props:Props
var flights:Array[Flight]=[]
var holding:=false
var packing:=0.
var aiming:=false
var follow:=0.

func _init():
	add_child(drifts)
	add_child(party)

func cancel(g):
	holding=false
	packing=0.
	aiming=false
	follow=0.
	g.stance.snow=Vector4.ZERO
	if props:
		props.line.hide()
		props.hide()

func reset(g):
	cancel(g)
	for f in flights: f.mesh.queue_free()
	flights.clear()
	party.hide()
	if party.sound: party.sound.stop()

func outdoors(g)->bool:
	return g.active and g.ready_ms>=0 and g.sky.season>=3 and not (g.driving or g.flying or g.plane.active or g.plane.pilot_fall.active or g.mall.active or g.seating.active or g.seating.mix_pose>.05 or g.school.inside or g.school.busy or g.map_paused or g.photo_loading)

func can_pack(g)->bool:
	if g.stance.crouch<.7 or not Deck.grounded(g) or g.lift>.38: return false
	var ray:Vector3=-g.cam.basis.z
	if ray.y>=-.14: return false
	var eye:Vector3=g.cam.position
	var feet:float=g.region.altitude(g.p)+g.lift
	# Intersect the centre reticle with the local snow surface, including
	# the third-person boom offset. Reject walls and unreachable ground.
	var hit:=eye+ray*((feet-eye.y)/ray.y)
	var p:=Vector2(hit.x,hit.z)
	for i in 2:
		var y:=maxf(Deck.below(g,p,feet+.35),drifts.height(p,g.region.altitude(p)))
		hit=eye+ray*((y-eye.y)/ray.y)
		p=Vector2(hit.x,hit.z)
	if p.distance_squared_to(g.p)>1.94*1.94 or absf(hit.y-feet)>.36: return false
	for i in 6:
		var q:Vector2=g.p.lerp(p,(i+1)/6.)
		if g.city.obstacle(q) or g.drivetrain.occupies(g,q,.08): return false
	return true

func button(g,event:InputEventMouseButton)->bool:
	if not outdoors(g) or g.overlay_open(): return false
	if event.button_index==MOUSE_BUTTON_RIGHT and event.pressed:
		if not holding and follow==0. and can_pack(g):
			g.hand_action.cancel(g)
			g.heading=g.yaw
			holding=true
			packing=PACK_TIME
			if not props:
				props=Props.new()
				add_child(props)
			props.show()
			return true
		return false
	if event.button_index!=MOUSE_BUTTON_LEFT or not holding and follow==0.: return false
	if event.pressed and holding:
		if not g.ui.touch_control.enabled and not DisplayServer.is_touchscreen_available():
			Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
		aiming=true
	elif not event.pressed and aiming:
		aiming=false
		if packing<=0.:
			var f:=Flight.new(g)
			f.mesh=MeshInstance3D.new()
			f.mesh.mesh=props.snow
			add_child(f.mesh)
			f.mesh.position=f.point
			if flights.size()>=CAPACITY: flights.pop_front().mesh.queue_free()
			flights.append(f)
			holding=false
			follow=THROW_TIME
			props.line.hide()
			props.ball.hide()
	return true

# Before inverse kinematics and camera placement.
func pose(g,dt:float):
	if not holding and follow==0.: return
	if not outdoors(g) or g.overlay_open():
		cancel(g)
		return
	packing=maxf(0.,packing-dt)
	follow=maxf(0.,follow-dt)
	if not holding and follow==0.:
		cancel(g)
		return
	var t:=1.-packing/PACK_TIME
	var scoop:=smoothstep(0.,.43,t)*(1.-smoothstep(.55,1.,t))
	var wind:=move_toward(g.stance.snow.z,1. if aiming and packing<=0. else 0.,dt*6.)
	g.stance.snow=Vector4(float(holding),scoop,wind,1.-follow/THROW_TIME if follow>0. else 0.)

# After camera and road height corrections. Airborne snowballs are independent
# of whether the thrower has since changed camera or started climbing.
func update(g,dt:float):
	drifts.follow(g)
	if g.sky.season<3:
		if holding or follow>0. or not flights.is_empty() or party.visible: reset(g)
		return
	if holding or follow>0.:
		if not outdoors(g) or g.overlay_open(): cancel(g)
		else: props.pose(g,1.-packing/PACK_TIME,aiming and packing<=0.,dt)
	party.tick(dt)
	for i in range(flights.size()-1,-1,-1):
		if not flights[i].tick(g,dt,party): flights.remove_at(i)
