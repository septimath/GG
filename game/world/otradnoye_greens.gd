extends RefCounted
const FlightPads=preload("res://world/flight_pads.gd")
## Canopy belts observed from public panorama viewpoints; not individual surveys.
## X/Z meters in the map grid. See docs/otradnoye-greens.md.
const Fixtures=preload("res://world/street_solids.gd")
const Divided=preload("res://world/khachaturyana_road.gd")
const South=preload("res://world/otradnoye_south.gd")
const Models=preload("res://art/models.gd")
# Bounds + density zones: dark roofs of trees around open play/sports clearings,
# narrower residential planting screens, and the 12k2 understory.
const ZONES=[
	[Vector2i(-1448,823),Vector2i(-1131,1143),[
		Vector2(-1433,1055),Vector2(-1299,823),Vector2(-1216,852),Vector2(-1250,935),
		Vector2(-1317,965),Vector2(-1286,1042),Vector2(-1350,1143),Vector2(-1448,1118)]],
	[Vector2i(-1280,844),Vector2i(-1098,1105),[
		Vector2(-1244,850),Vector2(-1098,884),Vector2(-1145,981),Vector2(-1197,1105),
		Vector2(-1280,1080),Vector2(-1221,972),Vector2(-1253,935)]],
	[Vector2i(-1451,1093),Vector2i(-1195,1238),[
		Vector2(-1432,1093),Vector2(-1354,1119),Vector2(-1255,1093),
		Vector2(-1195,1120),Vector2(-1280,1225),Vector2(-1447,1238),Vector2(-1451,1160)]],
	[Vector2i(-1328,604),Vector2i(-1217,817),[
		Vector2(-1226,605),Vector2(-1217,616),Vector2(-1301,787),Vector2(-1321,817),
		Vector2(-1328,800),Vector2(-1284,707)]],
	[Vector2i(-1495,1362),Vector2i(-1331,1490),[
		Vector2(-1420,1362),Vector2(-1384,1363),Vector2(-1331,1370),Vector2(-1347,1480),
		Vector2(-1416,1490),Vector2(-1495,1459),Vector2(-1442,1434),Vector2(-1427,1412)]],
	[Vector2i(-1098,270),Vector2i(-895,407),[
		Vector2(-1097,393),Vector2(-1055,354),Vector2(-1020,318),Vector2(-984,295),
		Vector2(-946,275),Vector2(-907,271),Vector2(-899,286),Vector2(-944,308),
		Vector2(-978,331),Vector2(-1017,357),Vector2(-1050,382),Vector2(-1084,407)]],
	# West of Sannikova 17: the paved service drive skirts a broad planted
	# courtyard with a separate playground (2025 panorama from the east).
	[Vector2i(-1387,622),Vector2i(-1285,738),[
		Vector2(-1387,622),Vector2(-1325,651),Vector2(-1307,654),
		Vector2(-1285,672),Vector2(-1313,721),Vector2(-1336,738),
		Vector2(-1363,727),Vector2(-1351,701),Vector2(-1335,669),Vector2(-1371,651)]],
	# Decabristov 8k4: plant the inner side of the diagonal school approach,
	# not the delivery drive or the open areas between the school wings.
	[Vector2i(-1443,650),Vector2i(-1347,731),[
		Vector2(-1443,650),Vector2(-1425,655),Vector2(-1426,678),
		Vector2(-1399,690),Vector2(-1372,699),Vector2(-1355,711),
		Vector2(-1347,725),Vector2(-1355,731),Vector2(-1398,707),
		Vector2(-1424,695),Vector2(-1443,683)]],
	# Open neighborhood strip south of the approach: recess the crowns into
	# the verges and leave the paved connections and small play court clear.
	[Vector2i(-1453,704),Vector2i(-1360,785),[
		Vector2(-1453,715),Vector2(-1445,704),Vector2(-1406,720),
		Vector2(-1374,734),Vector2(-1360,753),Vector2(-1372,779),
		Vector2(-1386,785),Vector2(-1390,770),Vector2(-1378,748),
		Vector2(-1421,728),Vector2(-1437,733),Vector2(-1453,737)]],
]
# Index of the already surveyed planted verge on Severny Boulevard; the
# grass layer reuses its precise polygon rather than painting a whole tile.
const SEVERNY_VERGE=5
const SHRUB_BEDS=[
	[Vector2(-1422,1379),Vector2(-1395,1421),2.7],
	[Vector2(-1239,645),Vector2(-1310,782),6.5],
	[Vector2(-1412,684),Vector2(-1382,696),5.9],
]
const GRID=9
const EMPTY=[]
const COVERAGE=[82,90,77,100,79,99,96,91,84]
var cache={}
var crowns=[]
var remote_crowns=[]
var shrub_mesh
var hedge_mesh
var avenue_mesh
var sprigs=preload("res://world/crown_detail.gd").new()

