extends Node3D

const Chute=preload("res://art/parachute.gd")
const Props=preload("res://world/peer_vehicles.gd")
const NAME_FONT=preload("res://ui/golos/GolosText.ttf")
const ADMIN_MARK=preload("res://ui/admin_mark.svg")
var props=Props.new()
var wing:MeshInstance3D
var seated:=0.
var crouch:=0.
const Stance=preload("res://world/stance.gd")
var steering:=0.
var previous_yaw:=0.
const Models=preload("res://art/models.gd")
const Vehicle=preload("res://art/vehicle_pack.gd")
const Biplane=preload("res://art/biplane.gd")
const Aircraft=preload("res://art/aircraft_pack.gd")
const PALETTE=[Color("b65a40"),Color("305f75"),Color("80624d"),Color("4d675c"),Color("a08953"),Color("657187")]
var game
var remote_id:=""
var nickname:=""
var is_admin:=false
var packet:Dictionary={}
var pos:=Vector3.ZERO
var previous:=Vector3.ZERO
var velocity:=Vector3.ZERO
var sample_time:=0.
var old_sample_time:=0.
var air_time:=0.
var jump:=true
var last_air:Dictionary={}
var visor:Label3D
var admin_badge:Sprite3D
var appearance:Node3D
var car_model:MeshInstance3D
var person:MeshInstance3D
var aircraft
var rendered:=""
var skin:Color
var variant:=0
var gait:=0.
var gait_blend:=0.

func configure(g,id:String,nick:String) -> void:
	game=g
	get_parent().add_child(props)
	props.transform=Transform3D.IDENTITY
	remote_id=id
	nickname=nick
	var index=posmod(id.hash(),PALETTE.size())
	variant=posmod(id.hash(),Models.Person.COUNT)
	skin=PALETTE[index]
	visor=Label3D.new()
	visor.text=nick
	visor.font=NAME_FONT
	visor.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	visor.font_size=42
	visor.outline_size=12
	visor.outline_modulate=Color("19282b")
	visor.modulate=Color("fff3db")
	visor.alpha_cut=Label3D.ALPHA_CUT_DISCARD
	add_child(visor)
	hide()

func mark_admin(enabled:bool) -> void:
	if is_admin==enabled: return
	is_admin=enabled
	# Keep the icon out of the shaped name. The built-in Web font does
	# not provide this glyph, and fallback font availability varies by OS.
	if enabled and admin_badge==null:
		admin_badge=Sprite3D.new()
		admin_badge.texture=ADMIN_MARK
		admin_badge.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		admin_badge.alpha_cut=SpriteBase3D.ALPHA_CUT_DISCARD
		admin_badge.pixel_size=visor.pixel_size
		var text_width:=NAME_FONT.get_string_size(nickname,HORIZONTAL_ALIGNMENT_LEFT,-1,visor.font_size).x
		admin_badge.offset.x=-text_width*.5-18.
		visor.add_child(admin_badge)
	if admin_badge!=null: admin_badge.visible=enabled

func depart():
	props.hide()
	props.queue_free()
	hide()
	queue_free()

func ingest(state:Dictionary,now:float) -> void:
	if state.mode in ["air","car"]:
		if state.space>0:
			props.receive(self,state,now)
			return
		props.clear(state.mode)
	# Only explicit empty frames can create vehicles. On lossy connections a
	# walk packet following a wreck must never synthesize another vehicle.
	if state.mode!="air" or not state.airborne: last_air.clear()
	if state.mode=="car":
		steering=clampf(angle_difference(previous_yaw,state.yaw)*7.,-1.,1.) if packet.get("mode","")=="car" else 0.
		previous_yaw=state.yaw
	var next:=Vector3(float(state.x),float(state.y),float(state.z))
	var old=packet
	old_sample_time=sample_time
	previous=pos
	if old.is_empty() or state.mode!=old.mode or int(state.space)!=int(old.space) or state.teleport or next.distance_to(pos)>52.:
		jump=true
		previous=next
		velocity=Vector3.ZERO
		air_time=now
	else:
		var d=now-sample_time
		if d>.012 and d<.55:
			var raw=(next-pos)/d
			velocity=velocity.lerp(raw.limit_length(320.),.62)
		else:
			velocity=Vector3.ZERO
	pos=next
	sample_time=now
	packet=state
	if packet.mode=="air" and packet.airborne:
		last_air={"pos":pos,"previous":previous,"t":now,"velocity":velocity,"air_time":air_time,"model":packet.model}

func predicted(now:float) -> Vector3:
	var look=clampf(now-sample_time,0.,.20)
	return pos+velocity*look

