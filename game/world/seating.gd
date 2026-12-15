extends RefCounted
## Outdoor rows are transformed from the instanced furniture mesh. Indoor
## rows remain in hall coordinates, indexed by floor, including cinema seats.
const Deck=preload("res://world/walk_surface.gd")
const REACH=1.81
const HIP=.456
var active:=false
var seat:=Vector4.ZERO
var prior:=Vector2.ZERO
var old_view:=false
var mix_pose:=0.
var from:=Vector3.ZERO
var offset:=Vector3.ZERO
var frame_yaw:=0.
var orbit:=0.
var local:=false

func point(s:Vector4)->Vector2:
	return Vector2(s.x,s.z)

func world(g,s:Vector4)->Vector3:
	var p=point(s)
	if g.mall.active:
		p=g.mall.street(p)
		return Vector3(p.x,g.mall.position.y+g.mall.elevation+s.y-HIP,p.y)
	return Vector3(p.x,s.y-HIP,p.y)

func occupied(g,s:Vector4,leaving:=false)->bool:
	var p:=point(s)
	if g.mall.active:
		for npc in g.mall.crowd:
			if npc.level==g.mall.level and npc.pos.distance_squared_to(p)<.31: return true
	else:
		if g.drivetrain.occupies(g,p,.4): return true
		for npc in g.traffic.agents:
			if p.distance_squared_to(npc.pos)<(.32 if npc.kind else 4.84): return true
	if g.online.connected:
		var where:=world(g,s)
		var now:=Time.get_ticks_msec()*.001
		for peer in g.online.peers.values():
			if now-peer.sample_time>2.5: continue
			if peer.packet.get("mode","hidden")=="hidden" or peer.packet.get("space",0)!=g.online.space_id(): continue
			if peer.pos.distance_squared_to(where)<(.45 if leaving else .37): return true
	return false

# When two players sit before either sample arrives, both clients choose
# the same winner. Compare the cushion in world space, never a nearby row.
func reconcile(g,peer):
	if not active or peer.remote_id>=g.online.id: return
	var frame:Dictionary=peer.packet
	if frame.get("mode")!="walk" or frame.model!=2 or frame.space!=g.online.space_id(): return
	if peer.pos.distance_squared_to(world(g,seat))>.0225: return
	if stand(g): g.tell("Место уже занято другим игроком")

# Indoor collision records include the furniture itself. Ignore only the
# cushion's own rectangle, never the table on its inner side or an adjacent
# shop wall. Sample both the approach and the path back out.
func reachable(g,s:Vector4,q:Vector2)->bool:
	var p:=point(s)
	var steps:=maxi(1,ceili(p.distance_to(q)/.15))
	var m=g.mall
	if m.active:
		var toward:float=(q-p).dot(Vector2.UP.rotated(-s.w))
		if (absf(s.y-.4915)<.02 or absf(s.y-.7815)<.02) and toward>.28: return false
		for i in range(1,steps):
			var t:=p.lerp(q,float(i)/steps)
			for box:Rect2 in m.solids[m.level].get(Vector2i((t/4.).floor()),[]):
				if not box.has_point(p) and box.grow(.105).has_point(t): return false
	else:
		for i in range(1,steps):
			var t:=p.lerp(q,float(i)/steps)
			if g.city.obstacle(t,false) or g.drivetrain.occupies(g,t,.08): return false
	return true

func available(g)->bool:
	return not (g.plane.active or g.plane.pilot_fall.active or g.driving or g.flying or g.mall.ride or g.vertical!=0. or g.ready_ms<0)

func closest(g,include_taken:=false)->Vector4:
	if not available(g): return Vector4.INF
	var rows=[]
	var m=g.mall
	var p:Vector2=m.pos if m.active else g.p
	if m.active: rows.append(m.cushions[m.level])
	else:
		var cell:=Vector2i((p/256.).floor())
		for off in g.city.NEIGHBORS:
			var tile=g.city.loaded.get(cell+off)
			if tile and tile.has("seats"): rows.append(tile.seats)
	var best:=INF
	var result:=Vector4.INF
	for row:PackedVector4Array in rows:
		for s in row:
			if absf(p.x-s.x)>REACH or absf(p.y-s.z)>REACH: continue
			var at:=point(s)
			var d:=p.distance_squared_to(at)
			if d>REACH*REACH or d>=best: continue
			var height:float=s.y if m.active else s.y-g.region.altitude(p)-g.lift
			if height<-.11 or height>1.13: continue
			var facing:=Vector2.UP.rotated(-s.w)
			if not m.active and (p-at).dot(facing)<-.59: continue
			if not reachable(g,s,p): continue
			if not include_taken and occupied(g,s): continue
			var rank:=d+.21*(1.-p.direction_to(at).dot(Vector2.UP.rotated(-g.yaw+(m.YAW if m.active else 0.))))
			if rank>=best: continue
			best=rank
			result=s
	return result