func setup(mat,distant,broadleaves):
	remote_crowns=distant
	sprigs.material=mat
	for variety in 2: crowns.append(Models.infill_tree(broadleaves,variety))
	shrub_mesh=Models.infill_shrub(mat)
	hedge_mesh=Models.hedge(mat)
	avenue_mesh=Models.avenue_tree(broadleaves)

func follow(city,eye:Vector3,enabled:bool):
	sprigs.follow(city,eye,enabled)

# Visibility range is measured from the batch centre, not the nearest stem.
# Leave room for 32 m of walk detail, a camera step and the range margin.
static func detail_range(node:MultiMeshInstance3D,minimum:float)->float:
	return maxf(minimum,node.get_aabb().size.length()*.5+48.)

func zones_for(id:Vector2i)->Array:
	var lo=id*256
	var hi=lo+Vector2i(256,256)
	var active=[]
	for k in ZONES.size():
		var z=ZONES[k]
		if z[0].x>=hi.x or z[1].x<=lo.x or z[0].y>=hi.y or z[1].y<=lo.y: continue
		active.append([k,Rect2(Vector2(z[0]),Vector2(z[1]-z[0])),PackedVector2Array(z[2])])
	return active

# Only the selected panorama-backed belts are processed. Inspect neighboring source
# records because a path or footprint at a tile seam can belong to either cell.
func survey(id:Vector2i,source,district,local)->Array:
	if cache.has(id): return cache[id]
	var active=zones_for(id)
	if active.is_empty(): return []
	var air_strips:=FlightPads.strips_in(id)
	var lo=id*256
	var hi=lo+Vector2i(256,256)
	var scope=Rect2(Vector2(lo)-Vector2.ONE*16.,Vector2.ONE*288.)
	var roads=[]
	var masks=[]
	var devices=[]
	var neighbors=[]
	for x in range(-1,2):
		for z in range(-1,2):
			var key=id+Vector2i(x,z)
			var data=source.cell(key)
			if data==null: continue
			for row in data[1]:
				var a=Vector2(row[0],row[1])
				var d=Vector2(row[2],row[3])
				var w:float=row[4]
				var divided=Divided.direction_for(a,d,w)!=0
				if divided: w=Divided.WIDTH
				var limit=w*.5+(1.65 if w>=6. else .0)+1.8
				var bounds=Rect2(a,Vector2.ZERO).expand(d).grow(limit)
				if bounds.intersects(scope): roads.append([a,d,limit*limit,bounds])
			for row in data[0]:
				var pts=PackedVector2Array()
				var bounds=Rect2(Vector2(row[4][0],row[4][1]),Vector2.ZERO)
				for i in int(row[3][0]):
					var p=Vector2(row[4][2*i],row[4][2*i+1])
					pts.append(p)
					bounds=bounds.expand(p)
				bounds=bounds.grow(2.5)
				if bounds.intersects(scope): masks.append([bounds,pts])
			if data.size()>4:
				for row in data[4]:
					var p=Vector2(row[0],row[1])
					if not scope.has_point(p): continue
					var clearance:float={"subway_entrance":8.,"bus_stop":4.5,"playground":11.5,"soccer":21.,"basketball":13.,"table_tennis":7.,"skateboard":15.}.get(row[2],3.)
					devices.append([p,clearance*clearance])
			var plants=local if key==id and local!=null else data[2]
			if key!=id or local==null: district.greens(key,plants)
			for row in plants:
				if absf(row[2])<3.: continue
				var p=Vector2(row[0],row[1])
				if scope.has_point(p): neighbors.append(p)
	var plants=[]
	for i in range(floori(lo.x/float(GRID)),ceili(hi.x/float(GRID))):
		for j in range(floori(lo.y/float(GRID)),ceili(hi.y/float(GRID))):
			var seed_=absi(hash(Vector2i(i+187,j-409)))
			var p=Vector2(i*GRID+1.15+float(seed_%29)*.155,j*GRID+1.15+float(floori(seed_/31.)%29)*.155)
			if Vector2i((p/256.).floor())!=id: continue
			var zone=zone_at(p,active)
			if zone<0 or seed_%100>=COVERAGE[zone]: continue
			if not open(p,roads,masks,devices,district,air_strips): continue
			var near=false
			for q in neighbors:
				if p.distance_squared_to(q)<16.5:
					near=true
					break
			# Compact bushes are uncommon and alternate with open mown ground.
			var low=seed_%19==0
			if near and not low: continue
			var h=1.04+float(seed_%101)*.0076 if low else 7.4+float(seed_%101)*.067
			if zone==4 and not low: h=minf(h,10.2)
			if zone==3 and not low: h=maxf(h*1.38,11.)
			if zone>=6 and not low: h+=1.1
			plants.append([p,h,seed_,low,zone])
	for bed in SHRUB_BEDS:
		var a:Vector2=bed[0]
		var d:Vector2=bed[1]
		var stride:float=bed[2]
		var n=Vector2(-(d-a).y,(d-a).x).normalized()
		for i in floori(a.distance_to(d)/stride):
			var p=a.move_toward(d,i*stride)+n*sin(i*3.2)*1.6
			if Vector2i((p/256.).floor())!=id or not open(p,roads,masks,devices,district,air_strips): continue
			plants.append([p,1.05+float(i%4)*.17,21+i*139,true,-1])
	cache[id]=plants
	return plants

