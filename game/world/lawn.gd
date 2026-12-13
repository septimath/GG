extends MultiMeshInstance3D
# One opaque near-field batch. Only the leading 4 m strip needs planting as
# the camera moves. Cache world cells, never move a clump with the camera.
const TILE=4.
const MARGIN=.39
const BUDGET_US=850
const MASK_RANGE=40.
const OFF=Vector2i(99999,99999)
var material=ShaderMaterial.new()
var offsets:Array[Vector2i]=[]
var patches={}
var masks=[]
var mask_origin=Vector2.INF
var center=OFF
var quality=0
var cursor=0
var poses:Array[Transform3D]=[]
var owners:Array[Vector3i]=[]

func _init():
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The only draw is already limited to the camera neighborhood in follow().
	# A stable scene-instance bound avoids culling against a stale WebGL buffer.
	custom_aabb=AABB(Vector3(-8200,45,-10800),Vector3(16400,325,21600))
	hide()

# Three little fans, not an alpha card. Each blade is just one tapered triangle.
func tuft()->ArrayMesh:
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng=RandomNumberGenerator.new()
	rng.seed=91551
	for root in [Vector3.ZERO,Vector3(.136,0,.068),Vector3(-.09,0,.149)]:
		for i in 6:
			var u=Vector3.RIGHT.rotated(Vector3.UP,i*2.4+rng.randf_range(-.44,.44))
			var base=root+u*rng.randf_range(.004,.059)-Vector3.UP*.021
			var across=Vector3(-u.z,0,u.x)*rng.randf_range(.011,.022)
			var tip=base+Vector3.UP*rng.randf_range(.142,.206)+u*rng.randf_range(.023,.095)
			var tint=Color("547a31").lerp(Color("abb96a"),rng.randf())
			if i==1 and root.z>.1: tint=Color("c6b373")
			for v in [base-across,base+across,tip]:
				st.set_normal(Vector3.UP)
				st.set_color(tint if v==tip else Color("31441f"))
				st.add_vertex(v)
	material.shader=preload("res://art/lawn.gdshader")
	# Keep the instance surface indexed on the Web compatibility renderer.
	st.index()
	st.set_material(material)
	return st.commit()

func set_detail(level:int):
	quality=level
	if not multimesh:
		multimesh=MultiMesh.new()
		multimesh.transform_format=MultiMesh.TRANSFORM_3D
		multimesh.mesh=tuft()
	var r=2+quality
	offsets.clear()
	for i in range(-r,r+1):
		for j in range(-r,r+1):
			var key=Vector2i(i,j)
			if key.length_squared()<=(r+1)*(r+1): offsets.append(key)
	offsets.sort_custom(func(a,b):return a.length_squared()<b.length_squared())
	multimesh.visible_instance_count=-1
	multimesh.instance_count=offsets.size()*(4+quality)*(4+quality)
	patches.clear()
	poses.clear()
	owners.clear()
	center=OFF

# Include road ends across 256 m seams. Each mask is center, half-size, yaw.
# Wider strips on Khachaturyana keep the paved median clear, too.
func collect(city,origin:Vector2):
	mask_origin=origin
	masks.clear()
	var cell=Vector2i((origin/256.).floor())
	for i in range(-1,2):
		for j in range(-1,2):
			var id=cell+Vector2i(i,j)
			if not city.loaded.has(id): continue
			var entry=city.loaded[id]
			for box in entry.get("paving",[]):
				var d:Vector2=(origin-box[0]).rotated(box[2]).abs()-box[1]
				if d.x<MASK_RANGE and d.y<MASK_RANGE: masks.append(box)
			for stop in entry.stops:
				if stop.distance_squared_to(origin)<46.*46.: masks.append([stop,Vector2(3.3,3.3),0.])
			# Compiled segments are <=65 m long and stored at their midpoint.
			var nearest=(origin-Vector2(id)*256.-Vector2(128,128)).abs()-Vector2(128,128)
			if nearest.x>84. or nearest.y>84.: continue
			for line in entry.roads:
				var a=Vector2(line[0],line[1])
				var b=Vector2(line[2],line[3])
				if origin.distance_squared_to(Geometry2D.get_closest_point_to_segment(origin,a,b))>52.*52.: continue
				var width:float=line[4]
				var span=width*.5+(1.65 if width>=6. else 0.)
				if city.DividedRoad.direction_for(a,b,width)!=0: span=8.55
				masks.append([(a+b)*.5,Vector2(a.distance_to(b)*.5+.72,span),-(b-a).angle()])

