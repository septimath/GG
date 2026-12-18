extends SceneTree
const Flight=preload("res://world/snow_flight.gd")
var failures:=0

func _initialize(): run.call_deferred()

func check(ok:bool,what:String):
	if not ok:
		push_error(what)
		failures+=1

func mouse(g,button:MouseButton,down:bool):
	var e:=InputEventMouseButton.new()
	e.button_index=button
	e.pressed=down
	g._unhandled_input(e)

func tick(g,frames:int,dt:=.037):
	for i in frames:
		g.winter.pose(g,dt)
		g.pose(g.p,dt)
		g.camera()
		g.contacts.update(g)
		g.winter.update(g,dt)

# Aim from the actual footpath at the open leaf. Solve the lower arc
# independently of the preview and repeat with the adjacent closed pane.
func aim(g,target:Vector3):
	var d:Vector3=target-g.avatar.position-Vector3.UP*(g.stance.eye()-.07)
	var dist:=Vector2(d.x,d.z).length()
	g.yaw=atan2(-d.x,-d.z)+asin(.192/dist)
	dist=sqrt(dist*dist-.192*.192)
	var lo:=.20
	var hi:=.92
	for i in 16:
		var theta:=(lo+hi)*.5
		var t:=(dist/cos(theta)-.41)/Flight.SPEED
		if dist*tan(theta)-4.9*t*t<d.y: lo=theta
		else: hi=theta
	g.pitch=lo
	g.camera()

func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.enter(Vector2(-1690.,1190.))
	while not g.city.near_ready(g.p): g.city.pump()
	g.ready_ms=1
	g.school.sync(g)
	var winter=g.winter
	g.stance.crouch=1.
	g.yaw=0.
	g.pitch=-.94
	g.camera()
	g.sky.season=1
	mouse(g,MOUSE_BUTTON_RIGHT,true)
	check(not winter.holding,"no summer snowballs")
	g.sky.season=3
	g.stance.crouch=0.
	mouse(g,MOUSE_BUTTON_RIGHT,true)
	check(not winter.holding,"must crouch")
	g.stance.crouch=1.
	g.pitch=.5
	g.camera()
	mouse(g,MOUSE_BUTTON_RIGHT,true)
	check(not winter.holding,"must point at snow")
	g.pitch=-.94
	g.camera()
	mouse(g,MOUSE_BUTTON_RIGHT,true)
	tick(g,21)
	check(winter.holding and winter.packing==0. and not winter.drifts.visible,"pack in ordinary winter")
	g.sky.season=4
	g.stance.crouch=0.
	g.third=true
	tick(g,19)
	check(winter.drifts.visible and not winter.drifts.shapes.is_empty(),"heavy winter batch")
	if not winter.drifts.shapes.is_empty():
		var mound:Transform3D=winter.drifts.shapes.values()[0]
		var p:=Vector2(mound.origin.x,mound.origin.z)
		check(winter.drifts.height(p,mound.origin.y)>mound.origin.y+.1,"snowball support on drift")
	var center:Vector2=g.school.windows.aperture.get_center()
	var target:Vector3=g.school.to_global(Vector3(center.x,center.y,0.))
	aim(g,target)
	mouse(g,MOUSE_BUTTON_LEFT,true)
	tick(g,8)
	check(winter.aiming and winter.props.line.visible and not winter.party.visible and winter.flights.is_empty(),"preview is side-effect free")
	check(winter.props.ball.position.distance_to(g.avatar.to_global(g.stance.ball_local()))<.001,"third-person grip")
	mouse(g,MOUSE_BUTTON_LEFT,false)
	tick(g,8)
	check(winter.flights.size()==1 and not winter.props.line.visible and g.hand_action.strike==0.,"one throw without punch")
	tick(g,83)
	var f:Flight=winter.flights[0]
	var landed:Vector3=g.school.to_local(f.point)
	check(f.entered and f.settled and g.school.bounds.has_point(landed),"ball rested inside")
	check(winter.party.visible and winter.party.age>0.,"window crossed, burst from hedges")
	aim(g,g.school.to_global(Vector3(0.,center.y,0.)))
	var closed:=Flight.new(g)
	for i in 160:
		if closed.advance(g,Flight.STEP): break
	check(not closed.entered and g.school.to_local(closed.point).z>0. and closed.velocity.z>0.,"closed window blocks and deflects")
	g.sky.season=1
	tick(g,1)
	check(not winter.drifts.visible and winter.flights.is_empty() and not winter.party.visible,"clear on thaw")
	print("EW WINTER local landing ",landed," failures=",failures)
	g.queue_free()
	await process_frame
	quit(int(failures>0))
