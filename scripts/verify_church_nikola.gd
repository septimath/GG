extends SceneTree
const City=preload("res://world/city.gd")
const Region=preload("res://world/region.gd")
const Church=preload("res://world/church_nikola.gd")
const Batch=preload("res://world/batch.gd")
func _initialize():
	verify.call_deferred()
func check(ok:bool,label:String)->bool:
	if not ok:
		printerr("EW NIKOLA CHURCH FAIL: ",label)
		quit(1)
	return ok
func verify():
	var region=Region.new()
	if not check(region.read(),"region"): return
	var polys:Array=region.cell(Church.CELL)[0]
	var school:=polys.filter(Church.matches)
	if not check(school.size()==1,"exact 4-vertex outline"): return
	var old:Array=[]
	var near_count:=0
	for far in [false,true]:
		var b=Batch.new()
		var detail=Batch.new()
		var entry:={"detail":detail,"walls":[]}
		var remaining:=Church.apply(b,entry,polys,region,far)
		if not check(remaining==polys.filter(func(p):return p!=school[0]) and entry.walls.size()==1,"no other geometry replaced"): return
		var wall:Array=entry.walls[0]
		if not check(wall[0][0].size()==4 and wall[3]==5.,"mapped extrusion retained"): return
		if far:
			if not check(old==entry.walls and b.count>300 and b.count<near_count and detail.count==0,"same collisions; cheaper far facade"): return
		else:
			if not check(b.count>1200 and detail.count==0,"near arches, barrels, drum corbels and bell tower"): return
			near_count=b.count
			old=entry.walls
	var city=City.new()
	root.add_child(city)
	city.setup(region)
	city.anchor=Church.VIEW
	city.queue=[Church.CELL]
	city.pump()
	if not check(not city.obstacle(Church.VIEW,false) and not city.obstacle(Church.EAST_VIEW,false),"both review cameras are clear"): return
	if not check(city.obstacle(Church.CENTER,false)!=null,"main shell collision"): return
	print("EW NIKOLA CHURCH OK: ",near_count," near vertices, one matched shell, paired LOD and clear review views")
	quit()
