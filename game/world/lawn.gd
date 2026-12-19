extends MultiMeshInstance3D
# One opaque near-field batch. Only the leading 4 m strip needs planting as
# the camera moves. Cache world cells, never move a clump with the camera.
const Greens=preload("res://world/otradnoye_greens.gd")
const SEVERNY=Greens.ZONES[Greens.SEVERNY_VERGE]
const TILE=4.
const MARGIN=.39
const VERGE=.94 # metres from a paved edge to full-height grass
const BUDGET_US=850
const MASK_RANGE=40.
const OFF=Vector2i(99999,99999)
var material=ShaderMaterial.new()
var offsets:Array[Vector2i]=[]
var active_offsets:Dictionary={}
var patches={}
var masks=[]
var boulevard_ring:=PackedVector2Array(SEVERNY[2])
var boulevard_box:=Rect2(Vector2(SEVERNY[0]),Vector2(SEVERNY[1]-SEVERNY[0]))
var mask_origin=Vector2.INF
var seen_revision:=-1
var seen_cell:=OFF
var local_ids:=PackedInt64Array([0,0,0,0,0,0,0,0,0])
var center=OFF
var quality=0
var season=-1
var cursor=0
var poses:Array[Transform3D]=[]
var owners:Array[Vector3i]=[]

func _init():
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The only draw is already limited to the camera neighborhood in follow().
	# A stable scene-instance bound avoids culling against a stale WebGL buffer.
	custom_aabb=AABB(Vector3(-8200,45,-10800),Vector3(16400,325,21600))
	hide()

# Indexed clumps share one opaque material. The brighter tips and the bend
# on the longest blades keep their shape when seen level with the pavement.
func blade(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,lo:Color,hi:Color):
	st.set_normal(Vector3.UP)
	st.set_color(lo)
	st.add_vertex(a)
	st.add_vertex(b)
	st.set_color(hi)
	st.add_vertex(c)

func tuft()->ArrayMesh:
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng=RandomNumberGenerator.new()
	rng.seed=91551
	for root in [Vector3.ZERO,Vector3(.143,0,.068),Vector3(-.104,0,.141)]:
		for i in (5+quality):
			var u:=Vector3.RIGHT.rotated(Vector3.UP,i*2.4+rng.randf_range(-.44,.44))
			var base:Vector3=root+u*rng.randf_range(.004,.054)-Vector3.UP*.023
			var across:=Vector3(-u.z,0,u.x)*rng.randf_range(.009,.018)
			var tip:=base+Vector3.UP*rng.randf_range(.115,.208)+u*rng.randf_range(.023,.084)
			var tint:=Color("547931").lerp(Color("abae65"),rng.randf())
			var lo:=Color("32431e")
			if i==0 and quality>=2:
				var mid:=base.lerp(tip,.64)-u*.026
				var edge:=across*.62
				var green:=lo.lerp(tint,.56)
				blade(st,base-across,base+across,mid-edge,lo,green)
				blade(st,mid-edge,mid+edge,base+across,green,lo)
				blade(st,mid-edge,mid+edge,tip+u*.027,green,tint)
			else: blade(st,base-across,base+across,tip,lo,tint)
	if quality>=2:
		# A small five-petalled head. The vertex shader folds it below
		# ground except in scattered groups during the flowering season.
		var flower:=Vector3(.039,.174,-.022)
		var cream:=Color(.89,.84,.64,.1)
		var pollen:=Color(.93,.61,.14,.1)
		var stem:=Color(.34,.41,.18,.1)
		blade(st,Vector3(-.005,-.02,0),Vector3(.005,-.02,0),flower,stem,stem)
		for i in 5:
			var u:=Vector3.RIGHT.rotated(Vector3.UP,TAU*i/5.)
			var rim:=flower+u*.027+Vector3.UP*.009
			var side:=u.cross(Vector3.UP)*.011
			blade(st,rim-side,rim+side,flower,cream,pollen)
	material.shader=preload("res://art/lawn.gdshader")
	st.index()
	st.set_material(material)
	return st.commit()

func set_detail(level:int):
	quality=level
	if not multimesh:
		multimesh=MultiMesh.new()
		multimesh.transform_format=MultiMesh.TRANSFORM_3D
	multimesh.mesh=tuft()
	season=-1
	var r=2+quality
	offsets.clear()
	active_offsets.clear()
	for i in range(-r,r+1):
		for j in range(-r,r+1):
			var key=Vector2i(i,j)
			if key.length_squared()<=(r+1)*(r+1):
				offsets.append(key)
				active_offsets[key]=true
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
			if entry.far: continue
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

# Tile masks become valid only when City commits the whole near mesh. A
# 3×3 identity check handles late neighbors and replacements at equal size.
# The steady camera costs only an epoch and a cell comparison.
func mask_tiles_changed(city,cell:Vector2i)->bool:
	if seen_revision==city.mask_revision and seen_cell==cell: return false
	var epoch_changed:bool=seen_revision!=city.mask_revision
	var changed:=false
	for i in 3:
		for j in 3:
			var slot:=3*i+j
			var entry=city.loaded.get(cell+Vector2i(i-1,j-1))
			var identity:int=entry.node.get_instance_id() if entry and not entry.far else 0
			if epoch_changed and local_ids[slot]!=identity: changed=true
			local_ids[slot]=identity
	seen_revision=city.mask_revision
	seen_cell=cell
	return changed

