extends Node3D
const Ped=preload("res://world/pedestrian.gd")
const VehiclePack=preload("res://art/vehicle_pack.gd")
const DividedRoad=preload("res://world/khachaturyana_road.gd")
const Models=preload("res://art/models.gd")
var game
var agents=[]
# The innermost traffic query reads 25 × 50 (or up to 60 × 260)
# positions per tick. Keep contiguous XZs in exactly the same update order.
var _centres:=PackedVector2Array()
var cars=[]
var bus_mesh
var trunk_routes=[]
var stops=[]
var people=[]
var auto_count=10
var ped_count=0
var routes=[[],[]]
var graph=[{},{}]
var last=Vector2.INF
var rng=RandomNumberGenerator.new()
var phase=0.
var last_signal=-1
var last_secondary=-1
var signal_bins:Dictionary={}
var frame=0
var last_cells=-1

func setup(g):
	game=g
	bus_mesh=Models.bus(g.city.mat)
	rng.seed=1252558
	for c in ["e3e0db","46566c","9c3c32","dab33c","34393b","a6b8c6"]:
		cars.append(VehiclePack.traffic(Color(c),cars.size()%4))
	for c in ["677577","406d80","954543","c69950","774d60","526d8c","405064","664982"]:
		people.append(Models.human(g.city.mat,Color(c),true,people.size()))

func clear():
	for a in agents: a.node.queue_free()
	agents.clear()
	last=Vector2.INF

func key(p):
	return Vector2i((p*10).round())

func direction_for(a:Vector2,b:Vector2,w:float)->int:
	return DividedRoad.direction_for(a,b,w)

func lane_shift(width:float,dirflag:bool,lane:int)->float:
	return DividedRoad.LANE*(1-clampi(lane,0,2)) if dirflag else maxf(0.,width*.25-.20)

func route_key(point:Vector2,kind:int)->Vector2i:
	return key(point) if kind==0 else Vector2i((point/1.6).round())

# Topology does not change while the source cell is resident. Cache by
# original row, keeping both the endpoint filter and the insertion order of
# the graph. Agents may hold an old edge across an LOD swap.
func segment(list:Array,a:Vector2,b:Vector2,w:float,kind:int,directed:bool):
	var length_squared:=a.distance_squared_to(b)
	list.append([kind,route_key(a,kind),[a,b,w,directed],length_squared])

func expand(entry,a:Vector2,b:Vector2,w:float)->Array:
	var list:=[]
	if w<3.:
		segment(list,a,b,w,1,false)
		segment(list,b,a,w,1,false)
		return list
	var flag=direction_for(a,b,w)
	if not flag: flag=entry.directed.get(Vector4(a.x,a.y,b.x,b.y),0)
	if flag>=0: segment(list,a,b,w,0,flag!=0)
	if flag<=0: segment(list,b,a,w,0,flag!=0)
	if w<6.: return list
	# On divided roads only the outer edge is a pavement.
	var dir:=a.direction_to(b)
	var n:=Vector2(-dir.y,dir.x)
	var edge=(DividedRoad.WIDTH if flag!=0 else w)*.5+.87
	for side in ([flag] if flag!=0 else [-1,1]):
		var off=n*(side*edge)
		segment(list,a+off,b+off,w,1,false)
		segment(list,b+off,a+off,w,1,false)
	return list

func register(record:Array,player:Vector2):
	var kind:int=record[0]
	var k:Vector2i=record[1]
	var r:Array=record[2]
	var len2:float=record[3]
	var a:Vector2=r[0]
	var b:Vector2=r[1]
	var lane_graph:Dictionary=graph[kind]
	var list=lane_graph.get(k)
	if list==null:
		list=[]
		lane_graph[k]=list
	else:
		# Road geometry can straddle two cells.
		for edge in list:
			if edge[0].distance_squared_to(a)<.03 and edge[1].distance_squared_to(b)<.03: return
	if len2<.4: return
	list.append(r)
	if kind==0 and r[2]>=8. and len2>17.*17. and a.distance_squared_to(player)<175.*175.: trunk_routes.append(r)
	if len2>8.*8. and Geometry2D.get_closest_point_to_segment(player,a,b).distance_squared_to(player)<220.*220.:
		routes[kind].append(r)