func zone_at(p:Vector2,active:Array)->int:
	for z in active:
		if z[1].has_point(p) and Geometry2D.is_point_in_polygon(p,z[2]): return z[0]
	return -1

func open(p:Vector2,roads:Array,masks:Array,devices:Array,district,air_strips:Array=[])->bool:
	if district.clearance(p) or South.clearance(p) or FlightPads.clear_trees(air_strips,p): return false
	for row in roads:
		if row[3].has_point(p) and Geometry2D.get_closest_point_to_segment(p,row[0],row[1]).distance_squared_to(p)<row[2]:
			return false
	for row in masks:
		if not row[0].has_point(p): continue
		var pts:PackedVector2Array=row[1]
		if Geometry2D.is_point_in_polygon(p,pts): return false
		for i in pts.size():
			if Geometry2D.get_closest_point_to_segment(p,pts[i-1],pts[i]).distance_squared_to(p)<5.76:
				return false
	for row in devices:
		if p.distance_squared_to(row[0])<row[1]: return false
	return true

func quality_changed(entry,quality:int)->void:
	if entry.far: return
	for group in entry.get("extra_plants",EMPTY):
		var mm:MultiMesh=group[0].multimesh
		mm.visible_instance_count=group[1][mini(quality,2)]
		if group[2]=="grove": mm.mesh=avenue_mesh if entry.near and quality>0 else remote_crowns[0]
	for row in entry.get("infill",EMPTY):
		row[0].multimesh.mesh=remote_crowns[row[1]] if quality==0 or not entry.near else crowns[row[1]]

