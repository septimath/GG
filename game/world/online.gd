extends Node3D
## Ephemeral co-op. No game logic relies on the connection in Singleplayer.

const PeerView=preload("res://world/online_peer.gd")
const Channel=preload("res://world/vehicle_channel.gd")
var channel=Channel.new()
const SEND_INTERVAL=.105
const MAX_PLAYERS=6
const AIR_TOLERANCE=5.4
var game
var bridge
var id:=""
var code:=""
var nick:=""
var connected:=false
var attempted:=false
var peers:Dictionary={}
var next_send:=0.
var next_roster:=0.
var last_position:=Vector3.ZERO
var last_mode:="hidden"
var last_sample:=0.
var air_started:=0.
var local_air_previous:=Vector3.ZERO
var local_air_now:=Vector3.ZERO
var last_air_frame:=0.
var last_air_transition:=0.
var latest_hit:=0.

func setup(g) -> void:
	game=g
	if OS.has_feature("web"):
		var window=JavaScriptBridge.get_interface("window")
		bridge=window.EarthWalkOnline
	if game.ui.has_signal("online_host_requested"):
		game.ui.connect("online_host_requested",host)
		game.ui.connect("online_join_requested",join)
		game.ui.connect("online_leave_requested",leave)

func host(who:String) -> void:
	nick=who.strip_edges().left(22)
	if bridge==null:
		state("error","Сетевое подключение недоступно в этой сборке.")
		return
	attempted=true
	state("connecting","Создаём лобби…")
	bridge.create(nick)

func join(who:String,room:String) -> void:
	nick=who.strip_edges().left(22)
	if bridge==null:
		state("error","Сетевое подключение недоступно в этой сборке.")
		return
	attempted=true
	state("connecting","Подключаемся к лобби…")
	bridge.join(nick,room)

func leave() -> void:
	if bridge!=null: bridge.leave()
	clear_session()
	state("disconnected")

func clear_session() -> void:
	connected=false
	attempted=false
	id=""
	code=""
	last_mode="hidden"
	latest_hit=0.
	last_air_transition=0.
	last_air_frame=0.
	for v in peers.values():
		v.depart()
	peers.clear()
	if game.ui.has_method("set_roster"): game.ui.call("set_roster",[])

func state(phase:String,detail:="",room:="") -> void:
	if game.ui.has_method("online_state"): game.ui.call("online_state",phase,detail,room)

func space_id() -> int:
	return game.mall.level+1 if game.mall.active else 0

func player_position() -> Vector3:
	if not game.active and not game.map_paused: return game.region.point(game.p)
	if game.plane.active: return game.plane.position
	if game.driving: return game.car.position
	if game.seating.active: return game.seating.world(game,game.seating.seat)
	var pos:Vector3=game.region.point(game.p,game.lift)
	if game.mall.active: pos.y=game.mall.position.y+game.mall.elevation+.029
	return pos

func local_sample(now:float) -> Dictionary:
	var p:=player_position()
	var direction:=Vector3(0.,float(game.heading),0.)
	var mode:="hidden"
	var model:=0
	var speed:=0.
	var air:=false
	var boost:=false
	if (game.active or game.map_paused) and game.ready_ms>=0:
		mode="walk"
		if game.plane.active:
			mode="air"
			model=int(game.plane.selected)
			direction=game.plane.attitude.get_euler()
			speed=game.plane.travel_speed()
			air=not game.plane.grounded
			boost=game.plane.boost>.28
		elif game.driving:
			mode="car"
			model=int(game.ui.settings.model)
			direction=game.car.rotation
			speed=absf(game.speed)
		elif last_mode=="walk" and now-last_sample>.02:
			speed=clampf(Vector2(p.x-last_position.x,p.z-last_position.z).length()/(now-last_sample),0.,25.)
	if mode=="walk":
		if game.plane.pilot_fall.active:
			model=1
			direction.x=game.plane.pilot_fall.inflate
			direction.z=game.plane.pilot_fall.bank
		elif game.seating.active: model=2
		elif game.hand_action.strike>.035:
			model=3
			direction.x=game.hand_action.strike
	if mode=="car": boost=game.drivetrain.nitro
	if game.map_paused:
		speed=0.
		boost=false
		air=false
	var jump:=mode!=last_mode or p.distance_to(last_position)>52.
	if jump and mode=="walk": speed=0.
	last_sample=now
	last_position=p
	if mode!=last_mode: print("EW ONLINE LOCAL ",mode)
	last_mode=mode
	return {"x":p.x,"y":p.y,"z":p.z,"yaw":wrapf(direction.y,-PI,PI),"pitch":wrapf(direction.x,-PI,PI),
		"roll":wrapf(direction.z,-PI,PI),"mode":mode,"model":model,"speed":speed,"teleport":jump,"airborne":air,"boost":boost,"space":space_id()}

