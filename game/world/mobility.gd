extends Node3D
const Models=preload("res://art/models.gd")
var game
var agents=[]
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
var frame=0
var last_cells=-1

func setup(g):
	game=g
	bus_mesh=Models.bus(g.city.mat)
	rng.seed=1252558
	for c in ["e3e0db","46566c","9c3c32","dab33c","34393b","a6b8c6"]:
		cars.append(Models.car(g.city.mat,Color(c),cars.size()%3==0))
		people.append(Models.human(g.city.mat,Color(c),true))

func clear():
	for a in agents: a.node.queue_free()
	agents.clear()
	last=Vector2.INF

func key(p):
	return Vector2i((p*10).round())

func collect(p):
	last=p
	last_cells=game.city.loaded.size()
	routes=[[],[]]
	graph=[{},{}]
	trunk_routes.clear()
	stops.clear()
	for entry in game.city.loaded.values():
		for stop in entry.stops:
			if stop.distance_squared_to(p)<320*320: stops.append(stop)
		for row in entry.roads:
			var a=Vector2(row[0],row[1])
			var b=Vector2(row[2],row[3])
			if a.distance_to(p)>355: continue
			var kind=int(row[4]<3)
			for i in 2:
				var x=a if i==0 else b
				var y=b if i==0 else a
				var k=key(x)
				if not graph[kind].has(k): graph[kind][k]=[]
				var r=[x,y,row[4]]
				graph[kind][k].append(r)
				if row[4]>=8 and a.distance_to(b)>17 and x.distance_to(p)<175: trunk_routes.append(r)
				if a.distance_to(b)>8 and x.distance_to(p)<220: routes[kind].append(r)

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
		var pos=route[0].lerp(route[1],t)
		if pos.distance_to(p)<14 or blocked(pos,null,8 if use_bus else 5): continue
		var node=MeshInstance3D.new()
		node.mesh=bus_mesh if use_bus else (cars if kind==0 else people)[rng.randi()%cars.size()]
		add_child(node)
		var a={"bus":use_bus,"dwell":0.,"last_stop":Vector2.INF,"node":node,"route":route,"kind":kind,"t":t,"speed":rng.randf_range(5.,10.) if not kind else rng.randf_range(.9,1.6),"pos":pos}
		agents.append(a)
		place(a)
		break

func blocked(p,who,r):
	for a in agents:
		if a==who: continue
		if a.bus:
			var axis=a.route[0].direction_to(a.route[1])*3.14
			if p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p,a.pos-axis,a.pos+axis))<r*r: return true
		elif a.pos.distance_squared_to(p)<r*r: return true
	return false

func place(a):
	var route=a.route
	var dir=route[0].direction_to(route[1])
	var shift=0. if a.kind else maxf(0.,route[2]*.25-.26)
	a.pos=route[0].lerp(route[1],a.t)+Vector2(-dir.y,dir.x)*shift
	a.node.position=game.region.point(a.pos,.16 if not a.kind else .07+.035*absf(sin(a.t*route[0].distance_to(route[1])*5)))
	a.node.rotation.y=atan2(-dir.x,-dir.y)

func at_stop(a,dir,dt):
	if a.dwell>0.:
		a.dwell-=dt
		return true
	for stop in stops:
		var to=stop-a.pos
		if to.length_squared()>72 or stop==a.last_stop: continue
		if dir.cross(to)>0. and absf(dir.dot(to)-2.)<.64:
			a.last_stop=stop
			a.dwell=3.8
			return true
	return false

func tick(p,dt):
	frame+=1
	phase=fmod(phase+dt,23.)
	var signal_id=2 if phase<11 else (1 if phase<13 or phase>=22 else 0)
	game.city.mat.set_shader_parameter("signal_phase",signal_id)
	if last.distance_to(p)>70 or (last_cells!=game.city.loaded.size() and frame%8==0): collect(p)
	var count=[0,0]
	for i in range(agents.size()-1,-1,-1):
		var a=agents[i]
		if p.distance_to(a.pos)>275 or count[a.kind]>=[auto_count,ped_count][a.kind]:
			a.node.queue_free()
			agents.remove_at(i)
			continue
		count[a.kind]+=1
		var r=a.route
		var dir=r[0].direction_to(r[1])
		if a.bus and at_stop(a,dir,dt): continue
		var nose=a.pos+dir*3.14 if a.bus else a.pos
		if not a.kind and signal_id!=2 and r[2]==9:
			var delta=game.city.District.ROAD-nose
			if dir.x>0.: delta+=Vector2(3.96,14.06)
			if absf(dir.cross(delta))<4.7 and dir.dot(delta)>6.5 and dir.dot(delta)<8.1: continue
		if not a.kind and (blocked(nose+dir*3.,a,2.45) or p.distance_to(nose+dir*3.)<2.5): continue
		a.t+=dt*a.speed/maxf(.1,r[0].distance_to(r[1]))
		if a.t>=1.:
			var next=graph[a.kind].get(key(r[1]),[])
			if a.bus:
				var straight=null
				var alignment=.48
				for outgoing in next:
					var dot=dir.dot(outgoing[0].direction_to(outgoing[1]))
					if outgoing[2]>=8 and dot>alignment:
						alignment=dot
						straight=outgoing
				if straight==null:
					a.node.queue_free()
					agents.remove_at(i)
					continue
				a.route=straight
				a.t=0.
			elif not next.size():
				a.t=0
				a.route=[r[1],r[0],r[2]]
			else:
				var chosen=next[rng.randi()%next.size()]
				for alt in next:
					if chosen[1]==r[0]: chosen=alt
				a.route=chosen
				a.t=0
		place(a)
	for kind in 2:
		if count[kind]<[auto_count,ped_count][kind]: create(p,kind)
