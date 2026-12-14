extends SceneTree
const City=preload("res://world/city.gd")
const Region=preload("res://world/region.gd")
const Schools=preload("res://world/school962_west.gd")
const Batch=preload("res://world/batch.gd")
func _initialize():
	run.call_deferred()
func require(v:bool,detail:String)->bool:
	if not v:
		printerr("EW WEST SCHOOLS FAIL ",detail)
		quit(1)
	return v
func run():
	var region=Region.new()
	if not require(region.read(),"compiled district"): return
	var city=City.new()
	root.add_child(city)
	city.setup(region)
	for route in Schools.P:
		var ref:Dictionary=Schools.P[route]
		var source:Array=region.cell(ref.cell)[0]
		if not require(source.filter(func(p):return Schools.match_poly(p,ref.head,ref.n,ref.h)).size()==1,route+" exact building"): return
		var walls:=[]
		for far in [false,true]:
			var b=Batch.new()
			var entry:={"walls":[]}
			var result:=Schools.apply(ref.cell,b,entry,source,region,{},far,null)
			var count:=4 if route==Schools.A30 else 3
			if not require(result.size()==source.size()-count and b.count>850 and entry.walls[0][3]==ref.h,route+" distinct footprint components"): return
			if far and not require(walls==entry.walls,route+" identical collision record"): return
			walls=entry.walls
		city.reset()
		city.anchor=ref.view
		city.queue=[ref.cell]
		city.pump()
		if not require(region.contains(ref.view) and not city.obstacle(ref.view,false),route+" outdoor view"): return
		await process_frame
	print("EW WEST SCHOOLS OK three exact campuses, near/far and viewing points")
	quit()
