extends SceneTree

func _initialize():
	run.call_deferred()

func require(ok,message):
	if not ok:
		printerr("FAILED ",message)
		quit(1)
		return false
	return true

func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	if not require(g.region.contains(g.ui.atlas.pin) and not g.region.contains(Vector2(7000,0)),"boundary"):return
	for i in 5:
		g.ui.atlas.choose(i)
		g.ui.submit()
		for n in 150:
			await process_frame
			if g.ready_ms>=0: break
		if not require(g.ready_ms>=0 and not g.city.failure and g.city.loaded.size()>=10 and not g.city.obstacle(g.p),"start"):return
		if i==0:
			g.change_view()
			g.fly()
			if not require(g.flying and g.third,"camera/flight"):return
			g.fly()
			g.vehicle()
			if not require(g.driving,"car spawn"):return
			g.reset_car()
			g.vehicle()
			g.remove_car()
			var original=g.city.loaded.values()[0].node
			for q in [0,2]:
				g.ui.settings.quality=q
				g.configure("quality")
				if not require(is_instance_valid(original) and not original.is_queued_for_deletion(),"quality cache"):return
				g.ui.settings.snow=q
				g.configure("snow")
				g.ui.settings.people=1
				g.configure("people")
				for n in 45: await process_frame
				if not require(g.traffic.agents.size()>10 and not g.city.queue.size(),"simulation"):return
		g.show_map()
	print("EW TEST OK")
	quit()
