extends RefCounted
const Models=preload("res://art/models.gd")
const Ped=preload("res://world/pedestrian.gd")
const Deck=preload("res://world/walk_surface.gd")
const TOUCH=-12
const REACH=1.62
const DURATION=.456
const CONTACT=.161
const RESET=.74
var elapsed:=RESET
var strike:=0.
var hand:MeshInstance3D
var landed:=0

func allowed(g)->bool:
	return g.active and g.ready_ms>=0 and not (g.map_paused or g.photo_loading or g.ui.pause_menu.visible or g.ui.guide.visible or g.ui.transport_picker.visible or g.ui.hud.get_node("Facade").visible or g.driving or g.flying or g.plane.active or g.plane.pilot_fall.active or g.mall.ride or g.seating.active or g.seating.mix_pose>.05) and (g.mall.active or Deck.grounded(g))

func start(g):
	if elapsed<RESET or not allowed(g): return
	elapsed=0.
	g.heading=g.yaw
	if not g.third and not hand: build_hand(g)
	print("EW PUNCH")

func cancel(g):
	elapsed=RESET
	strike=0.
	if hand: hand.hide()
	if g.avatar.material_override: g.avatar.material_override.set_shader_parameter("punch",0.)

func update(g,dt:float):
	if elapsed>=RESET: return
	if not allowed(g):
		cancel(g)
		return
	var prev:=elapsed
	elapsed=minf(RESET,elapsed+dt)
	if prev>DURATION: return
	strike=smoothstep(.027,CONTACT,elapsed)*(1.-smoothstep(.203,DURATION,elapsed))
	if elapsed<.29: g.heading=g.yaw
	if g.avatar.material_override: g.avatar.material_override.set_shader_parameter("punch",strike)
	if hand:
		hand.visible=not g.third and elapsed<DURATION
		hand.position=Vector3(.256-.17*strike,-.341+.217*strike,-.212-.403*strike)
		hand.rotation=Vector3(.24+strike*.19,.42,-.93*strike)
	if prev<CONTACT and elapsed>=CONTACT: hit(g)

func hit(g):
	var indoor:bool=g.mall.active
	var origin:Vector2=g.mall.pos if indoor else g.p
	var forward:=Vector2.UP.rotated(-g.yaw+(g.mall.YAW if indoor else 0.))
	var nearest:=REACH
	var target
	for a in (g.mall.crowd if indoor else g.traffic.agents):
		if indoor:
			if a.level!=g.mall.level or a.role!="walk" or a.get("flee",0.)>0.: continue
		elif not a.kind or a.has("impact") or a.get("flee",0.)>0. or a.get("recovered",0.)>0.: continue
		var delta:Vector2=a.pos-origin
		var distance:=delta.length()
		if distance>nearest or delta.dot(forward)<distance*.61: continue
		if not indoor and absf(g.region.altitude(g.p)+g.lift-a.node.position.y)>.74: continue
		var clear:=true
		for i in 4:
			var q:=origin+delta*((i+1)*.2)
			if g.mall.blocked(q,g.mall.level,.09) if indoor else (g.city.obstacle(q) or g.drivetrain.occupies(g,q,.04)):
				clear=false
				break
		if not clear: continue
		target=a
		nearest=distance
	if not target: return
	var away:=origin.direction_to(target.pos)
	if indoor:
		target.flee=2.43
		target.away=away
		target.pause=0.
		target.index=0
		target.path=PackedVector2Array()
	else: Ped.scare(target,away)
	landed+=1
	print("EW EVADE ",nearest)

# One small mesh is only visible during the first-person gesture.
func build_hand(g):
	var b=Models.Batch.new()
	var skin:=Color("bf805a")
	Models.limb(b,Vector3(0.,-.07,.469),Vector3(0.,0.,.057),.085,.055,Color("9e432a"))
	Models.limb(b,Vector3(0.,0.,.082),Vector3(0.,0.,.028),.059,.056,Color("412f2d"))
	Models.limb(b,Vector3(0.,0.,.03),Vector3(0.,.006,-.046),.048,.068,skin)
	for i in 4:
		var x:float=(i-1.5)*.028
		var finger:=Vector3(x,.033,-.053+i*.003)
		Models.limb(b,finger+Vector3.BACK*.037,finger,.018,.018,skin.lightened(.057))
		Models.limb(b,finger,finger+Vector3(0.,-.064,.006),.018,.015,skin)
	Models.limb(b,Vector3(-.047,-.01,.017),Vector3(-.016,-.028,-.052),.025,.019,skin.lightened(.043))
	hand=b.attach(g.cam,g.city.mat)
	hand.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hand.hide()
