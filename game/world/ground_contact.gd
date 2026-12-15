extends MultiMeshInstance3D
## One draw for all contact shadows near the eye. This visual pass does not
## participate in collisions and leaves the normal shadow cascades enabled.
const LIMIT=264
var used:=0
var last_cell:=Vector2i.MAX
var nearby=[]
var last_count:=-1

func _init():
	var quad:=QuadMesh.new()
	quad.orientation=PlaneMesh.FACE_Y
	quad.size=Vector2.ONE
	var paint:=ShaderMaterial.new()
	paint.shader=preload("res://art/ground_contact.gdshader")
	quad.material=paint
	multimesh=MultiMesh.new()
	multimesh.transform_format=MultiMesh.TRANSFORM_3D
	multimesh.mesh=quad
	multimesh.instance_count=LIMIT
	multimesh.visible_instance_count=0
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb=AABB(Vector3(-8300.,0.,-10800.),Vector3(16600.,480.,21600.))
	hide()

# Query the same local road segments as the renderer. Cache a 16 m bin
# only for the player. NPCs already know their support from their route.
func ground(g,p:Vector2)->float:
	var bin:=Vector2i((p/16.).floor())
	if bin!=last_cell or last_count!=g.city.loaded.size():
		nearby.clear()
		last_count=g.city.loaded.size()
		last_cell=bin
		var cell=Vector2i((p/256.).floor())
		var center:=Vector2(bin)*16.+Vector2(8.,8.)
		for offset in g.city.NEIGHBORS:
			var entry=g.city.loaded.get(cell+offset)
			if not entry: continue
			for line in entry.roads:
				var a:=Vector2(line[0],line[1])
				if center.distance_squared_to(a)>88.*88.: continue
				var b:=Vector2(line[2],line[3])
				if center.distance_squared_to(Geometry2D.get_closest_point_to_segment(center,a,b))>22.*22.: continue
				var width:float=line[4]
				if g.city.DividedRoad.direction_for(a,b,width)!=0: width=g.city.DividedRoad.WIDTH
				var span:=width*.5+(1.65 if width>=6. else 0.)
				nearby.append([a,b,span*span,.05+width*.009])
	var h:=0.
	for edge in nearby:
		if Geometry2D.get_closest_point_to_segment(p,edge[0],edge[1]).distance_squared_to(p)<edge[2]:
			h=maxf(h,edge[3])
	return h

func stamp(point:Vector3,yaw:float,w:float,l:float,region):
	if used>=LIMIT: return
	var side:=Vector2(cos(yaw),-sin(yaw))
	var back:=Vector2(-side.y,side.x)
	var center:=Vector2(point.x,point.z)
	var a:float=region.altitude(center+side*w*.5)-region.altitude(center-side*w*.5)
	var b:float=region.altitude(center+back*l*.5)-region.altitude(center-back*l*.5)
	var frame:=Basis(Vector3(side.x*w,a,side.y*w),Vector3.UP,Vector3(back.x*l,b,back.y*l))
	multimesh.set_instance_transform(used,Transform3D(frame,point+Vector3.UP*.022))
	used+=1

func update(g):
	used=0
	if not g.active or g.mall.active or g.ready_ms<0 or g.lift>90.:
		hide()
		last_cell=Vector2i.MAX
		return
	if g.avatar.visible and not g.plane.active and not g.flying and not g.plane.pilot_fall.active and not g.seating.active:
		if g.lift<.35:
			var level:=ground(g,g.p)
			g.avatar.position.y+=maxf(0.,level-g.lift)
		if g.vertical==0.:
			stamp(g.avatar.position,g.heading,.86,1.04,g.region)
	if g.car.visible and g.car_pos.distance_squared_to(g.p)<105.*105.:
		g.car.position.y=g.region.altitude(g.car_pos)+ground(g,g.car_pos)
		stamp(g.car.position,g.car_yaw,2.72,5.66,g.region)
	for a in g.traffic.agents:
		if a.has("impact") or a.pos.distance_squared_to(g.p)>(82.*82. if a.kind else 115.*115.): continue
		var pos:Vector3=a.node.position
		if a.kind: stamp(pos,a.node.rotation.y,.8,1.02,g.region)
		elif a.bus: stamp(pos,a.node.rotation.y,3.33,12.15,g.region)
		else: stamp(pos,a.node.rotation.y,2.71,5.72,g.region)
	multimesh.visible_instance_count=used
	visible=used>0