func blocked(p:Vector2,boxes:Array,walls:Array)->bool:
	for box in boxes:
		var d:Vector2=(p-box[0]).rotated(box[2]).abs()
		if d.x<box[1].x+MARGIN and d.y<box[1].y+MARGIN: return true
	for wall in walls:
		if Geometry2D.is_point_in_polygon(p,wall[0][0]): return true
	return false

func plant(city,key:Vector2i)->Array[int]:
	var group:Array[int]=[]
	var origin=Vector2(key)*TILE
	var mid=origin+Vector2.ONE*(TILE*.5)
	var boxes=[]
	var walls=[]
	for box in masks:
		var d:Vector2=(mid-box[0]).rotated(box[2]).abs()-box[1]
		if d.x< -2.83 and d.y< -2.83: return group
		if d.x<3.25 and d.y<3.25: boxes.append(box)
	# A 4 m patch lies entirely within one existing 32 m wall bin.
	var bin=Vector2i((mid/32.).floor())
	var cell=Vector2i((mid/256.).floor())
	for i in range(-1,2):
		for j in range(-1,2):
			var id=cell+Vector2i(i,j)
			if city.loaded.has(id): walls.append_array(city.loaded[id].wall_bins.get(bin,[]))
	var steps=4+quality
	for x in steps:
		for z in steps:
			var seed_=hash(key*steps+Vector2i(x,z))
			var jitter=Vector2(seed_&255,(seed_>>8)&255)/256.
			var p=origin+(Vector2(x,z)+jitter)*(TILE/steps)
			if blocked(p,boxes,walls) or city.district.clearance(p) or city.OtradnoyeSouth.clearance(p): continue
			var angle=((seed_>>16)&255)*(TAU/256.)
			var h=(.67+((seed_>>24)&255)*.0025)*(1.+.26*sin(.38*p.x+.45*p.y))
			var frame=Basis(Vector3.UP,angle).scaled(Vector3(1,h,1))
			var slot=poses.size()
			owners.append(Vector3i(key.x,key.y,group.size()))
			group.append(slot)
			poses.append(Transform3D(frame,city.region.point(p)))
			multimesh.set_instance_transform(slot,poses[slot])
	return group

# Swap-remove an outgoing patch. Only the vacated slots change; the other
# patches remain resident, even while new grass trickles in over several frames.
func retire(id:Vector2i):
	var group:Array[int]=patches[id]
	for j in group.size():
		var slot=group[j]
		var owner:Vector3i=owners.pop_back()
		var pose:Transform3D=poses.pop_back()
		if slot==poses.size(): continue
		owners[slot]=owner
		poses[slot]=pose
		patches[Vector2i(owner.x,owner.y)][owner.z]=slot
		multimesh.set_instance_transform(slot,pose)
	patches.erase(id)

func follow(city,eye:Vector3,enabled:bool):
	if not enabled or city.quality==0:
		hide()
		return
	if quality!=city.quality: set_detail(city.quality)
	var p=Vector2(eye.x,eye.z)
	var key=Vector2i((p/TILE).floor())
	if key==center and cursor==offsets.size():
		if not visible and not poses.is_empty(): show()
		return
	var start=Time.get_ticks_usec()
	if key!=center:
		center=key
		cursor=0
		if mask_origin.distance_squared_to(p)>10.*10.: collect(city,p)
		for id in patches.keys():
			if not offsets.has(id-center): retire(id)
	while cursor<offsets.size():
		var id=center+offsets[cursor]
		cursor+=1
		if patches.has(id): continue
		patches[id]=plant(city,id)
		if Time.get_ticks_usec()-start>=BUDGET_US: break
	multimesh.visible_instance_count=poses.size()
	visible=not poses.is_empty()