func populate(id:Vector2i,entry,source,district,local,quality:int)->void:
	var groups=[[],[],[]]
	for row in survey(id,source,district,null if entry.far else local):
		var p:Vector2=row[0]
		var h:float=row[1]
		var seed_:int=row[2]
		var low:bool=row[3]
		if entry.far and (low or seed_%3==2): continue
		var shape=2 if low else int(seed_%5<(4 if p.y<450. else 2))
		var width=1.28 if low else .84+float(seed_%100)*.0034
		if row[4]==3: width*=1.12
		var basis=Basis(Vector3.UP,float(seed_%628)*.01).scaled(Vector3(h*width,h,h*width))
		groups[shape].append(Transform3D(basis,source.point(p)))
		if not low and not entry.far:
			Fixtures.put(entry.solids,p,maxf(.32,h*.026))
	for k in groups.size():
		if groups[k].is_empty(): continue
		var mesh=shrub_mesh if k==2 else (remote_crowns[k] if entry.far else crowns[k])
		var grove=Models.instances(entry.node,mesh,groups[k])
		grove.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if k==2: grove.visibility_range_end=detail_range(grove,110.)
		elif not entry.far:
			entry.get_or_add("infill",[]).append([grove,k])
			if quality==0: grove.multimesh.mesh=remote_crowns[k]
	if entry.far: return
	# Short points on the park approaches are shrubs, not miniature spruce
	# or birch. Fold them into the same density tiers as the district layer.
	var strips
	for row in local:
		var h:=absf(row[2])
		if h>=3. or h<.1: continue
		if strips==null: strips=FlightPads.strips_in(id)
		var p:=Vector2(row[0],row[1])
		if reserved(p,entry,district,strips): continue
		var seed_:=absi(hash(p))
		var width:=minf(h*1.32,1.53)
		var basis:=Basis(Vector3.UP,(seed_%628)*.01).scaled(Vector3(width,minf(h,1.85),width))
		var tier:=0 if row[2]>=0 or seed_%100<30 else (1 if seed_%100<68 else 2)
		entry.get_or_add("low_points",[]).append([tier,Transform3D(basis,source.point(p))])

const Schools=preload("res://world/schools.gd")

func reserved(p:Vector2,entry,district,air_strips:Array)->bool:
	if district.clearance(p) or South.clearance(p) or Schools.clearance(p) or FlightPads.clear_trees(air_strips,p): return true
	if entry.far: return false
	if Fixtures.hit(entry.solids,p): return true
	for wall in entry.wall_bins.get(Vector2i((p/32.).floor()),EMPTY):
		if Geometry2D.is_point_in_polygon(p,wall[0][0]): return true
	for mask in entry.paving:
		var delta:Vector2=p-mask[0]
		if delta.length_squared()>(mask[1].length_squared()+200.): continue
		var edge:Vector2=delta.rotated(mask[2]).abs()-mask[1]
		if edge.x<1. and edge.y<1.: return true
	return false

# Add low, asymmetric understory beside a subset of pre-cleared grove
# anchors. Do not offset from an unfiltered mapped or synthetic street tree.
# Keep within the compiled 1.48 m buffer, accounting for road end caps too.
func companion(p:Vector2,seed_:int,id:Vector2i,entry,source,district,air_strips,group):
	var angle:=(seed_%628)*.01
	var pos:=p+Vector2.RIGHT.rotated(angle)*.87
	# Only consider sites whose nearest road belongs to this tile.
	var edge:=(pos-Vector2(id)*256.-Vector2.ONE*128.).abs()
	if edge.x>81. or edge.y>81. or reserved(pos,entry,district,air_strips): return
	for line in entry.roads:
		var a:=Vector2(line[0],line[1])
		var d:=Vector2(line[2],line[3])
		var w:float=line[4]
		var margin:=w*.5+(1.65 if w>=6. else 0.)+1.43
		# Cheap rejection before projecting onto every road in this cell.
		# Keep the entire divided-carriageway buffer in the broad phase.
		var reach:=maxf(10.,margin)
		if pos.x<minf(a.x,d.x)-reach or pos.x>maxf(a.x,d.x)+reach: continue
		if pos.y<minf(a.y,d.y)-reach or pos.y>maxf(a.y,d.y)+reach: continue
		if Divided.direction_for(a,d,w)!=0: margin=10.
		if pos.distance_squared_to(Geometry2D.get_closest_point_to_segment(pos,a,d))<margin*margin: return
	var h:=.59+(seed_%67)*.008
	var basis:=Basis(Vector3.UP,angle).scaled(Vector3(.94,h,.77))
	group.append(Transform3D(basis,source.point(pos)))

