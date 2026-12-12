extends SceneTree
const City=preload("res://world/city.gd")
const Region=preload("res://world/region.gd")
const Building=preload("res://world/malevich.gd")
const Batch=preload("res://world/batch.gd")

func _initialize():
	verify.call_deferred()

func check(ok:bool,message:String)->bool:
	if not ok:
		printerr("EW MALEVICH FAILED: ",message)
		quit(1)
	return ok

func verify():
	var region=Region.new()
	if not check(region.read(),"city data"): return
	var city=City.new()
	root.add_child(city)
	city.setup(region)
	var polys:Array=region.cell(Building.CELL)[0]
	var counts:Array[int]=[]
	var footprint_keys:Array=["-756.0,1396.3","-763.0,1408.4","-871.6,1346.0"]
	var near_height:=0.
	for far in [false,true]:
		var entry:={"walls":[]}
		var batch=Batch.new()
		var remaining=Building.apply(Building.CELL,batch,entry,polys,region,{},far)
		if not check(remaining.size()==polys.size()-3 and entry.walls.size()==3,"exactly three address records replaced"): return
		if not check(entry.walls.map(func(w): return w[1])==footprint_keys,"all original collision keys retained"): return
		if not check(remaining.any(func(p): return p[2]=="ffa500"),"neighboring orange building unaffected"): return
		var mesh=batch.mesh(city.mat)
		if not check(mesh and mesh.get_surface_count()==1,"one batched surface"): return
		var kinds:PackedVector2Array=mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
		for kind in [23.,24.,25.]:
			if not check(kinds.has(Vector2(kind,0.)),"custom façade, frame and base at both LODs"): return
		var top:float=mesh.get_aabb().end.y-region.altitude(Building.CENTER)
		if not check(absf(top-107.11)<.09,"address silhouette"): return
		if not far: near_height=top
		elif not check(absf(near_height-top)<.001,"same height at far tier"): return
		counts.append(batch.count)
	if not check(counts[1]<counts[0] and counts[0]<5000,"bounded near geometry and cheaper far tier"): return
	if not check(Building.WIDE.distance_to(Vector2(Building.CELL)*256.+Vector2(128.,128.))>City.FULL_DISTANCE,"wide route uses far tier"): return
	city.anchor=Building.VIEW
	city.queue=[Building.CELL]
	city.pump()
	if not check(city.obstacle(Building.CENTER,false)!=null and not city.obstacle(Building.VIEW),"retained obstacle and open viewpoint"): return
	print("EW MALEVICH OK ",counts)
	quit()
