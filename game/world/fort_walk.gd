extends Node3D
## Street coordinates are retained even inside, so M, F3 and both exits
## refer to the same physical places. The street scene stays in memory.
const Life=preload("res://world/fort_life.gd")
const Person=preload("res://art/person.gd")
const Hall=preload("res://world/fort_hall.gd")
const Front=preload("res://world/fort_detail.gd")
const YAW=Front.YAW
const DOORS=[Vector2(Front.PORTAL,0),Vector2(-85.32,-37.42)]
const NORMALS=[Vector2.DOWN,Vector2.LEFT]
const H=6.
const CELL=.8
var active=false
var requested=""
var built=false
var level=0
var pos=Vector2.ZERO
var elevation=0.
var ride=0
var side=1
var progress=0.
var travel=0.
var units=[]
var seats=[] # preferred by diners
var cushions=[PackedVector4Array(),PackedVector4Array()]
var reserved=Vector2.INF
var reserved_level=-1
var counters=[]
var belts=[]
var finish_material
var solids=[{},{}]
var path_solids=[[],[]]
var paths=[]
var crowd=[]
var rng=RandomNumberGenerator.new()
var indoor=Environment.new()
var restored_car=false
var labels_changed=false
var shadows
var last_daylight=-1.

func setup(g):
	hide()
	rotation.y=YAW
	position=g.region.point(g.city.District.FORT,.14)
	indoor.background_mode=Environment.BG_COLOR
	indoor.background_color=Color("cbdeeb")
	indoor.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	indoor.ambient_light_color=Color("fff5ed")
	indoor.ambient_light_energy=.86
	rng.seed=12012

func build():
	if built: return
	var start=Time.get_ticks_msec()
	Hall.new(self).build()
	shadows=MultiMeshInstance3D.new()
	var patch=PlaneMesh.new()
	patch.size=Vector2(1.02,.84)
	var shade=ShaderMaterial.new()
	shade.shader=preload("res://art/fort_glazing.gdshader")
	patch.material=shade
	shadows.multimesh=MultiMesh.new()
	shadows.multimesh.transform_format=MultiMesh.TRANSFORM_3D
	shadows.multimesh.mesh=patch
	shadows.multimesh.instance_count=57
	shadows.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shadows)
	for floor_id in 2:
		var path=AStarGrid2D.new()
		path.region=Rect2i(-105,-148,211,148)
		path.cell_size=Vector2.ONE*CELL
		path.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		path.default_compute_heuristic=AStarGrid2D.HEURISTIC_OCTILE
		path.default_estimate_heuristic=AStarGrid2D.HEURISTIC_OCTILE
		path.update()
		# Enumerate only cells under actual obstacles. Use the same sample
		# points and half-open Rect2 test as blocked(), including edge cells.
		for rect:Rect2 in path_solids[floor_id]:
			var obstruction:=rect.grow(.54)
			var first:=Vector2i((obstruction.position/CELL).floor()).max(path.region.position)
			var last:=Vector2i((obstruction.end/CELL).ceil()).min(path.region.end-Vector2i.ONE)
			for x in range(first.x,last.x+1):
				for z in range(first.y,last.y+1):
					if obstruction.has_point(Vector2(x,z)*CELL): path.set_point_solid(Vector2i(x,z))
		# The grid's current perimeter lies just inside the walkable walls.
		# Preserve inner/outer wall checks if the grid extents are changed.
		for x in range(path.region.position.x,path.region.end.x):
			if absf(x*CELL)>85.-.54: path.fill_solid_region(Rect2i(x,path.region.position.y,1,path.region.size.y))
		for z in range(path.region.position.y,path.region.end.y):
			if z*CELL>-.54 or z*CELL< -119.+.54: path.fill_solid_region(Rect2i(path.region.position.x,z,path.region.size.x,1))
		paths.append(path)
	path_solids=[[],[]]
	built=true
	print("EW FORT BUILT ",units.size()," units, ",Time.get_ticks_msec()-start," ms")

func register(storey,rect):
	path_solids[storey].append(rect)
	var a=Vector2i(((rect.position-Vector2.ONE)/4.).floor())
	var d=Vector2i(((rect.end+Vector2.ONE)/4.).floor())
	for x in range(a.x,d.x+1):
		for z in range(a.y,d.y+1):
			solids[storey].get_or_add(Vector2i(x,z),[]).append(rect)

func blocked(q:Vector2,storey:int,r:=.31)->bool:
	if absf(q.x)>85.-r or q.y>-r or q.y< -119.+r: return true
	for box:Rect2 in solids[storey].get(Vector2i((q/4.).floor()),[]):
		if box.grow(r).has_point(q): return true
	return false

func local(q):
	return (q-Vector2(position.x,position.z)).rotated(YAW)

func street(q):
	return Vector2(position.x,position.z)+q.rotated(-YAW)