static func decode_state(candidate) -> Dictionary:
	if not (candidate is Dictionary): return {}
	var result:Dictionary={}
	for key in ["x","y","z","yaw","pitch","roll","speed","model"]:
		var n=candidate.get(key)
		if not (n is float or n is int) or not is_finite(float(n)): return {}
		result[key]=float(n)
	if maxf(absf(result.x),absf(result.z))>1000000. or absf(result.y)>3000.: return {}
	if absf(result.yaw)>PI+.006 or absf(result.pitch)>PI+.006 or absf(result.roll)>PI+.006 or result.speed<0. or result.speed>340.: return {}
	var mode=candidate.get("mode")
	if not (mode is String) or mode not in ["walk","car","air","hidden"]: return {}
	if result.model<0 or result.model>3 or result.model!=floorf(result.model) or (mode=="air" and result.model>2): return {}
	if mode=="car" and candidate.get("airborne",false)==true:
		result.model+=4
		if result.model>6: return {}
	if mode=="car" and Channel.valid_finish(candidate.get("finish")):
		result.finish=candidate.finish
	result.mode=mode
	result.teleport=candidate.get("teleport",false)==true
	result.airborne=candidate.get("airborne",false)==true
	result.boost=candidate.get("boost",false)==true
	var interior=candidate.get("space",0)
	result.space=clampi(int(interior),0,2) if interior is float or interior is int else 0
	return result

static func gap_at_crossing(a:Vector3,b:Vector3,c:Vector3,d:Vector3) -> Vector3:
	# Both segments are advanced over the same time; merely crossing paths
	# at different times (or floors) is not a collision.
	var relative=a-c
	var step=(b-a)-(d-c)
	var t=clampf(-relative.dot(step)/maxf(step.length_squared(),.00001),0.,1.)
	return relative+step*t

static func planes_overlap(a:Vector3,b:Vector3,c:Vector3,d:Vector3,tolerance:=AIR_TOLERANCE) -> bool:
	var gap=gap_at_crossing(a*Vector3(1.,1.7,1.),b*Vector3(1.,1.7,1.),c*Vector3(1.,1.7,1.),d*Vector3(1.,1.7,1.))
	return gap.length_squared()<=tolerance*tolerance

func eject(now:float,other:String,notify:bool) -> void:
	if not game.plane.has_method("crash_in_air"): return
	if bool(game.plane.call("crash_in_air",game)):
		latest_hit=now
		last_air_frame=0.
		if notify and bridge!=null: bridge.impact(other)
		print("EW ONLINE AIR COLLISION")

func collisions(now:float) -> void:
	if not game.active or game.ready_ms<0 or not game.plane.active or game.plane.selected==2 or game.plane.grounded:
		last_air_frame=0.
		return
	var current:Vector3=game.plane.position
	if last_air_frame<=0. or now-last_air_frame>.44 or current.distance_to(local_air_now)>52.:
		local_air_previous=current
		local_air_now=current
		last_air_frame=now
		last_air_transition=now
		return
	local_air_previous=local_air_now
	local_air_now=current
	var previous_time=last_air_frame
	last_air_frame=now
	if now-last_air_transition<.7 or now-latest_hit<2.: return
	for v in peers.values():
		if v.packet.is_empty() or v.packet.mode!="air" or int(v.packet.model)==2 or not v.packet.airborne or now-v.sample_time>.36 or now-v.air_time<.65: continue
		var past:Vector3=v.predicted(previous_time)
		var here:Vector3=v.predicted(now)
		if planes_overlap(local_air_previous,current,past,here):
			eject(now,v.remote_id,true)
			break

