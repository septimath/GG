extends SceneTree
const City=preload("res://world/city.gd")
const Region=preload("res://world/region.gd")
const School=preload("res://world/school950_1a.gd")
const Batch=preload("res://world/batch.gd")

func _initialize():
	verify.call_deferred()

func require(condition:bool,msg:String)->bool:
	if not condition:
		printerr("EW SCHOOL950 1A FAILED ",msg)
		quit(1)
	return condition

func fin_bounds(distant:bool,observed:bool)->AABB:
	var batch=Batch.new()
	var frame=School.F.new(batch)
	School.fin(frame,0.,0.,School.COLORS[0],distant,observed)
	return batch.st.commit().get_aabb()

func verify():
	var region=Region.new()
	if not require(region.read(),"regional map"): return
	var near:=fin_bounds(false,true)
	var far_fin:=fin_bounds(true,true)
	var unobserved:=fin_bounds(false,false)
	if not require(near.size.x>.58 and near.size.z>.29 and far_fin.size.x>.34 and unobserved.size.x<.40,"observed arm fins are broad in both LODs; other walls unchanged"): return
	var city=City.new()
	root.add_child(city)
	city.setup(region)
	var source:Array=region.cell(School.CELL)[0]
	if not require(source.any(func(x):return School.matches(x,0)) and source.any(func(x):return School.matches(x,1)),"footprints of wings and raised gallery"): return
	for far in [false,true]:
		city.reset()
		city.anchor=School.VIEW+(Vector2(0.,720.) if far else Vector2.ZERO)
		city.queue=[School.CELL]
		city.pump()
		var wall=city.obstacle(Vector2(-960.,1095.),false)
		if not require(wall!=null and wall[2].is_equal_approx(School.WHITE),"correct façade and enclosed sides"): return
		if not require(not city.obstacle(School.VIEW) and not city.obstacle(Vector2(-937.2,1111.)) and not city.obstacle(Vector2(-937.2,1099.)),"clear entry, underpass and courtyard"): return
		await process_frame
	print("EW SCHOOL950 1A OK: open gallery and solid wings in both tiers")
	quit()
