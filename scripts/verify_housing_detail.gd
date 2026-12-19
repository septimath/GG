extends SceneTree
const City = preload("res://world/city.gd")
const Region = preload("res://world/region.gd")
const H = preload("res://world/housing_detail.gd")
const Frame = preload("res://world/street_frame.gd")
const Batch = preload("res://world/batch.gd")

var models:={}
var named:={}
var tiles:={}
var current:=Vector2i.ZERO
var faces:=0

func _initialize():
	run.call_deferred()

func check(ok:bool,note:String) -> bool:
	if ok: return true
	printerr("EW HOUSING FAIL ",note)
	quit(1)
	return false

func census(osm:int,family:int,address:bool):
	models[osm]=H.NAMES[family]
	if address: named[osm]=true
	var key:="%d,%d"%[current.x,current.y]
	tiles[key]=tiles.get(key,0)+1
	faces+=1

func geometry() -> bool:
	if not check(H.choose({"street":"улица Пестеля","number":"8А"},"",9,3.1)==H.PAIR,"exact address"): return false
	if not check(H.address({"street":"улица Пестеля","number":"8Аc1"})==H.NONE,"no prefix match"): return false
	if not check(H.choose({},"brick",17,1.8)==H.NONE,"no squeezed floors"): return false
	var heights:=[0,9,9,12,12,16,9,17,17]
	for family in range(1,H.NAMES.size()):
		var levels:int=heights[family]
		var pitch:=3.14
		var near_vertices:=0
		for far in [false,true]:
			var wall:=Batch.new()
			var detail:=Batch.new()
			var trim=null if far else Frame.new(detail)
			# The door is measured from the opposite end of the edge.
			H.draw(Frame.new(wall),trim,family,38.4,12,pitch,levels,Color.WHITE,
					[[7,3.6,"1"]],7,-1.,far)
			if not far:
				H.cornice(Frame.new(wall),trim,family,38.4,12,levels*pitch,Color.WHITE)
				H.doorway(trim,family,15.6,.04,Color.WHITE)
				var detail_mesh:ArrayMesh=detail.st.commit()
				var detail_bounds:=detail_mesh.get_aabb()
				if not check(detail_bounds.end.y<=levels*pitch and detail_bounds.end.z<2.1 and detail.count<630,"cornice and porch size/budget"): return false
			var mesh:ArrayMesh=wall.st.commit()
			var bounds:=mesh.get_aabb()
			if not check(bounds.position.x>=-19.21 and bounds.end.x<=19.21 and bounds.end.y<=levels*pitch+.01,"edge/roof bounds"): return false
			var data:=mesh.surface_get_arrays(0)
			var stair:=false
			for i in wall.count:
				var uv:Vector2=data[Mesh.ARRAY_TEX_UV2][i]
				if uv==Vector2(26,5):
					var point:Vector3=data[Mesh.ARRAY_VERTEX][i]
					if not check(point.x>12.7,"reversed door position"): return false
					stair=true
			if not check(stair,"stairwell"): return false
			if far:
				if not check(wall.count<near_vertices and detail.count==0 and bounds.end.z<.2,"simplified LOD"): return false
			else:
				near_vertices=wall.count
				if not check(detail.count>0 and bounds.end.z>.8 and wall.count<850,"real depth and budget"): return false
	return true

func run():
	if not geometry(): return
	var region:=Region.new()
	if not check(region.read(),"compiled city"): return
	var city:=City.new()
	root.add_child(city)
	city.setup(region)
	city.facades.on_housing=census
	var limits:Rect2=city.lowrise.limits
	for x in range(floori(limits.position.x/256.),ceili(limits.end.x/256.)):
		for y in range(floori(limits.position.y/256.),ceili(limits.end.y/256.)):
			current=Vector2i(x,y)
			var layer:Dictionary=region.district_data(current)
			if not check(not layer.has("failed"),"district stream"): return
			if layer.get("fronts",{}).is_empty(): continue
			city.reset()
			city.anchor=Vector2(current)*256.+Vector2(128.,128.)
			city.queue=[current]
			city.pump()
			if not check(city.loaded.has(current) and not city.loaded[current].far,"near tile "+str(current)): return
			await process_frame
	var counts:={}
	for label in models.values(): counts[label]=counts.get(label,0)+1
	print("EW HOUSING TILES ",JSON.stringify(tiles))
	if not check(not models.is_empty(),"no residential matches"): return
	print("EW HOUSING OK osm=",models.size()," named=",named.size()," faces=",faces," tiles=",tiles.size()," families=",JSON.stringify(counts))
	quit()
