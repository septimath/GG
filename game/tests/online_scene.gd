extends SceneTree
const Online=preload("res://world/online.gd")

func _initialize():
	run.call_deferred()

func valid(ok:bool,text:String)->bool:
	if ok: return true
	printerr("EW ONLINE TEST FAILED ",text)
	quit(1)
	return false

func run():
	var crossed=Online.planes_overlap(Vector3(-40,80,0),Vector3(20,80,0),Vector3(40,80,0),Vector3(-20,80,0))
	if not valid(crossed,"swept crossing, not just at end frame"): return
	var separated=Online.planes_overlap(Vector3(-40,80,0),Vector3(20,80,0),Vector3(40,100,0),Vector3(-20,100,0))
	if not valid(not separated,"vertical separation"): return
	var asymmetric=Online.planes_overlap(Vector3(-40,80,0),Vector3(20,80,0),Vector3(0,80,-10),Vector3(0,80,70))
	if not valid(not asymmetric,"physical paths cross at different times"): return
	if not valid(Online.decode_state({"x":INF}).is_empty(),"reject invalid numbers"): return
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.enter(g.region.project(37.591702,55.863354))
	var online=g.online
	online.consume({"type":"status","phase":"connected","code":"3492","id":"owner"},2.)
	online.consume({"type":"peer_join","id":"friend","nick":"Друг"},2.)
	if not valid(online.connected and online.peers.size()==1 and online.code=="3492","lobby roster"): return
	var v=online.peers.friend
	var p=g.region.point(g.p)
	var state={"x":p.x+7.,"y":p.y,"z":p.z,"yaw":.3,"pitch":0.,"roll":0.,"speed":5.,"mode":"walk","model":0,"space":0}
	for mode in ["walk","car","air"]:
		state.mode=mode
		state.model=1 if mode=="air" else 0
		online.consume({"type":"snapshot","id":"friend","state":state},3.)
		v.redraw(p,0,true,.02,3.)
		if not valid(v.visible and v.rendered==mode+str(state.model) and v.visor.text=="Друг","visible labeled "+mode): return
		v.redraw(p,2,true,.02,3.)
		if not valid(not v.visible,"cannot see through interior floors"): return
	for i in range(300):
		await process_frame
		if g.ready_ms>=0: break
	g.plane.selected=1
	g.plane.toggle(g)
	for i in range(300):
		await process_frame
		if g.ready_ms>=0: break
	if not valid(g.plane.active and g.ready_ms>=0,"launch before network contact"): return
	g.set_process(false)
	var crossing:Vector3=g.region.point(g.p,164.)
	g.plane.grounded=false
	g.plane.position=crossing
	g.lift=164.
	g.plane.speed=85.
	online.last_air_transition=8.
	online.last_air_frame=9.94
	online.local_air_now=crossing-Vector3.RIGHT*1.1
	state.x=crossing.x+1.
	state.y=crossing.y
	state.z=crossing.z
	state.mode="air"
	state.airborne=true
	state.model=1.
	online.consume({"type":"snapshot","id":"friend","state":state},9.91)
	v.air_time=8.
	online.consume({"type":"snapshot","id":"friend","state":state},10.)
	online.collisions(10.)
	if not valid(not g.plane.active and g.plane.pilot_fall.active and absf(g.lift-164.)<.05,
		"peer collision keeps the pilot at actual altitude"): return
	online.consume({"type":"peer_leave","id":"friend"},10.1)
	if not valid(online.peers.is_empty(),"membership cleanup"): return
	print("EW ONLINE SCENE OK")
	quit()
