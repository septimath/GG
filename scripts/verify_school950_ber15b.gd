extends SceneTree
const City=preload("res://world/city.gd")
const Region=preload("res://world/region.gd")
const School=preload("res://world/school950_ber15b.gd")
const Batch=preload("res://world/batch.gd")
func _initialize():
	verify.call_deferred()
func expect(ok:bool,msg:String)->bool:
	if not ok:
		printerr("EW BER15B FAIL ",msg)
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
	var near_count:=0
	for far in [false,true]:
		var b=Batch.new()
		var entry:={"walls":[]}
		var unhandled:=School.apply(b,entry,polys,region,{},far,null)
		if not expect(unhandled.size()==polys.size()-2 and entry.walls.size()==2,"only matching fragments replaced"): return
		if not expect(b.count>1300 and b.count<18000,"bounded façade mesh: "+str(b.count)): return
		if not far: near_count=b.count
		elif not expect(b.count<near_count*.85,"far tier omits near hardware"): return
		var colors:PackedColorArray=b.mesh(city.mat).surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		if not expect(colors.has(School.BONE) and colors.has(School.ROSE) and colors.has(School.DARK) and colors.has(School.GREEN),"street, courtyard and stair colors at both tiers"): return
		if not expect(saved.is_empty() or saved==entry.walls,"same collision coverage at both LODs"): return
		saved=entry.walls
	var view:Vector2=region.project(School.VIEW_LON,School.VIEW_LAT)
	city.anchor=view
	city.queue=[School.CELL]
	city.pump()
	if not expect(not city.obstacle(view) and city.obstacle(Vector2(-260.0,2135.),false)!=null and not city.obstacle(Vector2(-288.0,2130.)),"camera outside, wall solid, court open"): return
	print("EW BER15B OK: dated porch and gym, merged visual mass, separate source fragments")
	quit()
