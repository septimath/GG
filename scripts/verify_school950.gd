extends SceneTree
const City=preload("res://world/city.gd")
const Region=preload("res://world/region.gd")
const School=preload("res://world/school950_11a.gd")
const Batch=preload("res://world/batch.gd")
func _initialize():
	verify.call_deferred()
func require(condition:bool,msg:String)->bool:
	if not condition:
		printerr("EW SCHOOL950 FAILED ",msg)
		quit(1)
	return condition
func verify():
	var region=Region.new()
	if not require(region.read(),"regional map"): return
	var city=City.new()
	root.add_child(city)
	city.setup(region)
	var polys:Array=region.cell(School.CELL)[0]
	var previous:Array=[]
	for far in [false,true]:
		var b=Batch.new()
		var entry:={"walls":[]}
		var remaining:=School.apply(b,entry,polys,region,{},far,null)
		if not require(entry.walls.size()==5 and remaining.size()==polys.size()-5,"address-specific removal of the duplicate and four parts"): return
		if not require(remaining.any(func(p):return p[0]==5. and p[4][0]==-398.8),"unrelated annex untouched"): return
		var mesh=b.mesh(city.mat)
		if not require(mesh!=null and b.count>500 and b.count<10000,"campus geometry budget, count="+str(b.count)): return
		var colors:PackedColorArray=mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		if not require(colors.has(School.TURQUOISE) and colors.has(School.BONE) and colors.has(School.DARK),"same palette in close and far tiers"): return
		if not previous.is_empty() and not require(previous==entry.walls,"LOD keeps collision coordinates and labels"): return
		previous=entry.walls
	city.anchor=School.VIEW
	city.queue=[School.CELL]
	city.pump()
	if not require(not city.obstacle(School.VIEW) and city.obstacle(School.CAMPUS,false)!=null,"clear viewpoint, solid campus"): return
	print("EW SCHOOL950 OK: separate wings, silhouette, palette and collisions")
	quit()
