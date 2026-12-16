extends SceneTree
const City=preload("res://world/city.gd")
const Region=preload("res://world/region.gd")
const School=preload("res://world/school950_dekabristov40.gd")
const Batch=preload("res://world/batch.gd")
func _initialize():
	verify.call_deferred()
func expect(ok:bool,msg:String)->bool:
	if not ok:
		printerr("EW DEK40 FAIL ",msg)
		quit(1)
	return ok
func verify():
	var region=Region.new()
	if not expect(region.read(),"compiled map"): return
	var city=City.new()
	root.add_child(city)
	city.setup(region)
	var polys:Array=region.cell(School.CELL)[0]
	var saved:Array=[]
	for far in [false,true]:
		var b=Batch.new()
		var entry:={"walls":[]}
		var unhandled:=School.apply(b,entry,polys,region,{},far,null)
		if not expect(unhandled.size()==polys.size()-3 and entry.walls.size()==3,"match all three records and leave other blocks alone"): return
		if not expect(b.count>1420 and b.count<13200,"bounded geometry: "+str(b.count)): return
		var colors:PackedColorArray=b.mesh(city.mat).surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		if not expect(colors.has(School.BONE) and colors.has(School.TEAL) and colors.has(School.PLINTH) and colors.has(School.LIGHT_BONE),"façade and canopy colors in both tiers"): return
		if not expect(saved.is_empty() or saved==entry.walls,"same collision footprint at both LODs"): return
		saved=entry.walls
	city.anchor=School.VIEW
	city.queue=[School.CELL]
	city.pump()
	if not expect(not city.obstacle(School.VIEW) and city.obstacle(Vector2(-28.0,1242.),false)!=null,"clear exterior view / public building wall"): return
	print("EW DEK40 OK: archival split retained; dated exterior palette in both tiers")
	quit()
