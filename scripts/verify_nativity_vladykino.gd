extends SceneTree
const City=preload("res://world/city.gd")
const Region=preload("res://world/region.gd")
const Nat=preload("res://world/church_nativity_vladykino.gd")
const Batch=preload("res://world/batch.gd")
func _initialize(): verify.call_deferred()
func require(ok:bool,msg:String)->bool:
	if not ok:
		printerr("NATIVITY VLADYKINO FAIL: ",msg)
		quit(1)
	return ok
func verify():
	var region=Region.new()
	if not require(region.read(),"source map"): return
	var polys:Array=region.cell(Nat.CELL)[0]
	var hit:=polys.filter(Nat.matches)
	if not require(hit.size()==1,"exact outline, not neighboring chapel"): return
	var wall:Array=[]
	var near_count:=0
	for distant in [false,true]:
		var b=Batch.new()
		var entry:={"walls":[]}
		var remain:=Nat.apply(b,entry,polys,region,distant)
		if not require(remain==polys.filter(func(poly):return poly!=hit[0]) and entry.walls.size()==1 and entry.walls[0][0][0].size()==8 and entry.walls[0][3]==4.,"only selected eight-point church; original collision"): return
		if distant:
			if not require(entry.walls==wall and b.count>9000 and b.count<near_count,"distant keeps house, five domes and tower, cheaper geometry"): return
			print("EW NATIVITY VLADYKINO LOD: ",near_count," / ",b.count)
		else:
			if not require(b.count>17000 and b.count<75000,"bounded detail"): return
			near_count=b.count
			wall=entry.walls
	var city=City.new()
	root.add_child(city)
	city.setup(region)
	city.anchor=Nat.WEST_VIEW
	city.queue=[Nat.CELL]
	city.pump()
	if not require(city.obstacle(Vector2(-2238.47,2314.59),false)!=null and city.obstacle(Nat.WEST_VIEW,false)==null and city.obstacle(Nat.SIDE_VIEW,false)==null,"preserved collision and two free viewpoints"): return
	print("EW NATIVITY VLADYKINO OK")
	quit()
