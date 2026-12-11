extends Node3D
const Models=preload("res://art/models.gd")
var game
var agents=[]
var cars=[]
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
	for entry in game.city.loaded.values():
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
				if a.distance_to(b)>8 and x.distance_to(p)<220: routes[kind].append(r)

func create(p,kind):
	if routes[kind].is_empty(): return
	for j in 8:
		var route=routes[kind][rng.randi()%routes[kind].size()]
		var t=rng.randf_range(.18,.82)
		var pos=route[0].lerp(route[1],t)
		if pos.distance_to(p)<14 or blocked(pos,null,5): continue
		var node=MeshInstance3D.new()
		node.mesh=(cars if kind==0 else people)[rng.randi()%cars.size()]
		add_child(node)
		var a={"node":node,"route":route,"kind":kind,"t":t,"speed":rng.randf_range(5.,10.) if not kind else rng.randf_range(.9,1.6),"pos":pos}
		agents.append(a)
		place(a)
		break

func blocked(p,who,r):
	for a in agents:
		if a!=who and a.pos.distance_squared_to(p)<r*r: return true
	return false

func place(a):
	var route=a.route
	var dir=route[0].direction_to(route[1])
	var shift=0. if a.kind else maxf(0.,route[2]*.25-.26)
	a.pos=route[0].lerp(route[1],a.t)+Vector2(-dir.y,dir.x)*shift
	a.node.position=game.region.point(a.pos,.16 if not a.kind else .07+.035*absf(sin(a.t*route[0].distance_to(route[1])*5)))
	a.node.rotation.y=atan2(-dir.x,-dir.y)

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
		if not a.kind and signal_id!=2 and r[2]==9:
			var delta=game.city.District.ROAD-a.pos
			if dir.x>0.: delta+=Vector2(3.96,14.06)
			if absf(dir.cross(delta))<4.7 and dir.dot(delta)>6.5 and dir.dot(delta)<8.1: continue
		if not a.kind and (blocked(a.pos+dir*3.,a,2.45) or p.distance_to(a.pos+dir*3.)<2.5): continue
		a.t+=dt*a.speed/maxf(.1,r[0].distance_to(r[1]))
		if a.t>=1.:
			var next=graph[a.kind].get(key(r[1]),[])
			if not next.size():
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
