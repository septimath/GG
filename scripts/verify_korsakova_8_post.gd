extends SceneTree

const Model=preload("res://world/korsakova_8_post.gd")
const Walks=preload("res://world/walks.gd")
const Batch=preload("res://world/batch.gd")
const Seams=preload("res://world/building_seams.gd")
const Support=preload("res://world/walk_surface.gd")
const OWNER=Vector2i(-6,-1)

func _initialize():
	run.call_deferred()

func check(ok:bool,reason:String)->bool:
	if ok: return true
	printerr("EW RK8 POST FAILED ",reason)
	quit(1)
	return false

func run():
	var g:=preload("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	var polys:Array=g.region.cell(OWNER)[0]
	var matches:=polys.filter(Model.matches)
	if not check(matches.size()==1,"only the 33-vertex podium; not towers or the split western cell"): return
	var ring:=Seams.ring(matches[0])
	var near:=Batch.new()
	near.support=Batch.Support.new()
	var far:=Batch.new()
	var datum:float=g.region.altitude(Model.CENTER)
	Model.facade(near,Model.P,Model.Q,datum-.45,datum,5.,Model.BRICK,g.region,false,null,false)
	Model.facade(far,Model.P,Model.Q,datum-.45,datum,5.,Model.BRICK,g.region,true,null,false)
	if not check(near.count<1400 and far.count<near.count*.60 and not near.support.faces.is_empty(),"local portal and reduced far geometry %d/%d"%[near.count,far.count]): return
	var point:=Walks.point(g.region,"#rk8post")
	g.enter(point)
	Walks.face(g,"#rk8post")
	for i in 550:
		await process_frame
		if g.ready_ms>=0: break
	if not check(g.ready_ms>=0 and g.p.distance_to(point)<.35 and not g.city.obstacle(point),"street camera is unobstructed"): return
	var cell:Dictionary=g.city.loaded.get(OWNER,{})
	if not check(not cell.is_empty() and cell.walls.filter(func(w):return w[0][0]==ring).size()==1,"original exterior collision and paint ring, no duplicate shell"): return
	var f=Model.frame(near,0.,null)
	var previous:=-INF
	for x in [-7.92,-6.35,-4.70,-3.15,-1.85,-1.42]:
		var p:Vector3=f.at(x,0.,1.03)
		var loc:=Vector2(p.x,p.z)
		var ground:float=g.region.altitude(loc)
		var level:=Support.level(g.city,loc,ground-.60,ground+1.8)
		if not check(level>ground+.011 and level>=previous-.045 and not g.city.obstacle(loc),"continuous accessible slope at %s actual %.3f terrain %.3f previous %.3f"%[x,level,ground,previous]): return
		previous=level
	var interior_p:Vector3=f.at(0.,0.,-1.2)
	var passing:Vector3=f.at(0.,0.,4.55)
	if not check(not g.city.obstacle(Vector2(passing.x,passing.z)) and g.city.obstacle(Vector2(interior_p.x,interior_p.z)),"public approach open without entering the building"): return
	g.enter(Vector2(-820.,555.))
	for i in 1350:
		await process_frame
		if g.city.loaded.has(OWNER) and g.city.loaded[OWNER].far: break
	var far_cell:Dictionary=g.city.loaded.get(OWNER,{})
	if not check(not far_cell.is_empty() and far_cell.far and far_cell.walls.filter(func(w):return w[0][0]==ring).size()==1,"actual streamer switched to distant building with unchanged podium boundary"): return
	print("EW RK8 POST OK distinct entrance, playable ramp, intact podium collision, %d near / %d far vertices"%[near.count,far.count])
	quit()