func collect(p):
	last=p
	last_cells=game.city.loaded.size()
	routes=[[],[]]
	graph=[{},{}]
	trunk_routes.clear()
	stops.clear()
	signal_bins.clear()
	for id in game.city.loaded:
		var entry=game.city.loaded[id]
		for junction in entry.get("signals",[]):
			if junction[0].distance_squared_to(p)<340.*340.: register_light(junction)
		for stop in entry.stops:
			if stop.distance_squared_to(p)<320*320: stops.append(stop)
		# city.py stores <=65 m segments at their midpoints. Skip only cells
		# too far for ANY endpoint to reach 360 m (including rounding).
		var outside:Vector2=(p-(Vector2(id)*256.+Vector2(128,128))).abs()-Vector2(128,128)
		if outside.x>394. or outside.y>394.: continue
		if not entry.has("edges"):
			entry.edges=[]
			entry.edges.resize(entry.roads.size())
		var cache:Array=entry.edges
		var source:Array=entry.roads
		for i in source.size():
			var row:Array=source[i]
			var a:=Vector2(row[0],row[1])
			var b:=Vector2(row[2],row[3])
			if a.distance_squared_to(p)>360.*360. and b.distance_squared_to(p)>360.*360.: continue
			if cache[i]==null: cache[i]=expand(entry,a,b,row[4])
			for record in cache[i]: register(record,p)

func outgoing(point:Vector2,kind:int)->Array:
	var k=route_key(point,kind)
	if kind==0:
		var result=graph[0].get(k,[]).duplicate()
		for x in range(-2,3):
			for z in range(-2,3):
				if x==0 and z==0: continue
				for edge in graph[0].get(k+Vector2i(x,z),[]):
					if point.distance_squared_to(edge[0])<.24*.24: result.append(edge)
		return result
	var next=[]
	for x in range(-1,2):
		for z in range(-1,2):
			for edge in graph[1].get(k+Vector2i(x,z),[]):
				if point.distance_squared_to(edge[0])<2.1*2.1 and not game.city.obstacle(point.lerp(edge[0],.5)):
					next.append(edge)
	return next

func lane_point(route:Array,t:float,lane:int,kind:int)->Vector2:
	var dir:Vector2=route[0].direction_to(route[1])
	var shift=0. if kind!=0 else lane_shift(route[2],route[3],lane)
	return route[0].lerp(route[1],t)+Vector2(-dir.y,dir.x)*shift

func create(p,kind):
	if routes[kind].is_empty(): return
	var use_bus=false
	if not kind and auto_count>=10 and not trunk_routes.is_empty():
		var n=0
		for other in agents:
			if other.bus: n+=1
		use_bus=n<ceili(auto_count/18.)
	var pool=trunk_routes if use_bus else routes[kind]
	for j in 8:
		var route=pool[rng.randi()%pool.size()]
		var t=rng.randf_range(.18,.82)
		var lane=0 if use_bus or not route[3] else rng.randi_range(0,2)
		var pos=lane_point(route,t,lane,kind)
		if pos.distance_to(p)<14 or blocked(pos,null,8 if use_bus else (4 if kind==0 else 1.15)):
			continue
		if game.plane.active and game.plane.reserves(game,pos,kind,use_bus): continue
		if game.city.obstacle(pos): continue
		var node=MeshInstance3D.new()
		var models=cars if kind==0 else people
		node.mesh=bus_mesh if use_bus else models[rng.randi()%models.size()]
		if use_bus: node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
		add_child(node)
		if kind==1:
			var stature=rng.randf_range(.91,1.083)
			node.scale=Vector3(stature*rng.randf_range(.91,1.08),stature,stature)
		var a={"bus":use_bus,"dwell":0.,"last_stop":Vector2.INF,"node":node,"route":route,"kind":kind,"lane":lane,"t":t,"speed":rng.randf_range(5.,10.) if not kind else rng.randf_range(.9,1.6),"pos":pos}
		if kind:
			a.gait=rng.randf()*TAU
			Ped.init(a)
		agents.append(a)
		place(a)
		break

