extends SceneTree
const City=preload("res://world/city.gd")
const Region=preload("res://world/region.gd")
const Clinic=preload("res://world/clinic_khach3.gd")
const Batch=preload("res://world/batch.gd")
func _initialize():
	verify.call_deferred()
func check(ok:bool,label:String)->bool:
	if not ok:
		printerr("EW KHACH3 CLINIC FAIL: ",label)
		quit(1)
	return ok
func verify():
	var region=Region.new()
	if not check(region.read(),"region"): return
	var polys:Array=region.cell(Clinic.CELL)[0]
	var school:=polys.filter(Clinic.matches)
	if not check(school.size()==1,"exact 8-vertex outline"): return
	var edge:int=Clinic.FRONT_EDGE*2
	if not check(school[0][4].slice(edge,edge+4)==[-2066.4,1429.1,-2020.5,1428.8],"southern facade anchored to surveyed side"): return
	var old:Array=[]
	var near_count:=0
	for far in [false,true]:
		var b=Batch.new()
		var detail=Batch.new()
		var entry:={"detail":detail,"walls":[]}
		var remaining:=Clinic.apply(b,entry,polys,region,{},far,null)
		if not check(remaining==polys.filter(func(p):return p!=school[0]) and entry.walls.size()==1,"no other geometry replaced"): return
		var wall:Array=entry.walls[0]
		if not check(wall[0][0].size()==8 and wall[3]==11.,"mapped extrusion retained"): return
		if far:
			if not check(old==entry.walls and b.count>300 and b.count<near_count and detail.count==0,"same collisions; cheaper far facade"): return
		else:
			if not check(b.count>1200 and detail.count==0,"near ribs, portal, steps and articulated windows"): return
			near_count=b.count
			old=entry.walls
	var city=City.new()
	root.add_child(city)
	city.setup(region)
	city.anchor=Clinic.VIEW
	city.queue=[Clinic.CELL]
	city.pump()
	if not check(not city.obstacle(Clinic.VIEW,false) and not city.obstacle(Clinic.CORNER_VIEW,false),"both review cameras are clear"): return
	if not check(city.obstacle(Vector2(-2043.7,1423.),false)!=null,"main shell collision"): return
	print("EW KHACH3 CLINIC OK: ",near_count," near vertices, one matched shell, paired LOD and clear review views")
	quit()
