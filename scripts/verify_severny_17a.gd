extends SceneTree
const Site=preload("res://world/severny_17a.gd")
const City=preload("res://world/city.gd")
const Region=preload("res://world/region.gd")
const Walks=preload("res://world/walks.gd")
const Batch=preload("res://world/batch.gd")
func _initialize():
	verify.call_deferred()
func expect(ok:bool,msg:String)->bool:
	if not ok:
		printerr("EW SEVER17A FAIL ",msg)
		quit(1)
	return ok
func verify():
	var region=Region.new()
	if not expect(region.read(),"compiled map"): return
	var city=City.new()
	root.add_child(city)
	city.setup(region)
	var polys:Array=region.cell(Site.CELL)[0]
	var same:Array=[]
	var near_count:=0
	for far in [false,true]:
		var b=Batch.new()
		b.support=Batch.Support.new()
		var walls:={"walls":[]}
		var remaining:=Site.apply(b,walls,polys,region,{},far)
		if not expect(remaining.size()==polys.size()-1 and walls.walls.size()==1 and walls.walls[0][0][0].size()==16,"only exact comb footprint replaced"): return
		if not expect(same.is_empty() or same==walls.walls,"same footprint and obstruction in both levels of detail"): return
		same=walls.walls
		if far:
			if not expect(b.count<near_count*.61,"far drops brick joints and window dressing"): return
		else: near_count=b.count
		var mesh:Mesh=b.mesh(city.mat)
		var rows:=mesh.surface_get_arrays(0)
		var positions:PackedVector3Array=rows[Mesh.ARRAY_VERTEX]
		var colors:PackedColorArray=rows[Mesh.ARRAY_COLOR]
		var lo:=INF
		var hi:=-INF
		var canopy:=false
		for i in positions.size():
			var p:=positions[i]
			if colors[i]==Site.ROOF:
				lo=minf(lo,p.y)
				hi=maxf(hi,p.y)
			if colors[i]==Site.IVY and p.x>-284. and p.x<-277. and p.z>-13. and p.z<-8.:
				canopy=true
		if not expect(is_equal_approx(hi-lo,Site.UPPER-Site.LOWER) and canopy,"distinct roofs and ivy on the mapped south entrance"): return
	city.anchor=Walks.point(region,"#sever17a-front")
	city.queue=[Site.CELL]
	city.pump()
	if not expect(city.obstacle(city.anchor,false)==null and city.obstacle(Vector2(-265.5,-3.1),false)!=null,"camera free and building solid"): return
	print("EW SEVER17A OK: one comb footprint, two roof levels, entrance and both LODs")
	quit()
