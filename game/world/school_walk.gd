extends Node3D
## An upper floor in the live street scene. Never add its furniture to the
## 2D street obstacle grid: pedestrians must still pass beneath the arch.
const Survey=preload("res://world/school_address_pass.gd")
const Deck=preload("res://world/walk_surface.gd")
const Windows=preload("res://world/school_windows.gd")
const Room=preload("res://world/geography_room.gd")
const Ladder=preload("res://world/school_ladder.gd")
const RADIUS=.216
var room:Room
var ladder:Ladder
var windows:Windows
var prompt:Label
var busy:=false
var inside:=false
var bounds:AABB
var volume:AABB
var hall_volume:AABB
var inverse:Transform3D
var colliders:Array[AABB]=[]
var feet:Vector3
var shelter:ShaderMaterial
var shelter_rain:ShaderMaterial
var sheltered:=false
var last_glass:ShaderMaterial
var last_night:=-1.

func reset(g):
	if busy: g.third=ladder.was_third
	busy=false
	inside=false
	g.stance.ladder=Vector4.ZERO
	g.stance.ladder_bend=0.
	if ladder: ladder.deploy(0.)
	weather(g,false)
	if prompt: prompt.hide()
	hide()

func sync(g):
	var tile=g.city.loaded.get(Survey.P[Survey.S33].cell)
	visible=inside or busy or (tile!=null and tile.has("classroom"))
	if visible and not room:
		transform=tile.classroom
		inverse=transform.affine_inverse()
		windows=Windows.new()
		windows.build(tile.bay)
		room=Room.new()
		add_child(room)
		room.build(tile.bay,inverse*tile.corridor,tile.corridor_count,tile.corridor_span,windows,g.city.letters)
		room.finish.set_shader_parameter("plaster",g.city.mat.get_shader_parameter("concrete_diff"))
		windows.attach(self,room.finish)
		var half:float=tile.bay*1.5
		bounds=AABB(Vector3(-half,0.,-6.75),Vector3(half*2.,3.65,6.75))
		volume=bounds.grow(.31)
		hall_volume=room.hall.grow(.25)
		for box:AABB in room.boxes: colliders.append(box)
		colliders.append(windows.solids[0]) # open sash
		colliders.append(AABB(Vector3(-half,-.18,-6.75),Vector3(half*2.,.18,6.75)))
		colliders.append(AABB(Vector3(-half,3.65,-6.75),Vector3(half*2.,.16,6.75)))
		ladder=Ladder.new()
		add_child(ladder)
		# Offset toward the left jamb just enough for both shoes to sit on
		# asphalt, clear of the curb and the concrete post under the arch.
		var rail_x:=windows.center-.213
		var base:=to_global(Vector3(rail_x,0.,Ladder.FOOT_Z))
		ladder.build(rail_x,g.region.altitude(Vector2(base.x,base.z))+.108-position.y)
		prompt=g.ui.label(g.ui.hud,"",15,g.ui.MINT,true)
		prompt.mouse_filter=Control.MOUSE_FILTER_IGNORE
		prompt.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		prompt.modulate.a=0.
		prompt.hide()
	if visible and tile and tile.has("school_glass") and (last_glass!=tile.school_glass or last_night!=g.sky.night):
		last_night=g.sky.night
		last_glass=tile.school_glass
		for mat in [last_glass,last_glass.next_pass,windows.clear,room.finish]:
			mat.set_shader_parameter("night",last_night)
	if room:
		weather(g,visible and g.p.distance_squared_to(Vector2(position.x,position.z))<44.*44.)

# Clip only the fragments inside the school. A storm remains visible behind
# the glass and beyond the open sash. Other neighbourhoods keep the sky materials.
func weather(g,on:bool):
	if on==sheltered: return
	sheltered=on
	if on and not shelter:
		shelter=ShaderMaterial.new()
		shelter.shader=preload("res://art/school_precipitation.gdshader")
		shelter.set_shader_parameter("to_room",inverse)
		shelter.set_shader_parameter("gallery",Vector4(room.hall.position.x,room.hall.end.x,room.hall.position.z,room.hall.end.z))
		shelter_rain=shelter.duplicate()
		shelter_rain.set_shader_parameter("rain",true)
	g.sky.flakes.material_override=shelter if on else null
	g.sky.rain.material_override=shelter_rain if on else null

func hint(g,dt:float):
	if not prompt: return
	var on:bool=nearby(g) and not g.overlay_open()
	if on:
		var title:="Нажмите P, чтобы спуститься" if inside else "Нажмите P, чтобы залезть"
		if g.ui.touch_control.enabled: title="Спуститься" if inside else "Залезть"
		if prompt.text!=title:
			prompt.text=title
			prompt.reset_size()
		prompt.position=(g.ui.hud.size*Vector2(.5,.735)-prompt.size*.5).round()
	prompt.modulate.a=move_toward(prompt.modulate.a,.91 if on else 0.,dt*6.4)
	prompt.visible=prompt.modulate.a>.001 and not g.ui.pause_menu.visible

func nearby(g)->bool:
	if not visible or not ladder or busy or g.ready_ms<0 or g.vertical!=0.: return false
	if g.plane.active or g.plane.pilot_fall.active or g.driving or g.flying or g.seating.active or g.mall.active: return false
	var p:Vector3=inverse*g.region.point(g.p,g.lift)
	if inside:
		return absf(p.x-windows.center)<.94 and p.z> -1.19
	return absf(p.y-ladder.floor_y)<.38 and Vector2(p.x-ladder.position.x,p.z-clampf(p.z,.39,Ladder.FOOT_Z)).length_squared()<1.54 and Deck.grounded(g)