func blocked(p:Vector2,who,r:float)->bool:
	var r2:=r*r
	for a in agents:
		# Each actor has its own dictionary. Avoid recursive comparisons of the
		# route, contact state and transform data in this inner loop.
		if is_same(a,who): continue
		var pos:Vector2=a.pos
		if a.bus:
			var axis:Vector2=a.route[0].direction_to(a.route[1])*3.14
			if p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p,pos-axis,pos+axis))<r2: return true
		elif pos.distance_squared_to(p)<r2: return true
	return false

func _lane_blocked(probe:Vector2,own:int)->bool:
	const GAP2=2.45*2.45
	const BUS_LIMIT2=(3.14+2.45)*(3.14+2.45)
	for j in _centres.size():
		if j==own: continue
		var centre:=_centres[j]
		var d2:=probe.distance_squared_to(centre)
		if d2<GAP2: return true
		if d2>=BUS_LIMIT2 or not agents[j].bus: continue
		var route:Array=agents[j].route
		var axis:Vector2=route[0].direction_to(route[1])*3.14
		if probe.distance_squared_to(Geometry2D.get_closest_point_to_segment(probe,centre-axis,centre+axis))<GAP2:
			return true
	return false

func place(a):
	var route=a.route
	var dir=route[0].direction_to(route[1])
	var old:Vector2=a.pos
	a.pos=lane_point(route,a.t,a.lane,a.kind)
	if "join" in a:
		var s=smoothstep(0., minf(.6,7./maxf(1.,route[0].distance_to(route[1]))),a.t)
		a.pos=a.join.lerp(a.pos,s)
		if s>=1.: a.erase("join")
	var width:float=DividedRoad.WIDTH if route[3] else route[2]
	a.node.position=game.region.point(a.pos,.05+width*.009)
	var facing=atan2(-dir.x,-dir.y)
	if a.kind:
		var distance=a.pos.distance_to(old)
		a.gait=fposmod(a.gait+distance*TAU/(1.39*a.node.scale.y),TAU)
		Models.Person.drive(a.node,a.gait,1. if distance>.00001 else 0.)
		a.node.rotation.y=lerp_angle(a.node.rotation.y,facing,.29) if distance>0. else facing
	else:
		var pitch:=0.
		var roll:=0.
		if a.pos.distance_squared_to(game.p)<130.*130.:
			var side=Vector2(-dir.y,dir.x)
			var half_axle:=3. if a.bus else 1.4
			var dz:float=game.region.altitude(a.pos+dir*half_axle)-game.region.altitude(a.pos-dir*half_axle)
			var dx:float=game.region.altitude(a.pos+side)-game.region.altitude(a.pos-side)
			pitch=atan2(dz,half_axle*2.)
			roll=atan2(dx,2.)
		a.node.rotation=Vector3(pitch,facing,roll)

func at_stop(a,dir,dt):
	if a.dwell>0.:
		a.dwell-=dt
		return true
	for stop in stops:
		var to=stop-a.pos
		if to.length_squared()>72 or stop==a.last_stop: continue
		if dir.cross(to)>0. and absf(dir.dot(to)-2.)<1.10:
			a.last_stop=stop
			a.dwell=3.8
			return true
	return false

func register_light(junction:Array):
	var center:Vector2=junction[0]
	var lower:=Vector2i(((center-Vector2.ONE*14.)/24.).floor())
	var upper:=Vector2i(((center+Vector2.ONE*14.)/24.).floor())
	for x in range(lower.x,upper.x+1):
		for z in range(lower.y,upper.y+1):
			signal_bins.get_or_add(Vector2i(x,z),[]).append(junction)

static func phase_color(t:float,group:int)->int:
	if group: return 0 if t<13. or t>=22. else (2 if t<20. else 1)
	return 2 if t<11. else (1 if t<13. or t>=22. else 0)