func incoming_impact(source:String,now:float) -> void:
	if not game.active or not game.plane.active or game.plane.selected==2 or game.plane.grounded or now-last_air_transition<.65 or now-latest_hit<2.: return
	var peer=peers.get(source)
	if peer==null or peer.last_air.is_empty() or int(peer.last_air.get("model",2))==2: return
	var prev:Dictionary=peer.last_air
	if now-float(prev.t)>.48 or float(prev.t)-float(prev.air_time)<.62: return
	var remote_p:Vector3=prev.pos
	var remote_path:Vector3=prev.velocity*clampf(now-float(prev.t),0.,.20)
	var local_now:Vector3=game.plane.position
	# Cross-confirm close proximity using our own aircraft and recent motion.
	if planes_overlap(local_air_previous,local_now,prev.previous,remote_p+remote_path,7.5):
		eject(now,source,false)

func consume(message,now:float) -> void:
	if not (message is Dictionary): return
	match message.get("type",""):
		"status":
			var phase=message.get("phase","")
			if phase=="connected":
				id=String(message.get("id",""))
				code=String(message.get("code",""))
				if id.is_empty() or code.length()!=4 or not code.is_valid_int(): return
				channel=Channel.new()
				connected=true
				state("ready","",code)
				next_roster=0.
				print("EW ONLINE ROOM ",code)
			elif phase=="error":
				var ended=connected
				clear_session()
				state("disconnected" if ended else "error",String(message.get("message","Не удалось подключиться.")))
			elif phase=="idle" and (connected or attempted):
				clear_session()
				state("disconnected",String(message.get("message","Лобби закрыто.")))
		"peer_join":
			if not connected or peers.size()>=MAX_PLAYERS-1: return
			var other=String(message.get("id",""))
			var name_=String(message.get("nick","Игрок")).strip_edges().left(20)
			if other.is_empty() or other==id or peers.has(other): return
			var v=PeerView.new()
			add_child(v)
			v.configure(game,other,name_ if not name_.is_empty() else "Игрок")
			peers[other]=v
			next_roster=0.
			print("EW ONLINE PEER joined")
		"peer_leave":
			var other=String(message.get("id",""))
			if not peers.has(other): return
			peers[other].depart()
			peers.erase(other)
			next_roster=0.
		"snapshot":
			var other=String(message.get("id",""))
			if not peers.has(other): return
			var sample=decode_state(message.get("state"))
			if not sample.is_empty():
				peers[other].ingest(sample,now)
				if sample.mode=="walk" and sample.model==2: game.seating.reconcile(game,peers[other])
		"impact":
			if message.get("target")==id: incoming_impact(String(message.get("id","")),now)

func roster(p:Vector3,now:float) -> void:
	if not game.ui.has_method("set_roster"): return
	var list=[{"name":nick,"distance":0.,"local":true}]
	for v in peers.values():
		var d=v.pos.distance_to(p) if not v.packet.is_empty() and v.packet.mode!="hidden" and now-v.sample_time<2.5 else -1.
		list.append({"name":v.nickname,"distance":d,"local":false})
	game.ui.call("set_roster",list)

func _process(dt:float) -> void:
	if game==null or bridge==null or not attempted: return
	var now=Time.get_ticks_msec()*.001
	var incoming=JSON.parse_string(String(bridge.drain()))
	if incoming is Array:
		for message in incoming: consume(message,now)
	if not connected: return
	var p:=player_position()
	for v in peers.values(): v.redraw(p,space_id(),game.active and game.ready_ms>=0,minf(dt,.1),now)
	collisions(now)
	if now>=next_send:
		next_send=now+SEND_INTERVAL
		bridge.publish(JSON.stringify(channel.next(self,now)))
	if now>=next_roster:
		next_roster=now+.32
		roster(p,now)
