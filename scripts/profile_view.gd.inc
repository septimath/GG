
# Only appended to the disposable copy compiled by profile_web.py.
func profile_view(route: String, spot: int):
	ui.atlas.choose(spot)
	ui.submit()
	var full:=0
	for i in 1000:
		await get_tree().process_frame
		if ready_ms>=0 and city.queue.is_empty():
			full=Time.get_ticks_msec()-started
			break
	if not full or city.failure:
		printerr("EW PROFILE FAILED")
		return
	var moving:=route=="stream"
	var origin:Vector2=p
	if moving:
		flying=true
		lift=65.
		yaw=-1.27
		pitch=-.30
	for i in 90: await get_tree().process_frame
	var samples:=[]
	var draws:=[]
	var primitives:=[]
	var queue_depth:=[]
	var population:=[]
	var cells:=[]
	var last:=Time.get_ticks_usec()
	for i in (240 if moving else 180):
		if moving: p=origin+Vector2(3.,-.93)*(i+1)
		await get_tree().process_frame
		var now:=Time.get_ticks_usec()
		samples.append((now-last)*.001)
		last=now
		draws.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		primitives.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		queue_depth.append(city.queue.size())
		population.append(traffic.agents.size())
		cells.append(city.loaded.size())
	var end:=Time.get_ticks_msec()
	for i in 500:
		if city.queue.is_empty(): break
		await get_tree().process_frame
	print("EW PROFILE ",JSON.stringify({
		"route":route,"settings":ui.settings,"viewport":str(get_viewport().size),
		"position":str(p),"origin":str(origin),"camera":str(cam.transform),"start_ms":ready_ms,"full_ms":full,
		"ms":samples,"calls":draws,"primitives":primitives,"agents":population,"cells":cells,"queued":queue_depth,
		"tail_ms":Time.get_ticks_msec()-end,"engine_bytes":OS.get_static_memory_usage()
	}))
