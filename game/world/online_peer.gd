extends Node3D

const Models=preload("res://art/models.gd")
const Vehicle=preload("res://art/vehicle_pack.gd")
const Biplane=preload("res://art/biplane.gd")
const Aircraft=preload("res://art/aircraft_pack.gd")
const PALETTE=[Color("b65a40"),Color("305f75"),Color("80624d"),Color("4d675c"),Color("a08953"),Color("657187")]
var game
var remote_id:=""
var nickname:=""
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
	remote_id=id
	nickname=nick
	var index=posmod(id.hash(),PALETTE.size())
	variant=posmod(id.hash(),Models.Person.COUNT)
	skin=PALETTE[index]
	visor=Label3D.new()
	visor.text=nick
	visor.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	visor.font_size=42
	visor.outline_size=12
	visor.outline_modulate=Color("19282b")
	visor.modulate=Color("fff3db")
	visor.alpha_cut=Label3D.ALPHA_CUT_DISCARD
	add_child(visor)
	hide()

func ingest(state:Dictionary,now:float) -> void:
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
			Vehicle.mount(car_model,skin,model)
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
	if packet.is_empty() or not world_active or packet.mode=="hidden" or int(packet.space)!=space or now-sample_time>2.5:
		hide()
		return
	var range_m=pos.distance_to(at)
	if range_m>1000.:
		hide()
		return
	var mode:String=packet.mode
	var model:=int(packet.model)
	var key:=mode+str(model)
	if key!=rendered:
		rendered=key
		rebuild(mode,model)
		jump=true
	var next:=predicted(now)
	var target:=Basis.from_euler(Vector3(float(packet.pitch),float(packet.yaw),float(packet.roll)))
	var weight=1.-exp(-maxf(0.,dt)*13.)
	if jump or position.distance_to(next)>52.:
		position=next
		basis=target
		jump=false
	else:
		position=position.lerp(next,weight)
		basis=basis.orthonormalized().slerp(target,weight)
	show()
	visor.pixel_size=clampf(range_m*.00028,.005,.046)
	# Keep the name upright while the model rolls.
	visor.global_basis=Basis.IDENTITY
	visor.global_position=position+Vector3.UP*(2.15 if mode=="walk" else (2.52 if mode=="car" else 2.95))
	visor.visible=range_m<235.
	var pace=float(packet.speed)
	if person!=null:
		gait=fposmod(gait+pace*dt*TAU/(2.55 if pace>3.7 else 1.64),TAU)
		gait_blend=lerpf(gait_blend,clampf(pace/.7,0.,1.),weight)
		Models.Person.drive(person,gait,gait_blend,float(pace>3.7))
	elif car_model!=null:
		Vehicle.animate(car_model,dt,pace,0.,false,false,false)
	elif aircraft!=null:
		aircraft.animate(dt,absf(pace),.25+clampf(pace/120.,0.,1.)*.75,0.,0.)
		if model==1: aircraft.set_afterburner(1. if packet.boost else 0.)
