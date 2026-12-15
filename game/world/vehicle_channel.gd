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
var session_start:=Time.get_ticks_msec()

# The v1 wreck has only a heading. Its otherwise unused roll carries a
# nonzero 14-bit event number, exactly representable through float32/JSON.
static func serial(id:int)->float:
	return float(1+posmod(id,16384))/8192.


const FINISH_LIMITS=[0xffffff,127,7,255,0xffffffff,0xffffffff]
const DEFAULT_PAINT=0x297699

static func valid_finish(data)->bool:
	if not data is Array or data.size()!=FINISH_LIMITS.size(): return false
	for i in FINISH_LIMITS.size():
		var n=data[i]
		if not (n is float or n is int) or not is_finite(n) or n!=floorf(n): return false
		if n<(-127 if i==1 else 0) or n>FINISH_LIMITS[i]: return false
	return true

static func components(v:Vector4,scale:float,offset:int)->int:
	var out:=0
	for i in 4: out|=clampi(roundi(v[i]*scale)+offset,0,255)<<(i*8)
	return out

static func vector(word:int,scale:float,offset:int)->Vector4:
	var v:=Vector4.ZERO
	for i in 4: v[i]=clampf((((word>>(i*8))&255)-offset)/scale,-1.,1.)
	return v

static func paint(state:Dictionary)->int:
	return int(state.finish[0]) if state.has("finish") else DEFAULT_PAINT

static func finish(g,state:Dictionary)->Dictionary:
	if state.mode!="car" or not g.car.has_meta(&"road_pack"): return state
	var kit:Dictionary=g.car.get_meta(&"road_pack")
	var tint:Color=g.car.get_meta(&"paint",g.ui.paint.color)
	var drive=g.drivetrain
	var flags:=int(g.lamp.visible)+2*int(drive.braking)+4*int(g.speed<-.42)
	state.finish=[tint.to_rgba32()>>8,clampi(roundi(drive.wheel_angle*127./.67),-127,127),flags,
		clampi(roundi(drive.damage*255.),0,255),components(kit.damage,255.,0),components(kit.crease,127.,128)]
	return state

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
		if fx.time<session_start or Time.get_ticks_msec()-fx.time>12000: continue
		if mode==kind or (kind=="car" and (g.car.visible or g.mall.restored_car and g.mall.active)) or (kind=="air" and (g.plane.parked or g.plane.coasting)):
			last_event[key]=fx.id
			last_event[kind]=0
			continue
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
		var frame:=pack(kind,Burst,fx.model,fx.position,Vector3(0.,yaw,serial(fx.id)),fx.get("speed",22.))
		if kind=="car": frame.finish=[fx.paint.to_rgba32()>>8,0,0,255,0,0x80808080]
		return frame
	var a=g.plane
	for kind in ["air","car"]:
		if mode==kind or now<due.get(kind,0.): continue
		if kind=="air" and (a.coasting or a.parked):
			due[kind]=now+(.18 if a.coasting else .86)
			return pack(kind,Parked,a.selected,a.position,a.attitude.get_euler(),0. if g.map_paused else a.speed,a.coasting and not g.map_paused)
		if kind=="car" and (g.car.visible or g.mall.active and g.mall.restored_car):
			due[kind]=now+(.18 if g.drivetrain.rolling else .86)
			return finish(g,pack(kind,Parked,g.ui.settings.model,g.car.position,g.car.rotation,0. if g.map_paused else g.speed))
	return {}

func next(online,now:float)->Dictionary:
	var g=online.game
	var mode:String="air" if g.plane.active else ("car" if g.driving else "walk")
	# A fresh spawn invalidates any retries from the previous vehicle, even
	# if the player exits again before the next idle auxiliary send.
	if mode=="air" or mode=="car":
		var fx:Dictionary=g.plane.last_blast if mode=="air" else g.car_incident.last_blast
		if fx:
			last_event["fx"+mode]=fx.id
			last_event[mode]=0
	if mode!=last_mode:
		due.erase(last_mode)
		last_mode=mode
		last_extra=false
		return finish(g,encode(online.local_sample(now)))
	if not last_extra and (g.active or g.map_paused) and g.ready_ms>=0:
		var extra:=pending(g,now,mode)
		if extra:
			last_extra=true
			return extra
	last_extra=false
	return finish(g,encode(online.local_sample(now)))
