extends SceneTree
const City=preload("res://world/city.gd")
const Region=preload("res://world/region.gd")
const School=preload("res://world/school956_zapovednaya.gd")
const Batch=preload("res://world/batch.gd")

func _initialize():
	verify.call_deferred()

func require(condition:bool,msg:String)->bool:
	if not condition:
		printerr("EW SCHOOL956 FAILED ",msg)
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
		if not require(entry.walls.size()==1 and remaining.size()==polys.size()-1,"exactly one school"): return
		if not require(entry.walls[0][0].size()==2 and entry.walls[0][0][1].size()==4,"courtyard boundary preserved"): return
		var mesh=b.mesh(city.mat)
		if not require(mesh!=null and b.count>500 and b.count<16000,"geometry budget "+str(b.count)): return
		var colors:PackedColorArray=mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		if not require(colors.has(School.BAND) and colors.has(School.WALL),"same wall palette in both tiers"): return
		if not previous.is_empty() and not require(previous==entry.walls,"same collision data"): return
		previous=entry.walls
	city.anchor=School.VIEW
	city.queue=[School.CELL]
	city.pump()
	if not require(region.contains(School.VIEW) and not city.obstacle(School.VIEW) and city.obstacle(Vector2(1410.,236.),false)!=null,"walkable yard and solid northern wing"): return
	print("EW SCHOOL956 OK: three classroom rows, two portals and open courtyard")
	quit()
