extends SceneTree
func _initialize():
	run.call_deferred()

func check(ok,message):
	if not ok:
		printerr("FAILED ",message)
		quit(1)
	return ok

func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.ui.atlas.choose(6)
	g.ui.submit()
	while g.ready_ms<0: await process_frame
	var m=g.mall
	for spot in [6,23]:
		if spot!=6:
			g.ui.atlas.choose(spot)
			g.ui.submit()
			while g.ready_ms<0: await process_frame
		g.ui.touch_control.axes[0]=Vector2.UP
		for tick in 400:
			if m.active: break
			g.walk(.05)
		g.ui.touch_control.axes[0]=Vector2.ZERO
		if not check(m.active,"straight street approach %d"%spot): return
		m.interact(g)
		if spot==6: g.show_map()

	# Boundary cases that used to fall outside the rotated forecourt mask.
	var parking_center:Vector2=m.street(Vector2(0.,42.5))
	var parking_mask=[]
	var bin_id=Vector2i((g.city.district.FORT/256.).floor())
	for box in g.city.loaded[bin_id].get("paving",[]):
		if box[1]==Vector2(85.,42.5):
			parking_mask.append(box)
	if not check(parking_mask.size()==1 and g.lawn.blocked(parking_center,parking_mask,[]),"whole asphalt parcel masks grass"): return
	for sample in [Vector2(-69.,64.),Vector2(72.,72.),Vector2(-80.,80.),Vector2(75.,46.)]:
		var point:Vector2=m.street(sample)
		g.lawn.collect(g.city,point)
		if not check(g.lawn.blocked(point,g.lawn.masks,[]),"no lawn between parking bays"): return
	if not check(not g.lawn.blocked(m.street(Vector2(87.,42.5)),parking_mask,[]),"lawn mask stops at the asphalt boundary"): return

	var guide=g.ui.guide
	if not check(g.city.prop_hit(m.street(Vector2(11*3.06,18.72))),"marked spaces in front of FORT"): return
	for i in 2:
		g.p=m.street(m.DOORS[i]+m.NORMALS[i]*3.2)
		if not check(not g.city.obstacle(g.p) and m.nearby(g.p,4.)==i,"street threshold"): return
		m.interact(g)
		if not check(m.active and not g.city.visible and not m.blocked(m.pos,0),"enter door %d"%i): return
		for j in 22:
			if m.active: m.walk(g,m.NORMALS[i].rotated(-m.YAW),.08,false)
		if not check(not m.active and g.city.visible and not g.city.obstacle(g.p),"walk out"): return
	m.enter(g,0,"#mall")
	if not check(m.units.size()==113 and m.crowd.size()==25 and m.belts.size()==4,"interior data"): return
	for phase in [0.,.017,.201,.3999]:
		m.travel=phase
		m.update_belts()
		for belt in m.belts:
			for step in belt[0].instance_count:
				var along=fposmod(step*.4+belt[2]*phase,16.)
				var reference=Transform3D(Basis.IDENTITY,Vector3((34.-along)*belt[1],along*.375,belt[3]))
				var buf:PackedFloat32Array=belt[4]
				var idx:int=step*12
				var transform:=Transform3D(Basis(
					Vector3(buf[idx],buf[idx+4],buf[idx+8]),
					Vector3(buf[idx+1],buf[idx+5],buf[idx+9]),
					Vector3(buf[idx+2],buf[idx+6],buf[idx+10])),
					Vector3(buf[idx+3],buf[idx+7],buf[idx+11]))
				if not check(transform.is_equal_approx(reference),"escalator buffer transform"): return
	for i in 2:
		var grid=m.paths[i]
		for x in range(grid.region.position.x,grid.region.end.x):
			for z in range(grid.region.position.y,grid.region.end.y):
				var cell=Vector2i(x,z)
				if not check(grid.is_point_solid(cell)==m.blocked(Vector2(cell)*m.CELL,i,.54),"complete navigation bitmap"): return
		var start=Vector2i(60,-25)
		for unit in m.units:
			if unit[1]!=i: continue
			for k in [2,3]:
				var v=unit[k]
				var p=Vector2(v.x,v.z)
				if not check(not m.blocked(p,i),"blocked "+unit[0]): return
				var cell=Vector2i((p/m.CELL).round())
				var found=false
				for offset in [Vector2i.ZERO,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
					if grid.is_point_solid(cell+offset): continue
					if not grid.get_id_path(start,cell+offset).is_empty():
						found=true
						break
				if not check(found,"disconnected "+unit[0]): return
	guide.toggle()
	if not check(guide.listings.item_count==116,"complete directory"):return
	guide.filter_list("перекресток")
	if not check(guide.listings.item_count==1,"search by name"):return
	guide.filter_list("Фудкорт")
	guide.select_current()
	guide.update_path()
	if not check(guide.target[1]==1 and guide.marks.multimesh.visible_instance_count>1,"guide to escalator"): return
	if not check(m.crowd[5].role=="eat" and m.crowd[11].role=="serve","food court activity"):return
	var old=m.crowd[0].pos
	for j in 20: m.animate(.067,g)
	if not check(m.crowd[0].pos.distance_to(old)>.4,"walking visitor"): return
	for tick in 154: m.visitors(.067)
	if not check(m.crowd[6].level==1 and m.crowd[8].level==0,"visitors change floors"):return
	for side in [1,-1]:
		for direction in [1,-1]:
			m.pos=Vector2(side*(34.95 if direction==1 else 17.05),-17.+direction*1.02)
			m.walk(g,Vector2(-direction*side,0).rotated(-m.YAW),.05,false)
			if not check(m.ride==direction,"board"): return
			for j in 105: m.walk(g,Vector2.ZERO,.085,false)
			if not check(not m.ride and m.level==(1 if direction==1 else 0) and not m.blocked(m.pos,m.level),"landing"):return
			guide.update_path()
			if not check(guide.marks.multimesh.visible_instance_count>0,"route after landing"): return
	g.fly()
	if not check(not g.flying,"no flight indoors"): return
	g.ui.settings.people=0
	g.configure("people")
	if not check(m.crowd.is_empty(),"visitor setting"):return
	m.leave(g,0)
	g.change_view()
	g.fly()
	for j in 10: g.pose(g.p,.05)
	if not check(g.flight_blend==1. and g.third and guide.target.is_empty(),"airborne pose and reset"): return
	g.ui.settings.distance=4
	g.ui.settings.quality=3
	g.configure("distance")
	g.configure("quality")
	while not g.city.queue.is_empty(): g.city.pump()
	print("EW ULTRA ",g.city.loaded.size()," cells")
	if not check(g.city.loaded.size()>200 and not g.city.failure and g.city.radius==2000,"2 km streaming"): return
	g.show_map()
	await process_frame
	print("EW FORT TEST OK")
	quit()
