extends SceneTree
var fail:=0
func _initialize(): run.call_deferred()
func check(ok,label):
	if not ok:
		fail+=1
		push_error(label)

func try_row(g,row:PackedVector4Array,label:String)->bool:
	var m=g.mall
	var seats=g.seating
	for s in row:
		if seats.occupied(g,s): continue
		for d in [0.,PI,PI*.5,-PI*.5]:
			var q:=Vector2(s.x,s.z)+Vector2.UP.rotated(d-s.w)*1.05
			if m.active:
				if m.blocked(q,m.level): continue
				m.pos=q
				g.p=m.street(q)
			else:
				if g.city.obstacle(q): continue
				g.p=q
			g.lift=0.
			g.vertical=0.
			var picked=seats.closest(g)
			if not picked.is_finite(): continue
			var old:Vector2=g.p
			g.command(KEY_E)
			check(seats.active,label+" sit")
			if not seats.active: return false
			for i in 12:
				g.walk(.04)
				g.pose(g.p,.04)
				seats.update(g,.04)
			g.camera()
			var goal=seats.world(g,picked)
			check(g.avatar.position.distance_to(goal)<.02 and g.avatar.material_override.get_shader_parameter("sitting")>.98,label+" body")
			check(absf(angle_difference(g.heading,seats.frame_yaw))<.03,label+" direction")
			g.ui.touch_control.enabled=true
			g.ui.touch_control.sync()
			check(g.ui.touch_control.mode==9 and g.ui.touch_control.buttons[2].title=="Встать","mobile get up")
			g.ui.touch_control.enabled=false
			g.show_map()
			g.resume_from_map()
			check(seats.active and g.p.distance_to(Vector2(goal.x,goal.z))<.01,label+" map keeps seat")
			if label=="outside":
				var online=g.online
				online.consume({"type":"status","phase":"connected","code":"1691","id":"b"},1.)
				online.consume({"type":"peer_join","id":"a","nick":"Guest"},1.)
				var claim={"mode":"walk","model":2,"space":0,"x":goal.x,"y":goal.y,"z":goal.z,"yaw":0,"roll":0,"pitch":0,"speed":0}
				var peer=online.peers.a
				var instant:=Time.get_ticks_msec()*.001
				peer.ingest(online.decode_state(claim),instant)
				online.id="0"
				seats.reconcile(g,peer)
				check(seats.active,"lower id keeps contested seat")
				online.id="b"
				online.consume({"type":"snapshot","id":"a","state":claim},instant)
				check(not seats.active,"higher id vacates contested seat")
				online.clear_session()
			else:
				g.command(KEY_E)
			check(not seats.active and g.p.distance_to(old)<2.2,label+" stand nearby")
			check(not (m.blocked(m.pos,m.level) if m.active else g.city.obstacle(g.p)),label+" free stand")
			seats.update(g,.45)
			print("EW SEAT TEST ",label," ",picked)
			return true
	return false

func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.enter(Vector2(-1263.,853.))
	while not g.city.near_ready(g.p): g.city.pump()
	g.ready_ms=1
	var rows:=PackedVector4Array()
	for part in g.city.loaded.values():
		if part.has("seats"): rows.append_array(part.seats)
	check(rows.size()>20 and try_row(g,rows,"outside"),"generated outdoor furniture")
	var m=g.mall
	m.enter(g,0,"#mall")
	check(try_row(g,m.cushions[0],"lobby"),"ground floor")
	m.level=1
	m.elevation=m.H
	var tables:=PackedVector4Array()
	var cinema:=PackedVector4Array()
	for s in m.cushions[1]:
		if absf(s.y-.65)<.01: cinema.append(s)
		elif s.z< -21.: tables.append(s)
	var occupied:=0
	for s in tables:
		if g.seating.occupied(g,s): occupied+=1
	check(occupied>0,"diner occupation")
	check(try_row(g,tables,"food"),"chairs")
	check(try_row(g,cinema,"cinema"),"theatre seats")
	print("EW SEATING failures=",fail," outdoors=",rows.size()," lobby=",m.cushions[0].size()," restaurant=",tables.size()," cinema=",cinema.size()," occupied=",occupied)
	g.queue_free()
	await process_frame
	quit(int(fail>0))
