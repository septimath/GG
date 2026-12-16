extends SceneTree
const City=preload("res://world/city.gd")
const Region=preload("res://world/region.gd")
const Venda=preload("res://world/school_venda.gd")
const Batch=preload("res://world/batch.gd")
func _initialize():
	verify.call_deferred()
func check(ok:bool,label:String)->bool:
	if not ok:
		printerr("EW VENDA FAIL: ",label)
		quit(1)
	return ok
func verify():
	var region=Region.new()
	if not check(region.read(),"region"): return
	var polys:Array=region.cell(Venda.CELL)[0]
	var school:=polys.filter(Venda.matches)
	if not check(school.size()==1,"exact 12-vertex outline"): return
	var edge:int=Venda.NORTH_EDGE*2
	if not check(school[0][4].slice(edge,edge+4)==[-2624.6,2281.8,-2645.7,2277.1],"north frontage anchored to surveyed edge"): return
	var old:Array=[]
	var near_count:=0
	for far in [false,true]:
		var b=Batch.new()
		var detail=Batch.new()
		var entry:={"detail":detail,"walls":[]}
		var remaining:=Venda.apply(b,entry,polys,region,{},far)
		if not check(remaining==polys.filter(func(p):return p!=school[0]) and entry.walls.size()==1,"no other geometry replaced"): return
		var wall:Array=entry.walls[0]
		if not check(wall[0][0].size()==12 and wall[3]==15.,"mapped extrusion retained"): return
		if far:
			if not check(old==entry.walls and b.count>300 and b.count<near_count and detail.count==0,"same collisions; cheaper far facade"): return
		else:
			if not check(b.count>1200 and detail.count>0,"near facade and separate fence batch"): return
			near_count=b.count
			old=entry.walls
	var city=City.new()
	root.add_child(city)
	city.setup(region)
	city.anchor=Venda.VIEW
	city.queue=[Venda.CELL]
	city.pump()
	if not check(not city.obstacle(Venda.VIEW,false) and not city.obstacle(Venda.SIDE_VIEW,false),"both review cameras are clear"): return
	if not check(city.obstacle(Vector2(-2646.73,2322.61),false)!=null,"main shell collision"): return
	print("EW VENDA OK: ",near_count," near vertices, one matched shell, paired LOD and clear review views")
	quit()
