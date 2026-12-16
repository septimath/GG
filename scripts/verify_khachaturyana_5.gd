extends SceneTree
const C=preload("res://world/city.gd")
const R=preload("res://world/region.gd")
const B=preload("res://world/batch.gd")
const K=preload("res://world/khachaturyana_5.gd")
func _initialize(): verify.call_deferred()
func require(ok:bool,msg:String)->bool:
	if not ok:
		printerr("KHACH 5 FAIL: ",msg)
		quit(1)
	return ok
func verify():
	var region=R.new()
	if not require(region.read(),"compiled dataset"): return
	var polys:Array=region.cell(K.CELL)[0]
	var exact:=polys.filter(K.matches)
	if not require(exact.size()==1,"one original office, no clinic match"): return
	var baseline:Array=[]
	var near_count:=0
	for far in [false,true]:
		var b=B.new()
		var entry:={"walls":[]}
		var rest:=K.apply(b,entry,polys,region,far)
		if not require(rest==polys.filter(func(poly): return poly!=exact[0]) and entry.walls.size()==1,"no other polygon replaced"): return
		if not require(entry.walls[0][0][0].size()==4 and entry.walls[0][3]==5.,"original extrusion obstruction kept"): return
		if far:
			if not require(entry.walls==baseline and b.count>1750 and b.count<near_count,"LOD still has glazings, collision identical"): return
			print("EW KHACH 5 OK: ",near_count,"/",b.count," near/far vertices; exact single footprint")
		else:
			if not require(b.count>3400 and b.count<14000,"bounded decorative ribbon geometry"): return
			near_count=b.count
			baseline=entry.walls
	var city=C.new()
	root.add_child(city)
	city.setup(region)
	city.anchor=K.VIEW
	city.queue=[K.CELL]
	city.pump()
	if not require(city.obstacle(K.CENTER,false)!=null and city.obstacle(K.VIEW,false)==null and city.obstacle(K.PORCH_VIEW,false)==null,"walk obstruction and two clear review points"): return
	quit()
