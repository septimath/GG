extends SceneTree
const City=preload("res://world/city.gd")
const Region=preload("res://world/region.gd")
const Surveys=preload("res://world/school_address_pass.gd")
const Batch=preload("res://world/batch.gd")
func _initialize():
	verify.call_deferred()
func check(v:bool,info:String)->bool:
	if not v:
		printerr("EW SCHOOL ADDRESS FAILED ",info)
		quit(1)
	return v
func verify():
	var region=Region.new()
	if not check(region.read(),"regional data"): return
	var city=City.new()
	root.add_child(city)
	city.setup(region)
	for route in Surveys.P:
		var info:Dictionary=Surveys.P[route]
		var source:Array=region.cell(info.cell)[0]
		var matched=source.filter(func(p):return Surveys.matches(p,info))
		if not check(matched.size()==1,route+" exact mapped outline"): return
		var previous:Array=[]
		for far in [false,true]:
			var b=Batch.new()
			var entry:={"walls":[],"solids":{}}
			var remaining:=Surveys.apply(info.cell,b,entry,source,region,{},far,null)
			var removed:int=5 if route==Surveys.O11 else (3 if route==Surveys.A42 else (2 if info.has("bridge") else 1))
			if not check(remaining.size()==source.size()-removed and not entry.walls.is_empty() and b.count>350,route+" replacement geometry"): return
			if not previous.is_empty() and not check(previous==entry.walls,route+" same collision records"): return
			previous=entry.walls
		city.reset()
		city.anchor=info.view
		city.queue=[info.cell]
		city.pump()
		if not check(region.contains(info.view) and not city.obstacle(info.view,false),route+" clear look point"): return
		if info.has("bridge"):
			var bx:Vector2=info.bridge_x
			var bz:Vector2=info.bridge_z
			if not check(not city.obstacle(Vector2((bx.x+bx.y)*.5,(bz.x+bz.y)*.5),false),route+" walk-through gallery"): return
		if route==Surveys.D84:
			var courtyard:=Surveys.Dekabristov.COURT_VIEW
			if not check(region.contains(courtyard) and not city.obstacle(courtyard,false),route+" courtyard view clear"): return
			if not check(city.obstacle(Vector2(-1490.,747.),false)!=null and city.obstacle(Vector2(-1455.,747.),false)!=null,route+" wings still block beside the opening"): return
			var ends:=Surveys.Dekabristov.passage_ends(Vector2(-1455.2,740.9),Vector2(-1492.1,741.3),Vector2(-1481.4,741.3),Vector2(-1466.,741.3))
			if not check(ends[0].x>ends[1].x and absf(ends[0].x-ends[1].x)>15.,route+" inner face segments cannot overlap under gallery"): return
		await process_frame
	print("EW SCHOOL ADDRESS OK: ",Surveys.P.size()," campuses, checked matches and LOD")
	quit()
