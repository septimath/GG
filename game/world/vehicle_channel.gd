extends RefCounted
## Keep the public v1 relay and its validated position/rotation fields.
## A vehicle cannot be driven inside FORT, so for *vehicle* packets only,
## space 1 is the owner's unoccupied vehicle, 2 a short-lived wreck event.
## The ordinary actor uses space 0, or 1/2 when on foot inside the mall.
const Parked=1
const Burst=2
var due:={}
var last_extra:=false
var last_event:={}
var last_mode:=""

static func encode(state:Dictionary)->Dictionary:
	if state.mode=="car" and state.model>=4:
		# Road snapshots never used the airborne bit in v1.
		state.model-=4
		state.airborne=true
	return state

static func pack(mode:String,slot:int,id:int,p:Vector3,r:Vector3,speed:float,air:=false)->Dictionary:
	return encode({"x":p.x,"y":p.y,"z":p.z,"yaw":wrapf(r.y,-PI,PI),"pitch":wrapf(r.x,-PI,PI),"roll":wrapf(r.z,-PI,PI),
		"mode":mode,"space":slot,"model":id,"speed":minf(absf(speed),319.),"airborne":air,"boost":false,"teleport":false})

func pending(g,now:float,mode:String)->Dictionary:
	for kind in ["air","car"]:
		var fx:Dictionary=g.plane.last_blast if kind=="air" else g.car_incident.last_blast
		if fx.is_empty(): continue
		var key:String="fx"+kind
		if mode==kind or Time.get_ticks_msec()-fx.time>12000: continue
		# The first WebGL compilation can last longer than the flash. Count
		# actual transmission opportunities instead of expiring it in 1 s.
		if last_event.get(key,-1)!=fx.id:
			last_event[key]=fx.id
			last_event[kind]=4
			due[key]=now
		if last_event[kind]<=0 or now<due.get(key,0.): continue
		last_event[kind]-=1
		due[key]=now+.24
		var yaw:float=atan2(-fx.direction.x,-fx.direction.z) if kind=="air" else fx.yaw
		return pack(kind,Burst,fx.model,fx.position,Vector3(0.,yaw,0.),fx.get("speed",22.))
	var a=g.plane
	for kind in ["air","car"]:
		if mode==kind or now<due.get(kind,0.): continue
		if kind=="air" and (a.coasting or a.parked):
			due[kind]=now+(.18 if a.coasting else .86)
			return pack(kind,Parked,a.selected,a.position,a.attitude.get_euler(),a.speed,a.coasting)
		if kind=="car" and g.car.visible:
			due[kind]=now+(.18 if g.drivetrain.rolling else .86)
			return pack(kind,Parked,g.ui.settings.model,g.car.position,g.car.rotation,g.speed)
	return {}

func next(online,now:float)->Dictionary:
	var g=online.game
	var mode:String="air" if g.plane.active else ("car" if g.driving else "walk")
	if mode!=last_mode:
		due.erase(last_mode)
		last_mode=mode
		last_extra=false
		return encode(online.local_sample(now))
	if not last_extra and g.active and g.ready_ms>=0 and not g.mall.active:
		var extra:=pending(g,now,mode)
		if extra:
			last_extra=true
			return extra
	last_extra=false
	return encode(online.local_sample(now))
