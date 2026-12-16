extends SceneTree
const City=preload("res://world/city.gd")
const Region=preload("res://world/region.gd")
const Mosque=preload("res://world/mosque_yardyam.gd")
const Batch=preload("res://world/batch.gd")
func _initialize(): verify.call_deferred()
func check(ok:bool,label:String)->bool:
	if not ok:
		printerr("EW YARDYAM FAIL: ",label)
		quit(1)
	return ok
func verify():
	var region=Region.new()
	if not check(region.read(),"region"): return
	var polys:Array=region.cell(Mosque.CELL)[0]
	var surveyed:=polys.filter(Mosque.matches)
	if not check(surveyed.size()==1,"exact shared 20-vertex source"): return
	var before:=polys.duplicate(true)
	var height:float=region.altitude(Mosque.LOOK)
	var near_count:=0
	for far in [false,true]:
		var b=Batch.new()
		Mosque.apply(b,polys,region,far,null)
		var mesh=b.mesh(null)
		if not check(mesh!=null and b.count>500,"batched published facade geometry"): return
		var bounds:AABB=mesh.get_aabb()
		if not check(absf(bounds.end.y-height-Mosque.HEIGHT)<.25,"minarets end at the published 41.5m"): return
		if not check(bounds.position.x>-1719. and bounds.end.x<-1677.,"no overlap with western Inam tower/cupola"): return
		if not check(polys==before,"shared base and adjacent buildings never touched"): return
		if far:
			if not check(b.count<near_count,"cheaper far skyline"): return
		else:
			near_count=b.count
	var city=City.new()
	root.add_child(city)
	city.setup(region)
	city.anchor=Mosque.VIEW
	city.queue=[Mosque.CELL]
	city.pump()
	if not check(not city.obstacle(Mosque.VIEW,false) and not city.obstacle(Mosque.PORTAL_VIEW,false),"both review cameras clear"): return
	if not check(city.obstacle(Vector2(-1690.,1484.),false)!=null,"existing main building collision"): return
	print("EW YARDYAM OK: ",near_count," near vertices, two 41.5 m spires, shared ground data unchanged")
	quit()
