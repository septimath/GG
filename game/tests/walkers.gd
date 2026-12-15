extends SceneTree
const Ped=preload("res://world/pedestrian.gd")
var failed:=0
func _initialize(): run.call_deferred()
func check(ok,why):
	if not ok:
		push_error(why)
		failed+=1

func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.enter(Vector2(-1263.,853.))
	while not g.city.near_ready(g.p): g.city.pump()
	g.ready_ms=1
	var crowd=g.traffic
	crowd.ped_count=25
	crowd.auto_count=0
	var peak:=0.
	var turn:=0.
	var samples:=0
	for i in 250:
		var before:Dictionary={}
		for a in crowd.agents:
			if a.kind: before[a.node]=[a.pos,a.node.rotation.y]
		var dt=.05 if i%2 else .032
		crowd.tick(g.p,dt)
		for a in crowd.agents:
			if not a.kind or not before.has(a.node): continue
			var saved=before[a.node]
			peak=maxf(peak,a.pos.distance_to(saved[0])/dt)
			turn=maxf(turn,absf(angle_difference(a.node.rotation.y,saved[1]))/dt)
			samples+=1
	check(samples>3000 and peak<1.65 and peak>.93 and turn<4.16,"normal walking limits")
	var a=crowd.agents[0]
	a.route=[a.pos-Vector2(20.,0.),a.pos+Vector2(82.,0.),2.,false]
	a.t=.19
	var start:Vector2=a.pos
	g.car.show()
	g.car_pos=start+Vector2(2.45,0.)
	g.car_yaw=0.
	var max_delta:=0.
	for i in 104:
		var last:Vector2=a.pos
		Ped.walk(g,a,.051)
		max_delta=maxf(max_delta,a.pos.distance_to(last))
	check(max_delta<.086 and a.pos.distance_to(start)<9. and not g.drivetrain.occupies(g,a.pos),"obstruction bypass or turn")
	g.car.hide()
	var drive=g.drivetrain
	start=a.pos
	drive._bump(g,a,Vector2.UP,15.)
	var height:=0.
	for i in 144:
		drive.recover_agent(g,a,.02)
		var h:float=a.node.position.y-g.region.altitude(a.pos)
		height=maxf(height,h)
		if h<0.: check(false,"below pavement")
	check(height>.4 and not a.has("impact") and a.recovered>0. and a.flee>0.,"short fall and protected recovery")
	var action=g.hand_action
	g.p=a.pos+Vector2.DOWN
	g.yaw=0.
	g.vertical=0.
	g.lift=0.
	a.flee=0.
	a.recovered=0.
	var mouse=InputEventMouseButton.new()
	mouse.button_index=MOUSE_BUTTON_LEFT
	mouse.pressed=true
	g.menu(true)
	g._unhandled_input(mouse)
	check(action.elapsed==action.RESET,"menu guard")
	g.menu(false)
	g._unhandled_input(mouse)
	action.update(g,.09)
	check(action.landed==0 and action.strike>0. and action.hand.visible,"wind-up")
	action.update(g,.08)
	check(action.landed==1 and a.flee>1. and a.recoil>0.,"single close reaction")
	g._unhandled_input(mouse)
	check(action.elapsed>.1,"recovery window")
	action.update(g,.62)
	g.p=a.pos+Vector2.DOWN*3.
	a.flee=0.
	g.command(action.TOUCH)
	action.update(g,.19)
	check(action.landed==1 and action.strike>.9,"mobile gesture and reach")
	g.show_map()
	check(action.elapsed==action.RESET and not action.hand.visible,"cancel at map")
	print("EW WALKERS ",samples," max m/s ",peak," peak rad/s ",turn," rise ",height," failures=",failed)
	g.queue_free()
	await process_frame
	quit(int(failed>0))
