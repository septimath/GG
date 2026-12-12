extends SceneTree
const CITY=preload("res://world/city.gd")
const REGION=preload("res://world/region.gd")
const D=preload("res://world/dormition.gd")
const BATCH=preload("res://world/batch.gd")

func _initialize():
	run.call_deferred()

func check(ok,msg):
	if not ok:
		printerr("EW DORMITION FAILED ",msg)
		quit(1)
	return ok

func run():
	var r=REGION.new()
	if not check(r.read(),"regional data"): return
	var church:=r.cell(D.CELL)[0].filter(func(p): return D.mapped(p)) as Array
	if not check(church.size()==1,"one source footprint"):return
	var city=CITY.new()
	root.add_child(city)
	city.setup(r)
	var count:Array=[]
	for far in [false,true]:
		var entry={"walls":[],"solids":{},"node":city}
		var b=BATCH.new()
		D.draw(b,entry,church[0],r,far)
		var m=b.mesh(city.mat)
		if not check(m and m.get_surface_count()==1,"one batched material"):return
		var height:float=m.get_aabb().end.y-r.altitude(D.CENTER)
		if not check(absf(height-60.)<.15,"scale to highest cross"):return
		var walls:Array=entry.walls
		if not check(walls.size()==1 and walls[0][0][0].size()==4 and walls[0][1]=="71.6,2461.4","original collision ring and key"):return
		for j in 4:
			var source:Array=church[0][4]
			if not check(walls[0][0][0][j].distance_to(Vector2(source[j*2],source[j*2+1]))<.001,"same footprint vertices"):return
		count.append(b.count)
	if not check(count[1]<count[0] and count[0]<40000,"bounded detailed mesh and lower distant complexity "+str(count)):return
	city.anchor=D.CENTER
	city.queue=[D.CELL]
	city.pump()
	var hit=city.obstacle(D.CENTER,false)
	if not check(hit and hit[3]==60.,"city registered reconstructed building"):return
	if not check(r.contains(D.VIEW) and not city.obstacle(D.VIEW),"public viewpoint stays open"):return
	if not check(not city.obstacle(Vector2(43.75,2404.38)),"fence gate remains open"):return
	print("EW DORMITION OK ",count)
	quit()
