extends SceneTree

const Model=preload("res://world/severny_10.gd")
const Walks=preload("res://world/walks.gd")
const Batch=preload("res://world/batch.gd")
const Seams=preload("res://world/building_seams.gd")
const Support=preload("res://world/walk_surface.gd")

func _initialize():
	run.call_deferred()

func check(ok:bool,reason:String)->bool:
	if ok: return true
	printerr("EW SEVER10 FAILED ",reason)
	quit(1)
	return false

func run():
	var g:=preload("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	var polys:Array=g.region.cell(Model.CELL)[0]
	var main:=polys.filter(func(p):return Model.matches(p,Model.MAIN))
	var end:=polys.filter(func(p):return Model.matches(p,Model.END))
	if not check(main.size()==1 and end.size()==1,"same address on the two compiled pieces"): return
	var source_a:=Seams.ring(main[0])
	var source_b:=Seams.ring(end[0])
	var near:=Batch.new()
	near.support=Batch.Support.new()
	var far:=Batch.new()
	var close_entry:={"walls":[]}
	var far_entry:={"walls":[]}
	var user_finish:=Color("766c73")
	var old_edits:={Seams.key(end[0]):user_finish.to_html(false)}
	var remaining:=Model.apply(near,close_entry,polys,g.region,old_edits,null,false)
	if not check(remaining.size()==polys.size()-2 and not remaining.has(main[0]) and not remaining.has(end[0]),"no duplicate or missing neighbors"): return
	if not check(Model.apply(far,far_entry,polys,g.region,old_edits,null,true)==remaining,"identical LOD shell ownership"): return
	if not check(close_entry.walls==[[[source_a],Seams.key(main[0]),user_finish,4.],[[source_b],Seams.key(end[0]),user_finish,4.]],"both footprints and legacy paint keys"): return
	if not check(close_entry.walls==far_entry.walls,"same collisions across LOD"): return
	if not check(far.count<230 and far.count<near.count*.38 and near.count<3750,"geometry budget %d / %d"%[far.count,near.count]): return
	var pos_a:=Vector2(-198.,222.)
	var pos_b:=Vector2(-173.1,226.)
	for name_ in ["#sever10","#sever10-side"]:
		var p:=Walks.point(g.region,name_)
		g.enter(p)
		Walks.face(g,name_)
		for i in 440:
			await process_frame
			if g.ready_ms>=0: break
		if not check(g.ready_ms>=0 and g.p.distance_to(p)<.35 and not g.city.obstacle(p),name_+" unobstructed"): return
		var cell:Dictionary=g.city.loaded.get(Model.CELL,{})
		if not check(g.city.obstacle(pos_a) and g.city.obstacle(pos_b) and not cell.is_empty(),"both live collision pieces"): return
		if not check(cell.walls.filter(func(w):return w[0][0]==source_a or w[0][0]==source_b).size()==2,"no duplicate generic shell collision"): return
	var datum:float=g.region.altitude(Model.CENTER)
	for p in [pos_a,pos_b]:
		if not check(absf(Support.level(g.city,p,datum+2.,datum+7.)-datum-4.)<.04,"continuous support on both original roof sections"): return
	var ramp:=Support.level(g.city,Vector2(-194.64,210.25),datum-.5,datum+.53)
	if not check(absf(ramp-datum-.209)<.045,"walkable entrance ramp"): return
	g.enter(Vector2(500.,220.))
	for i in 1350:
		await process_frame
		if g.city.loaded.has(Model.CELL) and g.city.loaded[Model.CELL].far: break
	var cell:Dictionary=g.city.loaded.get(Model.CELL,{})
	if not check(not cell.is_empty() and cell.far and g.city.obstacle(pos_a) and g.city.obstacle(pos_b),"live far LOD and collision"): return
	print("EW SEVER10 OK dated front/rear, one joined shell, two original collision rings, %d near / %d far vertices"%[near.count,far.count])
	quit()