func nearby(q,reach):
	var relative=local(q)
	for i in 2:
		var delta=relative-DOORS[i]
		if absf(delta.cross(NORMALS[i]))<4.7 and delta.dot(NORMALS[i])>=-.5 and delta.dot(NORMALS[i])<=reach:
			return i
	return -1

func enter(g,id,route=""):
	build()
	active=true
	restored_car=g.car.visible
	for node in [g.city,g.traffic,g.sky.sun,g.sky.rain,g.sky.flakes,g.car,g.lawn]: node.hide()
	g.cam.environment=indoor
	g.lift=0.
	g.vertical=0.
	g.last_jump=-1000
	g.pitch=.038
	g.yaw=YAW-id*PI*.5
	level=0
	ride=0
	pos=DOORS[id]-NORMALS[id]*2.84
	if route=="#mall":
		pos=Vector2(48,-15.)
		g.yaw=YAW+1.49
		g.pitch=.135
	elif route=="#foodcourt":
		pos=Vector2(50,-22)
		level=1
		g.yaw=YAW-.49
		g.pitch=.09
	elevation=level*H
	g.p=street(pos)
	g.heading=g.yaw
	sync_people(g)
	animate(0.,g)
	show()
	g.tell("FORT  ·  Зелёная стрелка у эскалатора — встать на ленту   ·   E у выхода — на улицу")
	print("EW FORT ENTER ",id," floor ",level+1)

func close(g):
	requested=""
	if not active: return
	active=false
	g.ui.guide.stop()
	hide()
	for node in [g.city,g.traffic,g.sky.sun,g.sky.rain,g.sky.flakes]: node.show()
	g.car.visible=restored_car
	g.cam.environment=null

func leave(g,id):
	close(g)
	g.p=street(DOORS[id]+NORMALS[id]*4.65)
	g.yaw=YAW-id*PI*.5+PI
	g.pitch=.015
	g.lift=0.
	g.vertical=0.
	g.safe_spawn()
	if labels_changed:
		labels_changed=false
		g.refresh()
	g.tell("Улица Декабристов   ·   "+("Метро «Отрадное»" if id else "Парковка FORT"))
	print("EW FORT EXIT ",id)

func interact(g):
	if not active:
		var id=nearby(g.p,9.)
		if id>=0 and not (g.flying or g.driving or g.plane.active) and g.ready_ms>=0: enter(g,id)
		return
	if ride: return
	if not level:
		for i in 2:
			if pos.distance_to(DOORS[i])<7.:
				leave(g,i)
				return
	if not board(2.6): g.tell("На эскалатор — по зелёной стрелке. Выходы на первом этаже.")

func board(reach):
	var lane=1-2*level
	var end=34.-16.*level
	var d=(absf(pos.x)-end)*lane
	if d<.25 or d>reach or absf(pos.y-(-17.+lane*1.02))>.86: return false
	ride=lane
	progress=float(level)
	side=signi(int(pos.x))
	return true

func walk(g,motion,dt,fast):
	var step=motion.rotated(YAW)*dt*(4.48 if fast else 1.82)
	if ride:
		progress=clampf(progress+ride*dt*(.24 if fast else .119),0.,1.)
		pos=Vector2(side*(34.-16.*progress),-17.+ride*1.02)
		elevation=progress*H
		if progress==1. or progress==0.:
			level=roundi(progress)
			pos.x-=side*ride*1.41
			ride=0
			g.tell("FORT   /   "+("02   ·   Фудкорт и кинотеатр" if level else "01   ·   Выходы к метро и парковке"))
	else:
		for part in [Vector2(step.x,0),Vector2(0,step.y)]:
			if part==Vector2.ZERO: continue
			var q=pos+part
			if not level:
				for i in 2:
					var offset=q-DOORS[i]
					if absf(offset.cross(NORMALS[i]))<1.6 and offset.dot(NORMALS[i])>-.86:
						leave(g,i)
						return
			if not blocked(q,level): pos=q
		if step!=Vector2.ZERO and step.x*pos.x*(1-2*level)<0.: board(1.12)
	g.p=street(pos)

func camera_limit(eye,desired):
	var start=to_local(eye)
	var finish=to_local(desired)
	var previous=eye
	for i in range(1,23):
		var p=start.lerp(finish,i/22.)
		if p.y<elevation+.32 or p.y>elevation+4.04: break
		if not ride and blocked(Vector2(p.x,p.z),level,.19) and (reserved_level<0 or p.distance_to(start)>1.26): break
		if ride and (absf(p.z-pos.y)>1.77 or p.y>H-.12 and absf(p.x)>34.): break
		previous=to_global(p)
	return previous

