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
	var last_sun:Vector3=g.sky.solar_direction(20.1)
	var below:Vector3=g.sky.solar_direction(20.3)
	if not require(last_sun.y>0. and below.y<0. and last_sun.distance_to(below)<.06,
		"continuous summer sunset crosses skyline"):return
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
	if not require(small.wall_style(2,5.)==322. and small.wall_style(14,41.5)==2670.,
		"facade selector preserves style and dimensions"):return
	if not require(g.region.contains(g.ui.atlas.pin) and not g.region.contains(Vector2(7000,0)),"boundary"):return
	var landmarks={
		6:[Vector2(-1117,755),16.],
		7:[Vector2(-936,565),16.6],
		8:[Vector2(-1174,983),6.1],
		10:[Vector2(-1700,1310),52.5],
		13:[Vector2(-1222,-471),85.],
		25:[Vector2(-1163.1,363.3),11.83],
		26:[Vector2(-704.4,140.2),11.83],
		27:[Vector2(-1985,1650),11.72],
		28:[Vector2(-404,616),12.08],
		29:[Vector2(-477,502),7.86],
		30:[Vector2(-700,1042),4.16]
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
		if i==22:
			# Let the near-only batches finish without tying the test to frame time.
			var lawn=g.lawn
			var eye=g.cam.position
			for offset in [0.,4.2,0.]:
				for tick in 90:
					lawn.follow(g.city,eye+Vector3.RIGHT*offset,true)
					if lawn.cursor==lawn.offsets.size(): break
				if not require(lawn.visible and lawn.poses.size()>0 and lawn.poses.size()==lawn.multimesh.visible_instance_count
					and lawn.poses.size()<=lawn.multimesh.instance_count,"bounded summer lawn"):return
				for slot in lawn.poses.size():
					var owner=lawn.owners[slot]
					if not require(lawn.patches[Vector2i(owner.x,owner.y)][owner.z]==slot,"moving lawn slot"):return
					var root_pos=lawn.poses[slot].origin
					var pos=Vector2(root_pos.x,root_pos.z)
					if not require(is_equal_approx(root_pos.y,g.region.altitude(pos))
						and not lawn.blocked(pos,lawn.masks,[]) and not g.city.district.clearance(pos),
						"lawn follows terrain and avoids paths and courts"):return
			climate.season=3
			g.configure("season")
			await process_frame
			if not require(not lawn.visible,"no winter grass"):return
			climate.season=1
			g.configure("season")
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
		if i==18:
			var trees=0
			var shrubs=0
			var yard_trees=0
			for x in range(-7,-2):
				for z in range(1,6):
					var id=Vector2i(x,z)
					for row in g.city.green.survey(id,g.region,g.city.district,null):
						if row[3]: shrubs+=1
						else:
							trees+=1
							if row[4]>=6: yard_trees+=1
						if not require(Vector2i((row[0]/256.).floor())==id,"infill owns one cell"): return
						if id==Vector2i(-5,3) and not row[3] and not require(g.city.prop_hit(row[0]),"new tree trunk solidity"):return
			print("EW GREEN ",trees," trees ",shrubs," shrubs")
			if not require(trees>=320 and trees<=535 and shrubs>=12 and shrubs<=72 and yard_trees>=40 and yard_trees<=80,"planting budget"):return
		if g.ui.atlas.NAMES[i]=="Сквер · Санникова / Хачатуряна":
			var corner=preload("res://world/park_corner.gd")
			if not require(g.p.distance_to(corner.CAMERA)<.35 and absf(g.yaw+1.18)<.01,"park corner entry and orientation"):return
			for arm in corner.ARMS:
				for point in arm:
					if not require(not g.city.obstacle(point) and not g.city.prop_hit(point),"three clear park paths"):return
			if not require(g.city.prop_hit(Vector2(-1492,1192)),"park corner tree trunk"):return
		if i==19:
			var school=g.city.obstacle(Vector2(-907,358))
			if not require(school!=null and school[3]>8.,"school shell and entrance collision"):return

		if i==28 and not require(not g.city.obstacle(Vector2(-403,630)),"Pestelya 5 covered approach stays open"):return
		if i==29:
			var gallery=g.city.obstacle(Vector2(-502.53,482.20))
			if not require(gallery and is_equal_approx(gallery[3],4.28),"Pestelya 9A low link"):return
			if not require(not g.city.obstacle(Vector2(-497,500)) and not g.city.obstacle(Vector2(-469.75,504.96)),
				"Pestelya 9A open court and approach"):return

		if i==30:
			var outlines=0
			for poly in g.region.cell(Vector2i(-3,4))[0]:
				var points=PackedVector2Array()
				var coords=poly[4]
				for v in range(0,coords.size(),2): points.append(Vector2(coords[v],coords[v+1]))
				if g.city.Schools.omit_far_outline(points,poly): outlines+=1
			if not require(outlines==1,"only the duplicate Dekabristov 26A outline is suppressed"):return
			for sample in [Vector2(-666,1064), Vector2(-718,1032), Vector2(-701,1057)]:
				var wing=g.city.obstacle(sample)
				if not require(wing and is_equal_approx(wing[3],7.56),"Dekabristov 26A separate wings"):return
			for approach in [Vector2(-691.4,1062.4), Vector2(-709.3,1051.5), Vector2(-693.85,1033.95)]:
				if not require(not g.city.obstacle(approach),"Dekabristov 26A courtyard access"):return

		if i in [32,33]:
			var kiosk=g.city.obstacle(Vector2(-1785.42,754.43),false)
			var market=g.city.obstacle(Vector2(-1806.68,789.50),false)
			var tower=g.city.obstacle(Vector2(-1804.14,752.91),false)
			if not require(kiosk and market and is_equal_approx(kiosk[3],5.) and is_equal_approx(market[3],5.)
				and tower and is_equal_approx(tower[3],63.) and not g.city.obstacle(Vector2(-1776.91,755.85),false),
				"Kargopolskaya 11/1 three original collisions and clear approach"):return
			if not require(g.city.Karg11.replaces_label(Vector2(-1783.6,753.3),"Четыре лапы")
				and not g.city.Karg11.replaces_label(Vector2(-1786,756),"Четыре лапы"),
				"only the duplicate floating shop label is suppressed"):return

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
			var parked_at:Vector2=g.p
			var loaded_cell=g.city.loaded.values()[0].node
			var previous_start:int=g.started
			g.show_map()
			g.ui.atlas.choose(6)
			await process_frame
			if not require(not g.active and g.map_paused and g.ui.resume_button.is_visible_in_tree(),"map pauses current trip"):return
			g.ui.resume_button.pressed.emit()
			if not require(g.active and g.driving and g.p==parked_at and g.started==previous_start
				and is_instance_valid(loaded_cell) and not loaded_cell.is_queued_for_deletion(),
				"resume keeps vehicle, location and loaded cells even after a map selection"):return
			g.reset_car()
			var car_at:Vector2=g.car_pos
			g.interact()
			if not require(not g.driving and g.p.distance_to(car_at)<=4.,"exit beside the parked car"):return
			g.interact()
			if not require(g.driving and g.p==car_at,"board same car in place"):return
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
				if q==0 and not require(not g.lawn.visible,"no grass on economy"):return
			var far_cells=0
			for entry in g.city.loaded.values():
				if entry.far: far_cells+=1
			if not require(far_cells>0,"distant lightweight layer prepared"):return
		g.show_map()
	var terrace=preload("res://world/north_terrace.gd")
	g.enter(Vector2(-908.5,513.))
	for frame in 300:
		await process_frame
		if g.ready_ms>=0: break
	if not require(g.ready_ms>=0 and g.p.distance_to(Vector2(-908.5,513.))<.25,"Northern Boulevard terrace access"):return
	if not require(g.city.prop_hit(terrace.q(-10.2,-4.9)) and not g.city.obstacle(terrace.CENTER),
		"terrace retaining planters and open paved centre"):return
	var plaza=preload("res://world/greenpark_plaza.gd")
	g.enter(plaza.CAMERA)
	for frame in 300:
		await process_frame
		if g.ready_ms>=0: break
	if not require(g.ready_ms>=0 and g.p.distance_to(plaza.CAMERA)<.35,"Green Park fountain public access"):return
	var nozzles=plaza.nozzle_sites()
	if not require(nozzles.size()==140 and not g.city.prop_hit(plaza.CENTER),"140 flush outlets, centre traversable"):return
	if not require(g.city.prop_hit(plaza.q(-16.62,7.5)),"fountain benches are solid"):return
	var court=preload("res://world/greenpark_court.gd")
	g.enter(court.CAMERA)
	for frame in 300:
		await process_frame
		if g.ready_ms>=0: break
	if not require(g.ready_ms>=0 and g.p.distance_to(court.CAMERA)<.35,"Green Park court public access"):return
	for spot in [court.q(-16.7,2.18),court.q(-15.42,-3.31),court.q(-7.53,-.75),court.q(10.8,0.)]:
		if not require(g.city.prop_hit(spot),"Green Park climbing, workout and table fixtures are solid"):return
	for spot in [court.CAMERA,court.q(8.4,3.2),court.q(7.2,5.68),court.q(8.1,-2.2),court.q(5.9,-7.2)]:
		if not require(not g.city.prop_hit(spot),"Green Park paths and exercise access stay clear"):return
	print("EW TEST OK")
	quit()
