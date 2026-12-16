extends SceneTree
const City=preload("res://world/city.gd")
const Region=preload("res://world/region.gd")
const Pavilion=preload("res://world/pestelya_1a.gd")
const Batch=preload("res://world/batch.gd")
func _initialize():
	verify.call_deferred()
func expect(ok:bool,msg:String)->bool:
	if not ok:
		printerr("EW PESTELYA1A FAIL ",msg)
		quit(1)
	return ok
func verify():
	var region=Region.new()
	if not expect(region.read(),"compiled map"): return
	var city=City.new()
	root.add_child(city)
	city.setup(region)
	var polys:Array=region.cell(Pavilion.CELL)[0]
	var reference:Array=[]
	var near_count:=0
	for distant in [false,true]:
		var b=Batch.new()
		var entry:={"walls":[]}
		var remaining:=Pavilion.apply(b,entry,polys,region,{},distant,null)
		if not expect(remaining.size()==polys.size()-1 and entry.walls.size()==1,"exact footprint replaced once"): return
		if not expect(is_equal_approx(entry.walls[0][3],Pavilion.HEIGHT),"obstacle height follows silhouette"): return
		if not expect(entry.walls[0][0][0].size()==8,"all chamfers retained"): return
		if not expect(reference.is_empty() or reference==entry.walls,"same collision shell in each LOD"): return
		reference=entry.walls
		if distant:
			if not expect(b.count<near_count*.73,"distant profile removes rails and frame sections: "+str(b.count)+" vs "+str(near_count)): return
		else: near_count=b.count
		var mesh:Mesh=b.mesh(city.mat)
		var data=mesh.surface_get_arrays(0)
		var colors:PackedColorArray=data[Mesh.ARRAY_COLOR]
		if not expect(colors.has(Pavilion.BRICK) and colors.has(Pavilion.BLUE) and colors.has(Pavilion.TRIM) and colors.has(Pavilion.PARAPET),"brick, entrance panel, ribbon, topline"): return
	city.anchor=Pavilion.VIEW_XZ
	city.queue=[Pavilion.CELL]
	city.pump()
	if not expect(city.obstacle(Vector2(-438.,871.),false)!=null,"building remains solid"): return
	if not expect(city.obstacle(Pavilion.VIEW_XZ,false)==null and city.obstacle(Pavilion.STREET_XZ,false)==null,"both viewing positions are outdoors"): return
	print("EW PESTELYA1A OK: north-west entrance, chamfered brick shell, distant simplification")
	quit()
