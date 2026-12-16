extends SceneTree
const City=preload("res://world/city.gd")
const Region=preload("res://world/region.gd")
const Mall=preload("res://world/musorgskiy_1b.gd")
const Batch=preload("res://world/batch.gd")
func _initialize():
	verify.call_deferred()
func expect(ok:bool,msg:String)->bool:
	if not ok:
		printerr("EW MUSORG1B FAIL ",msg)
		quit(1)
	return ok
func verify():
	var region=Region.new()
	if not expect(region.read(),"compiled map"): return
	var city=City.new()
	root.add_child(city)
	city.setup(region)
	var polys:Array=region.cell(Mall.CELL)[0]
	var saved:Array=[]
	var n:=0
	for far in [false,true]:
		var b=Batch.new()
		var entry:={"walls":[]}
		var unhandled:=Mall.apply(b,entry,polys,region,{},far,null)
		if not expect(unhandled.size()==polys.size()-1 and entry.walls.size()==1,"only the exact retail building replaced"): return
		if not expect(b.count>=1200 and b.count<16000,"geometry budget: "+str(b.count)): return
		if not far: n=b.count
		elif not expect(b.count<n*.85,"far tier does not keep ribs, text or handrails"): return
		var mesh:Mesh=b.mesh(city.mat)
		var data=mesh.surface_get_arrays(0)
		var verts:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
		var colors:PackedColorArray=data[Mesh.ARRAY_COLOR]
		if not expect(colors.has(Mall.BLUE) and colors.has(Mall.CYAN) and colors.has(Mall.LIME) and colors.has(Mall.WHITE),"addresses both colors and different canopies"): return
		if not expect(saved.is_empty() or saved==entry.walls,"same footprint at both LODs"): return
		var above_wall:=false
		for v in verts: above_wall=above_wall or v.y>region.altitude(Vector2(10.,849.5))+8.25
		if not expect(above_wall,"volume above roof"): return
		saved=entry.walls
	var view:Vector2=region.project(Mall.VIEW_LON,Mall.VIEW_LAT)
	city.anchor=view
	city.queue=[Mall.CELL]
	city.pump()
	if not expect(not city.obstacle(view) and city.obstacle(Vector2(3.,847.),false)!=null,"street camera open and building obstacle retained"): return
	print("EW MUSORG1B OK: two roof levels and different entrances, collision retained")
	quit()