func sync_people(g):
	var count=mini(g.traffic.ped_count,56)
	while crowd.size()>count:
		crowd.pop_back().body.queue_free()
	while crowd.size()<count:
		var i=crowd.size()
		var group=i%2
		var start=[Vector2(42,-14),Vector2(50,-31),Vector2(-39,-17),Vector2(-39,-41),
			Vector2(48,-21),Vector2(53,-27),Vector2(13,-14),Vector2(14,-20),
			Vector2(-51,-37),Vector2(45,-53),Vector2(-12,-20),Vector2(-24,-13),
			Vector2(47,-46),Vector2(-40,-61),Vector2(26,-20),Vector2(54,-15)][i%16]
		if i>=16: start=random_point(group)
		var body=MeshInstance3D.new()
		body.mesh=g.traffic.people[i%g.traffic.people.size()]
		body.scale=Vector3.ONE*rng.randf_range(.91,1.055)
		body.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(body)
		var cell=Vector2i((start/CELL).round())
		if paths[group].is_point_solid(cell): start=random_point(group)
		else: start=Vector2(cell)*CELL
		body.position=Vector3(start.x,group*H+.03,start.y)
		crowd.append({"body":body,"pos":start,"level":group,"path":PackedVector2Array(),"index":0,
			"speed":rng.randf_range(.95,1.52),"pause":0.,"phase":i*1.66})
		Life.assign(self,crowd.back(),i)

func random_point(storey):
	for j in 36:
		var cell=Vector2i(rng.randi_range(-84,85),rng.randi_range(-85,-15))
		if not paths[storey].is_point_solid(cell): return Vector2(cell)*CELL
	return Vector2(0,-20)

func visitors(dt):
	var budget=3
	for person in crowd:
		var body=person.body
		body.visible=person.level==level or ride!=0 or absf(person.pos.y+17.)<7.
		if person.role in ["eat","serve"]: continue
		if person.get("flee",0.)>0.:
			person.flee=maxf(0.,person.flee-dt)
			var away:Vector2=person.away
			for angle in [0.,.72,-.72,1.53,-1.53]:
				var step:=away.rotated(angle)
				var q:Vector2=person.pos+step*dt*(1.83 if person.flee>2.18 else 3.62)
				if not blocked(q,person.level,.54):
					person.away=step
					person.pos=q
					break
			if person.flee<2.18: body.rotation.y=rotate_toward(body.rotation.y,atan2(-away.x,-away.y),dt*6.4)
			person.phase+=dt*8.46
			Person.drive(body,person.phase,1.,smoothstep(0.,.5,person.flee))
			body.position=Vector3(person.pos.x,person.level*H+.03,person.pos.y)
			continue
		if person.pause>0.:
			person.pause-=dt
			Person.drive(body,person.phase,0.)
			continue
		if person.role=="ride" and Life.transit(self,person,dt): continue
		if person.index>=person.path.size():
			if budget<1: continue
			budget-=1
			var dest=random_point(person.level)
			person.path=paths[person.level].get_point_path(Vector2i((person.pos/CELL).round()),Vector2i((dest/CELL).round()))
			person.index=1
			if person.path.size()<2: continue
		var target=person.path[person.index]
		var next=person.pos.move_toward(target,dt*person.speed)
		var dir=next-person.pos
		if dir.length_squared()>.000001:
			body.rotation.y=lerp_angle(body.rotation.y,atan2(-dir.x,-dir.y),minf(1.,dt*8.))
		person.phase=fposmod(person.phase+dir.length()*TAU/(1.42*body.scale.y),TAU)
		Person.drive(body,person.phase,1.)
		person.pos=next
		body.position=Vector3(next.x,person.level*H+.03,next.y)
		if person.pos==target:
			person.index+=1
			if person.index==person.path.size():
				person.pause=rng.randf_range(.6,3.6)
				if person.role=="ride" and person.leg==3:
					person.leg=0
					person.pause=.3

# A Godot 3D instance is three rows of [basis, origin]. Keep the
# identity bases and z positions; only x and y change on the belt.
func update_belts():
	for belt: Array in belts:
		var instances:MultiMesh=belt[0]
		var side_:float=belt[1]
		var phase:float=belt[2]*travel
		var buffer:PackedFloat32Array=belt[4]
		for i in instances.instance_count:
			var along:=fposmod(i*.4+phase,16.)
			buffer[i*12+3]=(34.-along)*side_
			buffer[i*12+7]=along*.375
		instances.buffer=buffer
		belt[4]=buffer

func animate(dt,g):
	var daylight:float=1.-g.sky.night
	if daylight!=last_daylight:
		finish_material.set_shader_parameter("daylight",daylight)
		last_daylight=daylight
	travel=fposmod(travel+dt*1.904,.4)
	update_belts()
	visitors(dt)
	var n=0
	for person in crowd:
		if not person.body.visible or person.role=="ride" and person.leg==0: continue
		shadows.multimesh.set_instance_transform(n,Transform3D(Basis.IDENTITY,person.body.position-Vector3.UP*.009))
		n+=1
	if g.third and not ride:
		shadows.multimesh.set_instance_transform(n,Transform3D(Basis.IDENTITY,Vector3(pos.x,elevation+.02,pos.y)))
		n+=1
	shadows.multimesh.visible_instance_count=n
