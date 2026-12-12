extends SceneTree

# Deterministic CPU work only. No rendering, VSync, FPS or real-time guarantees.
# godot --headless --path game --script "$PWD/scripts/profile_cpu.gd"
const DT = 1. / 60.
const STEPS = 1200

func _initialize():
	run.call_deferred()

func report(metric:String, samples:Array[int]):
	samples.sort()
	var total := 0
	for elapsed in samples: total+=elapsed
	print("EW CPU ", metric, " n=", samples.size(), " total_ms=%.2f mean_us=%.1f p50_us=%d p95_us=%d max_us=%d" %
		[total*.001, float(total)/samples.size(), samples[samples.size() >> 1], samples[ceili(samples.size()*.95)-1], samples[-1]])

func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	var p:Vector2=g.region.project(37.591702,55.863354)
	g.enter(p)
	var timings:Array[int]=[]
	if g.city.queue.is_empty() or g.city.radius!=1000 or g.city.quality!=1 or g.traffic.auto_count!=25 or g.traffic.ped_count!=25:
		printerr("Need loaded game/data and balanced defaults, 1 km, 25 + 25")
		quit(1)
		return
	while not g.city.queue.is_empty():
		var start=Time.get_ticks_usec()
		g.city.pump()
		timings.append(Time.get_ticks_usec()-start)
	if g.city.failure:
		quit(1)
		return
	report("pump",timings)
	print("EW CPU cells=",g.city.loaded.size())
	timings.clear()
	for i in 20:
		var start=Time.get_ticks_usec()
		g.traffic.collect(p+Vector2(i-10,0))
		timings.append(Time.get_ticks_usec()-start)
	report("collect",timings)
	g.traffic.collect(p)
	print("EW CPU routes=",hash([g.traffic.graph,g.traffic.routes,g.traffic.trunk_routes,g.traffic.stops]))
	g.traffic.rng.seed=1252558
	for i in 120: g.traffic.tick(p,DT)
	timings.clear()
	var trace:=0
	var ticks:=0
	for step in STEPS:
		var start=Time.get_ticks_usec()
		g.traffic.tick(p,DT)
		timings.append(Time.get_ticks_usec()-start)
		ticks+=g.traffic.agents.size()
		if step%30==0:
			for a in g.traffic.agents: trace=hash([trace,a.pos,a.t,a.kind,a.bus,a.lane,a.node.transform])
	report("traffic",timings)
	print("EW CPU agents=",g.traffic.agents.size()," visits=",ticks," trace=",trace)
	timings.clear()
	# Same bumper and flank probes as an ongoing turn, replayed along a fixed path.
	g.drivetrain.velocity=Vector2(7.,1.)
	g.drivetrain.yaw_rate=.1
	var contacts:=0
	var moving:=Vector2.RIGHT.rotated(.2)
	var side:=Vector2(-moving.y,moving.x)
	for step in STEPS:
		var q:=p+moving*(float(step)/10.-60.)
		var start=Time.get_ticks_usec()
		var hit:Vector2=g.drivetrain._world_contact(g,q,moving,side,2)
		timings.append(Time.get_ticks_usec()-start)
		contacts=hash([contacts,hit])
	report("world_contact",timings)
	print("EW CPU contacts=",contacts)
	quit()
