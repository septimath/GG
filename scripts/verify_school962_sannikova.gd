extends SceneTree
const City=preload("res://world/city.gd")
const Region=preload("res://world/region.gd")
const Survey=preload("res://world/school_address_pass.gd")
const Batch=preload("res://world/batch.gd")
const Walks=preload("res://world/walks.gd")

func _initialize():
	verify.call_deferred()

func check(condition:bool,detail:String)->bool:
	if not condition:
		printerr("EW SANNIKOVA SCHOOL FAILED ",detail)
		quit(1)
	return condition

func verify():
	var info:Dictionary=Survey.P[Survey.S33]
	var region:=Region.new()
	if not check(region.read(),"map package"): return
	var city:=City.new()
	root.add_child(city)
	city.setup(region)
	var source:Array=region.cell(info.cell)[0]
	var counts:Array[int]=[]
	var walls:Array=[]
	for distant in [false,true]:
		var b:=Batch.new()
		var entry:Dictionary={"walls":[],"solids":{},"paving":[]}
		var remainder:=Survey.apply(info.cell,b,entry,source,region,{},distant,null)
		if not check(remainder.size()==source.size()-2 and entry.walls.size()==1,"only two address records replaced"): return
		if not check(not entry.walls[0][0].is_empty(),"courtyard collision contour"): return
		if not walls.is_empty() and not check(walls==entry.walls,"identical near and far wall collision"): return
		walls=entry.walls
		counts.append(b.count)
	if not check(counts[0]<22000 and counts[1]<counts[0]*.63,"bounded near mesh and effective far model "+str(counts)): return
	city.anchor=info.view
	city.queue=[info.cell]
	city.pump()
	for z in range(1133,1193):
		if not check(not city.obstacle(Vector2(-1690.,z)), "central approach and courtyard walkable at "+str(z)): return
	for point:Vector2 in [Vector2(-1690.,1118.),Vector2(-1712.,1149.)]:
		if not check(city.obstacle(point,false)!=null, "outer school wall stays solid at "+str(point)): return
	for key in ["#sannikova-school-street","#sannikova-school-court"]:
		var p:Vector2=Walks.point(region,key)
		if not check(region.contains(p) and not city.obstacle(p,false),"unblocked camera "+key): return
	print("EW SANNIKOVA SCHOOL OK near=",counts[0]," far=",counts[1]," central corridor clear on all 60 samples")
	quit()