# Distances to roads, entrances, playing fields and buildings were checked
# against the whole map during baking. Recheck the hand-built scene features.
func extend_groves(id,entry,source,district,layer,quality,air_strips,poses):
	if not layer.has("plants") and not layer.has("hedges") and not entry.has("low_points"): return
	var groups=[[[],[],[]],[[],[],[]]]
	for pair in entry.get("low_points",EMPTY): groups[1][pair[0]].append(pair[1])
	entry.erase("low_points")
	var infill:Array=cache.get(id,EMPTY)
	for row in layer.get("plants",EMPTY):
		var p:=Vector2(row[0],row[1])
		var h:float=row[2]
		var low:=h<3.
		var seed_:=absi(hash(p))
		if entry.far and (low or seed_%5>=2): continue
		if reserved(p,entry,district,air_strips): continue
		var near:=false
		for other in infill:
			if p.distance_squared_to(other[0])<8.:
				near=true
				break
		if near: continue
		var width:float=(1.35 if low else .78)+float((seed_>>8)%100)*.004
		var basis=Basis(Vector3.UP,float(seed_%628)*.01).scaled(Vector3(h*width,h,h*(width+.06)))
		var pose:=Transform3D(basis,source.point(p))
		var chance:=(seed_>>16)%100
		var tier:=0 if chance<32 else (1 if chance<77 else 2)
		if entry.far:
			# Merge the far ring with existing draws.
			poses[(seed_>>9)%2][tier].append(pose)
		else:
			groups[int(low)][tier].append(pose)
			if not low:
				Fixtures.put(entry.solids,p,maxf(.31,h*.021))
				if seed_%4==0: companion(p,seed_,id,entry,source,district,air_strips,groups[1][maxi(tier,1)])
	if entry.far: return
	for k in 2:
		var combined=[]
		var prefix=[]
		for tier in groups[k]:
			combined.append_array(tier)
			prefix.append(combined.size())
		if combined.is_empty(): continue
		var node=Models.instances(entry.node,shrub_mesh if k==1 else avenue_mesh,combined)
		var kind:="understory" if k==1 else "grove"
		node.set_meta(&"plant_group",kind)
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.multimesh.visible_instance_count=prefix[mini(quality,2)]
		if k==1:
			node.visibility_range_end=detail_range(node,145.)
			node.visibility_range_end_margin=12.
		entry.get_or_add("extra_plants",[]).append([node,prefix,kind])
	var hedge=[]
	for row in layer.get("hedges",EMPTY):
		var a:=Vector2(row[0],row[1])
		var b:=Vector2(row[2],row[3])
		if reserved(a,entry,district,air_strips) or reserved(b,entry,district,air_strips): continue
		var base:Vector3=source.point(a)
		var tip:Vector3=source.point(b)
		var slope:=Basis(tip-base,Vector3.UP,(tip-base).cross(Vector3.UP).normalized())
		hedge.append(Transform3D(slope,(base+tip)*.5))
	if not hedge.is_empty():
		var node=Models.instances(entry.node,hedge_mesh,hedge)
		node.set_meta(&"plant_group","hedge")
		node.visibility_range_end=detail_range(node,210.)
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
