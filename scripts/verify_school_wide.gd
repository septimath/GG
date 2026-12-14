extends SceneTree
const City=preload("res://world/city.gd")
const Region=preload("res://world/region.gd")
const School=preload("res://world/school_wide.gd")
const Batch=preload("res://world/batch.gd")
func _initialize():
	run.call_deferred()
func check(v:bool,label:String)->bool:
	if not v:
		printerr("EW WIDE FAIL ",label)
		quit(1)
	return v
func run():
	var region=Region.new()
	if not check(region.read(),"compiled city"): return
	var source:Array=region.cell(School.CELL)[0]
	if not check(source.filter(School.belongs).size()==3,"single physical school from three pieces"): return
	var collision:=[]
	for far in [false,true]:
		var b=Batch.new()
		var entry:={"walls":[]}
		var result:=School.apply(b,entry,source,region,{},far,null)
		if not check(result.size()==source.size()-3 and entry.walls.size()==1 and b.count>1300,"merged building with storefront and glazing"): return
		if far and not check(collision==entry.walls,"near and far agree"): return
		collision=entry.walls
	var city=City.new()
	root.add_child(city)
	city.setup(region)
	city.anchor=School.VIEW
	city.queue=[School.CELL]
	city.pump()
	if not check(region.contains(School.VIEW) and not city.obstacle(School.VIEW,false),"camera outside footprint"): return
	print("EW WIDE OK merged roof, single collision and two facade LODs")
	quit()
