extends Node3D
## Each peer owns at most one unoccupied road vehicle and one aircraft.
## They have independent sample clocks and stay outside player prediction.
const Channel=preload("res://world/vehicle_channel.gd")
const Incident=preload("res://world/car_incident.gd")
const Car=preload("res://art/vehicle_pack.gd")
const Biplane=preload("res://art/biplane.gd")
const Aircraft=preload("res://art/aircraft_pack.gd")
const Wreck=preload("res://world/aircraft_wreck.gd")
var slots:={}
var effects:={}
var last_serial:={}
var legacy_until:={}

static func paint(s:Dictionary)->Color:
	return Color.hex((Channel.paint(s)<<8)|255)

# Apply replicated finish only on changed snapshots. The wheel spin and
# warning plume run locally, also when the driver has left the car.
static func road(node:MeshInstance3D,s:Dictionary,dt:float,steer:float,night:bool,now:float):
	var kit:Dictionary=node.get_meta(&"road_pack")
	var speed:float=s.speed
	var brake:=false
	if s.has("finish"):
		var data:Array=s.finish
		if kit.get("paint",-1)!=int(data[0]) and now>=kit.get("repaint",0.):
			if (node.get_meta(&"paint").to_rgba32()>>8)!=int(data[0]):
				Car.mount(node,paint(s),int(s.model))
				kit=node.get_meta(&"road_pack")
			kit.paint=int(data[0])
			kit.repaint=now+.5
		if kit.get("finish")!=data:
			kit.finish=data
			if kit.get("dents",-1)!=int(data[4]) or kit.get("offsets",-1)!=int(data[5]):
				kit.dents=int(data[4])
				kit.offsets=int(data[5])
				kit.damage=Channel.vector(kit.dents,255.,0)
				kit.crease=Channel.vector(kit.offsets,127.,128)
				kit.mat.set_shader_parameter(&"damage",kit.damage)
				kit.mat.set_shader_parameter(&"crease",kit.crease)
		steer=float(data[1])*.67/(127.*.48)
		var flags:=int(data[2])
		night=bool(flags&1)
		brake=bool(flags&2)
		if flags&4: speed=-speed
		if data[3]>=158:
			if not node.has_meta(&"plume"):
				var plume=Incident.new()
				node.add_child(plume)
				node.set_meta(&"plume",plume)
			node.get_meta(&"plume").warning_at(Vector3.ZERO,0.,int(s.model),dt)
	if node.has_meta(&"plume") and (not s.has("finish") or s.finish[3]<158):
		var plume=node.get_meta(&"plume")
		if plume.age>0.: plume.reset()
	Car.animate(node,dt,speed,steer,brake,night,s.boost)

func clear(kind:String):
	if not slots.has(kind): return
	var body=slots[kind].body
	body.hide()
	body.queue_free()
	slots.erase(kind)

func receive(peer,s:Dictionary,now:float):
	var g=peer.game
	var kind:String=s.mode
	var target:=Vector3(s.x,s.y,s.z)
	var rotation:=Basis.from_euler(Vector3(s.pitch,s.yaw,s.roll))
	var id:=int(s.model)
	if s.space==2:
		var serial:=roundi(s.roll*8192.)
		if serial>0:
			if last_serial.get(kind,0)==serial: return
			last_serial[kind]=serial
		else:
			# Previous clients have no serial. Debounce those frames only.
			if now<legacy_until.get(kind,0.): return
			legacy_until[kind]=now+4.8
		clear(kind)
		if g.region.point(g.p,g.lift).distance_squared_to(target)>1100.*1100.: return
		if not effects.has(kind):
			effects[kind]=Wreck.new()
			add_child(effects[kind])
		effects[kind].start(g.region,g.city,target,-rotation.z,id if kind=="air" else 0,s.speed,false,
			paint(s) if kind=="car" else Color.TRANSPARENT,(.68 if id==Car.TRUCK else .46) if kind=="car" else 1.)
		print("EW ONLINE WRECK ",kind," ",id)
		return
	if g.region.point(g.p,g.lift).distance_squared_to(target)>1100.*1100.:
		clear(kind)
		return
	var item:Dictionary=slots.get(kind,{})
	if item and item.id!=id:
		clear(kind)
		item={}
	if not item:
		var body
		var aircraft
		if kind=="car":
			body=MeshInstance3D.new()
			Car.mount(body,paint(s),id)
		else:
			body=Node3D.new()
			aircraft=Biplane.new() if id==0 else Aircraft.new()
			if id==0: aircraft.build(body,g.city.mat,g.city.biplane_glass)
			else: aircraft.build(body,g.city.mat,id)
		add_child(body)
		body.transform=Transform3D(rotation,target)
		item={"body":body,"id":id,"air":aircraft,"t":now,"p":target,"v":Vector3.ZERO}
		slots[kind]=item
		print("EW ONLINE EMPTY ",kind," ",id)
	var span:float=now-item.t
	var delta:Vector3=target-item.p
	item.v=(delta/span).limit_length(320.) if span>.015 and span<.68 and s.speed>.04 else Vector3.ZERO
	if delta.length_squared()>70.*70.: item.body.transform=Transform3D(rotation,target)
	item.p=target
	item.t=now
	item.r=rotation
	item.speed=s.speed
	item.state=s

func update(eye:Vector3,space:int,playing:bool,dt:float,now:float,night:=false):
	visible=playing and space==0
	for kind in slots.keys():
		var item=slots[kind]
		var age:float=now-item.t
		if age>3.4:
			clear(kind)
			continue
		var node:Node3D=item.body
		node.visible=visible and eye.distance_squared_to(item.p)<1000.*1000.
		if not node.visible: continue
		var weight:=1.-exp(-dt*15.)
		node.position=node.position.lerp(item.p+item.v*minf(.245,age),weight)
		node.basis=node.basis.orthonormalized().slerp(item.r,weight)
		if item.air: item.air.animate(dt,item.speed,.05,0.,0.)
		else: road(node,item.state,dt,0.,night,now)