func stop_at_red(nose:Vector2,dir:Vector2,travel:float)->bool:
	var bin:=Vector2i((nose/24.).floor())
	if not signal_bins.has(bin): return false
	for junction in signal_bins[bin]:
		if phase_color(phase,junction[3])==2: continue
		var away:Vector2=junction[0]-nose
		var ahead:=dir.dot(away)
		# Cars already crossing the line must be able to clear the junction.
		if ahead<5.98 or ahead>7.59+minf(3.,travel): continue
		if absf(dir.dot(junction[1]))>.865 and absf(dir.cross(away))<junction[2]: return true
	return false

func tick(p,dt):
	frame+=1
	phase=fmod(phase+dt,23.)
	var signal_id=phase_color(phase,0)
	var secondary=phase_color(phase,1)
	if secondary!=last_secondary:
		game.city.light_parameter("secondary_phase",secondary)
		last_secondary=secondary
	if signal_id!=last_signal:
		game.city.light_parameter("signal_phase",signal_id)
		last_signal=signal_id
	if last.distance_to(p)>70 or (last_cells!=game.city.loaded.size() and frame%8==0): collect(p)
	var count=[0,0]
	var limits=[auto_count,ped_count]
	_centres.resize(agents.size())
	for i in agents.size(): _centres[i]=agents[i].pos
	for i in range(agents.size()-1,-1,-1):
		var a=agents[i]
		if p.distance_squared_to(a.pos)>275.*275. or count[a.kind]>=limits[a.kind]:
			a.node.queue_free()
			agents.remove_at(i)
			_centres.remove_at(i)
			continue
		count[a.kind]+=1
		if game.drivetrain.recover_agent(game,a,dt):
			_centres[i]=a.pos
			continue
		_centres[i]=a.pos
		var r=a.route
		var dir=r[0].direction_to(r[1])
		if a.bus and at_stop(a,dir,dt): continue
		var nose=a.pos+dir*3.14 if a.bus else a.pos
		if game.plane.active and game.plane.reserves(game,a.pos+dir*(.4 if a.kind else 1.),a.kind,a.bus): continue
		if not a.kind and stop_at_red(nose,dir,dt*a.speed): continue
		if not a.kind and signal_id!=2 and r[2]==9:
			var delta=game.city.District.ROAD-nose
			if dir.x>0.: delta+=Vector2(3.96,14.06)
			if absf(dir.cross(delta))<5.25 and dir.dot(delta)>6.5 and dir.dot(delta)<8.1: continue
		if not a.kind:
			var probe:Vector2=nose+dir*3.
			if _lane_blocked(probe,i) or (game.lift<2. and p.distance_squared_to(probe)<2.5*2.5): continue
			if game.car.visible and game.car_pos.distance_squared_to(probe)<36. and game.drivetrain.occupies(game,probe,1.12): continue
			a.t+=dt*a.speed/maxf(.1,r[0].distance_to(r[1]))
		var arrived:bool=Ped.walk(game,a,dt) if a.kind else a.t>=1.
		if arrived:
			var next=outgoing(r[1],a.kind)
			var chosen=null
			var best=-10.
			for alt in next:
				var aligned=dir.dot(alt[0].direction_to(alt[1]))
				# Never issue a same-road U-turn for vehicles including buses.
				if not a.kind and aligned<-.74: continue
				if a.bus and (alt[2]<8 or aligned<.48): continue
				var score=aligned*(.8 if a.bus else .52)+rng.randf_range(0.,.72)
				if r[3] and alt[3]: score+=.7
				if a.kind and aligned<-.80: score-=.7
				if score>best:
					best=score
					chosen=alt
			if chosen==null:
				if a.kind:
					Ped.reverse(a)
					_centres[i]=a.pos
					continue
				a.node.queue_free()
				agents.remove_at(i)
				_centres.remove_at(i)
				continue
			if not a.kind: a.join=a.pos
			elif dir.dot(chosen[0].direction_to(chosen[1]))<-.68: a.wait=.19
			a.route=chosen
			a.t=0.
		if not a.kind: place(a)
		_centres[i]=a.pos
	for kind in 2:
		if count[kind]<limits[kind]: create(p,kind)