# Negative means hard surface. On the narrow trampled/mown fringe,
# shorten the existing plants rather than adding a mesh over the sidewalk.
# Use the same clearance pass for planting and winter's binary mask.
func verge_growth(p:Vector2,boxes:Array,walls:Array)->float:
	var gap:=VERGE
	for box in boxes:
		var d:Vector2=(p-box[0]).rotated(box[2]).abs()-box[1]
		var edge:=maxf(d.x,d.y)
		if edge<MARGIN: return -1.
		gap=minf(gap,edge)
	for wall in walls:
		var rings=wall[0]
		if not Geometry2D.is_point_in_polygon(p,rings[0]): continue
		var in_void:=false
		for i in range(1,rings.size()):
			if Geometry2D.is_point_in_polygon(p,rings[i]):
				in_void=true
				break
		if not in_void: return -1.
	if gap>=VERGE: return 1.
	return lerpf(.48,1.,smoothstep(MARGIN,VERGE,gap))

func blocked(p:Vector2,boxes:Array,walls:Array)->bool:
	return verge_growth(p,boxes,walls)<0.

# Observed maintained turf on the boulevard, not a survey of individual
# blades. Sample only once per patch; blend the 4 m seam to avoid stripes.
func turf_factor(mid:Vector2)->float:
	if not boulevard_box.grow(4.).has_point(mid): return 1.
	var inside:=Geometry2D.is_point_in_polygon(mid,boulevard_ring)
	var distance_sq:=16.
	for i in boulevard_ring.size():
		var near:=Geometry2D.get_closest_point_to_segment(mid,boulevard_ring[i-1],boulevard_ring[i])
		distance_sq=minf(distance_sq,mid.distance_squared_to(near))
	var signed_dist:=sqrt(distance_sq)*(1. if inside else -1.)
	return lerpf(1.,.60,smoothstep(-4.,4.,signed_dist))

func plant(city,key:Vector2i)->Array[int]:
	var group:Array[int]=[]
	var origin=Vector2(key)*TILE
	var mid=origin+Vector2.ONE*(TILE*.5)
	var cell=Vector2i((mid/256.).floor())
	var owner=city.loaded.get(cell)
	if not owner or owner.far: return group
	var boxes=[]
	var walls=[]
	for box in masks:
		var d:Vector2=(mid-box[0]).rotated(box[2]).abs()-box[1]
		if d.x< -2.83 and d.y< -2.83: return group
		# Half the patch diagonal plus the width of the mown fringe.
		if d.x<2.83+VERGE and d.y<2.83+VERGE: boxes.append(box)
	# A 4 m patch lies entirely within one existing 32 m wall bin.
	var bin=Vector2i((mid/32.).floor())
	for i in range(-1,2):
		for j in range(-1,2):
			var id=cell+Vector2i(i,j)
			var entry=city.loaded.get(id)
			if not entry or entry.far: continue
			var bin_walls=entry.wall_bins.get(bin)
			if bin_walls: walls.append_array(bin_walls)
	var turf:=turf_factor(mid)
	var steps=4+quality
	for x in steps:
		for z in steps:
			var seed_=hash(key*steps+Vector2i(x,z))
			var jitter=Vector2(seed_&255,(seed_>>8)&255)/256.
			var p=origin+(Vector2(x,z)+jitter)*(TILE/steps)
			var growth:=verge_growth(p,boxes,walls)
			if growth<0. or city.district.clearance(p) or city.OtradnoyeSouth.clearance(p) or city.Schools.clearance(p): continue
			var angle=((seed_>>16)&255)*(TAU/256.)
			var h=(.67+((seed_>>24)&255)*.0025)*(1.+.26*sin(.38*p.x+.45*p.y))
			var frame=Basis(Vector3.UP,angle).scaled(Vector3(1,h*growth*turf,1))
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
		if visible: hide()
		return
	if quality!=city.quality: set_detail(city.quality)
	var current=city.leaves.get_shader_parameter(&"season")
	if current==null: current=1
	if current!=season:
		season=current
		material.set_shader_parameter(&"season",float(season))
	var p=Vector2(eye.x,eye.z)
	var key=Vector2i((p/TILE).floor())
	# Most frames need no tile lookup (including standing still and walking
	# inside one 4 m patch). Check identities only when the stream or eye moves.
	if (key!=center or seen_revision!=city.mask_revision) and mask_tiles_changed(city,Vector2i((p/256.).floor())):
		# Discard stale transforms atomically, then refill nearest-first
		# under the same per-frame budget. No resize or GPU readback.
		multimesh.visible_instance_count=0
		poses.clear()
		owners.clear()
		patches.clear()
		cursor=0
		collect(city,p)
	if key==center and cursor==offsets.size():
		if not visible and not poses.is_empty(): show()
		return
	var start=Time.get_ticks_usec()
	if key!=center:
		center=key
		cursor=0
		if mask_origin.distance_squared_to(p)>10.*10.: collect(city,p)
		for id in patches.keys():
			# Preserve distance-sorted planting, with constant-time retirement
			# membership even on diagonal steps or jumps across the map.
			if not active_offsets.has(id-center): retire(id)
	while cursor<offsets.size():
		var id=center+offsets[cursor]
		cursor+=1
		if patches.has(id): continue
		patches[id]=plant(city,id)
		if Time.get_ticks_usec()-start>=BUDGET_US: break
	multimesh.visible_instance_count=poses.size()
	visible=not poses.is_empty()
