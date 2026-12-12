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
	var climate=g.ui.settings
	if not require(g.city.radius==1000 and g.traffic.auto_count==25 and g.traffic.ped_count==25
		and climate.hour==16 and climate.season==1 and climate.weather==1 and g.sky.night<.05,"world defaults"):return
	climate.weather=3
	g.configure("weather")
	if not require(g.sky.rain.emitting and not g.sky.flakes.emitting,"rain preset"):return
	climate.weather=5
	climate.season=3
	climate.hour=2
	g.configure("hour")
	if not require(not g.sky.rain.emitting and g.sky.flakes.emitting and g.sky.night>.97
		and g.city.leaves.get_shader_parameter("season")==3.,"winter night"):return
	climate.hour=16
	climate.season=1
	climate.weather=1
	g.configure("hour")
	var west=Vector2(-1493.9,1336.9)
	var east=Vector2(-1439.8,1321.9)
	if not require(g.traffic.direction_for(west,east,9.)==1 and g.traffic.direction_for(east,west,9.)==-1
		and g.traffic.lane_shift(9.,true,0)>3. and g.traffic.lane_shift(9.,true,2)<-3.,
		"Khachaturyana paired one-way lanes"):return
	var solids={}
	var street=g.city.StreetSolids
	street.fixture(solids,"bus_stop",Transform3D.IDENTITY)
	street.fixture(solids,"light",Transform3D(Basis.IDENTITY,Vector3(10,0,10)))
	if not require(street.hit(solids,Vector2(.23,-.68)) and not street.hit(solids,Vector2(0,1.15))
		and street.hit(solids,Vector2(10.27,10.)),"shelter walls and pole collision with clear access"):return
	var small = g.city.lowrise
	if not require(small.outline.size()>20,"Otradnoye administrative outline"):return
	var c: Vector2 = g.region.project(37.6,55.861)
	var footprint := PackedVector2Array([c+Vector2(-3,-2),c+Vector2(3,-2),c+Vector2(3,2),c+Vector2(-3,2)])
	var far := PackedVector2Array([Vector2(7000,0),Vector2(7008,0),Vector2(7008,5)])
	if not require(small.eligible(footprint,4.,0.,1) and not small.eligible(far,4.,0.,1)
		and not small.eligible(footprint,0.,0.,1) and not small.eligible(footprint,20.,0.,1)
		and not small.eligible(footprint,5.,2.,1) and not small.eligible(footprint,5.,0.,2),"small building scope"):return
	if not require(small.face_pattern(1.9,4.,true)==0 and small.face_pattern(12.,4.,true)==2,"window suppression on cut edges"):return
	if not require(g.region.contains(g.ui.atlas.pin) and not g.region.contains(Vector2(7000,0)),"boundary"):return
	var landmarks={
		6:[Vector2(-1117,755),16.],
		7:[Vector2(-936,565),16.6],
		8:[Vector2(-1174,983),6.1],
		10:[Vector2(-1700,1310),52.5],
		13:[Vector2(-1222,-471),85.]
	}
	if not require(g.city.leaves.get_shader_parameter("canopy") and g.sky.sky_mat.get_shader_parameter("field"),"generated textures"):return
	for i in g.ui.atlas.SPOTS.size():
		g.ui.atlas.choose(i)
		g.ui.submit()
		for n in 150:
			await process_frame
			if g.ready_ms>=0: break
		if not require(g.ready_ms>=0 and not g.city.failure and g.city.loaded.size()>=10 and not g.city.obstacle(g.p),"start"):return
		if i>=6 and not require(g.p.distance_to(g.ui.atlas.pin)<1.,"obstructed tour start"):return
		if landmarks.has(i):
			var wall=g.city.obstacle(landmarks[i][0])
			if not require(wall and is_equal_approx(wall[3],landmarks[i][1]),"landmark "+str(i)):return
		if i==7 and not require(g.city.district.props.has("metro_0") and g.city.district.props.has("bus_stop"),"transit"):return
		if i==12:
			if not require(g.city.obstacle(Vector2(-2081.4,2034.2))!=null,"river barrier"):return
			for span in g.city.district.Otrada.BRIDGES:
				for n in 21:
					if not require(not g.city.obstacle(span[0].lerp(span[1],n/20.)),"bridge clearance"):return
		if i==9:
			if not require(g.city.obstacle(Vector2(-1342,1152.45))!=null,"cranes memorial collision"):return
			if not require(not g.city.obstacle(Vector2(-1347.635,1162.478)),"walkway beside cranes memorial"):return
		if i==14:
			if not require(g.city.obstacle(Vector2(-1486,1397))!=null,"Khachaturyana 12k1 collision"):return
			var neighbor=g.city.obstacle(Vector2(-1382,1389))
			if not require(g.city.Khachaturyana.FLOORS[3]==18 and neighbor
				and is_equal_approx(neighbor[3],g.city.Khachaturyana.KOPE_LEVELS*g.city.Khachaturyana.KOPE_PITCH+1.83),
				"Khachaturyana 12k1 first entrance and isolated 12k2 scale"):return

		if i==15 and not require(g.city.obstacle(Vector2(-1710.3,749.9))!=null,"low-rise retail collision"):return
		if i==16 and not require(g.city.obstacle(Vector2(-930.2,799.45))!=null,"wooden chapel collision"):return
		if i==17 and not require(g.city.obstacle(Vector2(-1607.85,1451.43))!=null,"sports hall collision"):return
		if i==18 and not require(g.city.obstacle(Vector2(-1274,904))!=null
			and g.city.obstacle(Vector2(-1257.5,900))!=null,"playground tower and aircraft solids"):return
		if i==19:
			var school=g.city.obstacle(Vector2(-907,358))
			if not require(school!=null and school[3]>8.,"school shell and entrance collision"):return

		if i==13:
			var blocks=0
			for entry in g.city.loaded.values():
				for wall in entry.walls:
					if g.city.Korsakova.palette(wall[0][0],wall[3])>=0: blocks+=1
			if not require(blocks>=8,"estate footprint coverage"):return
			var duplicate := PackedVector2Array([Vector2(-1280,-600),Vector2(-1270,-604),Vector2(-1270,-596)])
			if not require(g.city.Korsakova.same_ring(duplicate, PackedVector2Array([duplicate[2],duplicate[0],duplicate[1]])),
				"rotated duplicate ring"):return

		if i==11:
			for j in 8:
				if not require(g.city.district.props.has("metro_"+str(j)),"metro pavilion "+str(j)):return
			if not require(g.city.obstacle(Vector2(-916,630))!=null,"metro collision"):return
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
				for n in 300:
					await process_frame
					if n>=45 and g.city.queue.is_empty(): break
				if not require(g.traffic.agents.size()>10 and not g.city.queue.size(),"simulation"):return
			var far_cells=0
			for entry in g.city.loaded.values():
				if entry.far: far_cells+=1
			if not require(far_cells>0,"distant lightweight layer prepared"):return
		g.show_map()
	print("EW TEST OK")
	quit()