func use(g):
	if not nearby(g): return
	g.hand_action.cancel(g)
	g.winter.cancel(g)
	g.last_jump=-1000
	busy=true
	feet=inverse*g.region.point(g.p,g.lift)
	ladder.begin(g,inside,feet)

func place(g,local:Vector3):
	feet=local
	var world:=to_global(feet)
	g.p=Vector2(world.x,world.z)
	g.lift=world.y-g.region.altitude(g.p)

func traverse(g,dt:float):
	place(g,ladder.sample(g,dt))
	if ladder.elapsed<Ladder.DURATION: return
	inside=not ladder.down
	busy=false
	g.third=ladder.was_third
	g.yaw=rotation.y+(1.12 if inside else 0.)
	g.pitch=-.1
	g.heading=g.yaw
	g.blend=0.
	g.stance.ladder=Vector4.ZERO
	g.stance.ladder_bend=0.
	if not inside:
		g.lift=Deck.below(g,g.p,g.region.altitude(g.p)+.38)-g.region.altitude(g.p)

func in_corridor()->bool:
	return inside and feet.z<Room.WALL-.064

func walk(g,motion:Vector2,dt:float,fast:bool):
	var shift:=inverse.basis*Vector3(motion.x,0.,motion.y)*dt*(3.48 if fast else 1.94)
	var n:=maxi(1,ceili(shift.length()/.105))
	var height:float=g.stance.height()
	var extent:=bounds.merge(room.hall)
	for i in n:
		for axis in [0,2]:
			var target:=feet
			target[axis]+=shift[axis]/n
			if target.x<extent.position.x+RADIUS or target.x>extent.end.x-RADIUS: continue
			if target.z>-.145-RADIUS or target.z<extent.position.z+RADIUS: continue
			var blocked:=false
			var body:=AABB(target-Vector3(RADIUS,-.005,RADIUS),Vector3(2.*RADIUS,height,2.*RADIUS))
			for box in colliders:
				if box.intersects(body):
					blocked=true
					break
			if not blocked: feet=target
	place(g,feet)

# Intersect the whole motion, also for the fast free-flight camera. Neither
# landing from above nor disabling flight should bypass the ladder.
func crosses(a:Vector3,b:Vector3)->bool:
	if not room or not visible: return false
	for area:AABB in [volume,hall_volume]:
		if AABB(area.position-Vector3.UP*1.51,area.size+Vector3.UP*1.51).intersects_segment(inverse*a,inverse*b)!=null: return true
	return false

func camera_limit(eye:Vector3,end:Vector3)->Vector3:
	var a:Vector3=inverse*eye
	var b:Vector3=inverse*end
	# Actual partition jambs and the open leaf below clip the boom while
	# allowing the camera to follow a player through the doorway.
	var extent:=bounds.merge(room.hall)
	for axis in 3:
		var lo:=extent.position[axis]+.18
		var hi:=extent.end[axis]-(.32 if axis==2 else .18)
		var limit:=clampf(b[axis],lo,hi)
		if b[axis]!=limit and absf(b[axis]-a[axis])>.001:
			b=a.lerp(b,clampf((limit-a[axis])/(b[axis]-a[axis]),0.,1.))
	for box in colliders:
		var p=box.grow(.15).intersects_segment(a,b)
		if p!=null: b=p
	return to_global(b)

func camera(g):
	if busy:
		ladder.view(g,feet)
	elif g.third:
		var eye:Vector3=g.cam.position
		g.cam.position=camera_limit(eye,eye+g.cam.basis.z*3.1+Vector3.UP*.39)
		g.cam.rotation.x=clampf(g.pitch-.14,-1.48,1.42)
		g.avatar.visible=g.cam.position.distance_to(eye)>.68

func trace(from:Vector3,to:Vector3,radius:float)->Dictionary:
	if not room or not visible or absf(from.x-position.x)>30. or absf(from.z-position.z)>12.: return {}
	var a:=inverse*from
	var b:=inverse*to
	if a.y< -3.8 and b.y< -3.8: return {}
	var front:=windows.outer.grow(radius).intersects_segment(a,b)!=null
	var indoor:=volume.intersects_segment(a,b)!=null or hall_volume.intersects_segment(a,b)!=null
	if not front and not indoor: return {}
	var nearest:=INF
	var point:Vector3
	var normal:Vector3
	for i in 2:
		if (i==0 and not front) or (i==1 and not indoor): continue
		var boxes:=windows.solids if i==0 else colliders
		for box in boxes:
			var hull:=box.grow(radius)
			var hit=hull.intersects_segment(a,b)
			if hit==null: continue
			var d:=a.distance_squared_to(hit)
			if d>=nearest: continue
			nearest=d
			point=hit
			var offset:=point-hull.get_center()
			var axis:=(hull.size*.5-offset.abs()).min_axis_index()
			normal=Vector3.ZERO
			normal[axis]=signf(offset[axis])
	if nearest<INF:
		return {"point":to_global(point),"normal":basis*normal}
	if a.z>0. and b.z<=0.:
		var crossing:=a.lerp(b,a.z/(a.z-b.z))
		if windows.aperture.grow(-radius).has_point(Vector2(crossing.x,crossing.y)):
			return {"window":true}
	return {}