func sit(g,s:Vector4)->bool:
	if active or not s.is_finite() or not available(g) or occupied(g,s): return false
	var m=g.mall
	local=m.active
	old_view=g.third
	prior=m.pos if local else g.p
	from=g.region.point(g.p,g.lift)
	if local: from.y=m.position.y+m.elevation+.029
	seat=s
	frame_yaw=seat.w+(m.YAW if local else 0.)
	var w:=world(g,seat)
	g.p=Vector2(w.x,w.z)
	if local:
		m.pos=point(seat)
		m.reserved=m.pos
		m.reserved_level=m.level
	else:
		g.lift=w.y-g.region.altitude(g.p)
	g.heading=frame_yaw
	orbit=frame_yaw-.52
	if not local:
		# Look along the open side of a bench, especially beside a wall
		# or shelter. Score once on entry, then leave manual orbit alone.
		var best:=-1.
		for angle in [2.49,-2.49,1.47,-1.47,-.52,.52]:
			var basis:=Basis(Vector3.UP,frame_yaw+angle)
			var arm:=basis.z*3.41+Vector3.UP*.92
			var free:float=g.road_camera.clearance(g,w+Vector3.UP*1.26,arm,basis.x)
			if free>best:
				best=free
				orbit=frame_yaw+angle
			if free>3.43: break
	g.yaw=orbit
	g.pitch=-.13
	g.third=true
	g.vertical=0.
	g.blend=0.
	g.sprint=0.
	active=true
	mix_pose=0.
	offset=from-w
	g.tell("E  встать   ·   V  сменить вид")
	print("EW SEATED ",g.p," floor ",m.level if local else -1," yaw ",frame_yaw)
	return true

func clear(g,q:Vector2)->bool:
	var m=g.mall
	if m.active:
		if m.blocked(q,m.level): return false
	else:
		if not g.region.contains(q) or g.city.obstacle(q) or g.drivetrain.occupies(g,q,.39): return false
		for axis in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
			if g.city.obstacle(q+axis*.21): return false
		if absf(g.region.altitude(q)-seat.y) >1.46: return false
	return reachable(g,seat,q) and not occupied(g,Vector4(q.x,seat.y,q.y,0.),true)

func stand(g)->bool:
	var origin:=point(seat)
	var q:=prior
	if not clear(g,q) or q.distance_to(origin)<.64:
		q=Vector2.INF
		for length in [.93,1.28,1.67,2.]:
			for rot in [0.,1.05,-1.05,PI,.48,-.48,2.63,-2.63,PI*.5,-PI*.5]:
				var target:Vector2=origin+Vector2.UP.rotated(rot-seat.w)*length
				if not clear(g,target): continue
				q=target
				break
			if q.is_finite(): break
	if not q.is_finite():
		g.tell("Место занято  ·  подождите секунду")
		return false
	var w:=world(g,seat)
	if local:
		g.mall.pos=q
		g.p=g.mall.street(q)
		g.mall.reserved=Vector2.INF
		g.mall.reserved_level=-1
		offset=w-Vector3(g.p.x,g.mall.position.y+g.mall.elevation+.029,g.p.y)
	else:
		g.p=q
		g.lift=0.
		offset=w-g.region.point(q)
	g.vertical=0.
	if g.third and not old_view: g.yaw=frame_yaw
	g.third=old_view
	g.pitch=-.07
	g.blend=0.
	g.last_jump=-1000
	active=false
	g.ui.note.hide()
	print("EW STOOD ",g.p)
	return true

func reset(g):
	active=false
	mix_pose=0.
	offset=Vector3.ZERO
	g.mall.reserved=Vector2.INF
	g.mall.reserved_level=-1
	if g.avatar.material_override: g.avatar.material_override.set_shader_parameter("sitting",0.)

func update(g,dt:float):
	if not active and mix_pose==0.: return
	mix_pose=move_toward(mix_pose,1. if active else 0.,dt*2.83)
	g.avatar.material_override.set_shader_parameter("sitting",smoothstep(0.,1.,mix_pose))
	if active: g.heading=frame_yaw

func feet(g)->Vector3:
	var w:Vector3=world(g,seat) if active else g.region.point(g.p,g.lift)
	if not active and g.mall.active: w.y=g.mall.position.y+g.mall.elevation+.029
	var weight:=1.-mix_pose if active else mix_pose
	return w+offset*smoothstep(0.,1.,weight)
