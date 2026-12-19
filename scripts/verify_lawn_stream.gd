extends SceneTree
## Actual summer MultiMesh, held at a tile seam in a small streamed district.
## No network, generated region, downloaded assets or renderer readback.
const Lawn=preload("res://world/lawn.gd")
const EYE=Vector3(256.25,150.,126.)
const WEST=Vector2i.ZERO
const EAST=Vector2i.RIGHT
const APRON=[Vector2(256.,126.),Vector2(6.,3.),-.31]
const SHELL=[Vector2(252.,134.),Vector2(262.,134.),Vector2(262.,140.),Vector2(252.,140.)]

class Source:
	extends RefCounted
	func clearance(_p:Vector2)->bool: return false
	func point(p:Vector2)->Vector3: return Vector3(p.x,150.,p.y)

class SampleCity:
	extends Node3D
	const DividedRoad=preload("res://world/khachaturyana_road.gd")
	var loaded:Dictionary={}
	var leaves=ShaderMaterial.new()
	var region=Source.new()
	var district=region
	var Schools=region
	var OtradnoyeSouth=region
	var quality:=2
	var mask_revision:=0

var city=SampleCity.new()
var grass=Lawn.new()
var failed:=false

func _initialize(): run.call_deferred()

func install(key:Vector2i,paved:bool):
	if city.loaded.has(key): city.loaded[key].node.queue_free()
	var chunk:=Node3D.new()
	city.add_child(chunk)
	var entry={"node":chunk,"far":false,"paving":[],"stops":[],"roads":[],"wall_bins":{}}
	if paved:
		entry.paving.append(APRON)
		# Wall and road both straddle the 256 m seam.
		var wall=[ [PackedVector2Array(SHELL)], "building", Color.WHITE, 20. ]
		for x in [7,8]: entry.wall_bins[Vector2i(x,4)]=[wall]
		entry.roads=[[250.,118.,266.,118.,4.]]
	city.loaded[key]=entry
	city.mask_revision+=1

func settle():
	for _frame in 500:
		grass.follow(city,EYE,true)
		if grass.cursor==grass.offsets.size(): return
	fail("streamed grass did not settle")

func fail(msg:String):
	failed=true
	push_error("EW LAWN STREAM FAILED "+msg)

func on_apron(p:Vector2)->bool:
	var d:Vector2=(p-APRON[0]).rotated(APRON[2]).abs()
	return d.x<APRON[1].x and d.y<APRON[1].y

func counts()->Array:
	var cover=[0,0,0,0]
	for t in grass.poses:
		var p=Vector2(t.origin.x,t.origin.z)
		if on_apron(p): cover[0]+=1
		if Geometry2D.is_point_in_polygon(p,PackedVector2Array(SHELL)): cover[1]+=1
		if absf(p.y-118.)<1.9 and p.x>=250. and p.x<=266.: cover[2]+=1
		if p.distance_squared_to(Vector2(263.,131.))<3.: cover[3]+=1
	return cover

func run():
	root.add_child(city)
	city.leaves.shader=preload("res://art/leaves.gdshader")
	root.add_child(grass)
	install(EAST,false)
	settle()
	var before=counts()
	if before.min()<=0: fail("control has no grass in all four regions: "+str(before))
	install(WEST,true)
	settle()
	var after=counts()
	if after.slice(0,3)!=[0,0,0] or after[3]<=0: fail("new paving, walls or roads left stale grass: "+str(after))
	city.loaded[WEST].node.queue_free()
	city.loaded.erase(WEST)
	city.mask_revision+=1
	settle()
	if before!=counts(): fail("removing masking neighbor failed to restore deterministic meadow")
	var trim=[[Vector2.ZERO,Vector2(4.,2.),0.]]
	if grass.verge_growth(Vector2(4.4,0),trim,[])>=.6 or grass.verge_growth(Vector2(5.1,0),trim,[])!=1.:
		fail("shorter mown verge, normal lawn beyond")
	if grass.turf_factor(Vector2(-1002.,330.))>=.70 or grass.turf_factor(Vector2(-1040.,250.))!=1.:
		fail("addressed boulevard lawn and ordinary residential meadow must differ")
	var west_roots:=0
	for t in grass.poses:
		if t.origin.x<256.: west_roots+=1
	if west_roots: fail("grass appeared on an unbuilt owner tile")
	# A hole in the same footprint is not a solid building: do not
	# suppress the garden of an open residential courtyard.
	var outer=PackedVector2Array([Vector2(0,0),Vector2(0,20),Vector2(20,20),Vector2(20,0)])
	var hole=PackedVector2Array([Vector2(5,5),Vector2(15,5),Vector2(15,15),Vector2(5,15)])
	var facade=[[[outer,hole],"residential",Color.WHITE,18.]]
	if not grass.blocked(Vector2(2.,9.),[],facade) or grass.blocked(Vector2(8.,8.),[],facade):
		fail("building shell and courtyard void must remain distinct")
	install(Vector2i(12,12),true)
	grass.cursor=1
	grass.follow(city,EYE,true)
	if grass.poses.size()==0 or counts()!=before: fail("unrelated streamed tile cleared the local meadow")
	if not failed: print("EW LAWN STREAM OK fixed-eye pavement/wall/road/neighboring lawn: ",before," -> ",after)
	grass.free()
	city.free()
	quit(int(failed))