func rebuild(mode:String,model:int) -> void:
	if appearance!=null:
		appearance.hide()
		appearance.queue_free()
	person=null
	if wing: wing.hide()
	car_model=null
	aircraft=null
	appearance=Node3D.new()
	add_child(appearance)
	match mode:
		"walk":
			person=MeshInstance3D.new()
			person.mesh=Models.human(game.city.mat,skin,true,variant)
			appearance.add_child(person)
		"car":
			car_model=MeshInstance3D.new()
			appearance.add_child(car_model)
			Vehicle.mount(car_model,Props.paint(packet),model)
			var occupant=MeshInstance3D.new()
			occupant.mesh=Models.human(game.city.mat,skin,true,variant)
			occupant.visibility_range_end=30.
			Vehicle.seat(occupant,model)
			car_model.add_child(occupant)
		"air":
			aircraft=Biplane.new() if model==0 else Aircraft.new()
			if model==0: aircraft.build(appearance,game.city.mat,game.city.biplane_glass)
			else: aircraft.build(appearance,game.city.mat,model)
	print("EW ONLINE REMOTE ",mode," ",model)

func redraw(at:Vector3,space:int,world_active:bool,dt:float,now:float) -> void:
	props.update(at,space,world_active,dt,now,game.sky.night>.45)
	if packet.is_empty() or not world_active or packet.mode=="hidden" or int(packet.space)!=space or now-sample_time>2.5:
		hide()
		return
	var range_m=pos.distance_to(at)
	if range_m>1000.:
		hide()
		return
	var mode:String=packet.mode
	var model:=int(packet.model)
	var key:=mode+str(0 if mode=="walk" else model)
	if key!=rendered:
		rendered=key
		rebuild(mode,model)
		jump=true
	var next:=predicted(now)
	var target:=Basis(Vector3.UP,packet.yaw) if mode=="walk" else Basis.from_euler(Vector3(float(packet.pitch),float(packet.yaw),float(packet.roll)))
	var weight=1.-exp(-maxf(0.,dt)*13.)
	if jump or position.distance_to(next)>52.:
		position=next
		basis=target
		jump=false
	else:
		position=position.lerp(next,weight)
		basis=basis.orthonormalized().slerp(target,weight)
	show()
	var eye_distance:float=game.cam.global_position.distance_to(position)
	visor.pixel_size=clampf(eye_distance*.00039,.0027,.046)
	if is_admin and admin_badge!=null: admin_badge.pixel_size=visor.pixel_size
	# Keep the name upright while the model rolls.
	visor.global_basis=Basis.IDENTITY
	var elevation:=2.15 if mode=="walk" else (2.52 if mode=="car" else 2.95)
	crouch=lerpf(crouch,clampf(packet.roll,0.,1.) if mode=="walk" and model in [0,3] else 0.,weight)
	elevation-=.54*crouch
	if mode=="walk" and model==1: elevation+=4.65*clampf(packet.pitch,0.,1.)
	elif mode=="walk" and model==2: elevation=1.74
	elif mode=="car" and model==Vehicle.TRUCK: elevation=3.76
	visor.global_position=position+Vector3.UP*elevation
	visor.visible=range_m<235.
	var pace=float(packet.speed)
	if person!=null:
		gait=fposmod(gait+pace*dt*TAU/lerpf(2.55 if pace>3.7 else 1.64,1.02,crouch),TAU)
		gait_blend=lerpf(gait_blend,clampf(pace/.7,0.,1.),weight)
		seated=move_toward(seated,1. if model==2 else 0.,dt*3.2)
		Models.Person.drive(person,gait,gait_blend if model in [0,3] else 0.,float(pace>3.7))
		var inflation:=clampf(packet.pitch,0.,1.) if model==1 else 0.
		person.material_override.set_shader_parameter("canopy",inflation)
		person.material_override.set_shader_parameter("falling",.74*(1.-inflation) if model==1 else 0.)
		person.material_override.set_shader_parameter("sitting",seated)
		person.material_override.set_shader_parameter("posture",Stance.pelvis(crouch))
		person.material_override.set_shader_parameter("punch",clampf(packet.pitch,0.,1.) if model==3 else 0.)
		if inflation>.01 and not wing:
			wing=Chute.equip(self,game.city.mat)
			print("EW ONLINE PARACHUTE")
		if wing: Chute.deploy(wing,Vector3.ZERO,0.,inflation,clampf(packet.roll,-1.,1.),now)
	elif car_model!=null:
		Props.road(car_model,packet,dt,steering,game.sky.night>.45,now)
	elif aircraft!=null:
		aircraft.animate(dt,absf(pace),.25+clampf(pace/120.,0.,1.)*.75,0.,0.)
		if model==1: aircraft.set_afterburner(1. if packet.boost else 0.)
